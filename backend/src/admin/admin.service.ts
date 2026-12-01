import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import { getEffectiveSubscriptionStatus } from '../subscriptions/subscription-status.js';

const VALID_STATUSES = [
  'TRIAL',
  'ACTIVE',
  'DUE_SOON',
  'GRACE',
  'EXPIRED',
  'SUSPENDED',
] as const;

@Injectable()
export class AdminService {
  constructor(private readonly prisma: PrismaService) {}

  async getSummary() {
    const now = new Date();
    const onlineSince = new Date(now.getTime() - 2 * 60 * 1000);

    const [totalCustomers, totalBusinesses, onlineSessions, businesses] =
      await Promise.all([
        this.prisma.user.count({ where: { platformRole: 'USER' } }),
        this.prisma.business.count(),
        this.prisma.userSession.findMany({
          where: {
            revokedAt: null,
            expiresAt: { gt: now },
            lastSeenAt: { gte: onlineSince },
          },
          select: { userId: true },
          distinct: ['userId'],
        }),
        this.prisma.business.findMany({
          select: {
            subscriptionStatus: true,
            trialEndsAt: true,
            subscriptionEndsAt: true,
            suspendedAt: true,
          },
        }),
      ]);

    const subscriptions = {
      trial: 0,
      active: 0,
      dueSoon: 0,
      grace: 0,
      expired: 0,
      suspended: 0,
    };

    for (const business of businesses) {
      const status = getEffectiveSubscriptionStatus(business, now);

      switch (status) {
        case 'TRIAL': subscriptions.trial++; break;
        case 'ACTIVE': subscriptions.active++; break;
        case 'DUE_SOON': subscriptions.dueSoon++; break;
        case 'GRACE': subscriptions.grace++; break;
        case 'EXPIRED': subscriptions.expired++; break;
        case 'SUSPENDED': subscriptions.suspended++; break;
      }
    }

    return {
      totalCustomers,
      totalBusinesses,
      onlineUsers: onlineSessions.length,
      operationalBusinesses:
        subscriptions.trial +
        subscriptions.active +
        subscriptions.dueSoon +
        subscriptions.grace,
      subscriptions,
      generatedAt: now.toISOString(),
    };
  }

  async getCustomers(query: {
    page?: string;
    limit?: string;
    search?: string;
    status?: string;
  }) {
    const page = Math.max(1, Number.parseInt(query.page ?? '1', 10) || 1);
    const limit = Math.min(
      100,
      Math.max(1, Number.parseInt(query.limit ?? '20', 10) || 20),
    );
    const search = query.search?.trim();
    const status = query.status?.toUpperCase();

    if (status && !VALID_STATUSES.includes(status as typeof VALID_STATUSES[number])) {
      return {
        data: [],
        pagination: { page, limit, total: 0, totalPages: 0 },
        message: 'Invalid subscription status filter.',
      };
    }

    const where: Record<string, unknown> = {
      platformRole: 'USER',
      ...(search
        ? {
            OR: [
              { fullName: { contains: search, mode: 'insensitive' } },
              { email: { contains: search, mode: 'insensitive' } },
              {
                businesses: {
                  some: {
                    name: { contains: search, mode: 'insensitive' },
                  },
                },
              },
            ],
          }
        : {}),
      ...(status
        ? {
            businesses: {
              some: {
                subscriptionStatus:
                  status === 'DUE_SOON' ? 'ACTIVE' : status,
                ...(status === 'DUE_SOON'
                  ? {
                      subscriptionEndsAt: {
                        gt: new Date(),
                        lte: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
                      },
                    }
                  : {}),
              },
            },
          }
        : {}),
    };

    const [total, customers] = await Promise.all([
      this.prisma.user.count({ where: where as never }),
      this.prisma.user.findMany({
        where: where as never,
        orderBy: { createdAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
        select: {
          id: true,
          fullName: true,
          email: true,
          createdAt: true,
          businesses: {
            select: {
              id: true,
              name: true,
              industry: true,
              createdAt: true,
              subscriptionStatus: true,
              trialEndsAt: true,
              subscriptionEndsAt: true,
              suspendedAt: true,
              _count: {
                select: { branches: true },
              },
            },
          },
        },
      }),
    ]);

    const customerIds = customers.map((customer) => customer.id);
    const now = new Date();

    const sessions = customerIds.length
      ? await this.prisma.userSession.findMany({
          where: {
            userId: { in: customerIds },
            revokedAt: null,
            expiresAt: { gt: now },
            lastSeenAt: { gte: new Date(now.getTime() - 2 * 60 * 1000) },
          },
          select: { userId: true },
          distinct: ['userId'],
        })
      : [];

    const onlineIds = new Set(sessions.map((session) => session.userId));

    const data = customers.map((customer) => ({
      id: customer.id,
      fullName: customer.fullName,
      email: customer.email,
      signupDate: customer.createdAt,
      online: onlineIds.has(customer.id),
      businesses: customer.businesses.map((business) => ({
        id: business.id,
        name: business.name,
        industry: business.industry,
        signupDate: business.createdAt,
        branchCount: business._count.branches,
        subscriptionStatus: getEffectiveSubscriptionStatus(business, now),
        trialEndsAt: business.trialEndsAt,
        subscriptionEndsAt: business.subscriptionEndsAt,
      })),
    }));

    return {
      data,
      pagination: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      },
    };
  }


  async getCustomerDetails(userId: string) {
    const now = new Date();

    const customer = await this.prisma.user.findFirst({
      where: { id: userId, platformRole: 'USER' },
      select: {
        id: true,
        fullName: true,
        email: true,
        createdAt: true,
        businesses: {
          select: {
            id: true,
            name: true,
            industry: true,
            status: true,
            createdAt: true,
            subscriptionStatus: true,
            trialEndsAt: true,
            subscriptionEndsAt: true,
            suspendedAt: true,
            _count: { select: { branches: true } },
          },
          orderBy: { createdAt: 'desc' },
        },
        sessions: {
          select: {
            id: true,
            createdAt: true,
            lastSeenAt: true,
            expiresAt: true,
            revokedAt: true,
            deviceInfo: true,
            userAgent: true,
          },
          orderBy: { createdAt: 'desc' },
          take: 20,
        },
      },
    });

    if (!customer) {
      return null;
    }

    const online = customer.sessions.some(
      (session) =>
        !session.revokedAt &&
        session.expiresAt > now &&
        session.lastSeenAt &&
        session.lastSeenAt >= new Date(now.getTime() - 2 * 60 * 1000),
    );

    return {
      id: customer.id,
      fullName: customer.fullName,
      email: customer.email,
      signupDate: customer.createdAt,
      online,
      businesses: customer.businesses.map((business) => ({
        id: business.id,
        name: business.name,
        industry: business.industry,
        status: business.status,
        signupDate: business.createdAt,
        branchCount: business._count.branches,
        subscriptionStatus: getEffectiveSubscriptionStatus(business, now),
        trialEndsAt: business.trialEndsAt,
        subscriptionEndsAt: business.subscriptionEndsAt,
      })),
      sessions: customer.sessions.map((session) => ({
        id: session.id,
        createdAt: session.createdAt,
        lastSeenAt: session.lastSeenAt,
        expiresAt: session.expiresAt,
        revoked: session.revokedAt !== null,
        deviceInfo: session.deviceInfo,
        userAgent: session.userAgent,
      })),
    };
  }

  async getBusinesses(query: {
    page?: string;
    limit?: string;
    search?: string;
    status?: string;
  }) {
    const page = Math.max(1, Number.parseInt(query.page ?? '1', 10) || 1);
    const limit = Math.min(100, Math.max(1, Number.parseInt(query.limit ?? '20', 10) || 20));
    const search = query.search?.trim();
    const status = query.status?.toUpperCase();
    const now = new Date();

    const where: Record<string, unknown> = {};

    if (search) {
      where.OR = [
        { name: { contains: search, mode: 'insensitive' } },
        { industry: { contains: search, mode: 'insensitive' } },
        { createdBy: { fullName: { contains: search, mode: 'insensitive' } } },
        { createdBy: { email: { contains: search, mode: 'insensitive' } } },
      ];
    }

    const [total, businesses] = await Promise.all([
      this.prisma.business.count({ where: where as never }),
      this.prisma.business.findMany({
        where: where as never,
        orderBy: { createdAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
        select: {
          id: true,
          name: true,
          industry: true,
          status: true,
          createdAt: true,
          subscriptionStatus: true,
          trialEndsAt: true,
          subscriptionEndsAt: true,
          suspendedAt: true,
          createdBy: {
            select: { id: true, fullName: true, email: true },
          },
          _count: { select: { branches: true, memberships: true } },
        },
      }),
    ]);

    const data = businesses.map((business) => ({
      id: business.id,
      name: business.name,
      industry: business.industry,
      businessStatus: business.status,
      signupDate: business.createdAt,
      customer: business.createdBy,
      branchCount: business._count.branches,
      memberCount: business._count.memberships,
      subscriptionStatus: getEffectiveSubscriptionStatus(business, now),
      trialEndsAt: business.trialEndsAt,
      subscriptionEndsAt: business.subscriptionEndsAt,
    })).filter((business) => !status || business.subscriptionStatus === status);

    return {
      data,
      pagination: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      },
    };
  }

  async getAuditLogs(query: { page?: string; limit?: string }) {
    const page = Math.max(1, Number.parseInt(query.page ?? '1', 10) || 1);
    const limit = Math.min(100, Math.max(1, Number.parseInt(query.limit ?? '20', 10) || 20));

    const [total, logs] = await Promise.all([
      this.prisma.adminAuditLog.count(),
      this.prisma.adminAuditLog.findMany({
        orderBy: { createdAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
        select: {
          id: true,
          action: true,
          targetUserId: true,
          targetBusinessId: true,
          details: true,
          createdAt: true,
          actor: {
            select: { id: true, fullName: true, email: true },
          },
        },
      }),
    ]);

    return {
      data: logs,
      pagination: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      },
    };
  }



  async extendBusinessSubscription(
    actorUserId: string,
    businessId: string,
    days: number,
    planCode?: string,
  ) {
    if (!Number.isInteger(days) || days < 1 || days > 3650) {
      throw new Error('Extension days must be between 1 and 3650.');
    }

    const now = new Date();

    return this.prisma.$transaction(async (tx) => {
      const business = await tx.business.findUnique({
        where: { id: businessId },
        select: {
          id: true,
          createdById: true,
          subscriptionEndsAt: true,
          trialEndsAt: true,
          suspendedAt: true,
        },
      });

      if (!business) {
        throw new Error('Business not found.');
      }

      if (business.suspendedAt) {
        throw new Error('Restore this business before extending its subscription.');
      }

      const baseDate = [
        now,
        business.subscriptionEndsAt,
        business.trialEndsAt,
      ].filter((date): date is Date => date !== null)
        .reduce((latest, date) => date > latest ? date : latest, now);

      const subscriptionEndsAt = new Date(
        baseDate.getTime() + days * 24 * 60 * 60 * 1000,
      );

      const updated = await tx.business.update({
        where: { id: businessId },
        data: {
          subscriptionStatus: 'ACTIVE',
          subscriptionEndsAt,
          suspendedAt: null,
          ...(planCode?.trim() ? { planCode: planCode.trim() } : {}),
        },
        select: {
          id: true,
          name: true,
          subscriptionStatus: true,
          subscriptionEndsAt: true,
          planCode: true,
        },
      });

      await tx.adminAuditLog.create({
        data: {
          actorUserId,
          action: 'SUBSCRIPTION_EXTENDED',
          targetUserId: business.createdById,
          targetBusinessId: businessId,
          details: { days, subscriptionEndsAt: subscriptionEndsAt.toISOString() },
        },
      });

      return updated;
    });
  }

  async suspendBusiness(actorUserId: string, businessId: string) {
    return this.prisma.$transaction(async (tx) => {
      const business = await tx.business.findUnique({
        where: { id: businessId },
        select: { id: true, createdById: true },
      });

      if (!business) {
        throw new Error('Business not found.');
      }

      const now = new Date();

      const updated = await tx.business.update({
        where: { id: businessId },
        data: {
          subscriptionStatus: 'SUSPENDED',
          suspendedAt: now,
        },
        select: {
          id: true,
          name: true,
          subscriptionStatus: true,
          suspendedAt: true,
        },
      });

      await tx.adminAuditLog.create({
        data: {
          actorUserId,
          action: 'BUSINESS_SUSPENDED',
          targetUserId: business.createdById,
          targetBusinessId: businessId,
        },
      });

      return updated;
    });
  }

  async restoreBusiness(actorUserId: string, businessId: string) {
    return this.prisma.$transaction(async (tx) => {
      const business = await tx.business.findUnique({
        where: { id: businessId },
        select: {
          id: true,
          createdById: true,
          trialEndsAt: true,
          subscriptionEndsAt: true,
        },
      });

      if (!business) {
        throw new Error('Business not found.');
      }

      const now = new Date();

      const restoredStatus =
        business.subscriptionEndsAt && business.subscriptionEndsAt > now
          ? 'ACTIVE'
          : business.trialEndsAt && business.trialEndsAt > now
            ? 'TRIAL'
            : 'EXPIRED';

      const updated = await tx.business.update({
        where: { id: businessId },
        data: {
          subscriptionStatus: restoredStatus,
          suspendedAt: null,
        },
        select: {
          id: true,
          name: true,
          subscriptionStatus: true,
          trialEndsAt: true,
          subscriptionEndsAt: true,
        },
      });

      await tx.adminAuditLog.create({
        data: {
          actorUserId,
          action: 'BUSINESS_RESTORED',
          targetUserId: business.createdById,
          targetBusinessId: businessId,
          details: { restoredStatus },
        },
      });

      return updated;
    });
  }

  async revokeCustomerSession(
    actorUserId: string,
    userId: string,
    sessionId: string,
  ) {
    return this.prisma.$transaction(async (tx) => {
      const session = await tx.userSession.findFirst({
        where: {
          id: sessionId,
          userId,
          revokedAt: null,
        },
        select: { id: true },
      });

      if (!session) {
        throw new Error('Active customer session not found.');
      }

      await tx.userSession.update({
        where: { id: sessionId },
        data: { revokedAt: new Date() },
      });

      await tx.adminAuditLog.create({
        data: {
          actorUserId,
          action: 'CUSTOMER_SESSION_REVOKED',
          targetUserId: userId,
          details: { sessionId },
        },
      });

      return { success: true, sessionId };
    });
  }

}
