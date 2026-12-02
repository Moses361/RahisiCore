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
import { CreateCustomerDto } from './dto/create-customer.dto.js';
import { UpdateCustomerDto } from './dto/update-customer.dto.js';
import { CustomersService } from './customers.service.js';

interface AuthenticatedRequest {
  user: { userId: string };
}

@Controller('businesses/:businessId/customers')
@UseGuards(JwtAuthGuard, SubscriptionGuard)
export class CustomersController {
  constructor(private readonly customers: CustomersService) {}

  @Post()
  create(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Body() dto: CreateCustomerDto,
  ) {
    return this.customers.create(req.user.userId, businessId, dto);
  }

  @Get()
  findAll(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Query('search') search?: string,
  ) {
    return this.customers.findAll(req.user.userId, businessId, search);
  }

  @Get(':customerId')
  findOne(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('customerId', ParseUUIDPipe) customerId: string,
  ) {
    return this.customers.findOne(
      req.user.userId,
      businessId,
      customerId,
    );
  }

  @Patch(':customerId')
  update(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('customerId', ParseUUIDPipe) customerId: string,
    @Body() dto: UpdateCustomerDto,
  ) {
    return this.customers.update(
      req.user.userId,
      businessId,
      customerId,
      dto,
    );
  }
}
