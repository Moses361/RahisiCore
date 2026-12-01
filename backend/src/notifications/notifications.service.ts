import {
  Injectable,
  Logger,
  NotFoundException,
} from '@nestjs/common';
import { Cron, CronExpression } from '@nestjs/schedule';
import { Resend } from 'resend';
import { PrismaService } from '../prisma/prisma.service.js';

@Injectable()
export class NotificationsService {
  private readonly logger = new Logger(NotificationsService.name);

  constructor(private readonly prisma: PrismaService) {}

  @Cron(CronExpression.EVERY_DAY_AT_MIDNIGHT)
  async cleanupOldSessionIpAddresses() {
    const cutoff = new Date(Date.now() - 90 * 24 * 60 * 60 * 1000);

    const result = await this.prisma.userSession.updateMany({
      where: {
        ipAddress: { not: null },
        OR: [
          { lastSeenAt: { lt: cutoff } },
          {
            lastSeenAt: null,
            createdAt: { lt: cutoff },
          },
        ],
      },
      data: { ipAddress: null },
    });

    if (result.count > 0) {
      this.logger.log(
        `Cleared IP addresses from ${result.count} inactive sessions older than 90 days.`,
      );
    }

    return result.count;
  }

  @Cron(CronExpression.EVERY_HOUR)
  async processTrialReminders() {
    const now = new Date();
    const reminderDate = new Date(
      now.getTime() - 3 * 24 * 60 * 60 * 1000,
    );

    const businesses = await this.prisma.business.findMany({
      where: {
        createdAt: { lte: reminderDate },
        trialEndsAt: { gt: now },
        subscriptionStatus: 'TRIAL',
      },
      select: {
        id: true,
        name: true,
        createdBy: {
          select: {
            id: true,
            fullName: true,
            email: true,
          },
        },
      },
    });

    for (const business of businesses) {
      try {
        await this.prisma.notification.create({
          data: {
            userId: business.createdBy.id,
            businessId: business.id,
            type: 'TRIAL_EXPIRY_REMINDER',
            title: 'Your free trial is progressing',
            message:
              `Your 7-day free trial for ${business.name} has been running for 3 days. ` +
              'You have 4 days remaining. Contact us to discuss continuing with RahisiCore.',
          },
        });
      } catch (error) {
        if (
          !(error instanceof Error) ||
          !('code' in error) ||
          error.code !== 'P2002'
        ) {
          this.logger.error(
            `Could not create trial reminder for ${business.id}`,
          );
        }
      }
    }

    await this.processPendingEmails();
  }

  async processPendingEmails() {
    const apiKey = process.env.RESEND_API_KEY;
    const from = process.env.RESEND_FROM_EMAIL;

    if (!apiKey || !from) {
      this.logger.warn(
        'Resend is not configured. In-app reminders remain available; email delivery is waiting for configuration.',
      );
      return;
    }

    const resend = new Resend(apiKey);
    const retryBefore = new Date(Date.now() - 60 * 60 * 1000);

    const pending = await this.prisma.notification.findMany({
      where: {
        type: 'TRIAL_EXPIRY_REMINDER',
        emailSentAt: null,
        emailAttemptCount: { lt: 5 },
        OR: [
          { emailLastAttemptAt: null },
          { emailLastAttemptAt: { lte: retryBefore } },
        ],
      },
      include: {
        user: { select: { email: true, fullName: true } },
        business: { select: { name: true } },
      },
      take: 50,
      orderBy: { createdAt: 'asc' },
    });

    for (const notification of pending) {
      const claimed = await this.prisma.notification.updateMany({
        where: {
          id: notification.id,
          emailSentAt: null,
          emailAttemptCount: notification.emailAttemptCount,
          OR: [
            { emailLastAttemptAt: null },
            { emailLastAttemptAt: { lte: retryBefore } },
          ],
        },
        data: {
          emailAttemptCount: { increment: 1 },
          emailLastAttemptAt: new Date(),
        },
      });

      if (claimed.count === 0) continue;

      try {
        const result = await resend.emails.send({
          from,
          to: notification.user.email,
          subject: 'Your RahisiCore free trial: 4 days remaining',
          text:
            `Hello ${notification.user.fullName},\n\n` +
            `Your free trial for ${notification.business.name} is now on day 3. ` +
            'You have 4 days remaining.\n\n' +
            'Thank you for trying RahisiCore!',
        });

        if (result.error) {
          this.logger.warn(
            `Email delivery failed for notification ${notification.id}`,
          );
          continue;
        }

        await this.prisma.notification.update({
          where: { id: notification.id },
          data: { emailSentAt: new Date() },
        });
      } catch {
        this.logger.warn(
          `Email attempt failed for notification ${notification.id}`,
        );
      }
    }
  }

  async findForUser(userId: string) {
    return this.prisma.notification.findMany({
      where: { userId },
      orderBy: { createdAt: 'desc' },
      take: 50,
    });
  }

  async markAsRead(userId: string, notificationId: string) {
    const result = await this.prisma.notification.updateMany({
      where: { id: notificationId, userId },
      data: { readAt: new Date() },
    });

    if (result.count === 0) {
      throw new NotFoundException('Notification not found');
    }

    return { message: 'Notification marked as read' };
  }
}
