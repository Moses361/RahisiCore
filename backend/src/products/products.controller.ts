import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { JwtAuthGuard } from '../auth/jwt-auth.guard.js';
import { SubscriptionGuard } from '../subscriptions/guards/subscription.guard.js';
import { ProductsService } from './products.service.js';
import { CreateCategoryDto } from './dto/create-category.dto.js';
import { UpdateCategoryDto } from './dto/update-category.dto.js';
import { CreateProductDto } from './dto/create-product.dto.js';
import { UpdateProductDto } from './dto/update-product.dto.js';

interface AuthenticatedRequest {
  user: { userId: string };
}

@Controller('businesses/:businessId/products')
@UseGuards(JwtAuthGuard, SubscriptionGuard)
export class ProductsController {
  constructor(private readonly products: ProductsService) {}

  @Post('categories')
  createCategory(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Body() dto: CreateCategoryDto,
  ) {
    return this.products.createCategory(req.user.userId, businessId, dto);
  }

  @Get('categories')
  findCategories(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
  ) {
    return this.products.findCategories(req.user.userId, businessId);
  }

  @Patch('categories/:categoryId')
  updateCategory(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('categoryId', ParseUUIDPipe) categoryId: string,
    @Body() dto: UpdateCategoryDto,
  ) {
    return this.products.updateCategory(
      req.user.userId,
      businessId,
      categoryId,
      dto,
    );
  }

  @Post()
  create(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Body() dto: CreateProductDto,
  ) {
    return this.products.create(req.user.userId, businessId, dto);
  }

  @Get()
  findAll(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Query('search') search?: string,
  ) {
    return this.products.findAll(req.user.userId, businessId, search);
  }

  @Get(':productId')
  findOne(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('productId', ParseUUIDPipe) productId: string,
  ) {
    return this.products.findOne(req.user.userId, businessId, productId);
  }

  @Patch(':productId')
  update(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('productId', ParseUUIDPipe) productId: string,
    @Body() dto: UpdateProductDto,
  ) {
    return this.products.update(
      req.user.userId,
      businessId,
      productId,
      dto,
    );
  }
}
