import {
  Controller,
  Get,
  Param,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { JwtAuthGuard } from '../auth/jwt-auth.guard.js';
import { SubscriptionGuard } from '../subscriptions/guards/subscription.guard.js';
import { ReportsService } from './reports.service.js';

@Controller('businesses/:businessId/reports')
@UseGuards(JwtAuthGuard, SubscriptionGuard)
export class ReportsController {
  constructor(private readonly reports: ReportsService) {}

  @Get('summary')
  getSummary(
    @Param('businessId') businessId: string,
    @Req() req: any,
    @Query('from') from?: string,
    @Query('to') to?: string,
    @Query('branchId') branchId?: string,
  ) {
    return this.reports.getSummary(req.user.userId, businessId, {
      from,
      to,
      branchId,
    });
  }
}
