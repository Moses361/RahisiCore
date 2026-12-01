import {
  BadRequestException,
  Body,
  Controller,
  Get,
  NotFoundException,
  Param,
  Patch,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { Request } from 'express';
import { JwtAuthGuard } from '../auth/jwt-auth.guard.js';
import { AdminService } from './admin.service.js';
import { PlatformAdminGuard } from './platform-admin.guard.js';

type AdminRequest = Request & {
  user: { userId: string };
};

@Controller('admin')
@UseGuards(JwtAuthGuard, PlatformAdminGuard)
export class AdminController {
  constructor(private readonly admin: AdminService) {}

  @Get('summary')
  getSummary() {
    return this.admin.getSummary();
  }

  @Get('customers')
  getCustomers(
    @Query('page') page?: string,
    @Query('limit') limit?: string,
    @Query('search') search?: string,
    @Query('status') status?: string,
  ) {
    return this.admin.getCustomers({ page, limit, search, status });
  }

  @Get('customers/:id')
  async getCustomerDetails(@Param('id') id: string) {
    const customer = await this.admin.getCustomerDetails(id);
    if (!customer) throw new NotFoundException('Customer not found');
    return customer;
  }

  @Get('businesses')
  getBusinesses(
    @Query('page') page?: string,
    @Query('limit') limit?: string,
    @Query('search') search?: string,
    @Query('status') status?: string,
  ) {
    return this.admin.getBusinesses({ page, limit, search, status });
  }

  @Get('audit-logs')
  getAuditLogs(
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.admin.getAuditLogs({ page, limit });
  }

  @Patch('businesses/:id/extend')
  async extendSubscription(
    @Param('id') id: string,
    @Body() body: { days?: number; planCode?: string },
    @Req() req: AdminRequest,
  ) {
    if (!Number.isInteger(body.days) || !body.days || body.days < 1 || body.days > 3650) {
      throw new BadRequestException('days must be an integer between 1 and 3650.');
    }

    try {
      return await this.admin.extendBusinessSubscription(
        req.user.userId, id, body.days, body.planCode,
      );
    } catch (error) {
      this.handleActionError(error);
    }
  }

  @Patch('businesses/:id/suspend')
  async suspendBusiness(
    @Param('id') id: string,
    @Req() req: AdminRequest,
  ) {
    try {
      return await this.admin.suspendBusiness(req.user.userId, id);
    } catch (error) {
      this.handleActionError(error);
    }
  }

  @Patch('businesses/:id/restore')
  async restoreBusiness(
    @Param('id') id: string,
    @Req() req: AdminRequest,
  ) {
    try {
      return await this.admin.restoreBusiness(req.user.userId, id);
    } catch (error) {
      this.handleActionError(error);
    }
  }

  @Patch('customers/:userId/sessions/:sessionId/revoke')
  async revokeSession(
    @Param('userId') userId: string,
    @Param('sessionId') sessionId: string,
    @Req() req: AdminRequest,
  ) {
    try {
      return await this.admin.revokeCustomerSession(
        req.user.userId, userId, sessionId,
      );
    } catch (error) {
      this.handleActionError(error);
    }
  }

  private handleActionError(error: unknown): never {
    if (error instanceof Error) {
      if (error.message.includes('not found')) {
        throw new NotFoundException(error.message);
      }
      if (error.message.includes('Restore this business')) {
        throw new BadRequestException(error.message);
      }
    }
    throw error;
  }
}
