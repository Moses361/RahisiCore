import {
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import { CreateBusinessDto } from './dto/create-business.dto.js';
import { UpdateBusinessDto } from './dto/update-business.dto.js';
import { TRIAL_LENGTH_DAYS } from '../subscriptions/subscription-status.js';

@Injectable()
export class BusinessesService {
  constructor(private readonly prisma: PrismaService) {}

  async create(userId: string, dto: CreateBusinessDto) {
    const name = dto.name.trim();
    const slug = (dto.slug ?? this.generateSlug(name)).toLowerCase();

    const trialEndsAt = new Date(
      Date.now() + TRIAL_LENGTH_DAYS * 24 * 60 * 60 * 1000,
    );

    try {
      return await this.prisma.$transaction(async (tx) => {
        const business = await tx.business.create({
          data: {
            name,
            slug,
            industry: dto.industry ?? 'GENERAL',
            subscriptionStatus: 'TRIAL',
            trialEndsAt,
            createdById: userId,
          },
        });

        await tx.businessMembership.create({
          data: {
            userId,
            businessId: business.id,
            role: 'OWNER',
          },
        });

        await tx.branch.create({
          data: {
            businessId: business.id,
            name: 'Main Branch',
            code: 'MAIN',
          },
        });

        return business;
      });
    } catch (error) {
      if (
        error instanceof Error &&
        'code' in error &&
        error.code === 'P2002'
      ) {
        throw new ConflictException('This business slug is already in use');
      }

      throw error;
    }
  }

  async findAll(userId: string) {
    return this.prisma.business.findMany({
      where: {
        memberships: {
          some: {
            userId,
            isActive: true,
          },
        },
      },
      include: {
        memberships: {
          where: { userId, isActive: true },
          select: { role: true },
        },
        branches: {
          where: { isActive: true },
          select: { id: true, name: true, code: true },
        },
      },
      orderBy: { createdAt: 'desc' },
    });
  }

  async findOne(userId: string, businessId: string) {
    const membership = await this.prisma.businessMembership.findFirst({
      where: {
        userId,
        businessId,
        isActive: true,
        business: { status: 'ACTIVE' },
      },
      select: { business: true },
    });

    if (!membership) {
      throw new NotFoundException('Business not found');
    }

    return membership.business;
  }

  async update(
    userId: string,
    businessId: string,
    dto: UpdateBusinessDto,
  ) {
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

    if (!['OWNER', 'ADMIN'].includes(membership.role)) {
      throw new ForbiddenException(
        'You do not have permission to update this business',
      );
    }

    return this.prisma.business.update({
      where: { id: businessId },
      data: {
        ...(dto.name !== undefined ? { name: dto.name.trim() } : {}),
        ...(dto.industry !== undefined ? { industry: dto.industry } : {}),
      },
    });
  }

  private generateSlug(name: string): string {
    const base = name
      .normalize('NFKD')
      .replace(/[\u0300-\u036f]/g, '')
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, '-')
      .replace(/^-|-$/g, '')
      .slice(0, 45)
      .replace(/-+$/g, '');

    return `${base || 'business'}-${crypto.randomUUID().slice(0, 8)}`;
  }
}
