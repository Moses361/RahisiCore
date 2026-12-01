import {
  Body,
  Controller,
  Get,
  Param,
  ParseEnumPipe,
  Patch,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { PurchaseOrderStatus } from '@prisma/client';
import { JwtAuthGuard } from '../auth/jwt-auth.guard.js';
import { SubscriptionGuard } from '../subscriptions/guards/subscription.guard.js';
import { CreatePurchaseOrderDto } from './dto/create-purchase-order.dto.js';
import { ReceivePurchaseOrderDto } from './dto/receive-purchase-order.dto.js';
import { PurchasingService } from './purchasing.service.js';

@Controller('businesses/:businessId/purchase-orders')
@UseGuards(JwtAuthGuard, SubscriptionGuard)
export class PurchasingController {
  constructor(private readonly purchasingService: PurchasingService) {}

  @Post()
  create(
    @Param('businessId') businessId: string,
    @Req() req: any,
    @Body() dto: CreatePurchaseOrderDto,
  ) {
    return this.purchasingService.create(req.user.userId, businessId, dto);
  }

  @Get()
  findAll(
    @Param('businessId') businessId: string,
    @Req() req: any,
    @Query('status', new ParseEnumPipe(PurchaseOrderStatus, { optional: true }))
    status?: PurchaseOrderStatus,
  ) {
    return this.purchasingService.findAll(
      req.user.userId,
      businessId,
      status,
    );
  }

  @Get(':purchaseOrderId')
  findOne(
    @Param('businessId') businessId: string,
    @Param('purchaseOrderId') purchaseOrderId: string,
    @Req() req: any,
  ) {
    return this.purchasingService.findOne(
      req.user.userId,
      businessId,
      purchaseOrderId,
    );
  }

  @Patch(':purchaseOrderId/confirm')
  confirm(
    @Param('businessId') businessId: string,
    @Param('purchaseOrderId') purchaseOrderId: string,
    @Req() req: any,
  ) {
    return this.purchasingService.confirm(
      req.user.userId,
      businessId,
      purchaseOrderId,
    );
  }

  @Post(':purchaseOrderId/receipts')
  receive(
    @Param('businessId') businessId: string,
    @Param('purchaseOrderId') purchaseOrderId: string,
    @Req() req: any,
    @Body() dto: ReceivePurchaseOrderDto,
  ) {
    return this.purchasingService.receive(
      req.user.userId,
      businessId,
      purchaseOrderId,
      dto,
    );
  }
}
