import {
  Controller,
  Post,
  Req,
  UnauthorizedException,
  UseGuards,
} from '@nestjs/common';
import { Request } from 'express';
import { AuthService } from './auth.service.js';
import { JwtAuthGuard } from './jwt-auth.guard.js';

type PresenceRequest = Request & {
  user: {
    userId: string;
    sessionId?: string;
  };
};

@Controller('presence')
@UseGuards(JwtAuthGuard)
export class PresenceController {
  constructor(private readonly auth: AuthService) {}

  @Post('heartbeat')
  heartbeat(@Req() req: PresenceRequest) {
    if (!req.user?.sessionId) {
      throw new UnauthorizedException('A valid session is required.');
    }

    return this.auth.heartbeat(
      req.user.userId,
      req.user.sessionId,
      req.ip,
      req.get('user-agent'),
    );
  }
}
