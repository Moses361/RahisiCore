var __decorate = (this && this.__decorate) || function (decorators, target, key, desc) {
    var c = arguments.length, r = c < 3 ? target : desc === null ? desc = Object.getOwnPropertyDescriptor(target, key) : desc, d;
    if (typeof Reflect === "object" && typeof Reflect.decorate === "function") r = Reflect.decorate(decorators, target, key, desc);
    else for (var i = decorators.length - 1; i >= 0; i--) if (d = decorators[i]) r = (c < 3 ? d(r) : c > 3 ? d(target, key, r) : d(target, key)) || r;
    return c > 3 && r && Object.defineProperty(target, key, r), r;
};
var __metadata = (this && this.__metadata) || function (k, v) {
    if (typeof Reflect === "object" && typeof Reflect.metadata === "function") return Reflect.metadata(k, v);
};
import { ConflictException, Injectable, UnauthorizedException, } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { PrismaService } from '../prisma/prisma.service.js';
import * as argon2 from 'argon2';
let AuthService = class AuthService {
    prisma;
    jwt;
    constructor(prisma, jwt) {
        this.prisma = prisma;
        this.jwt = jwt;
    }
    async register(input) {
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
            },
        });
        const tokens = await this.issueTokens(user.id, user.email);
        return { user, ...tokens };
    }
    async login(input) {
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
            },
            ...tokens,
        };
    }
    async refresh(token) {
        let payload;
        try {
            payload = await this.jwt.verifyAsync(token, {
                secret: process.env.JWT_REFRESH_SECRET,
            });
        }
        catch {
            throw new UnauthorizedException('Invalid or expired refresh token');
        }
        if (payload.type !== 'refresh') {
            throw new UnauthorizedException('Invalid refresh token');
        }
        const user = await this.prisma.user.findUnique({
            where: { id: payload.sub },
        });
        if (!user?.refreshTokenHash ||
            !user.refreshTokenExpiresAt ||
            user.refreshTokenExpiresAt <= new Date() ||
            !(await argon2.verify(user.refreshTokenHash, token))) {
            throw new UnauthorizedException('Refresh token is no longer valid');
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
    async logout(userId) {
        await this.prisma.user.update({
            where: { id: userId },
            data: {
                refreshTokenHash: null,
                refreshTokenExpiresAt: null,
            },
        });
        return { message: 'Logged out successfully' };
    }
    async profile(userId) {
        const user = await this.prisma.user.findUnique({
            where: { id: userId },
            select: {
                id: true,
                fullName: true,
                email: true,
                createdAt: true,
            },
        });
        if (!user)
            throw new UnauthorizedException();
        return user;
    }
    async issueTokens(userId, email) {
        const accessSecret = process.env.JWT_ACCESS_SECRET;
        const refreshSecret = process.env.JWT_REFRESH_SECRET;
        if (!accessSecret || !refreshSecret) {
            throw new Error('JWT secrets are missing from environment');
        }
        const accessToken = await this.jwt.signAsync({ sub: userId, email, type: 'access' }, { secret: accessSecret, expiresIn: '15m' });
        const refreshToken = await this.jwt.signAsync({ sub: userId, email, type: 'refresh' }, { secret: refreshSecret, expiresIn: '7d' });
        const refreshTokenHash = await argon2.hash(refreshToken);
        await this.prisma.user.update({
            where: { id: userId },
            data: {
                refreshTokenHash,
                refreshTokenExpiresAt: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
            },
        });
        return {
            accessToken,
            refreshToken,
            tokenType: 'Bearer',
            expiresIn: 900,
        };
    }
};
AuthService = __decorate([
    Injectable(),
    __metadata("design:paramtypes", [PrismaService,
        JwtService])
], AuthService);
export { AuthService };
//# sourceMappingURL=auth.service.js.map