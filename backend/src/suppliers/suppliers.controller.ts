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
import { CreateSupplierDto } from './dto/create-supplier.dto.js';
import { UpdateSupplierDto } from './dto/update-supplier.dto.js';
import { SuppliersService } from './suppliers.service.js';

interface AuthenticatedRequest {
  user: { userId: string };
}

@Controller('businesses/:businessId/suppliers')
@UseGuards(JwtAuthGuard, SubscriptionGuard)
export class SuppliersController {
  constructor(private readonly suppliers: SuppliersService) {}

  @Post()
  create(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Body() dto: CreateSupplierDto,
  ) {
    return this.suppliers.create(req.user.userId, businessId, dto);
  }

  @Get()
  findAll(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Query('search') search?: string,
  ) {
    return this.suppliers.findAll(req.user.userId, businessId, search);
  }

  @Get(':supplierId')
  findOne(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('supplierId', ParseUUIDPipe) supplierId: string,
  ) {
    return this.suppliers.findOne(
      req.user.userId,
      businessId,
      supplierId,
    );
  }

  @Patch(':supplierId')
  update(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('supplierId', ParseUUIDPipe) supplierId: string,
    @Body() dto: UpdateSupplierDto,
  ) {
    return this.suppliers.update(
      req.user.userId,
      businessId,
      supplierId,
      dto,
    );
  }
}
