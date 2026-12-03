import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  Prisma,
  StockMovementType,
  StockTransferStatus,
} from '@prisma/client';
import { randomUUID } from 'node:crypto';
import { PrismaService } from '../prisma/prisma.service.js';
import { InventoryService } from '../inventory/inventory.service.js';
import { CreateStockTransferDto } from './dto/create-stock-transfer.dto.js';
import { ReceiveStockTransferDto } from './dto/receive-stock-transfer.dto.js';

@Injectable()
export class StockTransfersService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly inventory: InventoryService,
  ) {}

  private async getMembership(userId: string, businessId: string) {
    const membership = await this.prisma.businessMembership.findFirst({
      where: {
        userId,
        businessId,
        isActive: true,
        business: { status: 'ACTIVE' },
      },
    });

    if (!membership) {
      throw new NotFoundException('Business not found.');
    }

    return membership;
  }

  private async assertManager(userId: string, businessId: string) {
    const membership = await this.getMembership(userId, businessId);

    if (!['OWNER', 'ADMIN', 'MANAGER'].includes(membership.role)) {
      throw new ForbiddenException(
        'You do not have permission to manage stock transfers.',
      );
    }
  }

  private async retryTransaction<T>(
    operation: (tx: Prisma.TransactionClient) => Promise<T>,
  ): Promise<T> {
    for (let attempt = 0; attempt < 3; attempt++) {
      try {
        return await this.prisma.$transaction(operation, {
          isolationLevel: Prisma.TransactionIsolationLevel.Serializable,
        });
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

    throw new ConflictException(
      'Stock transfer could not be completed. Please try again.',
    );
  }

  async create(
    userId: string,
    businessId: string,
    dto: CreateStockTransferDto,
  ) {
    await this.assertManager(userId, businessId);

    if (dto.fromBranchId === dto.toBranchId) {
      throw new BadRequestException(
        'Source and destination branches must be different.',
      );
    }

    const productIds = dto.items.map((item) => item.productId);

    if (new Set(productIds).size !== productIds.length) {
      throw new BadRequestException(
        'A product can only appear once in a stock transfer.',
      );
    }

    const [fromBranch, toBranch, products] = await Promise.all([
      this.prisma.branch.findFirst({
        where: {
          id: dto.fromBranchId,
          businessId,
          isActive: true,
        },
      }),
      this.prisma.branch.findFirst({
        where: {
          id: dto.toBranchId,
          businessId,
          isActive: true,
        },
      }),
      this.prisma.product.findMany({
        where: {
          id: { in: productIds },
          businessId,
          isActive: true,
        },
        select: { id: true },
      }),
    ]);

    if (!fromBranch) {
      throw new NotFoundException('Active source branch not found.');
    }

    if (!toBranch) {
      throw new NotFoundException('Active destination branch not found.');
    }

    if (products.length !== productIds.length) {
      throw new NotFoundException(
        'One or more active products could not be found in this business.',
      );
    }

    const transferNumber =
      `TR-${Date.now()}-${randomUUID().slice(0, 8).toUpperCase()}`;

    return this.prisma.stockTransfer.create({
      data: {
        businessId,
        fromBranchId: dto.fromBranchId,
        toBranchId: dto.toBranchId,
        createdById: userId,
        transferNumber,
        notes: dto.notes?.trim() || null,
        items: {
          create: dto.items.map((item) => ({
            productId: item.productId,
            quantity: new Prisma.Decimal(item.quantity),
          })),
        },
      },
      include: {
        fromBranch: true,
        toBranch: true,
        createdBy: { select: { id: true, fullName: true } },
        items: { include: { product: true } },
      },
    });
  }

  async findAll(userId: string, businessId: string) {
    await this.getMembership(userId, businessId);

    return this.prisma.stockTransfer.findMany({
      where: { businessId },
      include: {
        fromBranch: true,
        toBranch: true,
        items: { include: { product: true } },
      },
      orderBy: { createdAt: 'desc' },
    });
  }

  async findOne(
    userId: string,
    businessId: string,
    transferId: string,
  ) {
    await this.getMembership(userId, businessId);

    const transfer = await this.prisma.stockTransfer.findFirst({
      where: { id: transferId, businessId },
      include: {
        fromBranch: true,
        toBranch: true,
        createdBy: { select: { id: true, fullName: true } },
        items: {
          include: { product: true },
          orderBy: { product: { name: 'asc' } },
        },
      },
    });

    if (!transfer) {
      throw new NotFoundException('Stock transfer not found.');
    }

    return transfer;
  }

  async dispatch(
    userId: string,
    businessId: string,
    transferId: string,
  ) {
    await this.assertManager(userId, businessId);

    await this.retryTransaction(async (tx) => {
      const transfer = await tx.stockTransfer.findFirst({
        where: {
          id: transferId,
          businessId,
          status: StockTransferStatus.DRAFT,
        },
        include: { items: true },
      });

      if (!transfer) {
        throw new ConflictException(
          'Only draft stock transfers can be dispatched.',
        );
      }

      if (transfer.items.length === 0) {
        throw new BadRequestException(
          'A stock transfer must contain at least one item.',
        );
      }

      for (const item of transfer.items) {
        await this.inventory.applyStockChange(
          tx,
          businessId,
          transfer.fromBranchId,
          item.productId,
          userId,
          item.quantity,
          StockMovementType.TRANSFER_OUT,
          transfer.transferNumber,
          'Stock transfer dispatched',
        );
      }

      await tx.stockTransfer.update({
        where: { id: transfer.id },
        data: {
          status: StockTransferStatus.DISPATCHED,
          dispatchedAt: new Date(),
        },
      });
    });

    return this.findOne(userId, businessId, transferId);
  }

  async receive(
    userId: string,
    businessId: string,
    transferId: string,
    dto: ReceiveStockTransferDto,
  ) {
    await this.assertManager(userId, businessId);

    const itemIds = dto.items.map((item) => item.itemId);

    if (new Set(itemIds).size !== itemIds.length) {
      throw new BadRequestException(
        'A transfer item can only appear once per receipt.',
      );
    }

    await this.retryTransaction(async (tx) => {
      const transfer = await tx.stockTransfer.findFirst({
        where: {
          id: transferId,
          businessId,
        },
        include: { items: true },
      });

      if (!transfer) {
        throw new NotFoundException('Stock transfer not found.');
      }

      if (
        transfer.status !== StockTransferStatus.DISPATCHED &&
        transfer.status !== StockTransferStatus.PARTIALLY_RECEIVED
      ) {
        throw new ConflictException(
          'Only dispatched or partially received transfers can receive stock.',
        );
      }

      for (const receiptItem of dto.items) {
        const transferItem = transfer.items.find(
          (item) => item.id === receiptItem.itemId,
        );

        if (!transferItem) {
          throw new NotFoundException(
            'One or more transfer items could not be found.',
          );
        }

        const additionalQuantity = new Prisma.Decimal(
          receiptItem.quantity,
        );
        const newReceivedQuantity =
          transferItem.receivedQuantity.add(additionalQuantity);

        if (newReceivedQuantity.greaterThan(transferItem.quantity)) {
          throw new BadRequestException(
            'Received quantity cannot exceed the dispatched quantity.',
          );
        }

        await this.inventory.applyStockChange(
          tx,
          businessId,
          transfer.toBranchId,
          transferItem.productId,
          userId,
          additionalQuantity,
          StockMovementType.TRANSFER_IN,
          transfer.transferNumber,
          dto.notes?.trim() || 'Stock transfer received',
        );

        await tx.stockTransferItem.update({
          where: { id: transferItem.id },
          data: { receivedQuantity: newReceivedQuantity },
        });

        transferItem.receivedQuantity = newReceivedQuantity;
      }

      const allReceived = transfer.items.every((item) =>
        item.receivedQuantity.equals(item.quantity),
      );

      if (allReceived || dto.finalize === true) {
        await tx.stockTransfer.update({
          where: { id: transfer.id },
          data: {
            status: StockTransferStatus.RECEIVED,
            receivedAt: new Date(),
            ...(dto.notes !== undefined
              ? { notes: dto.notes.trim() || null }
              : {}),
          },
        });
      } else {
        await tx.stockTransfer.update({
          where: { id: transfer.id },
          data: {
            status: StockTransferStatus.PARTIALLY_RECEIVED,
            ...(dto.notes !== undefined
              ? { notes: dto.notes.trim() || null }
              : {}),
          },
        });
      }
    });

    return this.findOne(userId, businessId, transferId);
  }

  async cancel(
    userId: string,
    businessId: string,
    transferId: string,
  ) {
    await this.assertManager(userId, businessId);

    const result = await this.prisma.stockTransfer.updateMany({
      where: {
        id: transferId,
        businessId,
        status: StockTransferStatus.DRAFT,
      },
      data: { status: StockTransferStatus.CANCELLED },
    });

    if (result.count === 0) {
      throw new ConflictException(
        'Only draft stock transfers can be cancelled.',
      );
    }

    return this.findOne(userId, businessId, transferId);
  }
}
