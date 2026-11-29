import {
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import { CreateBranchDto } from './dto/create-branch.dto.js';
import { UpdateBranchDto } from './dto/update-branch.dto.js';

@Injectable()
export class BranchesService {
  constructor(private readonly prisma: PrismaService) {}

  private async getMembership(userId: string, businessId: string) {
    const membership = await this.prisma.businessMembership.findFirst({
      where: {
        userId,
        businessId,
        isActive: true,
        business: { status: 'ACTIVE' },
      },
      select: { role: true },
    });

    if (!membership) {
      throw new NotFoundException('Business not found');
    }

    return membership;
  }

  private assertManager(role: string) {
    if (!['OWNER', 'ADMIN'].includes(role)) {
      throw new ForbiddenException(
        'Only business owners and administrators can manage branches',
      );
    }
  }

  private async getBranch(businessId: string, branchId: string) {
    const branch = await this.prisma.branch.findFirst({
      where: { id: branchId, businessId },
    });

    if (!branch) {
      throw new NotFoundException('Branch not found');
    }

    return branch;
  }

  private handleDatabaseError(error: unknown): never {
    if (
      error instanceof Error &&
      'code' in error &&
      error.code === 'P2002'
    ) {
      throw new ConflictException(
        'A branch with this code already exists in this business',
      );
    }

    throw error;
  }

  async create(userId: string, businessId: string, dto: CreateBranchDto) {
    const membership = await this.getMembership(userId, businessId);
    this.assertManager(membership.role);

    try {
      return await this.prisma.branch.create({
        data: {
          businessId,
          name: dto.name.trim(),
          code: dto.code.trim().toUpperCase(),
        },
      });
    } catch (error) {
      this.handleDatabaseError(error);
    }
  }

  async findAll(userId: string, businessId: string) {
    await this.getMembership(userId, businessId);

    return this.prisma.branch.findMany({
      where: { businessId },
      orderBy: { createdAt: 'asc' },
    });
  }

  async findOne(userId: string, businessId: string, branchId: string) {
    await this.getMembership(userId, businessId);
    return this.getBranch(businessId, branchId);
  }

  async update(
    userId: string,
    businessId: string,
    branchId: string,
    dto: UpdateBranchDto,
  ) {
    const membership = await this.getMembership(userId, businessId);
    this.assertManager(membership.role);
    await this.getBranch(businessId, branchId);

    try {
      return await this.prisma.branch.update({
        where: { id: branchId },
        data: {
          ...(dto.name !== undefined ? { name: dto.name.trim() } : {}),
          ...(dto.code !== undefined
            ? { code: dto.code.trim().toUpperCase() }
            : {}),
        },
      });
    } catch (error) {
      this.handleDatabaseError(error);
    }
  }

  async updateStatus(
    userId: string,
    businessId: string,
    branchId: string,
    isActive: boolean,
  ) {
    const membership = await this.getMembership(userId, businessId);
    this.assertManager(membership.role);
    await this.getBranch(businessId, branchId);

    return this.prisma.branch.update({
      where: { id: branchId },
      data: { isActive },
    });
  }
}
