import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  NotFoundException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { PrismaService } from '../prisma/prisma.service.js';
import { InventoryService } from '../inventory/inventory.service.js';
import { StockTransfersService } from './stock-transfers.service.js';

describe('StockTransfersService', () => {
  const tx = {
    stockTransfer: {
      findFirst: vi.fn(),
      update: vi.fn(),
    },
    stockTransferItem: {
      update: vi.fn(),
    },
  };

  const prisma = {
    businessMembership: { findFirst: vi.fn() },
    branch: { findFirst: vi.fn() },
    product: { findMany: vi.fn() },
    stockTransfer: {
      create: vi.fn(),
      findFirst: vi.fn(),
      findMany: vi.fn(),
      updateMany: vi.fn(),
    },
    $transaction: vi.fn(),
  };

  const inventory = {
    applyStockChange: vi.fn(),
  };

  let service: StockTransfersService;

  const userId = '11111111-1111-4111-8111-111111111111';
  const businessId = '22222222-2222-4222-8222-222222222222';
  const fromBranchId = '33333333-3333-4333-8333-333333333333';
  const toBranchId = '44444444-4444-4444-8444-444444444444';
  const productId = '55555555-5555-4555-8555-555555555555';
  const transferId = '66666666-6666-4666-8666-666666666666';
  const itemId = '77777777-7777-4777-8777-777777777777';

  const createDto = {
    fromBranchId,
    toBranchId,
    notes: 'Move stock to another branch',
    items: [{ productId, quantity: 10 }],
  };

  const transferItem = () => ({
    id: itemId,
    productId,
    quantity: new Prisma.Decimal(10),
    receivedQuantity: new Prisma.Decimal(0),
  });

  const transfer = (status = 'DISPATCHED') => ({
    id: transferId,
    businessId,
    fromBranchId,
    toBranchId,
    transferNumber: 'TR-TEST',
    status,
    items: [transferItem()],
  });

  beforeEach(() => {
    vi.clearAllMocks();

    prisma.$transaction.mockImplementation(
      async (callback: (transaction: typeof tx) => Promise<unknown>) =>
        callback(tx),
    );

    prisma.businessMembership.findFirst.mockResolvedValue({
      role: 'MANAGER',
    });

    service = new StockTransfersService(
      prisma as unknown as PrismaService,
      inventory as unknown as InventoryService,
    );
  });

  it('rejects users without active business membership', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(null);

    await expect(
      service.create(userId, businessId, createDto),
    ).rejects.toBeInstanceOf(NotFoundException);
  });

  it('rejects users without management permissions', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue({
      role: 'STAFF',
    });

    await expect(
      service.create(userId, businessId, createDto),
    ).rejects.toBeInstanceOf(ForbiddenException);
  });

  it('rejects transfers between the same branch', async () => {
    await expect(
      service.create(userId, businessId, {
        ...createDto,
        toBranchId: fromBranchId,
      }),
    ).rejects.toBeInstanceOf(BadRequestException);

    expect(prisma.branch.findFirst).not.toHaveBeenCalled();
  });

  it('rejects duplicate products in a transfer', async () => {
    await expect(
      service.create(userId, businessId, {
        ...createDto,
        items: [createDto.items[0], createDto.items[0]],
      }),
    ).rejects.toBeInstanceOf(BadRequestException);

    expect(prisma.branch.findFirst).not.toHaveBeenCalled();
  });

  it('creates a transfer for valid branches and products', async () => {
    prisma.branch.findFirst
      .mockResolvedValueOnce({ id: fromBranchId })
      .mockResolvedValueOnce({ id: toBranchId });

    prisma.product.findMany.mockResolvedValue([{ id: productId }]);

    const created = { id: transferId };
    prisma.stockTransfer.create.mockResolvedValue(created);

    const result = await service.create(
      userId,
      businessId,
      createDto,
    );

    expect(result).toBe(created);

    const call = prisma.stockTransfer.create.mock.calls[0]?.[0] as any;

    expect(call.data).toMatchObject({
      businessId,
      fromBranchId,
      toBranchId,
      createdById: userId,
    });
    expect(call.data.items.create[0].quantity.toString()).toBe('10');
    expect(call.data.transferNumber).toMatch(/^TR-/);
  });

  it('deducts source stock when dispatching', async () => {
    tx.stockTransfer.findFirst.mockResolvedValue(transfer('DRAFT'));
    tx.stockTransfer.update.mockResolvedValue({});
    prisma.stockTransfer.findFirst.mockResolvedValue({
      id: transferId,
      status: 'DISPATCHED',
    });

    await service.dispatch(userId, businessId, transferId);

    expect(inventory.applyStockChange).toHaveBeenCalledTimes(1);

    const movement = inventory.applyStockChange.mock.calls[0];

    expect(movement[1]).toBe(businessId);
    expect(movement[2]).toBe(fromBranchId);
    expect(movement[3]).toBe(productId);
    expect(movement[6]).toBe('TRANSFER_OUT');

    expect(tx.stockTransfer.update).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { id: transferId },
        data: expect.objectContaining({ status: 'DISPATCHED' }),
      }),
    );
  });

  it('does not dispatch a transfer twice', async () => {
    tx.stockTransfer.findFirst.mockResolvedValue(null);

    await expect(
      service.dispatch(userId, businessId, transferId),
    ).rejects.toBeInstanceOf(ConflictException);

    expect(inventory.applyStockChange).not.toHaveBeenCalled();
  });

  it('records partial receipt and adds stock to destination', async () => {
    tx.stockTransfer.findFirst.mockResolvedValue(transfer());
    tx.stockTransferItem.update.mockResolvedValue({});
    tx.stockTransfer.update.mockResolvedValue({});
    prisma.stockTransfer.findFirst.mockResolvedValue({
      id: transferId,
      status: 'PARTIALLY_RECEIVED',
    });

    await service.receive(userId, businessId, transferId, {
      items: [{ itemId, quantity: 6 }],
    });

    expect(inventory.applyStockChange).toHaveBeenCalledTimes(1);

    const movement = inventory.applyStockChange.mock.calls[0];

    expect(movement[2]).toBe(toBranchId);
    expect(movement[6]).toBe('TRANSFER_IN');
    expect(movement[5].toString()).toBe('6');

    expect(tx.stockTransferItem.update).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { id: itemId },
        data: { receivedQuantity: new Prisma.Decimal(6) },
      }),
    );

    expect(tx.stockTransfer.update).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          status: 'PARTIALLY_RECEIVED',
        }),
      }),
    );
  });

  it('rejects receiving more than the dispatched quantity', async () => {
    tx.stockTransfer.findFirst.mockResolvedValue(transfer());

    await expect(
      service.receive(userId, businessId, transferId, {
        items: [{ itemId, quantity: 11 }],
      }),
    ).rejects.toBeInstanceOf(BadRequestException);

    expect(inventory.applyStockChange).not.toHaveBeenCalled();
  });

  it('closes a transfer with a shortage when finalized', async () => {
    tx.stockTransfer.findFirst.mockResolvedValue(transfer());
    tx.stockTransferItem.update.mockResolvedValue({});
    tx.stockTransfer.update.mockResolvedValue({});
    prisma.stockTransfer.findFirst.mockResolvedValue({
      id: transferId,
      status: 'RECEIVED',
    });

    await service.receive(userId, businessId, transferId, {
      items: [{ itemId, quantity: 6 }],
      finalize: true,
    });

    expect(tx.stockTransfer.update).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          status: 'RECEIVED',
          receivedAt: expect.any(Date),
        }),
      }),
    );
  });

  it('cancels a draft transfer only', async () => {
    prisma.stockTransfer.updateMany.mockResolvedValue({ count: 1 });
    prisma.stockTransfer.findFirst.mockResolvedValue({
      id: transferId,
      status: 'CANCELLED',
    });

    await service.cancel(userId, businessId, transferId);

    expect(prisma.stockTransfer.updateMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: {
          id: transferId,
          businessId,
          status: 'DRAFT',
        },
      }),
    );
  });

  it('does not cancel a dispatched transfer', async () => {
    prisma.stockTransfer.updateMany.mockResolvedValue({ count: 0 });

    await expect(
      service.cancel(userId, businessId, transferId),
    ).rejects.toBeInstanceOf(ConflictException);
  });
});
