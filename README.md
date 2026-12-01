# RAHISICORE BUSINESS APP

**One platform. Every business.**

RahisiCore is a multi-industry business management SaaS platform designed to help businesses manage their daily operations from one application.

Our goal is to build a reliable, affordable and secure business solution serving multiple industries through one shared business engine and configurable industry modules.

## Target industries

- General retail and trading
- Agrovet businesses
- Pharmacies
- Motorcycle spare-parts dealers
- Hardware stores
- Other stock-based businesses

Businesses will select their industry during registration. The platform will activate relevant features and workflows.

## Platforms

- Android mobile application
- Web-based business management
- Responsive tablet and desktop interfaces

Flutter powers the client application, while NestJS provides the backend API.

## Current development status

RahisiCore is under active development.

### Completed milestones

**Milestone 1 — Project Foundation**
- Core project structure and development environment
- Flutter client and NestJS backend foundation
- PostgreSQL and Prisma integration
- Initial project documentation and development workflow

**Milestone 2 — Authentication, Business Context, Products and Inventory**
- User registration and login
- Business and membership foundations
- Business-scoped product catalogue
- Product categories
- Inventory and branch inventory foundations
- Stock receiving and adjustments
- Stock movement history

**Milestone 3 — End-to-End Integration and Reliability**
- Flutter-to-NestJS API integration
- Login and token storage
- Session restoration after restarting the application
- Token refresh and logout flows
- Product and inventory integration
- Stock receiving and adjustment verification
- Android emulator workflow testing
- Flutter analysis and tests
- Backend build, tests and lint verification

Milestones 1–4 have been implemented and tested locally. Production deployment, launch hardening and the remaining business operations are still pending.

## Development roadmap

| Milestone | Scope | Status |
|---|---|---|
| 1 | Project foundation | Completed |
| 2 | Authentication, business context, products and inventory | Completed |
| 3 | End-to-end integration and reliability | Completed |
| 4 | Platform Owner Console | Completed — development |
| 5 | Core business operations | Planned |
| 6 | Industry modules and permissions | Planned |
| 7 | Subscriptions, referrals and payments | Planned |
| 8 | Polish, testing and deployment | Planned |

### Milestone 4 — Platform Owner Console

**Status: Functionally complete for the current development stage.**

Implemented and locally tested:
- Dedicated SUPER_ADMIN role and server-side authorization
- Customer and business overview
- Online session and last-seen monitoring
- Seven-day trials, subscription lifecycle and three-day grace period
- In-app trial reminders and scheduled reminder processing
- Email reminder integration prepared for Resend configuration
- Manual subscription extensions
- Business suspension and restoration
- Customer session inspection and revocation
- Administrative audit logs
- Session presence tracking and IP retention cleanup
- Responsive Flutter owner console foundation

The platform owner is separate from customer business memberships. Customer business data such as products, stock and sales is not exposed through the owner console.

**Remaining production work — resume when domain and server are available:**

1. Provision production server and PostgreSQL database.
2. Deploy the NestJS backend and configure production environment variables.
3. Configure HTTPS, DNS and API domain.
4. Build and deploy the dedicated web owner console at `admin.rahisicore.com`.
5. Configure production CORS and verify platform-owner authorization.
6. Configure Resend sender domain and API credentials; test reminder delivery.
7. Verify database backups, restore procedures, monitoring and logging.
8. Complete production security, privacy and Kenya Data Protection Act compliance checks.
9. Test the deployed customer and owner experiences.
10. Remove the temporary owner-console entry point from the mobile app after the dedicated web console is verified.

Do not treat the platform as production-ready until these checks are completed.

### Milestone 5 — Core Business Operations

- Suppliers and purchases
- Sales and point of sale
- Customer management
- Expenses
- Stock-taking
- Branch stock transfers
- Business reports

### Milestone 6 — Industry Modules and Permissions

- Industry-specific product fields and workflows
- Batch and expiry-date support where required
- Staff management
- Role and permission refinements
- Business and branch access controls

### Milestone 7 — Commercial System

- Free trials and subscription plans
- Monthly and annual subscriptions
- Renewal reminders and grace periods
- Plan-based features and usage limits
- Referral codes and rewards
- Payment verification and M-Pesa integration

### Milestone 8 — Polish, Testing and Deployment

- Full application testing
- Performance and security improvements
- Production infrastructure
- Domain and HTTPS configuration
- Backups and monitoring
- Pilot customer onboarding

## Business management vision

The platform is designed to support:

- Multiple businesses per user account
- Multiple branches per business
- Staff accounts and permissions
- Business owners and branch managers
- Branch-specific inventory
- Stock transfers between branches
- Centralized reporting

These are architectural goals; not all capabilities are implemented yet.

## Technology

| Component | Technology |
|---|---|
| Mobile and web | Flutter / Dart |
| Backend | NestJS / TypeScript |
| Database | PostgreSQL |
| ORM | Prisma |
| API | REST |
| Offline storage | SQLite / Drift (planned) |
| Infrastructure | Docker (planned) |
| Hosting target | Truehost VPS |
| Payments | M-Pesa and suitable providers (planned) |

The backend initially uses a modular monolith architecture rather than separate microservices.

## Security and privacy

Security requirements include:

- Secure authentication and password hashing
- Server-side role and permission checks
- Strict business and branch data isolation
- Server-side input validation
- HTTPS and API rate limiting
- Payment verification
- Administrative audit logs
- Encrypted backups
- Monitoring and recovery procedures

A business must never access another business's confidential data.

Platform administration must remain separate from customer business access. Administrative permissions must be verified by the backend.

Never commit `.env` files, passwords, tokens, database credentials or other secrets to the repository.

## Development setup

### Backend

```bash
cd backend
npm install
npx prisma generate
npm run start:dev
```

Configure the required backend environment variables locally before starting the server. Never commit the environment file or expose its contents.

Useful verification commands:

```bash
npm run build
npm test
npm run lint
```

### Flutter application

From the project root:

```bash
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter run
```

For the Android emulator, the default local API address is:

```text
http://10.0.2.2:3000
```

Use the project's development scripts where appropriate:

```bash
./scripts/dev.sh check
./scripts/dev.sh android
./scripts/dev.sh web
./scripts/dev.sh status
```

For project-specific commands:

```bash
./scripts/rahisicore.sh help
```

## Documentation

- [Product Vision](docs/PRODUCT_VISION.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Development Roadmap](docs/DEVELOPMENT_ROADMAP.md)
- [Security Requirements](docs/SECURITY.md)
- [Technical Decisions](docs/DECISIONS.md)
- [Master Plan](docs/MASTER_PLAN.md)
- [Work Log](docs/WORK_LOG.md)

The master plan and work log track detailed development tasks and verified progress.

## Development principles

1. One reusable platform, not separate applications for every industry.
2. Multi-tenancy and security from the beginning.
3. Subscription architecture from the beginning.
4. Small, testable development milestones.
5. Clear and maintained documentation.
6. Protect customer data and production systems.
7. Test critical flows before deployment.
8. Prioritize a working commercial product.
9. Preserve working functionality when introducing new features.

## Veroon migration

Veroon-App remains independent until a controlled and tested migration is approved.

No Veroon production credentials or customer data will be reused without an explicit migration plan.

## Long-term goal

Build a dependable business platform that customers subscribe to every month or year, while continuing to provide website development and other technology services.

**RAHISICORE — One platform. Every business.**

Repository: https://github.com/Moses361/RahisiCore
