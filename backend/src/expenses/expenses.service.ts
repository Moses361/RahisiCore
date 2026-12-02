import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import { CreateExpenseDto } from './dto/create-expense.dto.js';
import { UpdateExpenseDto } from './dto/update-expense.dto.js';
import { ExpenseQueryDto } from './dto/expense-query.dto.js';

@Injectable()
export class ExpensesService {
  constructor(private readonly prisma: PrismaService) {}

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
        'You do not have permission to manage expenses.',
      );
    }
  }

  private async validateBranch(
    businessId: string,
    branchId: string | null | undefined,
  ) {
    if (!branchId) return;

    const branch = await this.prisma.branch.findFirst({
      where: {
        id: branchId,
        businessId,
        isActive: true,
      },
      select: { id: true },
    });

    if (!branch) {
      throw new BadRequestException(
        'The selected branch is invalid or inactive.',
      );
    }
  }

  private buildWhere(businessId: string, query: ExpenseQueryDto) {
    if (query.from && query.to) {
      if (new Date(query.from) > new Date(query.to)) {
        throw new BadRequestException(
          'The start date cannot be after the end date.',
        );
      }
    }

    const term = query.search?.trim();

    return {
      businessId,
      ...(query.branchId && { branchId: query.branchId }),
      ...(query.category && { category: query.category }),
      ...(term && {
        OR: [
          { description: { contains: term, mode: 'insensitive' as const } },
          { reference: { contains: term, mode: 'insensitive' as const } },
        ],
      }),
      ...((query.from || query.to) && {
        expenseDate: {
          ...(query.from && {
            gte: new Date(
              /^\d{4}-\d{2}-\d{2}$/.test(query.from)
                ? `${query.from}T00:00:00.000Z`
                : query.from,
            ),
          }),
          ...(query.to && {
            lte: new Date(
              /^\d{4}-\d{2}-\d{2}$/.test(query.to)
                ? `${query.to}T23:59:59.999Z`
                : query.to,
            ),
          }),
        },
      }),
    };
  }

  async create(
    userId: string,
    businessId: string,
    dto: CreateExpenseDto,
  ) {
    await this.assertManager(userId, businessId);
    await this.validateBranch(businessId, dto.branchId);

    if (!dto.description.trim()) {
      throw new BadRequestException('Description cannot be empty.');
    }

    return this.prisma.expense.create({
      data: {
        businessId,
        createdById: userId,
        branchId: dto.branchId ?? null,
        description: dto.description.trim(),
        category: dto.category,
        amount: dto.amount,
        paymentMethod: dto.paymentMethod,
        expenseDate: dto.expenseDate
          ? new Date(dto.expenseDate)
          : new Date(),
        reference: dto.reference?.trim() || null,
        notes: dto.notes?.trim() || null,
      },
      include: {
        branch: true,
        createdBy: {
          select: { id: true, fullName: true },
        },
      },
    });
  }

  async findAll(
    userId: string,
    businessId: string,
    query: ExpenseQueryDto,
  ) {
    await this.getMembership(userId, businessId);

    return this.prisma.expense.findMany({
      where: this.buildWhere(businessId, query),
      include: {
        branch: true,
        createdBy: {
          select: { id: true, fullName: true },
        },
      },
      orderBy: [{ expenseDate: 'desc' }, { createdAt: 'desc' }],
    });
  }

  async findOne(
    userId: string,
    businessId: string,
    expenseId: string,
  ) {
    await this.getMembership(userId, businessId);

    const expense = await this.prisma.expense.findFirst({
      where: { id: expenseId, businessId },
      include: {
        branch: true,
        createdBy: {
          select: { id: true, fullName: true },
        },
      },
    });

    if (!expense) {
      throw new NotFoundException('Expense not found.');
    }

    return expense;
  }

  async update(
    userId: string,
    businessId: string,
    expenseId: string,
    dto: UpdateExpenseDto,
  ) {
    await this.assertManager(userId, businessId);

    const expense = await this.prisma.expense.findFirst({
      where: { id: expenseId, businessId },
      select: { id: true },
    });

    if (!expense) {
      throw new NotFoundException('Expense not found.');
    }

    if (dto.branchId !== undefined) {
      await this.validateBranch(businessId, dto.branchId);
    }

    if (dto.description !== undefined && !dto.description.trim()) {
      throw new BadRequestException('Description cannot be empty.');
    }

    return this.prisma.expense.update({
      where: { id: expenseId },
      data: {
        ...(dto.description !== undefined && {
          description: dto.description.trim(),
        }),
        ...(dto.category !== undefined && { category: dto.category }),
        ...(dto.amount !== undefined && { amount: dto.amount }),
        ...(dto.paymentMethod !== undefined && {
          paymentMethod: dto.paymentMethod,
        }),
        ...(dto.branchId !== undefined && { branchId: dto.branchId }),
        ...(dto.expenseDate !== undefined && {
          expenseDate: new Date(dto.expenseDate),
        }),
        ...(dto.reference !== undefined && {
          reference: dto.reference?.trim() || null,
        }),
        ...(dto.notes !== undefined && {
          notes: dto.notes?.trim() || null,
        }),
      },
      include: {
        branch: true,
        createdBy: {
          select: { id: true, fullName: true },
        },
      },
    });
  }

  async getSummary(
    userId: string,
    businessId: string,
    query: ExpenseQueryDto,
  ) {
    await this.getMembership(userId, businessId);

    const where = this.buildWhere(businessId, query);

    const [totals, categories] = await Promise.all([
      this.prisma.expense.aggregate({
        where,
        _sum: { amount: true },
        _count: { _all: true },
      }),
      this.prisma.expense.groupBy({
        by: ['category'],
        where,
        _sum: { amount: true },
        _count: { _all: true },
        orderBy: { category: 'asc' },
      }),
    ]);

    return {
      totalAmount: totals._sum.amount ?? 0,
      expenseCount: totals._count._all,
      byCategory: categories.map((item) => ({
        category: item.category,
        totalAmount: item._sum.amount ?? 0,
        expenseCount: item._count._all,
      })),
    };
  }
}
