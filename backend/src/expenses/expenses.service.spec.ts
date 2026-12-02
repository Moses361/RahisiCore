import { Test, TestingModule } from '@nestjs/testing';
import {
  BadRequestException,
  ForbiddenException,
  NotFoundException,
} from '@nestjs/common';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { ExpensesService } from './expenses.service.js';
import { PrismaService } from '../prisma/prisma.service.js';

describe('ExpensesService', () => {
  let service: ExpensesService;

  const prisma = {
    businessMembership: { findFirst: vi.fn() },
    branch: { findFirst: vi.fn() },
    expense: {
      create: vi.fn(),
      findMany: vi.fn(),
      findFirst: vi.fn(),
      update: vi.fn(),
      aggregate: vi.fn(),
      groupBy: vi.fn(),
    },
  };

  const manager = {
    userId: 'user-1',
    businessId: 'business-1',
    isActive: true,
    role: 'MANAGER',
  };

  const expense = {
    id: 'expense-1',
    businessId: 'business-1',
    branchId: null,
    createdById: 'user-1',
    description: 'Office rent',
    category: 'RENT',
    amount: 15000,
    paymentMethod: 'MOBILE_MONEY',
  };

  beforeEach(async () => {
    vi.resetAllMocks();

    const module: TestingModule = await Test.createTestingModule({
      providers: [
        ExpensesService,
        { provide: PrismaService, useValue: prisma },
      ],
    }).compile();

    service = module.get<ExpensesService>(ExpensesService);
  });

  it('rejects users without active business membership', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(null);

    await expect(
      service.findAll('user-1', 'business-1', {}),
    ).rejects.toThrow(NotFoundException);
  });

  it('allows members to list only their business expenses', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(manager);
    prisma.expense.findMany.mockResolvedValue([expense]);

    const result = await service.findAll('user-1', 'business-1', {});

    expect(result).toEqual([expense]);
    expect(prisma.expense.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { businessId: 'business-1' },
      }),
    );
  });

  it('prevents staff from creating expenses', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue({
      ...manager,
      role: 'STAFF',
    });

    await expect(
      service.create('user-1', 'business-1', {
        description: 'Rent',
        category: 'RENT',
        amount: 1000,
        paymentMethod: 'CASH',
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('creates expenses and normalizes text fields', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(manager);
    prisma.expense.create.mockResolvedValue(expense);

    await service.create('user-1', 'business-1', {
      description: ' Office rent ',
      category: 'RENT',
      amount: 15000,
      paymentMethod: 'MOBILE_MONEY',
      reference: '  REF-001 ',
      notes: '  Monthly rent ',
    });

    expect(prisma.expense.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          businessId: 'business-1',
          createdById: 'user-1',
          description: 'Office rent',
          amount: 15000,
          reference: 'REF-001',
          notes: 'Monthly rent',
        }),
      }),
    );
  });

  it('rejects empty expense descriptions', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(manager);

    await expect(
      service.create('user-1', 'business-1', {
        description: '   ',
        category: 'RENT',
        amount: 1000,
        paymentMethod: 'CASH',
      }),
    ).rejects.toThrow(BadRequestException);

    expect(prisma.expense.create).not.toHaveBeenCalled();
  });

  it('rejects branches belonging to another business', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(manager);
    prisma.branch.findFirst.mockResolvedValue(null);

    await expect(
      service.create('user-1', 'business-1', {
        description: 'Transport',
        category: 'TRANSPORT',
        amount: 500,
        paymentMethod: 'CASH',
        branchId: 'foreign-branch',
      }),
    ).rejects.toThrow(BadRequestException);

    expect(prisma.expense.create).not.toHaveBeenCalled();
  });

  it('filters expenses by category, branch and search term', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(manager);
    prisma.expense.findMany.mockResolvedValue([expense]);

    await service.findAll('user-1', 'business-1', {
      category: 'RENT',
      branchId: 'branch-1',
      search: ' rent ',
    });

    expect(prisma.expense.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: {
          businessId: 'business-1',
          branchId: 'branch-1',
          category: 'RENT',
          OR: [
            { description: { contains: 'rent', mode: 'insensitive' } },
            { reference: { contains: 'rent', mode: 'insensitive' } },
          ],
        },
      }),
    );
  });

  it('includes the full end date in date-only filters', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(manager);
    prisma.expense.findMany.mockResolvedValue([]);

    await service.findAll('user-1', 'business-1', {
      from: '2026-12-01',
      to: '2026-12-02',
    });

    expect(prisma.expense.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: {
          businessId: 'business-1',
          expenseDate: {
            gte: new Date('2026-12-01T00:00:00.000Z'),
            lte: new Date('2026-12-02T23:59:59.999Z'),
          },
        },
      }),
    );
  });

  it('rejects reversed date ranges', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(manager);

    await expect(
      service.findAll('user-1', 'business-1', {
        from: '2026-12-03',
        to: '2026-12-01',
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('does not expose expenses belonging to another business', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(manager);
    prisma.expense.findFirst.mockResolvedValue(null);

    await expect(
      service.findOne('user-1', 'business-1', 'foreign-expense'),
    ).rejects.toThrow(NotFoundException);
  });

  it('prevents staff from updating expenses', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue({
      ...manager,
      role: 'STAFF',
    });

    await expect(
      service.update('user-1', 'business-1', 'expense-1', {
        amount: 2000,
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('updates an expense within its business', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(manager);
    prisma.expense.findFirst.mockResolvedValue({ id: 'expense-1' });
    prisma.expense.update.mockResolvedValue({
      ...expense,
      amount: 20000,
    });

    await service.update('user-1', 'business-1', 'expense-1', {
      amount: 20000,
      description: ' Updated rent ',
    });

    expect(prisma.expense.update).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { id: 'expense-1' },
        data: {
          amount: 20000,
          description: 'Updated rent',
        },
      }),
    );
  });

  it('returns expense totals and category breakdown', async () => {
    prisma.businessMembership.findFirst.mockResolvedValue(manager);
    prisma.expense.aggregate.mockResolvedValue({
      _sum: { amount: 25000 },
      _count: { _all: 2 },
    });
    prisma.expense.groupBy.mockResolvedValue([
      {
        category: 'RENT',
        _sum: { amount: 20000 },
        _count: { _all: 1 },
      },
      {
        category: 'TRANSPORT',
        _sum: { amount: 5000 },
        _count: { _all: 1 },
      },
    ]);

    const result = await service.getSummary(
      'user-1',
      'business-1',
      {},
    );

    expect(result).toEqual({
      totalAmount: 25000,
      expenseCount: 2,
      byCategory: [
        { category: 'RENT', totalAmount: 20000, expenseCount: 1 },
        { category: 'TRANSPORT', totalAmount: 5000, expenseCount: 1 },
      ],
    });
  });
});
