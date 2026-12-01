import { Injectable } from '@nestjs/common';
import {
  getEffectiveSubscriptionStatus,
  SubscriptionRecord,
} from './subscription-status.js';

@Injectable()
export class SubscriptionsService {
  getStatus(
    business: SubscriptionRecord,
    now: Date = new Date(),
  ) {
    return getEffectiveSubscriptionStatus(business, now);
  }
}
