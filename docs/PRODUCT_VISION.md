# RAHISICORE BUSINESS APP
## Product Vision, Development Strategy and Technical Roadmap

**One platform. Every business.**

## 1. Our Vision

RahisiCore is a multi-industry business management platform
that helps businesses manage daily operations from one application.

Our goal is to build a reliable, affordable and secure solution
that serves different industries without requiring a separate
application for each one.

We aim to grow RahisiCore into a commercial SaaS product that
generates recurring monthly and annual subscription revenue.

## 2. Target Industries

The platform starts with a general business engine and supports
configurable industry modules.

Initial target markets:

- General retail and trading
- Agrovet businesses
- Pharmacies
- Motorcycle spare-parts dealers
- Hardware stores
- Other stock-based businesses

During registration the business owner selects their industry.
The system then activates the relevant features and fields.

## 3. Platforms

RahisiCore will support:

- Android mobile applications
- Web-based business management
- Responsive interfaces for tablets and desktop computers

Flutter will power both Android and web applications initially.

## 4. Business Management

The system will support:

- Multiple businesses under one user account
- Multiple branches under one business
- Staff accounts and permissions
- Business owners and branch managers
- Branch-specific inventory
- Stock transfers between branches
- Centralized business reporting

## 5. Core Business Features

Shared business engine:

- Product catalogue and categories
- Product pricing and barcodes
- Inventory management
- Stock-taking
- Stock adjustments
- Purchases and suppliers
- Sales and point of sale
- Customer management
- Expenses
- Business reports
- Branch management
- User roles and permissions

Industry-specific extensions, such as batch numbers and
expiry dates for pharmacies and agrovets, will be added
on top of this foundation.

## 6. Subscription Business Model

Subscriptions are part of the architecture from the beginning.

The platform will support:

- Free trial periods
- Monthly subscriptions
- Annual subscriptions
- Subscription renewal reminders
- Grace periods
- Plan-based features and usage limits
- Payment verification
- Referral codes
- Referral rewards
- Discounts on eligible renewals

Payment gateway integration will be completed before the
first commercial launch.

## 7. Referral Programme

RahisiCore will include a referral system so existing customers
can introduce new businesses.

The programme will support referral codes, verified referrals,
reward calculations and renewal discounts.

Clear rules will prevent fraud and duplicate claims.

## 8. Technology Architecture

- Mobile and web: Flutter
- Backend: NestJS / TypeScript
- Database: PostgreSQL
- Offline storage: SQLite / Drift
- API: REST
- Development infrastructure: Docker
- Hosting target: Truehost VPS
- Payment integration: M-Pesa and other suitable providers

The backend will use a modular monolith architecture rather
than microservices at the start.

## 9. Security Strategy

Security is designed into the platform from the beginning.

Key requirements:

- Secure authentication and password hashing
- Role-based access control
- Strict business and branch data isolation
- Server-side validation
- HTTPS encryption
- API rate limiting
- Secure payment verification
- Audit logs
- Encrypted backups
- Regular security updates
- Monitoring and recovery procedures

No business should be able to access another business's
confidential information.

## 10. Development Principles

- Build one reusable platform instead of separate applications.
- Design multi-tenancy and security from the beginning.
- Include subscriptions in the core architecture.
- Build features in small, testable stages.
- Maintain clear but lightweight technical documentation.
- Protect customer data and production systems.
- Test critical flows before deploying.
- Prioritize a working commercial product.
- Focus first on the core loop: Products → Stock → Sell.

## 11. Long-Term Goal

RahisiCore should become a dependable business platform
that customers subscribe to and use every day to manage
their businesses.

The objective is to create recurring revenue through
subscriptions while continuing to offer website development
and other technology services.

**RAHISICORE — One platform. Every business.**
