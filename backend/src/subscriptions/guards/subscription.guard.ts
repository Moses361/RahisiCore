import {
  CanActivate,
  ExecutionContext,
  ForbiddenException,
  Injectable,
} from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service.js';
import { getEffectiveSubscriptionStatus } from '../subscription-status.js';

interface AuthenticatedRequest {
  method: string;
  params?: {
    id?: string;
    businessId?: string;
  };
  user?: {
    userId: string;
  };
}

@Injectable()
export class SubscriptionGuard implements CanActivate {
  constructor(private readonly prisma: PrismaService) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const request = context.switchToHttp().getRequest<AuthenticatedRequest>();

    if (['GET', 'HEAD', 'OPTIONS'].includes(request.method.toUpperCase())) {
      return true;
    }

    const userId = request.user?.userId;
    const businessId = request.params?.businessId ?? request.params?.id;

    // Routes without an existing business, such as business creation.
    if (!userId || !businessId) {
      return true;
    }

    const membership = await this.prisma.businessMembership.findFirst({
      where: {
        userId,
        businessId,
        isActive: true,
      },
      select: {
        business: {
          select: {
            subscriptionStatus: true,
            trialEndsAt: true,
            subscriptionEndsAt: true,
            suspendedAt: true,
          },
        },
      },
    });

    // Existing services remain responsible for membership authorization.
    if (!membership) {
      return true;
    }

    const status = getEffectiveSubscriptionStatus(membership.business);

    if (status === 'EXPIRED' || status === 'SUSPENDED') {
      throw new ForbiddenException(
        `This business subscription is ${status.toLowerCase()}. The account is read-only until access is restored.`,
      );
    }

    return true;
  }
}
