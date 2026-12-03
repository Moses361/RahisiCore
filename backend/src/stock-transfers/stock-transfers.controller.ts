import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Req,
  UseGuards,
} from '@nestjs/common';
import { JwtAuthGuard } from '../auth/jwt-auth.guard.js';
import { SubscriptionGuard } from '../subscriptions/guards/subscription.guard.js';
import { CreateStockTransferDto } from './dto/create-stock-transfer.dto.js';
import { ReceiveStockTransferDto } from './dto/receive-stock-transfer.dto.js';
import { StockTransfersService } from './stock-transfers.service.js';

@Controller('businesses/:businessId/stock-transfers')
@UseGuards(JwtAuthGuard, SubscriptionGuard)
export class StockTransfersController {
  constructor(
    private readonly stockTransfersService: StockTransfersService,
  ) {}

  @Post()
  create(
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Req() req: any,
    @Body() dto: CreateStockTransferDto,
  ) {
    return this.stockTransfersService.create(
      req.user.userId,
      businessId,
      dto,
    );
  }

  @Get()
  findAll(
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Req() req: any,
  ) {
    return this.stockTransfersService.findAll(
      req.user.userId,
      businessId,
    );
  }

  @Get(':transferId')
  findOne(
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('transferId', ParseUUIDPipe) transferId: string,
    @Req() req: any,
  ) {
    return this.stockTransfersService.findOne(
      req.user.userId,
      businessId,
      transferId,
    );
  }

  @Patch(':transferId/dispatch')
  dispatch(
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('transferId', ParseUUIDPipe) transferId: string,
    @Req() req: any,
  ) {
    return this.stockTransfersService.dispatch(
      req.user.userId,
      businessId,
      transferId,
    );
  }

  @Patch(':transferId/receive')
  receive(
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('transferId', ParseUUIDPipe) transferId: string,
    @Req() req: any,
    @Body() dto: ReceiveStockTransferDto,
  ) {
    return this.stockTransfersService.receive(
      req.user.userId,
      businessId,
      transferId,
      dto,
    );
  }

  @Patch(':transferId/cancel')
  cancel(
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('transferId', ParseUUIDPipe) transferId: string,
    @Req() req: any,
  ) {
    return this.stockTransfersService.cancel(
      req.user.userId,
      businessId,
      transferId,
    );
  }
}
