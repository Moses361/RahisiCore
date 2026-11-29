import {
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import { CreateCategoryDto } from './dto/create-category.dto.js';
import { UpdateCategoryDto } from './dto/update-category.dto.js';
import { CreateProductDto } from './dto/create-product.dto.js';
import { UpdateProductDto } from './dto/update-product.dto.js';

@Injectable()
export class ProductsService {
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
        'You do not have permission to manage products.',
      );
    }
  }

  private async assertCategory(businessId: string, categoryId?: string | null) {
    if (!categoryId) return;

    const category = await this.prisma.productCategory.findFirst({
      where: { id: categoryId, businessId },
    });

    if (!category) {
      throw new NotFoundException('Product category not found.');
    }
  }

  private handleUniqueError(error: unknown): never {
    if (
      typeof error === 'object' &&
      error !== null &&
      'code' in error &&
      error.code === 'P2002'
    ) {
      throw new ConflictException(
        'A category name, SKU or barcode already exists in this business.',
      );
    }

    throw error;
  }

  async createCategory(
    userId: string,
    businessId: string,
    dto: CreateCategoryDto,
  ) {
    await this.assertManager(userId, businessId);

    try {
      return await this.prisma.productCategory.create({
        data: {
          businessId,
          name: dto.name.trim(),
          description: dto.description?.trim(),
        },
      });
    } catch (error) {
      this.handleUniqueError(error);
    }
  }

  async findCategories(userId: string, businessId: string) {
    await this.getMembership(userId, businessId);

    return this.prisma.productCategory.findMany({
      where: { businessId },
      orderBy: { name: 'asc' },
    });
  }

  async updateCategory(
    userId: string,
    businessId: string,
    categoryId: string,
    dto: UpdateCategoryDto,
  ) {
    await this.assertManager(userId, businessId);

    const category = await this.prisma.productCategory.findFirst({
      where: { id: categoryId, businessId },
    });

    if (!category) {
      throw new NotFoundException('Product category not found.');
    }

    try {
      return await this.prisma.productCategory.update({
        where: { id: categoryId },
        data: {
          ...(dto.name !== undefined && { name: dto.name.trim() }),
          ...(dto.description !== undefined && {
            description: dto.description?.trim() || null,
          }),
          ...(dto.isActive !== undefined && { isActive: dto.isActive }),
        },
      });
    } catch (error) {
      this.handleUniqueError(error);
    }
  }

  async create(
    userId: string,
    businessId: string,
    dto: CreateProductDto,
  ) {
    await this.assertManager(userId, businessId);
    await this.assertCategory(businessId, dto.categoryId);

    try {
      return await this.prisma.product.create({
        data: {
          businessId,
          categoryId: dto.categoryId,
          name: dto.name.trim(),
          sku: dto.sku.trim().toUpperCase(),
          barcode: dto.barcode?.trim() || null,
          description: dto.description?.trim(),
          unit: dto.unit?.trim().toUpperCase() || 'PIECE',
          costPrice: dto.costPrice ?? 0,
          sellingPrice: dto.sellingPrice,
        },
        include: { category: true },
      });
    } catch (error) {
      this.handleUniqueError(error);
    }
  }

  async findAll(
    userId: string,
    businessId: string,
    search?: string,
  ) {
    await this.getMembership(userId, businessId);

    const term = search?.trim();

    return this.prisma.product.findMany({
      where: {
        businessId,
        ...(term && {
          OR: [
            { name: { contains: term, mode: 'insensitive' } },
            { sku: { contains: term, mode: 'insensitive' } },
            { barcode: { contains: term, mode: 'insensitive' } },
          ],
        }),
      },
      include: { category: true },
      orderBy: { name: 'asc' },
    });
  }

  async findOne(
    userId: string,
    businessId: string,
    productId: string,
  ) {
    await this.getMembership(userId, businessId);

    const product = await this.prisma.product.findFirst({
      where: { id: productId, businessId },
      include: { category: true },
    });

    if (!product) {
      throw new NotFoundException('Product not found.');
    }

    return product;
  }

  async update(
    userId: string,
    businessId: string,
    productId: string,
    dto: UpdateProductDto,
  ) {
    await this.assertManager(userId, businessId);

    const product = await this.prisma.product.findFirst({
      where: { id: productId, businessId },
    });

    if (!product) {
      throw new NotFoundException('Product not found.');
    }

    if (dto.categoryId !== undefined) {
      await this.assertCategory(businessId, dto.categoryId);
    }

    try {
      return await this.prisma.product.update({
        where: { id: productId },
        data: {
          ...(dto.name !== undefined && { name: dto.name.trim() }),
          ...(dto.sku !== undefined && {
            sku: dto.sku.trim().toUpperCase(),
          }),
          ...(dto.barcode !== undefined && {
            barcode: dto.barcode?.trim() || null,
          }),
          ...(dto.categoryId !== undefined && {
            categoryId: dto.categoryId,
          }),
          ...(dto.description !== undefined && {
            description: dto.description?.trim() || null,
          }),
          ...(dto.unit !== undefined && {
            unit: dto.unit.trim().toUpperCase(),
          }),
          ...(dto.costPrice !== undefined && {
            costPrice: dto.costPrice,
          }),
          ...(dto.sellingPrice !== undefined && {
            sellingPrice: dto.sellingPrice,
          }),
          ...(dto.isActive !== undefined && {
            isActive: dto.isActive,
          }),
        },
        include: { category: true },
      });
    } catch (error) {
      this.handleUniqueError(error);
    }
  }
}
