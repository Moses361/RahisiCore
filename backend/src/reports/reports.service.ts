import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';

@Injectable()
export class ReportsService {
  constructor(private readonly prisma: PrismaService) {}

  async getSummary(
    userId: string,
    businessId: string,
    query: { from?: string; to?: string; branchId?: string },
  ) {
    const membership = await this.prisma.businessMembership.findFirst({
      where: {
        userId,
        businessId,
        isActive: true,
        business: { status: 'ACTIVE' },
      },
      select: { id: true },
    });

    if (!membership) {
      throw new ForbiddenException('Active business membership required.');
    }

    if (query.from && query.to && new Date(query.from) > new Date(query.to)) {
      throw new BadRequestException('Start date cannot be after end date.');
    }

    const from = query.from
      ? new Date(
          /^\d{4}-\d{2}-\d{2}$/.test(query.from)
            ? `${query.from}T00:00:00.000Z`
            : query.from,
        )
      : undefined;

    const to = query.to
      ? new Date(
          /^\d{4}-\d{2}-\d{2}$/.test(query.to)
            ? `${query.to}T23:59:59.999Z`
            : query.to,
        )
      : undefined;

    if (
      (from && Number.isNaN(from.getTime())) ||
      (to && Number.isNaN(to.getTime()))
    ) {
      throw new BadRequestException('Invalid report date.');
    }

    if (query.branchId) {
      const branch = await this.prisma.branch.findFirst({
        where: {
          id: query.branchId,
          businessId,
          isActive: true,
        },
        select: { id: true },
      });

      if (!branch) {
        throw new NotFoundException('Active branch not found.');
      }
    }

    const dateFilter = {
      ...(from && { gte: from }),
      ...(to && { lte: to }),
    };

    const saleWhere = {
      businessId,
      status: 'COMPLETED' as const,
      ...(query.branchId && { branchId: query.branchId }),
      ...((from || to) && { createdAt: dateFilter }),
    };

    const expenseWhere = {
      businessId,
      ...(query.branchId && { branchId: query.branchId }),
      ...((from || to) && { expenseDate: dateFilter }),
    };

    const [
      sales,
      expenses,
      paymentRows,
      saleItems,
      inventoryRows,
    ] = await Promise.all([
      this.prisma.sale.aggregate({
        where: saleWhere,
        _sum: { totalAmount: true },
        _count: { id: true },
      }),

      this.prisma.expense.findMany({
        where: expenseWhere,
        select: { amount: true, category: true },
      }),

      this.prisma.payment.groupBy({
        by: ['method'],
        where: {
          sale: {
            is: saleWhere,
          },
        },
        _sum: { amount: true },
      }),

      this.prisma.saleItem.findMany({
        where: {
          sale: { is: saleWhere },
        },
        select: {
          productId: true,
          productName: true,
          productSku: true,
          quantity: true,
          lineTotal: true,
        },
      }),

      this.prisma.branchInventory.findMany({
        where: {
          ...(query.branchId && { branchId: query.branchId }),
          branch: { businessId, isActive: true },
          product: { businessId, isActive: true },
        },
        include: {
          product: {
            select: {
              name: true,
              sku: true,
              costPrice: true,
            },
          },
        },
      }),
    ]);

    const salesTotal = Number(sales._sum.totalAmount ?? 0);
    const expenseTotal = expenses.reduce(
      (sum, expense) => sum + Number(expense.amount),
      0,
    );

    const expenseBreakdown = new Map<string, number>();
    for (const expense of expenses) {
      expenseBreakdown.set(
        expense.category,
        (expenseBreakdown.get(expense.category) ?? 0) +
          Number(expense.amount),
      );
    }

    const paymentBreakdown = paymentRows.map((row) => ({
      method: row.method,
      amount: Number(row._sum.amount ?? 0),
    }));

    const productBreakdown = new Map<
      string,
      {
        productId: string;
        name: string;
        sku: string;
        quantity: number;
        sales: number;
      }
    >();

    for (const item of saleItems) {
      const current = productBreakdown.get(item.productId) ?? {
        productId: item.productId,
        name: item.productName,
        sku: item.productSku,
        quantity: 0,
        sales: 0,
      };

      current.quantity += Number(item.quantity);
      current.sales += Number(item.lineTotal);
      productBreakdown.set(item.productId, current);
    }

    const topProducts = [...productBreakdown.values()]
      .sort((a, b) => b.quantity - a.quantity)
      .slice(0, 10);

    let inventoryValue = 0;
    let lowStockCount = 0;

    for (const row of inventoryRows) {
      const quantity = Number(row.quantity);
      inventoryValue += quantity * Number(row.product.costPrice);

      if (quantity <= Number(row.reorderLevel)) {
        lowStockCount++;
      }
    }

    return {
      period: {
        from: from?.toISOString() ?? null,
        to: to?.toISOString() ?? null,
      },
      branchId: query.branchId ?? null,
      sales: {
        total: salesTotal,
        transactions: sales._count.id,
        average: sales._count.id
          ? salesTotal / sales._count.id
          : 0,
      },
      expenses: {
        total: expenseTotal,
        categories: [...expenseBreakdown.entries()].map(
          ([category, amount]) => ({ category, amount }),
        ),
      },
      operatingBalanceEstimate: salesTotal - expenseTotal,
      payments: paymentBreakdown,
      topProducts,
      inventory: {
        stockValueAtCost: inventoryValue,
        lowStockCount,
        productRecords: inventoryRows.length,
      },
    };
  }
}
