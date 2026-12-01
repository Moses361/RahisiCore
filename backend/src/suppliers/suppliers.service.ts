import {
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import { CreateSupplierDto } from './dto/create-supplier.dto.js';
import { UpdateSupplierDto } from './dto/update-supplier.dto.js';

@Injectable()
export class SuppliersService {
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
        'You do not have permission to manage suppliers.',
      );
    }
  }

  async create(
    userId: string,
    businessId: string,
    dto: CreateSupplierDto,
  ) {
    await this.assertManager(userId, businessId);

    return this.prisma.supplier.create({
      data: {
        businessId,
        name: dto.name.trim(),
        contactPerson: dto.contactPerson?.trim() || null,
        phone: dto.phone?.trim() || null,
        email: dto.email?.trim().toLowerCase() || null,
        address: dto.address?.trim() || null,
        notes: dto.notes?.trim() || null,
      },
    });
  }

  async findAll(
    userId: string,
    businessId: string,
    search?: string,
  ) {
    await this.getMembership(userId, businessId);

    const term = search?.trim();

    return this.prisma.supplier.findMany({
      where: {
        businessId,
        ...(term && {
          OR: [
            { name: { contains: term, mode: 'insensitive' } },
            { contactPerson: { contains: term, mode: 'insensitive' } },
            { phone: { contains: term, mode: 'insensitive' } },
            { email: { contains: term, mode: 'insensitive' } },
          ],
        }),
      },
      orderBy: { name: 'asc' },
    });
  }

  async findOne(
    userId: string,
    businessId: string,
    supplierId: string,
  ) {
    await this.getMembership(userId, businessId);

    const supplier = await this.prisma.supplier.findFirst({
      where: { id: supplierId, businessId },
    });

    if (!supplier) {
      throw new NotFoundException('Supplier not found.');
    }

    return supplier;
  }

  async update(
    userId: string,
    businessId: string,
    supplierId: string,
    dto: UpdateSupplierDto,
  ) {
    await this.assertManager(userId, businessId);

    const supplier = await this.prisma.supplier.findFirst({
      where: { id: supplierId, businessId },
    });

    if (!supplier) {
      throw new NotFoundException('Supplier not found.');
    }

    return this.prisma.supplier.update({
      where: { id: supplierId },
      data: {
        ...(dto.name !== undefined && { name: dto.name.trim() }),
        ...(dto.contactPerson !== undefined && {
          contactPerson: dto.contactPerson?.trim() || null,
        }),
        ...(dto.phone !== undefined && {
          phone: dto.phone?.trim() || null,
        }),
        ...(dto.email !== undefined && {
          email: dto.email?.trim().toLowerCase() || null,
        }),
        ...(dto.address !== undefined && {
          address: dto.address?.trim() || null,
        }),
        ...(dto.notes !== undefined && {
          notes: dto.notes?.trim() || null,
        }),
        ...(dto.isActive !== undefined && {
          isActive: dto.isActive,
        }),
      },
    });
  }
}
