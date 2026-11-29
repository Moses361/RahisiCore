import { Request } from 'express';
import { AuthService } from './auth.service.js';
import { RegisterDto } from './dto/register.dto.js';
import { LoginDto } from './dto/login.dto.js';
type AuthenticatedRequest = Request & {
    user: {
        userId: string;
        email: string;
    };
};
export declare class AuthController {
    private readonly auth;
    constructor(auth: AuthService);
    register(dto: RegisterDto): Promise<{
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
    login(dto: LoginDto): Promise<{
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
    logout(req: AuthenticatedRequest): Promise<{
        message: string;
    }>;
    profile(req: AuthenticatedRequest): Promise<{
        id: string;
        email: string;
        fullName: string;
        createdAt: Date;
    }>;
}
export {};
