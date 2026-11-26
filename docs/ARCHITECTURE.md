# RAHISICORE ARCHITECTURE

## Application

Flutter will initially power Android and web applications.
Layouts must adapt to mobile, tablet and desktop.

## Backend

Planned backend: NestJS with TypeScript.

Start with a modular monolith. Keep modules separated by
business responsibility without introducing microservices
prematurely.

## Database

PostgreSQL is the planned primary database.

Core domain areas:

- Users and authentication
- Businesses and memberships
- Branches
- Roles and permissions
- Products and categories
- Branch inventory
- Stock movements and transfers
- Suppliers and purchases
- Customers and sales
- Expenses and reports
- Subscription plans and subscriptions
- Payments and referrals
- Audit logs

## Multi-tenancy

Every business-owned record must be associated with a business.

Branch-specific records must also carry the relevant branch
relationship.

The backend must derive and verify business membership
from the authenticated user. Never trust a client-supplied
business ID without authorization.

Test cross-business and cross-branch access denial.

## Industry modules

Use a shared product and inventory engine.

Industry modules add validated fields and workflows,
such as batch tracking and expiry dates.

## Subscriptions

Create subscription and entitlement architecture during
the initial business onboarding design.

Support trials, monthly and annual plans, renewal periods,
grace periods and plan limits.

Payment records must be independently verified by the backend.

## Offline operation

The server remains the authoritative source of truth.

Mobile offline workflows will use local persistence and
a synchronization queue. Prevent duplicate transactions
using unique identifiers and idempotent processing.

## Deployment

Target hosting: Linux VPS at Truehost, subject to
resource and deployment validation.

Keep development, staging and production separate.
Do not expose the production database publicly.
