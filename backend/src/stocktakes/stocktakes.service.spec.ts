import {
  BadRequestException,
  ForbiddenException,
  NotFoundException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { PrismaService } from '../prisma/prisma.service.js';
import { InventoryService } from '../inventory/inventory.service.js';
import { StocktakesService } from './stocktakes.service.js';

describe('StocktakesService', () => {
  const tx = {
    stocktake: {
      findFirst: vi.fn(),
      update: vi.fn(),
    },
    stocktakeItem: {
      findFirst: vi.fn(),
      update: vi.fn(),
    },
    branchInventory: {
      findUnique: vi.fn(),
    },
  };

  const prisma = {
    businessMembership: {
      findFirst: vi.fn(),
    },
    branch: {
      findFirst: vi.fn(),
    },
    product: {
      findMany: vi.fn(),
    },
    stocktake: {
      create: vi.fn(),
      findMany: vi.fn(),
      findFirst: vi.fn(),
      updateMany: vi.fn(),
    },
    $transaction: vi.fn(),
  };

  const inventory = {
    applyStockChange: vi.fn(),
  };

  let service: StocktakesService;

  const userId = '11111111-1111-4111-8111-111111111111';
  const businessId = '22222222-2222-4222-8222-222222222222';
  const branchId = '33333333-3333-4333-8333-333333333333';
  const stocktakeId = '44444444-4444-4444-8444-444444444444';
  const itemId = '55555555-5555-4555-8555-555555555555';
  const productId = '66666666-6666-4666-8666-666666666666';

  const dto = { branchId, notes: 'Monthly stock count' };

  const manager = () => {
    prisma.businessMembership.findFirst.mockResolvedValue({
      role: 'MANAGER',
    });
  };

  beforeEach(() => {
    vi.clearAllMocks();

    prisma.$transaction.mockImplementation(
      async (callback: (transaction: typeof tx) => Promise<unknown>) =>
        callback(tx),
    );

    service = new StocktakesService(
      prisma as unknown as PrismaService,
      inventory as unknown as InventoryService,
    );
  });

  it('rejects users without active business membership', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(null);

    await expect(
      service.create(userId, businessId, dto),
    ).rejects.toBeInstanceOf(ForbiddenException);

    expect(prisma.stocktake.create).not.toHaveBeenCalled();
  });

  it('rejects users without stocktake management permissions', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue({
      role: 'CASHIER',
    });

    await expect(
      service.create(userId, businessId, dto),
    ).rejects.toBeInstanceOf(ForbiddenException);

    expect(prisma.branch.findFirst).not.toHaveBeenCalled();
  });

  it('rejects starting a stocktake for an inactive or missing branch', async () => {
    manager();
    prisma.branch.findFirst.mockResolvedValue(null);

    await expect(
      service.create(userId, businessId, dto),
    ).rejects.toBeInstanceOf(NotFoundException);

    expect(prisma.stocktake.create).not.toHaveBeenCalled();
  });

  it('creates a stocktake with the branch inventory snapshot', async () => {
    manager();

    prisma.branch.findFirst.mockResolvedValue({ id: branchId });
    prisma.product.findMany.mockResolvedValue([
      {
        id: productId,
        inventory: [{ quantity: new Prisma.Decimal(12) }],
      },
    ]);

    const created = { id: stocktakeId };
    prisma.stocktake.create.mockResolvedValue(created);

    const result = await service.create(userId, businessId, dto);

    expect(result).toBe(created);

    const createCall = prisma.stocktake.create.mock.calls[0]?.[0] as any;

    expect(createCall.data).toMatchObject({
      businessId,
      branchId,
      startedById: userId,
      notes: dto.notes,
    });

    expect(createCall.data.items.create).toHaveLength(1);
    expect(createCall.data.items.create[0].productId).toBe(productId);
    expect(createCall.data.items.create[0].expectedQuantity.toString()).toBe(
      '12',
    );
  });

  it('rejects starting a stocktake when there are no active products', async () => {
    manager();

    prisma.branch.findFirst.mockResolvedValue({ id: branchId });
    prisma.product.findMany.mockResolvedValue([]);

    await expect(
      service.create(userId, businessId, dto),
    ).rejects.toBeInstanceOf(BadRequestException);

    expect(prisma.stocktake.create).not.toHaveBeenCalled();
  });

  it('records a physical count and calculates variance against current stock', async () => {
    manager();

    tx.stocktake.findFirst.mockResolvedValue({
      id: stocktakeId,
      branchId,
      status: 'IN_PROGRESS',
    });

    tx.stocktakeItem.findFirst.mockResolvedValue({
      id: itemId,
      productId,
    });

    tx.branchInventory.findUnique.mockResolvedValue({
      quantity: new Prisma.Decimal(10),
    });

    const updatedItem = { id: itemId };
    tx.stocktakeItem.update.mockResolvedValue(updatedItem);

    const result = await service.recordCount(
      userId,
      businessId,
      stocktakeId,
      itemId,
      { countedQuantity: 13 },
    );

    expect(result).toBe(updatedItem);

    const updateCall = tx.stocktakeItem.update.mock.calls[0]?.[0] as any;

    expect(updateCall.data.countedQuantity.toString()).toBe('13');
    expect(updateCall.data.systemQuantityAtCount.toString()).toBe('10');
    expect(updateCall.data.variance.toString()).toBe('3');
    expect(updateCall.data.countedAt).toBeInstanceOf(Date);
  });

  it('rejects recording a count for a stocktake that is not in progress', async () => {
    manager();

    tx.stocktake.findFirst.mockResolvedValue(null);

    await expect(
      service.recordCount(userId, businessId, stocktakeId, itemId, {
        countedQuantity: 5,
      }),
    ).rejects.toBeInstanceOf(NotFoundException);

    expect(tx.stocktakeItem.update).not.toHaveBeenCalled();
  });

  it('rejects recording a count for an item outside the stocktake', async () => {
    manager();

    tx.stocktake.findFirst.mockResolvedValue({
      id: stocktakeId,
      branchId,
    });

    tx.stocktakeItem.findFirst.mockResolvedValue(null);

    await expect(
      service.recordCount(userId, businessId, stocktakeId, itemId, {
        countedQuantity: 5,
      }),
    ).rejects.toBeInstanceOf(NotFoundException);

    expect(tx.stocktakeItem.update).not.toHaveBeenCalled();
  });

  it('reconciles positive stock differences when completing a stocktake', async () => {
    manager();

    tx.stocktake.findFirst.mockResolvedValue({
      id: stocktakeId,
      branchId,
      items: [
        {
          productId,
          countedQuantity: new Prisma.Decimal(15),
          systemQuantityAtCount: new Prisma.Decimal(10),
        },
      ],
    });

    const completed = { id: stocktakeId, status: 'COMPLETED' };
    tx.stocktake.update.mockResolvedValue(completed);

    const result = await service.complete(userId, businessId, stocktakeId);

    expect(result).toBe(completed);
    expect(inventory.applyStockChange).toHaveBeenCalledTimes(1);

    const adjustment = inventory.applyStockChange.mock.calls[0];

    expect(adjustment[1]).toBe(businessId);
    expect(adjustment[2]).toBe(branchId);
    expect(adjustment[3]).toBe(productId);
    expect(adjustment[4]).toBe(userId);
    expect(adjustment[5].toString()).toBe('5');
    expect(adjustment[6]).toBe('ADJUSTMENT_IN');
    expect(adjustment[7]).toBe(`STOCKTAKE:${stocktakeId}`);

    expect(tx.stocktake.update).toHaveBeenCalledTimes(1);
  });

  it('reconciles negative stock differences when completing a stocktake', async () => {
    manager();

    tx.stocktake.findFirst.mockResolvedValue({
      id: stocktakeId,
      branchId,
      items: [
        {
          productId,
          countedQuantity: new Prisma.Decimal(7),
          systemQuantityAtCount: new Prisma.Decimal(10),
        },
      ],
    });

    tx.stocktake.update.mockResolvedValue({
      id: stocktakeId,
      status: 'COMPLETED',
    });

    await service.complete(userId, businessId, stocktakeId);

    const adjustment = inventory.applyStockChange.mock.calls[0];

    expect(adjustment[5].toString()).toBe('3');
    expect(adjustment[6]).toBe('ADJUSTMENT_OUT');
  });

  it('does not create an adjustment when counted and system quantities match', async () => {
    manager();

    tx.stocktake.findFirst.mockResolvedValue({
      id: stocktakeId,
      branchId,
      items: [
        {
          productId,
          countedQuantity: new Prisma.Decimal(10),
          systemQuantityAtCount: new Prisma.Decimal(10),
        },
      ],
    });

    tx.stocktake.update.mockResolvedValue({
      id: stocktakeId,
      status: 'COMPLETED',
    });

    await service.complete(userId, businessId, stocktakeId);

    expect(inventory.applyStockChange).not.toHaveBeenCalled();
    expect(tx.stocktake.update).toHaveBeenCalledTimes(1);
  });

  it('rejects completing a stocktake until every product is counted', async () => {
    manager();

    tx.stocktake.findFirst.mockResolvedValue({
      id: stocktakeId,
      branchId,
      items: [
        {
          productId,
          countedQuantity: null,
          systemQuantityAtCount: null,
        },
      ],
    });

    await expect(
      service.complete(userId, businessId, stocktakeId),
    ).rejects.toBeInstanceOf(BadRequestException);

    expect(inventory.applyStockChange).not.toHaveBeenCalled();
    expect(tx.stocktake.update).not.toHaveBeenCalled();
  });

  it('rejects completing a stocktake that is not in progress', async () => {
    manager();

    tx.stocktake.findFirst.mockResolvedValue(null);

    await expect(
      service.complete(userId, businessId, stocktakeId),
    ).rejects.toBeInstanceOf(NotFoundException);

    expect(tx.stocktake.update).not.toHaveBeenCalled();
  });
});
