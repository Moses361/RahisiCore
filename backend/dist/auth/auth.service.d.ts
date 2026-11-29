import { JwtService } from '@nestjs/jwt';
import { PrismaService } from '../prisma/prisma.service.js';
export declare class AuthService {
    private readonly prisma;
    private readonly jwt;
    constructor(prisma: PrismaService, jwt: JwtService);
    register(input: {
        fullName: string;
        email: string;
        password: string;
    }): Promise<{
        accessToken: string;
        refreshToken: string;
        tokenType: string;
        expiresIn: number;
        user: {
            id: string;
            email: string;
            fullName: string;
            createdAt: Date;
        };
    }>;
    login(input: {
        email: string;
        password: string;
    }): Promise<{
        accessToken: string;
        refreshToken: string;
        tokenType: string;
        expiresIn: number;
        user: {
            id: string;
            fullName: string;
            email: string;
            createdAt: Date;
        };
    }>;
    refresh(token: string): Promise<{
        accessToken: string;
        refreshToken: string;
        tokenType: string;
        expiresIn: number;
        user: {
            id: string;
            fullName: string;
            email: string;
        };
    }>;
    logout(userId: string): Promise<{
        message: string;
    }>;
    profile(userId: string): Promise<{
        id: string;
        email: string;
        fullName: string;
        createdAt: Date;
    }>;
    private issueTokens;
}
