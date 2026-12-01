import { ForbiddenException, NotFoundException, BadRequestException } from '@nestjs/common';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { PrismaService } from '../prisma/prisma.service.js';
import { InventoryService } from '../inventory/inventory.service.js';
import { PurchasingService } from './purchasing.service.js';

describe('PurchasingService', () => {
  const prisma = {
    businessMembership: {
      findFirst: vi.fn(),
    },
    branch: {
      findFirst: vi.fn(),
    },
    supplier: {
      findFirst: vi.fn(),
    },
    product: {
      findMany: vi.fn(),
    },
    purchaseOrder: {
      create: vi.fn(),
      findFirst: vi.fn(),
      update: vi.fn(),
    },
  };

  const inventory = {};

  let service: PurchasingService;

  const userId = '11111111-1111-4111-8111-111111111111';
  const businessId = '22222222-2222-4222-8222-222222222222';
  const branchId = '33333333-3333-4333-8333-333333333333';
  const supplierId = '44444444-4444-4444-8444-444444444444';
  const productId = '55555555-5555-4555-8555-555555555555';

  const dto = {
    branchId,
    supplierId,
    notes: 'Weekly stock order',
    items: [
      {
        productId,
        quantity: 10,
        unitCost: 25,
      },
    ],
  };

  beforeEach(() => {
    vi.clearAllMocks();

    service = new PurchasingService(
      prisma as unknown as PrismaService,
      inventory as InventoryService,
    );
  });

  it('rejects users without active business membership', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(null);

    await expect(
      service.create(userId, businessId, dto),
    ).rejects.toBeInstanceOf(NotFoundException);
  });

  it('rejects users without purchase management permissions', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue({
      role: 'CASHIER',
    });

    await expect(
      service.create(userId, businessId, dto),
    ).rejects.toBeInstanceOf(ForbiddenException);
  });

  it('rejects duplicate products in a purchase order', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue({
      role: 'MANAGER',
    });

    const duplicateDto = {
      ...dto,
      items: [dto.items[0], dto.items[0]],
    };

    await expect(
      service.create(userId, businessId, duplicateDto),
    ).rejects.toBeInstanceOf(BadRequestException);

    expect(prisma.branch.findFirst).not.toHaveBeenCalled();
  });

  it('creates a purchase order for valid business resources', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue({
      role: 'OWNER',
    });

    prisma.branch.findFirst.mockResolvedValue({ id: branchId });
    prisma.supplier.findFirst.mockResolvedValue({ id: supplierId });
    prisma.product.findMany.mockResolvedValue([{ id: productId }]);

    const createdOrder = { id: 'purchase-order-1' };
    prisma.purchaseOrder.create.mockResolvedValue(createdOrder);

    const result = await service.create(userId, businessId, dto);

    expect(result).toBe(createdOrder);

    expect(prisma.purchaseOrder.create).toHaveBeenCalledTimes(1);

    const createCall = prisma.purchaseOrder.create.mock.calls[0]?.[0] as any;

    expect(createCall.data).toMatchObject({
      businessId,
      branchId,
      supplierId,
      createdById: userId,
    });

    const orderItem = createCall.data.items.create[0];

    expect(orderItem.productId).toBe(productId);
    expect(orderItem.quantity.toString()).toBe('10');
    expect(orderItem.unitCost.toString()).toBe('25');
    expect(createCall.data.orderNumber).toMatch(/^PO-/);
  });

  it('confirms a draft purchase order', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue({
      role: 'MANAGER',
    });
    prisma.purchaseOrder.findFirst.mockResolvedValue({
      id: 'purchase-order-1',
      status: 'DRAFT',
    });

    const confirmedOrder = {
      id: 'purchase-order-1',
      status: 'ORDERED',
    };
    prisma.purchaseOrder.update.mockResolvedValue(confirmedOrder);

    const result = await service.confirm(
      userId,
      businessId,
      'purchase-order-1',
    );

    expect(result).toBe(confirmedOrder);
    expect(prisma.purchaseOrder.update).toHaveBeenCalledTimes(1);

    const updateCall = prisma.purchaseOrder.update.mock.calls[0]?.[0];
    expect(updateCall.where).toEqual({ id: 'purchase-order-1' });
    expect(updateCall.data.status).toBe('ORDERED');
    expect(updateCall.data.orderedAt).toBeInstanceOf(Date);
  });

  it('rejects confirming a purchase order that is not in draft status', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue({
      role: 'OWNER',
    });
    prisma.purchaseOrder.findFirst.mockResolvedValue({
      id: 'purchase-order-1',
      status: 'ORDERED',
    });

    await expect(
      service.confirm(userId, businessId, 'purchase-order-1'),
    ).rejects.toThrow('Only draft purchase orders can be confirmed.');

    expect(prisma.purchaseOrder.update).not.toHaveBeenCalled();
  });

  it('rejects confirming a purchase order that does not exist', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue({
      role: 'OWNER',
    });
    prisma.purchaseOrder.findFirst.mockResolvedValue(null);

    await expect(
      service.confirm(userId, businessId, 'purchase-order-1'),
    ).rejects.toBeInstanceOf(NotFoundException);

    expect(prisma.purchaseOrder.update).not.toHaveBeenCalled();
  });

});
