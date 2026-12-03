import {
  BadRequestException,
  ForbiddenException,
  NotFoundException,
} from '@nestjs/common';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { PrismaService } from '../prisma/prisma.service.js';
import { ReportsService } from './reports.service.js';

describe('ReportsService', () => {
  const prisma = {
    businessMembership: { findFirst: vi.fn() },
    branch: { findFirst: vi.fn() },
    sale: { aggregate: vi.fn() },
    expense: { findMany: vi.fn() },
    payment: { groupBy: vi.fn() },
    saleItem: { findMany: vi.fn() },
    branchInventory: { findMany: vi.fn() },
  };

  let service: ReportsService;

  const userId = '11111111-1111-4111-8111-111111111111';
  const businessId = '22222222-2222-4222-8222-222222222222';
  const branchId = '33333333-3333-4333-8333-333333333333';
  const productId = '44444444-4444-4444-8444-444444444444';

  beforeEach(() => {
    vi.clearAllMocks();

    prisma.businessMembership.findFirst.mockResolvedValue({ id: 'membership-1' });
    prisma.branch.findFirst.mockResolvedValue({ id: branchId });

    prisma.sale.aggregate.mockResolvedValue({
      _sum: { totalAmount: 300 },
      _count: { id: 2 },
    });

    prisma.expense.findMany.mockResolvedValue([
      { amount: 40, category: 'RENT' },
      { amount: 20, category: 'RENT' },
      { amount: 40, category: 'UTILITIES' },
    ]);

    prisma.payment.groupBy.mockResolvedValue([
      { method: 'CASH', _sum: { amount: 200 } },
      { method: 'MOBILE_MONEY', _sum: { amount: 100 } },
    ]);

    prisma.saleItem.findMany.mockResolvedValue([
      {
        productId,
        productName: 'Product A',
        productSku: 'SKU-A',
        quantity: 3,
        lineTotal: 150,
      },
      {
        productId,
        productName: 'Product A',
        productSku: 'SKU-A',
        quantity: 2,
        lineTotal: 100,
      },
      {
        productId: '55555555-5555-4555-8555-555555555555',
        productName: 'Product B',
        productSku: 'SKU-B',
        quantity: 1,
        lineTotal: 50,
      },
    ]);

    prisma.branchInventory.findMany.mockResolvedValue([
      {
        quantity: 5,
        reorderLevel: 5,
        product: { costPrice: 10 },
      },
      {
        quantity: 8,
        reorderLevel: 3,
        product: { costPrice: 20 },
      },
    ]);

    service = new ReportsService(
      prisma as unknown as PrismaService,
    );
  });

  it('rejects users without active business membership', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(null);

    await expect(
      service.getSummary(userId, businessId, {}),
    ).rejects.toBeInstanceOf(ForbiddenException);

    expect(prisma.sale.aggregate).not.toHaveBeenCalled();
  });

  it('rejects invalid report dates', async () => {
    await expect(
      service.getSummary(userId, businessId, {
        from: 'not-a-date',
      }),
    ).rejects.toBeInstanceOf(BadRequestException);

    expect(prisma.sale.aggregate).not.toHaveBeenCalled();
  });

  it('rejects an inactive or unavailable branch', async () => {
    prisma.branch.findFirst.mockResolvedValue(null);

    await expect(
      service.getSummary(userId, businessId, {
        branchId,
      }),
    ).rejects.toBeInstanceOf(NotFoundException);

    expect(prisma.sale.aggregate).not.toHaveBeenCalled();
  });

  it('calculates sales, expenses, payments, products and inventory', async () => {
    const result = await service.getSummary(userId, businessId, {
      from: '2026-12-01',
      to: '2026-12-02',
      branchId,
    });

    expect(result.sales).toEqual({
      total: 300,
      transactions: 2,
      average: 150,
    });

    expect(result.expenses.total).toBe(100);
    expect(result.expenses.categories).toEqual(
      expect.arrayContaining([
        { category: 'RENT', amount: 60 },
        { category: 'UTILITIES', amount: 40 },
      ]),
    );

    expect(result.operatingBalanceEstimate).toBe(200);

    expect(result.payments).toEqual([
      { method: 'CASH', amount: 200 },
      { method: 'MOBILE_MONEY', amount: 100 },
    ]);

    expect(result.topProducts[0]).toMatchObject({
      productId,
      name: 'Product A',
      sku: 'SKU-A',
      quantity: 5,
      sales: 250,
    });

    expect(result.inventory).toEqual({
      stockValueAtCost: 210,
      lowStockCount: 1,
      productRecords: 2,
    });

    expect(result.branchId).toBe(branchId);
    expect(result.period.from).toBe('2026-12-01T00:00:00.000Z');
    expect(result.period.to).toBe('2026-12-02T23:59:59.999Z');
  });
});
