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
import { Request } from 'express';
import { JwtAuthGuard } from '../auth/jwt-auth.guard.js';
import { SubscriptionGuard } from '../subscriptions/guards/subscription.guard.js';
import { BranchesService } from './branches.service.js';
import { CreateBranchDto } from './dto/create-branch.dto.js';
import { UpdateBranchDto } from './dto/update-branch.dto.js';
import { UpdateBranchStatusDto } from './dto/update-branch-status.dto.js';

type AuthenticatedRequest = Request & {
  user: { userId: string; email: string };
};

@Controller('businesses/:businessId/branches')
@UseGuards(JwtAuthGuard, SubscriptionGuard)
export class BranchesController {
  constructor(private readonly branches: BranchesService) {}

  @Post()
  create(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Body() dto: CreateBranchDto,
  ) {
    return this.branches.create(req.user.userId, businessId, dto);
  }

  @Get()
  findAll(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
  ) {
    return this.branches.findAll(req.user.userId, businessId);
  }

  @Get(':branchId')
  findOne(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('branchId', ParseUUIDPipe) branchId: string,
  ) {
    return this.branches.findOne(req.user.userId, businessId, branchId);
  }

  @Patch(':branchId')
  update(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('branchId', ParseUUIDPipe) branchId: string,
    @Body() dto: UpdateBranchDto,
  ) {
    return this.branches.update(
      req.user.userId,
      businessId,
      branchId,
      dto,
    );
  }

  @Patch(':branchId/status')
  updateStatus(
    @Req() req: AuthenticatedRequest,
    @Param('businessId', ParseUUIDPipe) businessId: string,
    @Param('branchId', ParseUUIDPipe) branchId: string,
    @Body() dto: UpdateBranchStatusDto,
  ) {
    return this.branches.updateStatus(
      req.user.userId,
      businessId,
      branchId,
      dto.isActive,
    );
  }
}
