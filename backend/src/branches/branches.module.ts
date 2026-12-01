import { SubscriptionsModule } from '../subscriptions/subscriptions.module.js';
import { Module } from '@nestjs/common';
import { BranchesController } from './branches.controller.js';
import { BranchesService } from './branches.service.js';

@Module({
  imports: [SubscriptionsModule],
  controllers: [BranchesController],
  providers: [BranchesService],
})
export class BranchesModule {}
