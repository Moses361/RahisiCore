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
import { CreateStocktakeDto } from './dto/create-stocktake.dto.js';
import { RecordStocktakeCountDto } from './dto/record-stocktake-count.dto.js';
import { StocktakesService } from './stocktakes.service.js';

@Controller('businesses/:businessId/stocktakes')
@UseGuards(JwtAuthGuard, SubscriptionGuard)
export class StocktakesController {
  constructor(private readonly stocktakesService: StocktakesService) {}

  @Post()
  create(
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Req() req: any,
    @Body() dto: CreateStocktakeDto,
  ) {
    return this.stocktakesService.create(req.user.userId, businessId, dto);
  }

  @Get()
  findAll(
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Req() req: any,
  ) {
    return this.stocktakesService.findAll(req.user.userId, businessId);
  }

  @Get(':stocktakeId')
  findOne(
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('stocktakeId', ParseUUIDPipe) stocktakeId: string,
    @Req() req: any,
  ) {
    return this.stocktakesService.findOne(
      req.user.userId,
      businessId,
      stocktakeId,
    );
  }

  @Patch(':stocktakeId/items/:itemId/count')
  recordCount(
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('stocktakeId', ParseUUIDPipe) stocktakeId: string,
    @Param('itemId', ParseUUIDPipe) itemId: string,
    @Req() req: any,
    @Body() dto: RecordStocktakeCountDto,
  ) {
    return this.stocktakesService.recordCount(
      req.user.userId,
      businessId,
      stocktakeId,
      itemId,
      dto,
    );
  }

  @Patch(':stocktakeId/complete')
  complete(
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('stocktakeId', ParseUUIDPipe) stocktakeId: string,
    @Req() req: any,
  ) {
    return this.stocktakesService.complete(
      req.user.userId,
      businessId,
      stocktakeId,
    );
  }

  @Patch(':stocktakeId/cancel')
  cancel(
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('stocktakeId', ParseUUIDPipe) stocktakeId: string,
    @Req() req: any,
  ) {
    return this.stocktakesService.cancel(
      req.user.userId,
      businessId,
      stocktakeId,
    );
  }
}
