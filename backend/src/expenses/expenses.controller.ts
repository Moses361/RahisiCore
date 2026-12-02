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
import { CreateExpenseDto } from './dto/create-expense.dto.js';
import { UpdateExpenseDto } from './dto/update-expense.dto.js';
import { ExpenseQueryDto } from './dto/expense-query.dto.js';
import { ExpensesService } from './expenses.service.js';

interface AuthenticatedRequest {
  user: { userId: string };
}

@Controller('businesses/:businessId/expenses')
@UseGuards(JwtAuthGuard, SubscriptionGuard)
export class ExpensesController {
  constructor(private readonly expenses: ExpensesService) {}

  @Post()
  create(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Body() dto: CreateExpenseDto,
  ) {
    return this.expenses.create(req.user.userId, businessId, dto);
  }

  @Get()
  findAll(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Query() query: ExpenseQueryDto,
  ) {
    return this.expenses.findAll(req.user.userId, businessId, query);
  }

  @Get('summary')
  getSummary(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Query() query: ExpenseQueryDto,
  ) {
    return this.expenses.getSummary(req.user.userId, businessId, query);
  }

  @Get(':expenseId')
  findOne(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('expenseId', ParseUUIDPipe) expenseId: string,
  ) {
    return this.expenses.findOne(req.user.userId, businessId, expenseId);
  }

  @Patch(':expenseId')
  update(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('expenseId', ParseUUIDPipe) expenseId: string,
    @Body() dto: UpdateExpenseDto,
  ) {
    return this.expenses.update(
      req.user.userId,
      businessId,
      expenseId,
      dto,
    );
  }
}
