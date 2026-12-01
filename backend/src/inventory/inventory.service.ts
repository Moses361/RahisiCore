import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma, StockMovementType } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';
import { ReceiveStockDto } from './dto/receive-stock.dto.js';
import { AdjustStockDto } from './dto/adjust-stock.dto.js';
import { InventoryQueryDto } from './dto/inventory-query.dto.js';

@Injectable()
export class InventoryService {
  constructor(private readonly prisma: PrismaService) {}

  private async authorize(
    businessId: string,
    branchId: string,
    userId: string,
    managerOnly = false,
  ) {
    const membership = await this.prisma.businessMembership.findFirst({
      where: {
        businessId,
        userId,
        isActive: true,
        business: { status: 'ACTIVE' },
      },
    });

    if (!membership) {
      throw new ForbiddenException('Active business membership required');
    }

    if (
      managerOnly &&
      !['OWNER', 'ADMIN', 'MANAGER'].includes(membership.role)
    ) {
      throw new ForbiddenException('Manager permissions required');
    }

    const branch = await this.prisma.branch.findFirst({
      where: { id: branchId, businessId, isActive: true },
    });

    if (!branch) throw new NotFoundException('Active branch not found');

    return membership;
  }

  async list(
    businessId: string,
    branchId: string,
    userId: string,
    query: InventoryQueryDto,
  ) {
    await this.authorize(businessId, branchId, userId);

    const rows = await this.prisma.branchInventory.findMany({
      where: {
        branchId,
        product: {
          businessId,
          isActive: true,
          ...(query.productId ? { id: query.productId } : {}),
          ...(query.search
            ? {
                OR: [
                  { name: { contains: query.search, mode: 'insensitive' } },
                  { sku: { contains: query.search, mode: 'insensitive' } },
                  { barcode: { contains: query.search, mode: 'insensitive' } },
                ],
              }
            : {}),
        },
      },
      include: { product: { include: { category: true } } },
      orderBy: { product: { name: 'asc' } },
    });

    return query.lowStock
      ? rows.filter((row) => row.quantity.lessThanOrEqualTo(row.reorderLevel))
      : rows;
  }

  async getOne(
    businessId: string,
    branchId: string,
    productId: string,
    userId: string,
  ) {
    await this.authorize(businessId, branchId, userId);

    const row = await this.prisma.branchInventory.findFirst({
      where: {
        branchId,
        productId,
        product: { businessId },
      },
      include: { product: true },
    });

    if (!row) throw new NotFoundException('Inventory record not found');
    return row;
  }

  async receive(
    businessId: string,
    branchId: string,
    userId: string,
    dto: ReceiveStockDto,
  ) {
    await this.authorize(businessId, branchId, userId, true);
    await this.assertProduct(businessId, dto.productId);

    return this.changeStock(
      businessId,
      branchId,
      dto.productId,
      userId,
      dto.quantity,
      StockMovementType.RECEIPT,
      dto.reference,
      dto.reason,
      dto.reorderLevel,
    );
  }

  async adjust(
    businessId: string,
    branchId: string,
    userId: string,
    dto: AdjustStockDto,
  ) {
    await this.authorize(businessId, branchId, userId, true);
    await this.assertProduct(businessId, dto.productId);

    return this.changeStock(
      businessId,
      branchId,
      dto.productId,
      userId,
      dto.quantity,
      dto.direction === 'IN'
        ? StockMovementType.ADJUSTMENT_IN
        : StockMovementType.ADJUSTMENT_OUT,
      dto.reference,
      dto.reason,
    );
  }

  private async assertProduct(businessId: string, productId: string) {
    const product = await this.prisma.product.findFirst({
      where: { id: productId, businessId, isActive: true },
    });

    if (!product) throw new NotFoundException('Active product not found');
  }

  async applyStockChange(
    tx: Prisma.TransactionClient,
    businessId: string,
    branchId: string,
    productId: string,
    userId: string,
    quantity: number | Prisma.Decimal,
    type: StockMovementType,
    reference?: string,
    reason?: string,
    reorderLevel?: number,
  ) {
    const amount = new Prisma.Decimal(quantity);

    const current = await tx.branchInventory.upsert({
      where: { branchId_productId: { branchId, productId } },
      create: {
        branchId,
        productId,
        quantity: 0,
        reorderLevel: reorderLevel ?? 0,
      },
      update: {},
    });

    const incoming =
      type === StockMovementType.RECEIPT ||
      type === StockMovementType.ADJUSTMENT_IN ||
      type === StockMovementType.RETURN_IN ||
      type === StockMovementType.TRANSFER_IN ||
      type === StockMovementType.OPENING;

    if (!incoming && current.quantity.lessThan(amount)) {
      throw new BadRequestException('Insufficient stock');
    }

    const previousQuantity = current.quantity;
    const newQuantity = incoming
      ? previousQuantity.add(amount)
      : previousQuantity.sub(amount);

    const updated = await tx.branchInventory.update({
      where: { id: current.id },
      data: {
        quantity: newQuantity,
        ...(reorderLevel !== undefined ? { reorderLevel } : {}),
      },
    });

    const movement = await tx.stockMovement.create({
      data: {
        businessId,
        branchId,
        productId,
        type,
        quantity: amount,
        previousQuantity,
        newQuantity,
        reference,
        reason,
        createdById: userId,
      },
    });

    return { inventory: updated, movement };
  }

  private async changeStock(
    businessId: string,
    branchId: string,
    productId: string,
    userId: string,
    quantity: number,
    type: StockMovementType,
    reference?: string,
    reason?: string,
    reorderLevel?: number,
  ) {
    for (let attempt = 0; attempt < 3; attempt++) {
      try {
        return await this.prisma.$transaction(
          async (tx: Prisma.TransactionClient) =>
            this.applyStockChange(
              tx,
              businessId,
              branchId,
              productId,
              userId,
              quantity,
              type,
              reference,
              reason,
              reorderLevel,
            ),
          { isolationLevel: Prisma.TransactionIsolationLevel.Serializable },
        );
      } catch (error) {
        if (
          error instanceof Prisma.PrismaClientKnownRequestError &&
          error.code === 'P2034' &&
          attempt < 2
        ) {
          continue;
        }
        throw error;
      }
    }

    throw new BadRequestException('Stock update could not be completed');
  }

  async movements(
    businessId: string,
    branchId: string,
    userId: string,
    query: InventoryQueryDto,
  ) {
    await this.authorize(businessId, branchId, userId);

    return this.prisma.stockMovement.findMany({
      where: {
        businessId,
        branchId,
        ...(query.productId ? { productId: query.productId } : {}),
      },
      include: { product: true },
      orderBy: { createdAt: 'desc' },
      take: 100,
    });
  }
}
