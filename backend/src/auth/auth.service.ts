import {
  ConflictException,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { randomUUID } from 'node:crypto';
import { PrismaService } from '../prisma/prisma.service.js';
import * as argon2 from 'argon2';

@Injectable()
export class AuthService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly jwt: JwtService,
  ) {}

  async register(input: {
    fullName: string;
    email: string;
    password: string;
  }) {
    const email = input.email.trim().toLowerCase();

    const existing = await this.prisma.user.findUnique({
      where: { email },
    });

    if (existing) {
      throw new ConflictException('An account with this email already exists');
    }

    const passwordHash = await argon2.hash(input.password, {
      type: argon2.argon2id,
    });

    const user = await this.prisma.user.create({
      data: {
        fullName: input.fullName.trim(),
        email,
        passwordHash,
      },
      select: {
        id: true,
        fullName: true,
        email: true,
        createdAt: true,
        platformRole: true,
      },
    });

    const tokens = await this.issueTokens(user.id, user.email);

    return { user, ...tokens };
  }

  async login(input: { email: string; password: string }) {
    const email = input.email.trim().toLowerCase();

    const user = await this.prisma.user.findUnique({
      where: { email },
    });

    if (!user || !(await argon2.verify(user.passwordHash, input.password))) {
      throw new UnauthorizedException('Invalid email or password');
    }

    const tokens = await this.issueTokens(user.id, user.email);

    return {
      user: {
        id: user.id,
        fullName: user.fullName,
        email: user.email,
        createdAt: user.createdAt,
        platformRole: user.platformRole,
      },
      ...tokens,
    };
  }

  async refresh(token: string) {
    let payload: {
      sub: string;
      email: string;
      type: string;
      sid?: string;
    };

    try {
      payload = await this.jwt.verifyAsync(token, {
        secret: process.env.JWT_REFRESH_SECRET,
      });
    } catch {
      throw new UnauthorizedException('Invalid or expired refresh token');
    }

    if (payload.type !== 'refresh') {
      throw new UnauthorizedException('Invalid refresh token');
    }

    const user = await this.prisma.user.findUnique({
      where: { id: payload.sub },
    });

    if (!user) {
      throw new UnauthorizedException('User no longer exists');
    }

    if (payload.sid) {
      const session = await this.prisma.userSession.findUnique({
        where: { id: payload.sid },
      });

      if (
        !session ||
        session.userId !== user.id ||
        session.revokedAt ||
        session.expiresAt <= new Date() ||
        !(await argon2.verify(session.refreshTokenHash, token))
      ) {
        throw new UnauthorizedException('Session is no longer valid');
      }

      const claimed = await this.prisma.userSession.updateMany({
        where: {
          id: session.id,
          userId: user.id,
          revokedAt: null,
          expiresAt: { gt: new Date() },
          refreshTokenHash: session.refreshTokenHash,
        },
        data: { revokedAt: new Date() },
      });

      if (claimed.count !== 1) {
        throw new UnauthorizedException('Session has already been used');
      }
    } else {
      // Allow existing pre-session refresh tokens to migrate once.
      if (
        !user.refreshTokenHash ||
        !user.refreshTokenExpiresAt ||
        user.refreshTokenExpiresAt <= new Date() ||
        !(await argon2.verify(user.refreshTokenHash, token))
      ) {
        throw new UnauthorizedException('Refresh token is no longer valid');
      }

      await this.prisma.user.update({
        where: { id: user.id },
        data: {
          refreshTokenHash: null,
          refreshTokenExpiresAt: null,
        },
      });
    }

    const tokens = await this.issueTokens(user.id, user.email);

    return {
      user: {
        id: user.id,
        fullName: user.fullName,
        email: user.email,
      },
      ...tokens,
    };
  }

  async logout(userId: string, sessionId?: string) {
    if (sessionId) {
      await this.prisma.userSession.updateMany({
        where: {
          id: sessionId,
          userId,
          revokedAt: null,
        },
        data: { revokedAt: new Date() },
      });
    } else {
      // Legacy access tokens have no session identifier.
      await this.prisma.user.update({
        where: { id: userId },
        data: {
          refreshTokenHash: null,
          refreshTokenExpiresAt: null,
        },
      });
    }

    return { message: 'Logged out successfully' };
  }

  async heartbeat(
    userId: string,
    sessionId: string | undefined,
    ipAddress?: string,
    userAgent?: string,
  ) {
    if (!sessionId) {
      throw new UnauthorizedException('A valid session is required.');
    }

    const now = new Date();
    const cutoff = new Date(now.getTime() - 60_000);

    const session = await this.prisma.userSession.findFirst({
      where: {
        id: sessionId,
        userId,
        revokedAt: null,
        expiresAt: { gt: now },
      },
      select: { id: true, lastSeenAt: true },
    });

    if (!session) {
      throw new UnauthorizedException('Session is no longer valid.');
    }

    if (!session.lastSeenAt || session.lastSeenAt <= cutoff) {
      const updated = await this.prisma.userSession.updateMany({
        where: {
          id: sessionId,
          userId,
          revokedAt: null,
          expiresAt: { gt: now },
          OR: [
            { lastSeenAt: null },
            { lastSeenAt: { lte: cutoff } },
          ],
        },
        data: {
          lastSeenAt: now,
          ...(ipAddress ? { ipAddress } : {}),
          ...(userAgent ? { userAgent: userAgent.slice(0, 500) } : {}),
        },
      });

      if (updated.count !== 1) {
        const stillValid = await this.prisma.userSession.findFirst({
          where: {
            id: sessionId,
            userId,
            revokedAt: null,
            expiresAt: { gt: new Date() },
          },
          select: { id: true },
        });

        if (!stillValid) {
          throw new UnauthorizedException('Session is no longer valid.');
        }
      }
    }

    return { success: true, online: true };
  }

  async profile(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: {
        id: true,
        fullName: true,
        email: true,
        createdAt: true,
        platformRole: true,
      },
    });

    if (!user) throw new UnauthorizedException();

    return user;
  }

  private async issueTokens(userId: string, email: string) {
    const accessSecret = process.env.JWT_ACCESS_SECRET;
    const refreshSecret = process.env.JWT_REFRESH_SECRET;

    if (!accessSecret || !refreshSecret) {
      throw new Error('JWT secrets are missing from environment');
    }

    const sessionId = randomUUID();

    const accessToken = await this.jwt.signAsync(
      { sub: userId, email, type: 'access', sid: sessionId },
      { secret: accessSecret, expiresIn: '15m' },
    );

    const refreshToken = await this.jwt.signAsync(
      { sub: userId, email, type: 'refresh', sid: sessionId },
      { secret: refreshSecret, expiresIn: '7d' },
    );

    const refreshTokenHash = await argon2.hash(refreshToken);

    await this.prisma.userSession.create({
      data: {
        id: sessionId,
        userId,
        refreshTokenHash,
        expiresAt: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
        lastSeenAt: new Date(),
      },
    });

    return {
      accessToken,
      refreshToken,
      tokenType: 'Bearer',
      expiresIn: 900,
    };
  }
}
