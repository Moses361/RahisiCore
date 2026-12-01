export type EffectiveSubscriptionStatus =
  | 'TRIAL'
  | 'ACTIVE'
  | 'DUE_SOON'
  | 'GRACE'
  | 'EXPIRED'
  | 'SUSPENDED';

export interface SubscriptionRecord {
  subscriptionStatus: string;
  trialEndsAt: Date | null;
  subscriptionEndsAt: Date | null;
  suspendedAt: Date | null;
}

export const TRIAL_LENGTH_DAYS = 7;
export const DUE_SOON_DAYS = 7;
export const GRACE_PERIOD_DAYS = 3;

const DAY_MS = 24 * 60 * 60 * 1000;

export function getEffectiveSubscriptionStatus(
  business: SubscriptionRecord,
  now: Date = new Date(),
): EffectiveSubscriptionStatus {
  if (
    business.subscriptionStatus === 'SUSPENDED' ||
    business.suspendedAt !== null
  ) {
    return 'SUSPENDED';
  }

  if (business.subscriptionEndsAt) {
    const expiry = business.subscriptionEndsAt.getTime();
    const remaining = expiry - now.getTime();

    if (remaining > 0) {
      return remaining <= DUE_SOON_DAYS * DAY_MS
        ? 'DUE_SOON'
        : 'ACTIVE';
    }

    if (now.getTime() <= expiry + GRACE_PERIOD_DAYS * DAY_MS) {
      return 'GRACE';
    }

    return 'EXPIRED';
  }

  if (business.trialEndsAt) {
    const expiry = business.trialEndsAt.getTime();

    if (now.getTime() < expiry) {
      return 'TRIAL';
    }

    if (now.getTime() <= expiry + GRACE_PERIOD_DAYS * DAY_MS) {
      return 'GRACE';
    }
  }

  return 'EXPIRED';
}
