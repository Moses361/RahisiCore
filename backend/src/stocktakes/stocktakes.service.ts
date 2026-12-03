import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma, StockMovementType, StocktakeStatus } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';
import { InventoryService } from '../inventory/inventory.service.js';
import { CreateStocktakeDto } from './dto/create-stocktake.dto.js';
import { RecordStocktakeCountDto } from './dto/record-stocktake-count.dto.js';

@Injectable()
export class StocktakesService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly inventory: InventoryService,
  ) {}

  private async authorize(
    userId: string,
    businessId: string,
    managerOnly = false,
  ) {
    const membership = await this.prisma.businessMembership.findFirst({
      where: {
        userId,
        businessId,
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

    return membership;
  }

  async create(userId: string, businessId: string, dto: CreateStocktakeDto) {
    await this.authorize(userId, businessId, true);

    const branch = await this.prisma.branch.findFirst({
      where: {
        id: dto.branchId,
        businessId,
        isActive: true,
      },
    });

    if (!branch) {
      throw new NotFoundException('Active branch not found');
    }

    const products = await this.prisma.product.findMany({
      where: { businessId, isActive: true },
      include: {
        inventory: {
          where: { branchId: dto.branchId },
        },
      },
      orderBy: { name: 'asc' },
    });

    if (products.length === 0) {
      throw new BadRequestException('No active products available to count');
    }

    return this.prisma.stocktake.create({
      data: {
        businessId,
        branchId: dto.branchId,
        startedById: userId,
        notes: dto.notes,
        items: {
          create: products.map((product) => ({
            productId: product.id,
            expectedQuantity:
              product.inventory[0]?.quantity ?? new Prisma.Decimal(0),
          })),
        },
      },
      include: {
        branch: true,
        items: { include: { product: true } },
      },
    });
  }

  async findAll(userId: string, businessId: string) {
    await this.authorize(userId, businessId);

    return this.prisma.stocktake.findMany({
      where: { businessId },
      include: {
        branch: true,
        startedBy: {
          select: { id: true, fullName: true },
        },
        _count: { select: { items: true } },
      },
      orderBy: { createdAt: 'desc' },
    });
  }

  async findOne(userId: string, businessId: string, stocktakeId: string) {
    await this.authorize(userId, businessId);

    const stocktake = await this.prisma.stocktake.findFirst({
      where: { id: stocktakeId, businessId },
      include: {
        branch: true,
        startedBy: {
          select: { id: true, fullName: true },
        },
        items: {
          include: { product: true },
          orderBy: { product: { name: 'asc' } },
        },
      },
    });

    if (!stocktake) {
      throw new NotFoundException('Stocktake not found');
    }

    return stocktake;
  }

  async recordCount(
    userId: string,
    businessId: string,
    stocktakeId: string,
    itemId: string,
    dto: RecordStocktakeCountDto,
  ) {
    await this.authorize(userId, businessId, true);

    return this.prisma.$transaction(
      async (tx) => {
        const stocktake = await tx.stocktake.findFirst({
          where: {
            id: stocktakeId,
            businessId,
            status: StocktakeStatus.IN_PROGRESS,
          },
        });

        if (!stocktake) {
          throw new NotFoundException('Active stocktake not found');
        }

        const item = await tx.stocktakeItem.findFirst({
          where: { id: itemId, stocktakeId },
        });

        if (!item) {
          throw new NotFoundException('Stocktake item not found');
        }

        const inventory = await tx.branchInventory.findUnique({
          where: {
            branchId_productId: {
              branchId: stocktake.branchId,
              productId: item.productId,
            },
          },
        });

        const systemQuantity = inventory?.quantity ?? new Prisma.Decimal(0);

        const countedQuantity = new Prisma.Decimal(dto.countedQuantity);
        const variance = countedQuantity.sub(systemQuantity);

        return tx.stocktakeItem.update({
          where: { id: itemId },
          data: {
            countedQuantity,
            systemQuantityAtCount: systemQuantity,
            variance,
            countedAt: new Date(),
          },
          include: { product: true },
        });
      },
      {
        isolationLevel: Prisma.TransactionIsolationLevel.Serializable,
      },
    );
  }

  async complete(userId: string, businessId: string, stocktakeId: string) {
    await this.authorize(userId, businessId, true);

    for (let attempt = 0; attempt < 3; attempt++) {
      try {
        return await this.prisma.$transaction(
          async (tx) => {
            const stocktake = await tx.stocktake.findFirst({
              where: {
                id: stocktakeId,
                businessId,
                status: StocktakeStatus.IN_PROGRESS,
              },
              include: { items: true },
            });

            if (!stocktake) {
              throw new NotFoundException('Active stocktake not found');
            }

            if (
              stocktake.items.length === 0 ||
              stocktake.items.some(
                (item) =>
                  item.countedQuantity === null ||
                  item.systemQuantityAtCount === null,
              )
            ) {
              throw new BadRequestException(
                'All products must be counted before completion',
              );
            }

            for (const item of stocktake.items) {
              const counted = item.countedQuantity!;
              const systemAtCount = item.systemQuantityAtCount!;
              const difference = counted.sub(systemAtCount);

              if (difference.isZero()) continue;

              await this.inventory.applyStockChange(
                tx,
                businessId,
                stocktake.branchId,
                item.productId,
                userId,
                difference.abs(),
                difference.greaterThan(0)
                  ? StockMovementType.ADJUSTMENT_IN
                  : StockMovementType.ADJUSTMENT_OUT,
                `STOCKTAKE:${stocktake.id}`,
                'Physical stocktake reconciliation',
              );
            }

            return tx.stocktake.update({
              where: { id: stocktake.id },
              data: {
                status: StocktakeStatus.COMPLETED,
                completedAt: new Date(),
              },
              include: {
                branch: true,
                items: { include: { product: true } },
              },
            });
          },
          {
            isolationLevel: Prisma.TransactionIsolationLevel.Serializable,
          },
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

    throw new BadRequestException(
      'Stocktake completion could not be completed',
    );
  }

  async cancel(userId: string, businessId: string, stocktakeId: string) {
    await this.authorize(userId, businessId, true);

    const result = await this.prisma.stocktake.updateMany({
      where: {
        id: stocktakeId,
        businessId,
        status: StocktakeStatus.IN_PROGRESS,
      },
      data: { status: StocktakeStatus.CANCELLED },
    });

    if (result.count === 0) {
      throw new NotFoundException('Active stocktake not found');
    }

    return this.findOne(userId, businessId, stocktakeId);
  }
}
