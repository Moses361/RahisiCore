import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma, StockMovementType } from '@prisma/client';
import { randomUUID } from 'node:crypto';
import { PrismaService } from '../prisma/prisma.service.js';
import { InventoryService } from '../inventory/inventory.service.js';
import { CreateSaleDto } from './dto/create-sale.dto.js';

@Injectable()
export class SalesService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly inventory: InventoryService,
  ) {}

  private async authorize(userId: string, businessId: string) {
    const membership = await this.prisma.businessMembership.findFirst({
      where: {
        userId,
        businessId,
        isActive: true,
        business: { status: 'ACTIVE' },
      },
    });

    if (!membership) {
      throw new ForbiddenException('Active business membership required.');
    }

    return membership;
  }

  async create(userId: string, businessId: string, dto: CreateSaleDto) {
    await this.authorize(userId, businessId);

    if (new Set(dto.items.map((item) => item.productId)).size !== dto.items.length) {
      throw new BadRequestException(
        'Each product must appear only once in a sale.',
      );
    }

    const saleNumber = `SALE-${randomUUID()}`;

    for (let attempt = 0; attempt < 3; attempt++) {
      try {
        return await this.prisma.$transaction(
          async (tx) => {
            // Confirm that the branch belongs to this business and is active.
            const branch = await tx.branch.findFirst({
              where: {
                id: dto.branchId,
                businessId,
                isActive: true,
              },
            });

            if (!branch) {
              throw new NotFoundException('Active branch not found.');
            }

            // Customers must be active and belong to this business.
            if (dto.customerId) {
              const customer = await tx.customer.findFirst({
                where: {
                  id: dto.customerId,
                  businessId,
                  isActive: true,
                },
                select: { id: true },
              });

              if (!customer) {
                throw new NotFoundException('Active customer not found.');
              }
            }

            // Load authoritative product information from the database.
            const productIds = dto.items.map((item) => item.productId);

            const products = await tx.product.findMany({
              where: {
                id: { in: productIds },
                businessId,
                isActive: true,
              },
            });

            if (products.length !== productIds.length) {
              throw new NotFoundException(
                'One or more products were not found or are inactive.',
              );
            }

            const productMap = new Map(
              products.map((product) => [product.id, product]),
            );

            const saleItems = dto.items.map((item) => {
              const product = productMap.get(item.productId)!;
              const quantity = new Prisma.Decimal(item.quantity);

              const unitPrice = new Prisma.Decimal(product.sellingPrice);
              const lineTotal = unitPrice
                .mul(quantity)
                .toDecimalPlaces(2);

              return {
                productId: product.id,
                productName: product.name,
                productSku: product.sku,
                unit: product.unit,
                quantity,
                unitPrice,
                lineTotal,
              };
            });

            const subtotal = saleItems
              .reduce(
                (sum, item) => sum.add(item.lineTotal),
                new Prisma.Decimal(0),
              )
              .toDecimalPlaces(2);

            const discountAmount = new Prisma.Decimal(
              dto.discountAmount ?? 0,
            ).toDecimalPlaces(2);

            if (discountAmount.greaterThan(subtotal)) {
              throw new BadRequestException(
                'Discount cannot exceed the sale subtotal.',
              );
            }

            const totalAmount = subtotal
              .sub(discountAmount)
              .toDecimalPlaces(2);

            if (!totalAmount.greaterThan(0)) {
              throw new BadRequestException(
                'Sale total must be greater than zero.',
              );
            }

            const paymentTotal = dto.payments
              .reduce(
                (sum, payment) =>
                  sum.add(new Prisma.Decimal(payment.amount)),
                new Prisma.Decimal(0),
              )
              .toDecimalPlaces(2);

            if (!paymentTotal.equals(totalAmount)) {
              throw new BadRequestException(
                'Payment amounts must equal the sale total.',
              );
            }

            // Create the sale and its payment records.
            const sale = await tx.sale.create({
              data: {
                businessId,
                branchId: dto.branchId,
                cashierId: userId,
                customerId: dto.customerId ?? null,
                saleNumber,
                subtotal,
                discountAmount,
                taxAmount: 0,
                totalAmount,
                notes: dto.notes?.trim() || null,
                items: {
                  create: saleItems,
                },
                payments: {
                  create: dto.payments.map((payment) => ({
                    method: payment.method,
                    amount: new Prisma.Decimal(payment.amount),
                    reference: payment.reference?.trim() || null,
                    receivedById: userId,
                  })),
                },
              },
            });

            // Deduct stock and record SALE movements in this same transaction.
            for (const item of saleItems) {
              await this.inventory.applyStockChange(
                tx,
                businessId,
                dto.branchId,
                item.productId,
                userId,
                item.quantity,
                StockMovementType.SALE,
                saleNumber,
                'Sale checkout',
              );
            }

            return tx.sale.findUniqueOrThrow({
              where: { id: sale.id },
              include: {
                items: true,
                payments: true,
                customer: true,
                branch: true,
                cashier: {
                  select: {
                    id: true,
                    fullName: true,
                    email: true,
                  },
                },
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

        if (
          error instanceof Prisma.PrismaClientKnownRequestError &&
          error.code === 'P2002'
        ) {
          throw new ConflictException(
            'A duplicate sale record was detected. Please try again.',
          );
        }

        throw error;
      }
    }

    throw new BadRequestException(
      'Sale could not be completed. Please try again.',
    );
  }

  async findAll(
    userId: string,
    businessId: string,
    branchId?: string,
  ) {
    await this.authorize(userId, businessId);

    return this.prisma.sale.findMany({
      where: {
        businessId,
        ...(branchId ? { branchId } : {}),
      },
      include: {
        items: true,
        payments: true,
        customer: true,
        branch: true,
        cashier: {
          select: {
            id: true,
            fullName: true,
            email: true,
          },
        },
      },
      orderBy: { createdAt: 'desc' },
    });
  }

  async findOne(
    userId: string,
    businessId: string,
    saleId: string,
  ) {
    await this.authorize(userId, businessId);

    const sale = await this.prisma.sale.findFirst({
      where: {
        id: saleId,
        businessId,
      },
      include: {
        items: true,
        payments: true,
        customer: true,
        branch: true,
        cashier: {
          select: {
            id: true,
            fullName: true,
            email: true,
          },
        },
      },
    });

    if (!sale) {
      throw new NotFoundException('Sale not found.');
    }

    return sale;
  }
}
