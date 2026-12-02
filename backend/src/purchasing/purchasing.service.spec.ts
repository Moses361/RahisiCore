import {
  ForbiddenException,
  NotFoundException,
  BadRequestException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { PrismaService } from '../prisma/prisma.service.js';
import { InventoryService } from '../inventory/inventory.service.js';
import { PurchasingService } from './purchasing.service.js';

describe('PurchasingService', () => {
  const tx = {
    purchaseOrder: {
      findFirst: vi.fn(),
      update: vi.fn(),
    },
    branch: {
      findFirst: vi.fn(),
    },
    product: {
      findMany: vi.fn(),
    },
    purchaseReceipt: {
      create: vi.fn(),
      findUnique: vi.fn(),
    },
    purchaseOrderItem: {
      updateMany: vi.fn(),
    },
    purchaseReceiptItem: {
      create: vi.fn(),
    },
    branchInventory: {
      upsert: vi.fn(),
      update: vi.fn(),
    },
    stockMovement: {
      create: vi.fn(),
    },
  };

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
      findMany: vi.fn(),
      update: vi.fn(),
    },
    $transaction: vi.fn(),
  };

  const inventory = {
    applyStockChange: vi.fn(),
  };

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

    prisma.$transaction.mockImplementation(
      async (
        callback: (transaction: typeof tx) => Promise<unknown>,
      ) => callback(tx),
    );

    service = new PurchasingService(
      prisma as unknown as PrismaService,
      inventory as unknown as InventoryService,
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

  const prepareReceive = () => {
    prisma.businessMembership.findFirst.mockResolvedValue({
      role: 'MANAGER',
    });

    tx.purchaseOrder.findFirst.mockResolvedValue({
      id: 'purchase-order-1',
      businessId,
      branchId,
      orderNumber: 'PO-TEST-001',
      status: 'ORDERED',
      items: [
        {
          id: 'purchase-order-item-1',
          productId,
          quantity: new Prisma.Decimal(10),
          receivedQuantity: new Prisma.Decimal(0),
          product: { name: 'Test Product' },
        },
      ],
    });

    tx.branch.findFirst.mockResolvedValue({ id: branchId });
    tx.product.findMany.mockResolvedValue([{ id: productId }]);

    tx.purchaseReceipt.create.mockResolvedValue({
      id: 'receipt-1',
    });

    tx.purchaseOrderItem.updateMany.mockResolvedValue({ count: 1 });
    tx.purchaseReceiptItem.create.mockResolvedValue({});
    inventory.applyStockChange.mockResolvedValue({});

    tx.purchaseOrder.update.mockResolvedValue({
      id: 'purchase-order-1',
      status: 'PARTIALLY_RECEIVED',
    });

    tx.purchaseReceipt.findUnique.mockResolvedValue({
      id: 'receipt-1',
      items: [],
    });
  };

  it('successfully receives part of a purchase order', async () => {
    prepareReceive();

    const result = await service.receive(
      userId,
      businessId,
      'purchase-order-1',
      {
        items: [
          {
            purchaseOrderItemId: 'purchase-order-item-1',
            quantity: 4,
          },
        ],
      },
    );

    expect(result.purchaseOrder.status).toBe('PARTIALLY_RECEIVED');
    expect(tx.purchaseReceipt.create).toHaveBeenCalledTimes(1);
    expect(tx.purchaseReceiptItem.create).toHaveBeenCalledTimes(1);
    expect(inventory.applyStockChange).toHaveBeenCalledTimes(1);
  });

  it('marks a purchase order as received when all stock arrives', async () => {
    prepareReceive();

    tx.purchaseOrder.update.mockResolvedValue({
      id: 'purchase-order-1',
      status: 'RECEIVED',
    });

    const result = await service.receive(
      userId,
      businessId,
      'purchase-order-1',
      {
        items: [
          {
            purchaseOrderItemId: 'purchase-order-item-1',
            quantity: 10,
          },
        ],
      },
    );

    expect(result.purchaseOrder.status).toBe('RECEIVED');

    expect(
      tx.purchaseOrder.update.mock.calls[0]?.[0].data,
    ).toHaveProperty('receivedAt');

    expect(inventory.applyStockChange).toHaveBeenCalledTimes(1);
  });

  it('rejects receiving more than the outstanding quantity', async () => {
    prepareReceive();

    await expect(
      service.receive(userId, businessId, 'purchase-order-1', {
        items: [
          {
            purchaseOrderItemId: 'purchase-order-item-1',
            quantity: 11,
          },
        ],
      }),
    ).rejects.toBeInstanceOf(BadRequestException);

    expect(tx.purchaseReceipt.create).not.toHaveBeenCalled();
    expect(inventory.applyStockChange).not.toHaveBeenCalled();
  });

  it('rejects receipt items that do not belong to the purchase order', async () => {
    prepareReceive();

    await expect(
      service.receive(userId, businessId, 'purchase-order-1', {
        items: [
          {
            purchaseOrderItemId: '99999999-9999-4999-8999-999999999999',
            quantity: 2,
          },
        ],
      }),
    ).rejects.toBeInstanceOf(BadRequestException);

    expect(tx.purchaseReceipt.create).not.toHaveBeenCalled();
    expect(inventory.applyStockChange).not.toHaveBeenCalled();
  });

  it('rejects receiving stock against a draft purchase order', async () => {
    prepareReceive();

    tx.purchaseOrder.findFirst.mockResolvedValue({
      id: 'purchase-order-1',
      businessId,
      branchId,
      orderNumber: 'PO-TEST-001',
      status: 'DRAFT',
      items: [],
    });

    await expect(
      service.receive(userId, businessId, 'purchase-order-1', {
        items: [
          {
            purchaseOrderItemId: 'purchase-order-item-1',
            quantity: 2,
          },
        ],
      }),
    ).rejects.toThrow(
      'Only ordered or partially received purchase orders can receive stock.',
    );

    expect(tx.purchaseReceipt.create).not.toHaveBeenCalled();
    expect(inventory.applyStockChange).not.toHaveBeenCalled();
  });

  it('rejects receiving stock when the purchase order branch is inactive', async () => {
    prepareReceive();
    tx.branch.findFirst.mockResolvedValue(null);

    await expect(
      service.receive(userId, businessId, 'purchase-order-1', {
        items: [
          {
            purchaseOrderItemId: 'purchase-order-item-1',
            quantity: 2,
          },
        ],
      }),
    ).rejects.toThrow(
      'The purchase order branch is no longer active.',
    );

    expect(tx.purchaseReceipt.create).not.toHaveBeenCalled();
    expect(inventory.applyStockChange).not.toHaveBeenCalled();
  });

  it('rejects receiving stock when a purchase order product is inactive', async () => {
    prepareReceive();
    tx.product.findMany.mockResolvedValue([]);

    await expect(
      service.receive(userId, businessId, 'purchase-order-1', {
        items: [
          {
            purchaseOrderItemId: 'purchase-order-item-1',
            quantity: 2,
          },
        ],
      }),
    ).rejects.toThrow(
      'One or more purchase order products are no longer active.',
    );

    expect(tx.purchaseReceipt.create).not.toHaveBeenCalled();
    expect(inventory.applyStockChange).not.toHaveBeenCalled();
  });

  it('lists purchase orders scoped to the requested business', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue({ role: 'CASHIER' });
    const orders = [{ id: 'purchase-order-1' }];
    prisma.purchaseOrder.findMany.mockResolvedValue(orders);

    const result = await service.findAll(userId, businessId);

    expect(result).toBe(orders);
    expect(prisma.purchaseOrder.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { businessId },
        orderBy: { createdAt: 'desc' },
      }),
    );
  });

  it('filters purchase orders by status within the requested business', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue({ role: 'OWNER' });
    prisma.purchaseOrder.findMany.mockResolvedValue([]);

    await service.findAll(userId, businessId, 'ORDERED');

    expect(prisma.purchaseOrder.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { businessId, status: 'ORDERED' },
      }),
    );
  });

  it('retrieves a purchase order with its receipt history', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue({ role: 'OWNER' });
    const order = {
      id: 'purchase-order-1',
      receipts: [{ id: 'receipt-1' }],
    };
    prisma.purchaseOrder.findFirst.mockResolvedValue(order);

    const result = await service.findOne(
      userId,
      businessId,
      'purchase-order-1',
    );

    expect(result).toBe(order);
    expect(prisma.purchaseOrder.findFirst).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { id: 'purchase-order-1', businessId },
        include: expect.objectContaining({
          receipts: expect.objectContaining({
            orderBy: { receivedAt: 'desc' },
          }),
        }),
      }),
    );
  });

  it('does not expose a purchase order belonging to another business', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue({ role: 'OWNER' });
    prisma.purchaseOrder.findFirst.mockResolvedValue(null);

    await expect(
      service.findOne(userId, businessId, 'purchase-order-1'),
    ).rejects.toBeInstanceOf(NotFoundException);

    expect(prisma.purchaseOrder.findFirst).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { id: 'purchase-order-1', businessId },
      }),
    );
  });

});
