import {
  Body,
  Controller,
  Get,
  Param,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { JwtAuthGuard } from '../auth/jwt-auth.guard.js';
import { SubscriptionGuard } from '../subscriptions/guards/subscription.guard.js';
import { CreateSaleDto } from './dto/create-sale.dto.js';
import { SalesService } from './sales.service.js';

@Controller('businesses/:businessId/sales')
@UseGuards(JwtAuthGuard, SubscriptionGuard)
export class SalesController {
  constructor(private readonly salesService: SalesService) {}

  @Post()
  create(
    @Param('businessId') businessId: string,
    @Req() req: any,
    @Body() dto: CreateSaleDto,
  ) {
    return this.salesService.create(req.user.userId, businessId, dto);
  }

  @Get()
  findAll(
    @Param('businessId') businessId: string,
    @Req() req: any,
    @Query('branchId') branchId?: string,
  ) {
    return this.salesService.findAll(
      req.user.userId,
      businessId,
      branchId,
    );
  }

  @Get(':saleId')
  findOne(
    @Param('businessId') businessId: string,
    @Param('saleId') saleId: string,
    @Req() req: any,
  ) {
    return this.salesService.findOne(
      req.user.userId,
      businessId,
      saleId,
    );
  }
}
