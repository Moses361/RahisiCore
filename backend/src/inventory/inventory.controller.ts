import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { InventoryService } from './inventory.service.js';
import { ReceiveStockDto } from './dto/receive-stock.dto.js';
import { AdjustStockDto } from './dto/adjust-stock.dto.js';
import { InventoryQueryDto } from './dto/inventory-query.dto.js';
import { JwtAuthGuard } from '../auth/jwt-auth.guard.js';
import { SubscriptionGuard } from '../subscriptions/guards/subscription.guard.js';

@Controller('businesses/:businessId/branches/:branchId/inventory')
@UseGuards(JwtAuthGuard, SubscriptionGuard)
export class InventoryController {
  constructor(private readonly inventoryService: InventoryService) {}

  @Get()
  list(
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('branchId', ParseUUIDPipe) branchId: string,
    @Req() req: any,
    @Query() query: InventoryQueryDto,
  ) {
    return this.inventoryService.list(
      businessId,
      branchId,
      req.user.userId,
      query,
    );
  }

  @Get('movements')
  movements(
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('branchId', ParseUUIDPipe) branchId: string,
    @Req() req: any,
    @Query() query: InventoryQueryDto,
  ) {
    return this.inventoryService.movements(
      businessId,
      branchId,
      req.user.userId,
      query,
    );
  }

  @Get(':productId')
  getOne(
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('branchId', ParseUUIDPipe) branchId: string,
    @Param('productId', ParseUUIDPipe) productId: string,
    @Req() req: any,
  ) {
    return this.inventoryService.getOne(
      businessId,
      branchId,
      productId,
      req.user.userId,
    );
  }

  @Post('receive')
  receive(
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('branchId', ParseUUIDPipe) branchId: string,
    @Req() req: any,
    @Body() dto: ReceiveStockDto,
  ) {
    return this.inventoryService.receive(
      businessId,
      branchId,
      req.user.userId,
      dto,
    );
  }

  @Post('adjust')
  adjust(
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('branchId', ParseUUIDPipe) branchId: string,
    @Req() req: any,
    @Body() dto: AdjustStockDto,
  ) {
    return this.inventoryService.adjust(
      businessId,
      branchId,
      req.user.userId,
      dto,
    );
  }
}
