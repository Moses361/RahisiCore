import { Module } from '@nestjs/common';
import { AdminController } from './admin.controller.js';
import { PlatformAdminGuard } from './platform-admin.guard.js';
import { AdminService } from './admin.service.js';

@Module({
  controllers: [AdminController],
  providers: [PlatformAdminGuard, AdminService],
})
export class AdminModule {}
