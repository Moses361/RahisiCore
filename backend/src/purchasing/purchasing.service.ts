import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  Prisma,
  PurchaseOrderStatus,
  StockMovementType,
} from '@prisma/client';
import { randomUUID } from 'node:crypto';
import { PrismaService } from '../prisma/prisma.service.js';
import { InventoryService } from '../inventory/inventory.service.js';
import { CreatePurchaseOrderDto } from './dto/create-purchase-order.dto.js';
import { ReceivePurchaseOrderDto } from './dto/receive-purchase-order.dto.js';

@Injectable()
export class PurchasingService {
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
        'You do not have permission to manage purchase orders.',
      );
    }
  }

  async create(
    userId: string,
    businessId: string,
    dto: CreatePurchaseOrderDto,
  ) {
    await this.assertManager(userId, businessId);

    const productIds = dto.items.map((item) => item.productId);

    if (new Set(productIds).size !== productIds.length) {
      throw new BadRequestException(
        'A product can only appear once in a purchase order.',
      );
    }

    const [branch, supplier, products] = await Promise.all([
      this.prisma.branch.findFirst({
        where: {
          id: dto.branchId,
          businessId,
          isActive: true,
        },
      }),
      this.prisma.supplier.findFirst({
        where: {
          id: dto.supplierId,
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

    if (!branch) {
      throw new NotFoundException('Active branch not found.');
    }

    if (!supplier) {
      throw new NotFoundException('Active supplier not found.');
    }

    if (products.length !== productIds.length) {
      throw new NotFoundException(
        'One or more active products could not be found in this business.',
      );
    }

    const orderNumber =
      `PO-${Date.now()}-${randomUUID().slice(0, 8).toUpperCase()}`;

    return this.prisma.purchaseOrder.create({
      data: {
        businessId,
        branchId: dto.branchId,
        supplierId: dto.supplierId,
        createdById: userId,
        orderNumber,
        notes: dto.notes?.trim() || null,
        items: {
          create: dto.items.map((item) => ({
            productId: item.productId,
            quantity: new Prisma.Decimal(item.quantity),
            unitCost: new Prisma.Decimal(item.unitCost),
          })),
        },
      },
      include: {
        supplier: true,
        branch: true,
        items: { include: { product: true } },
      },
    });
  }

  async findAll(
    userId: string,
    businessId: string,
    status?: PurchaseOrderStatus,
  ) {
    await this.getMembership(userId, businessId);

    return this.prisma.purchaseOrder.findMany({
      where: {
        businessId,
        ...(status && { status }),
      },
      include: {
        supplier: true,
        branch: true,
        items: { include: { product: true } },
      },
      orderBy: { createdAt: 'desc' },
    });
  }

  async findOne(
    userId: string,
    businessId: string,
    purchaseOrderId: string,
  ) {
    await this.getMembership(userId, businessId);

    const order = await this.prisma.purchaseOrder.findFirst({
      where: { id: purchaseOrderId, businessId },
      include: {
        supplier: true,
        branch: true,
        items: { include: { product: true } },
        receipts: {
          include: { items: true },
          orderBy: { receivedAt: 'desc' },
        },
      },
    });

    if (!order) {
      throw new NotFoundException('Purchase order not found.');
    }

    return order;
  }

  async confirm(
    userId: string,
    businessId: string,
    purchaseOrderId: string,
  ) {
    await this.assertManager(userId, businessId);

    const order = await this.prisma.purchaseOrder.findFirst({
      where: { id: purchaseOrderId, businessId },
    });

    if (!order) {
      throw new NotFoundException('Purchase order not found.');
    }

    if (order.status !== PurchaseOrderStatus.DRAFT) {
      throw new ConflictException(
        'Only draft purchase orders can be confirmed.',
      );
    }

    return this.prisma.purchaseOrder.update({
      where: { id: order.id },
      data: {
        status: PurchaseOrderStatus.ORDERED,
        orderedAt: new Date(),
      },
      include: {
        supplier: true,
        branch: true,
        items: { include: { product: true } },
      },
    });
  }

  async receive(
    userId: string,
    businessId: string,
    purchaseOrderId: string,
    dto: ReceivePurchaseOrderDto,
  ) {
    await this.assertManager(userId, businessId);

    const itemIds = dto.items.map((item) => item.purchaseOrderItemId);

    if (new Set(itemIds).size !== itemIds.length) {
      throw new BadRequestException(
        'A purchase order item can only appear once per receipt.',
      );
    }

    for (let attempt = 0; attempt < 3; attempt++) {
      try {
        return await this.prisma.$transaction(
          async (tx) => {
            const order = await tx.purchaseOrder.findFirst({
              where: {
                id: purchaseOrderId,
                businessId,
              },
              include: { items: { include: { product: true } } },
            });

            if (!order) {
              throw new NotFoundException('Purchase order not found.');
            }

            if (
              order.status !== PurchaseOrderStatus.ORDERED &&
              order.status !== PurchaseOrderStatus.PARTIALLY_RECEIVED
            ) {
              throw new ConflictException(
                'Only ordered or partially received purchase orders can receive stock.',
              );
            }

            const [activeBranch, activeProducts] = await Promise.all([
              tx.branch.findFirst({
                where: {
                  id: order.branchId,
                  businessId,
                  isActive: true,
                },
                select: { id: true },
              }),
              tx.product.findMany({
                where: {
                  id: { in: order.items.map((item) => item.productId) },
                  businessId,
                  isActive: true,
                },
                select: { id: true },
              }),
            ]);

            if (!activeBranch) {
              throw new ConflictException(
                'The purchase order branch is no longer active.',
              );
            }

            if (activeProducts.length !== order.items.length) {
              throw new ConflictException(
                'One or more purchase order products are no longer active.',
              );
            }

            const orderItems = new Map(
              order.items.map((item) => [item.id, item]),
            );

            for (const received of dto.items) {
              const orderItem = orderItems.get(
                received.purchaseOrderItemId,
              );

              if (!orderItem) {
                throw new BadRequestException(
                  'A receipt item does not belong to this purchase order.',
                );
              }

              const quantity = new Prisma.Decimal(received.quantity);
              const outstanding = orderItem.quantity.minus(
                orderItem.receivedQuantity,
              );

              if (quantity.greaterThan(outstanding)) {
                throw new BadRequestException(
                  `Received quantity exceeds the outstanding quantity for ${orderItem.product.name}.`,
                );
              }
            }

            const receiptNumber =
              `GRN-${Date.now()}-${randomUUID().slice(0, 8).toUpperCase()}`;

            const receipt = await tx.purchaseReceipt.create({
              data: {
                businessId,
                purchaseOrderId: order.id,
                createdById: userId,
                receiptNumber,
                notes: dto.notes?.trim() || null,
              },
            });

            for (const received of dto.items) {
              const orderItem = orderItems.get(
                received.purchaseOrderItemId,
              )!;

              const quantity = new Prisma.Decimal(received.quantity);

              const updated = await tx.purchaseOrderItem.updateMany({
                where: {
                  id: orderItem.id,
                  receivedQuantity: orderItem.receivedQuantity,
                },
                data: {
                  receivedQuantity: { increment: quantity },
                },
              });

              if (updated.count !== 1) {
                throw new ConflictException(
                  'This purchase order changed while receiving stock. Please retry.',
                );
              }

              await tx.purchaseReceiptItem.create({
                data: {
                  receiptId: receipt.id,
                  purchaseOrderItemId: orderItem.id,
                  quantity,
                },
              });

              await this.inventory.applyStockChange(
                tx,
                businessId,
                order.branchId,
                orderItem.productId,
                userId,
                quantity,
                StockMovementType.RECEIPT,
                receiptNumber,
                `Purchase order ${order.orderNumber}`,
              );
            }

            const receivedQuantities = new Map(
              dto.items.map((item) => [
                item.purchaseOrderItemId,
                new Prisma.Decimal(item.quantity),
              ]),
            );

            const fullyReceived = order.items.every((item) => {
              const additional =
                receivedQuantities.get(item.id) ??
                new Prisma.Decimal(0);

              return item.receivedQuantity
                .plus(additional)
                .greaterThanOrEqualTo(item.quantity);
            });

            const updatedOrder = await tx.purchaseOrder.update({
              where: { id: order.id },
              data: {
                status: fullyReceived
                  ? PurchaseOrderStatus.RECEIVED
                  : PurchaseOrderStatus.PARTIALLY_RECEIVED,
                ...(fullyReceived && { receivedAt: new Date() }),
              },
            });

            return {
              receipt: await tx.purchaseReceipt.findUnique({
                where: { id: receipt.id },
                include: { items: true },
              }),
              purchaseOrder: updatedOrder,
            };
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

    throw new ConflictException(
      'Stock receipt could not be completed. Please retry.',
    );
  }
}
