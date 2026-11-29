# RAHISICORE BUSINESS APP

**One platform. Every business.**

RahisiCore is a multi-industry business management SaaS platform
designed to help businesses manage their daily operations from
one application.

Our goal is to build a reliable, affordable and secure business
solution serving multiple industries through one shared business
engine and configurable industry modules.

## Target industries

- General retail and trading
- Agrovet businesses
- Pharmacies
- Motorcycle spare-parts dealers
- Hardware stores
- Other stock-based businesses

Businesses select their industry during registration.
The platform activates relevant features and workflows.

## Platforms

- Android mobile application
- Web-based business management
- Responsive tablet and desktop interfaces

Flutter will initially power Android and web.

## Business management

- Multiple businesses per user account
- Multiple branches per business
- Staff accounts and permissions
- Business owners and branch managers
- Branch-specific inventory
- Stock transfers between branches
- Centralized reporting

## Core features

- Product catalogue and categories
- Product pricing and barcodes
- Inventory management
- Stock-taking and adjustments
- Purchases and suppliers
- Sales and point of sale
- Customer management
- Expenses
- Business reports
- User roles and permissions

Industry extensions will support specialized fields such as
batch numbers and expiry dates.

## Subscription model

Subscriptions are part of the architecture from the beginning.

- Free trials
- Monthly subscriptions
- Annual subscriptions
- Renewal reminders
- Grace periods
- Plan-based features and limits
- Payment verification
- Referral codes and rewards
- Eligible renewal discounts

Payment integration will be completed before commercial launch.

## Technology

| Component | Technology |
|---|---|
| Mobile and web | Flutter |
| Backend | NestJS / TypeScript |
| Database | PostgreSQL |
| Offline storage | SQLite / Drift |
| API | REST |
| Infrastructure | Docker |
| Hosting target | Truehost VPS |
| Payments | M-Pesa and suitable providers |

The backend will initially use a modular monolith architecture.

## Security

Security requirements include secure authentication,
role-based access, strict business and branch isolation,
server-side validation, HTTPS, API rate limiting,
payment verification, audit logs, encrypted backups,
monitoring and recovery procedures.

A business must never access another business's confidential data.

## MVP target

Our aggressive target is 12 working days, with a further
2 working days of contingency.

The development priority is:

**Products → Stock → Sell**

See [the full development roadmap](docs/DEVELOPMENT_ROADMAP.md).

## Documentation

- [Product Vision](docs/PRODUCT_VISION.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Development Roadmap](docs/DEVELOPMENT_ROADMAP.md)
- [Security Requirements](docs/SECURITY.md)
- [Technical Decisions](docs/DECISIONS.md)

## Development

```bash
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter run
```

Useful commands:

```bash
./scripts/dev.sh check
./scripts/dev.sh android
./scripts/dev.sh web
./scripts/dev.sh status
```

## Development principles

1. One reusable platform, not separate apps for every industry.
2. Multi-tenancy and security from the beginning.
3. Subscription architecture from the beginning.
4. Small, testable development milestones.
5. Clear and maintained documentation.
6. Protect customer data and production systems.
7. Test critical flows before deployment.
8. Prioritize a working commercial product.

## Veroon migration

Veroon-App remains independent until a controlled and tested
migration is approved. No Veroon production credentials or
customer data will be reused without an explicit migration plan.

## Long-term goal

Build a dependable business platform that customers subscribe
to every month or year, while continuing to provide website
development and other technology services.

**RAHISICORE — One platform. Every business.**

Repository: https://github.com/Moses361/RahisiCore

## Development management

See [MASTER_PLAN.md](docs/MASTER_PLAN.md) for the authoritative development checklist and [WORK_LOG.md](docs/WORK_LOG.md) for verified progress. Run `./scripts/rahisicore.sh help` for project commands.
