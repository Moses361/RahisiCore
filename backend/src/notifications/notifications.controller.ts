import {
  Controller,
  Get,
  Patch,
  Param,
  Req,
  UseGuards,
} from '@nestjs/common';
import { JwtAuthGuard } from '../auth/jwt-auth.guard.js';
import { NotificationsService } from './notifications.service.js';

@Controller('notifications')
@UseGuards(JwtAuthGuard)
export class NotificationsController {
  constructor(
    private readonly notifications: NotificationsService,
  ) {}

  @Get()
  findAll(@Req() req: { user: { userId: string } }) {
    return this.notifications.findForUser(req.user.userId);
  }

  @Patch(':id/read')
  markAsRead(
    @Req() req: { user: { userId: string } },
    @Param('id') id: string,
  ) {
    return this.notifications.markAsRead(req.user.userId, id);
  }
}
