import {
  BadRequestException,
  ForbiddenException,
  NotFoundException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { PrismaService } from '../prisma/prisma.service.js';
import { InventoryService } from '../inventory/inventory.service.js';
import { SalesService } from './sales.service.js';

describe('SalesService', () => {
  const tx = {
    branch: {
      findFirst: vi.fn(),
    },
    product: {
      findMany: vi.fn(),
    },
    customer: {
      findFirst: vi.fn(),
    },
    sale: {
      create: vi.fn(),
      findUniqueOrThrow: vi.fn(),
    },
  };

  const prisma = {
    businessMembership: {
      findFirst: vi.fn(),
    },
    sale: {
      findMany: vi.fn(),
      findFirst: vi.fn(),
    },
    $transaction: vi.fn(),
  };

  const inventory = {
    applyStockChange: vi.fn(),
  };

  let service: SalesService;

  const userId = '11111111-1111-4111-8111-111111111111';
  const businessId = '22222222-2222-4222-8222-222222222222';
  const branchId = '33333333-3333-4333-8333-333333333333';
  const productId = '55555555-5555-4555-8555-555555555555';
  const customerId = '66666666-6666-4666-8666-666666666666';

  const dto = {
    branchId,
    items: [{ productId, quantity: 2 }],
    payments: [{ method: 'CASH' as const, amount: 25 }],
  };

  const prepareCheckout = () => {
    prisma.businessMembership.findFirst.mockResolvedValue({
      role: 'CASHIER',
    });

    tx.branch.findFirst.mockResolvedValue({ id: branchId });

    tx.product.findMany.mockResolvedValue([
      {
        id: productId,
        name: 'Test Product',
        sku: 'TEST-001',
        unit: 'PIECE',
        sellingPrice: new Prisma.Decimal('12.50'),
      },
    ]);

    tx.sale.create.mockResolvedValue({ id: 'sale-1' });

    tx.sale.findUniqueOrThrow.mockResolvedValue({
      id: 'sale-1',
      totalAmount: new Prisma.Decimal('25.00'),
    });

    inventory.applyStockChange.mockResolvedValue({});
  };

  beforeEach(() => {
    vi.clearAllMocks();

    prisma.$transaction.mockImplementation(
      async (
        callback: (transaction: typeof tx) => Promise<unknown>,
      ) => callback(tx),
    );

    service = new SalesService(
      prisma as unknown as PrismaService,
      inventory as unknown as InventoryService,
    );
  });

  it('rejects users without active business membership', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(null);

    await expect(
      service.create(userId, businessId, dto),
    ).rejects.toBeInstanceOf(ForbiddenException);

    expect(prisma.$transaction).not.toHaveBeenCalled();
  });

  it('rejects duplicate products in a sale', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue({
      role: 'CASHIER',
    });

    await expect(
      service.create(userId, businessId, {
        ...dto,
        items: [dto.items[0], dto.items[0]],
      }),
    ).rejects.toBeInstanceOf(BadRequestException);

    expect(prisma.$transaction).not.toHaveBeenCalled();
  });

  it('rejects an inactive or invalid branch', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue({
      role: 'CASHIER',
    });

    tx.branch.findFirst.mockResolvedValue(null);

    await expect(
      service.create(userId, businessId, dto),
    ).rejects.toBeInstanceOf(NotFoundException);

    expect(tx.sale.create).not.toHaveBeenCalled();
  });

  it('rejects products that do not belong to the business or are inactive', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue({
      role: 'CASHIER',
    });

    tx.branch.findFirst.mockResolvedValue({ id: branchId });
    tx.product.findMany.mockResolvedValue([]);

    await expect(
      service.create(userId, businessId, dto),
    ).rejects.toBeInstanceOf(NotFoundException);

    expect(tx.sale.create).not.toHaveBeenCalled();
  });

  it('rejects payments that do not equal the sale total', async () => {
    prepareCheckout();

    await expect(
      service.create(userId, businessId, {
        ...dto,
        payments: [{ method: 'CASH', amount: 20 }],
      }),
    ).rejects.toThrow('Payment amounts must equal the sale total.');

    expect(tx.sale.create).not.toHaveBeenCalled();
    expect(inventory.applyStockChange).not.toHaveBeenCalled();
  });

  it('creates a sale with split payments and deducts stock', async () => {
    prepareCheckout();

    const splitPaymentDto = {
      ...dto,
      payments: [
        { method: 'CASH' as const, amount: 10 },
        { method: 'MOBILE_MONEY' as const, amount: 15, reference: 'MPESA-123' },
      ],
    };

    const result = await service.create(
      userId,
      businessId,
      splitPaymentDto,
    );

    expect(result).toMatchObject({ id: 'sale-1' });
    expect(tx.sale.create).toHaveBeenCalledTimes(1);

    const createCall = tx.sale.create.mock.calls[0]?.[0] as any;

    expect(createCall.data).toMatchObject({
      businessId,
      branchId,
      cashierId: userId,
      subtotal: new Prisma.Decimal('25.00'),
      totalAmount: new Prisma.Decimal('25.00'),
    });

    expect(createCall.data.items.create[0]).toMatchObject({
      productId,
      productName: 'Test Product',
      productSku: 'TEST-001',
      quantity: new Prisma.Decimal('2'),
      unitPrice: new Prisma.Decimal('12.50'),
      lineTotal: new Prisma.Decimal('25.00'),
    });

    expect(createCall.data.payments.create).toHaveLength(2);
    expect(inventory.applyStockChange).toHaveBeenCalledTimes(1);

    expect(inventory.applyStockChange).toHaveBeenCalledWith(
      tx,
      businessId,
      branchId,
      productId,
      userId,
      new Prisma.Decimal('2'),
      expect.anything(),
      expect.stringMatching(/^SALE-/),
      'Sale checkout',
    );
  });

  it('attaches an active customer from the same business to a sale', async () => {
    prepareCheckout();
    tx.customer.findFirst.mockResolvedValue({ id: customerId });

    await service.create(userId, businessId, {
      ...dto,
      customerId,
    });

    expect(tx.customer.findFirst).toHaveBeenCalledWith({
      where: { id: customerId, businessId, isActive: true },
      select: { id: true },
    });

    const createCall = tx.sale.create.mock.calls[0]?.[0] as any;
    expect(createCall.data.customerId).toBe(customerId);
  });

  it('rejects an inactive or foreign customer', async () => {
    prepareCheckout();
    tx.customer.findFirst.mockResolvedValue(null);

    await expect(
      service.create(userId, businessId, { ...dto, customerId }),
    ).rejects.toThrow('Active customer not found.');

    expect(tx.sale.create).not.toHaveBeenCalled();
    expect(inventory.applyStockChange).not.toHaveBeenCalled();
  });

  it('rejects discounts greater than the subtotal', async () => {
    prepareCheckout();

    await expect(
      service.create(userId, businessId, {
        ...dto,
        discountAmount: 30,
      }),
    ).rejects.toThrow('Discount cannot exceed the sale subtotal.');

    expect(tx.sale.create).not.toHaveBeenCalled();
  });

  it('rolls back checkout when stock deduction fails', async () => {
    prepareCheckout();

    inventory.applyStockChange.mockRejectedValue(
      new BadRequestException('Insufficient stock'),
    );

    await expect(
      service.create(userId, businessId, dto),
    ).rejects.toThrow('Insufficient stock');

    expect(tx.sale.create).toHaveBeenCalledTimes(1);
    expect(tx.sale.findUniqueOrThrow).not.toHaveBeenCalled();
  });
});
