# RAHISICORE MASTER DEVELOPMENT PLAN

Product: RahisiCore
Slogan: One platform. Every business.
Platforms: Android and Web
Architecture: Flutter + NestJS + PostgreSQL
Status: Foundation
Source of truth: This document

## PERMANENT DEVELOPMENT RULES

1. Every business has an immutable unique ID.
2. Every business-owned record belongs to exactly one business.
3. Branch records must belong to the correct business.
4. Users access only businesses where they have authorized membership.
5. The backend derives and verifies tenant access.
6. PostgreSQL row-level security and database constraints
   provide additional tenant isolation.
7. No cross-business data sharing by default.
8. Offline records retain business, branch and record IDs.
9. Synchronization is idempotent and authorization-checked.
10. Switching businesses must never mix local data.
11. Platform administrators and business administrators
    have different permissions.
12. Production credentials and customer data are protected.
13. Veroon-App remains independent.
14. No milestone is complete without implementation and tests.

## PHASE 1 — FOUNDATION

- [ ] Review existing Flutter foundation.
- [ ] Define tenant and membership domain model.
- [ ] Define authentication and authorization.
- [ ] Define business registration and switching.
- [ ] Define branch management.
- [ ] Define roles and permissions.
- [ ] Design PostgreSQL tenant isolation.
- [ ] Create cross-business access denial tests.
- [ ] Establish NestJS modular backend.

## PHASE 2 — CORE BUSINESS OPERATIONS

- [ ] Products and categories.
- [ ] Stock and inventory.
- [ ] Stock movements and transfers.
- [ ] Suppliers and purchases.
- [ ] Customers and sales.
- [ ] Receipts and payment recording.
- [ ] Expenses.
- [ ] Dashboard and reports.

## PHASE 3 — APPLICATIONS AND SYNCHRONIZATION

- [ ] Responsive Flutter web portal.
- [ ] Business administrator web login.
- [ ] Separate platform administrator access.
- [ ] Android admin/web portal button.
- [ ] Local SQLite/Drift persistence.
- [ ] Offline transaction queue.
- [ ] Idempotent synchronization.
- [ ] Conflict resolution.
- [ ] Multi-device testing.
- [ ] Multi-branch testing.
- [ ] Business switching and local data isolation tests.

## PHASE 4 — COMMERCIAL PLATFORM

- [ ] Subscription plans.
- [ ] Free trials.
- [ ] Monthly and annual billing.
- [ ] Feature and usage entitlements.
- [ ] Renewal reminders.
- [ ] Grace periods.
- [ ] Backend payment verification.
- [ ] Referral codes and rewards.
- [ ] Anti-fraud controls.

## PHASE 5 — PRODUCTION

- [ ] Automated unit and integration tests.
- [ ] Tenant isolation security tests.
- [ ] HTTPS and rate limiting.
- [ ] Audit logging.
- [ ] Encrypted backups.
- [ ] Backup restoration tests.
- [ ] VPS deployment.
- [ ] Domain and DNS.
- [ ] Monitoring and alerts.
- [ ] Production release review.
- [ ] First customer onboarding.

## WEB HOSTING DECISION

Development: localhost and preview deployments.
Web frontend: Vercel preview or VPS.
Production API: Linux VPS.
Production database: private PostgreSQL on VPS.
Custom domain: purchase before public production launch.

Vercel Hobby is for non-commercial use.
Choose an appropriate commercial hosting plan before
using Vercel for the commercial SaaS.

## CURRENT POSITION

Flutter foundation and dashboard exist.
Architecture documentation exists.
Business isolation is specified conceptually.
NestJS backend is not yet implemented.

NEXT TASK:
Design and implement the tenant-aware backend foundation,
starting with users, businesses, memberships and branches.

## COMPLETION POLICY

Only check off tasks after implementation and verification.
Record important decisions in docs/DECISIONS.md.
Record completed work in docs/WORK_LOG.md.
Commit stable milestones to Git.
