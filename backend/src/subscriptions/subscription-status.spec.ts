import { describe, expect, it } from 'vitest';
import {
  getEffectiveSubscriptionStatus,
  SubscriptionRecord,
} from './subscription-status';

const now = new Date('2026-11-30T12:00:00.000Z');

function business(
  overrides: Partial<SubscriptionRecord> = {},
): SubscriptionRecord {
  return {
    subscriptionStatus: 'TRIAL',
    trialEndsAt: new Date('2026-12-07T12:00:00.000Z'),
    subscriptionEndsAt: null,
    suspendedAt: null,
    ...overrides,
  };
}

describe('getEffectiveSubscriptionStatus', () => {
  it('returns TRIAL while the trial is valid', () => {
    expect(getEffectiveSubscriptionStatus(business(), now)).toBe('TRIAL');
  });

  it('returns SUSPENDED when manually suspended', () => {
    expect(
      getEffectiveSubscriptionStatus(
        business({ suspendedAt: new Date('2026-11-29T12:00:00.000Z') }),
        now,
      ),
    ).toBe('SUSPENDED');
  });

  it('returns ACTIVE when a paid subscription has more than 7 days left', () => {
    expect(
      getEffectiveSubscriptionStatus(
        business({
          subscriptionEndsAt: new Date('2026-12-20T12:00:00.000Z'),
        }),
        now,
      ),
    ).toBe('ACTIVE');
  });

  it('returns DUE_SOON when 7 days or less remain', () => {
    expect(
      getEffectiveSubscriptionStatus(
        business({
          subscriptionEndsAt: new Date('2026-12-07T12:00:00.000Z'),
        }),
        now,
      ),
    ).toBe('DUE_SOON');
  });

  it('returns GRACE during the 3-day paid subscription grace period', () => {
    expect(
      getEffectiveSubscriptionStatus(
        business({
          subscriptionEndsAt: new Date('2026-11-29T12:00:00.000Z'),
        }),
        now,
      ),
    ).toBe('GRACE');
  });

  it('returns EXPIRED after the paid grace period', () => {
    expect(
      getEffectiveSubscriptionStatus(
        business({
          subscriptionEndsAt: new Date('2026-11-25T12:00:00.000Z'),
        }),
        now,
      ),
    ).toBe('EXPIRED');
  });

  it('returns GRACE for a trial that expired within 3 days', () => {
    expect(
      getEffectiveSubscriptionStatus(
        business({
          trialEndsAt: new Date('2026-11-29T12:00:00.000Z'),
        }),
        now,
      ),
    ).toBe('GRACE');
  });

  it('returns EXPIRED when no valid subscription dates exist', () => {
    expect(
      getEffectiveSubscriptionStatus(
        business({ trialEndsAt: null }),
        now,
      ),
    ).toBe('EXPIRED');
  });
});
