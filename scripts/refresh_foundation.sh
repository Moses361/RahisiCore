#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "======================================"
echo "       RAHISICORE FOUNDATION"
echo "======================================"

# 1. Refined application theme
cat > lib/core/theme/app_theme.dart <<'EOF'
import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  static const Color primary = Color(0xFF176B5B);
  static const Color primaryDark = Color(0xFF105347);
  static const Color background = Color(0xFFF4F5F1);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF26332E);
  static const Color textMuted = Color(0xFF77817B);
  static const Color accent = Color(0xFFC1844B);
  static const Color border = Color(0xFFE5E9E3);

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.light,
      surface: surface,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme.copyWith(
        primary: primary,
        onPrimary: Colors.white,
        secondary: accent,
        surface: surface,
      ),
      scaffoldBackgroundColor: background,
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        foregroundColor: textDark,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: textDark,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: border),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: border,
        thickness: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 15,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: const BorderSide(color: border),
          padding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 13,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: Color(0xFFDDEDE7),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
EOF

# 2. Harmonize dashboard metric colors
sed -i \
  -e 's/Color(0xFF2563EB)/Color(0xFF547568)/g' \
  -e 's/Color(0xFFD97706)/Color(0xFFC1844B)/g' \
  -e 's/Color(0xFF7C3AED)/Color(0xFF68766A)/g' \
  lib/features/dashboard/presentation/dashboard_screen.dart

# 3. Main project README
cat > README.md <<'EOF'
# RahisiCore

**One platform. Every business.**

RahisiCore is a multi-tenant business management SaaS platform
for businesses operating in different industries.

The platform is being designed around a shared business engine
with configurable industry-specific modules.

## Product direction

Initial industry support:
- General retail and trading
- Agrovet
- Pharmacy
- Motorcycle spare parts
- Hardware

Additional industries can be introduced through reusable modules.

## Applications

- Flutter Android application
- Flutter Web application
- Responsive business administration experience

## Planned technology

| Layer | Technology |
|---|---|
| Mobile and web | Flutter |
| Backend | NestJS / TypeScript |
| Database | PostgreSQL |
| Local offline storage | SQLite / Drift |
| API | REST |
| Development infrastructure | Docker |
| Hosting target | Truehost VPS, subject to deployment validation |
| Payments | M-Pesa integration, subject to provider approval |

## Core platform capabilities

- User registration and authentication
- Multiple businesses per account
- Multiple branches per business
- User roles and permissions
- Products and inventory
- Stock movements and transfers
- Purchases and suppliers
- Sales and POS
- Expenses and reports
- Industry-specific product information
- Monthly and annual subscriptions
- Trial periods and renewals
- Referral credits and discounts
- Offline operation and synchronization

## Current development status

The Flutter application foundation is running.

The dashboard currently contains demonstration values.
It is not connected to production business data.

## Getting started

Requirements:
- Flutter SDK
- Dart SDK
- Git
- Android emulator or device

Run:

```bash
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter run
```

Use the helper script:

```bash
./scripts/dev.sh check
./scripts/dev.sh test
./scripts/dev.sh run
./scripts/dev.sh web
```

## Project structure

```text
lib/
  core/
    theme/
    constants/
    widgets/
  features/
    auth/
    business/
    dashboard/
    inventory/
    sales/
    reports/

docs/
scripts/
test/
```

## Documentation

- [Product vision](docs/PRODUCT_VISION.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Development roadmap](docs/DEVELOPMENT_ROADMAP.md)
- [Security](docs/SECURITY.md)
- [Technical decisions](docs/DECISIONS.md)

## Development principles

1. Secure tenant isolation from the beginning.
2. Reusable modules instead of separate industry applications.
3. Subscription and entitlement architecture from the beginning.
4. Never commit secrets or production credentials.
5. Test before committing and deploying.
6. Preserve existing customer systems during migration.
7. Keep database changes versioned and reversible.

## Repository

https://github.com/Moses361/RahisiCore
EOF

# 4. Product vision
cat > docs/PRODUCT_VISION.md <<'EOF'
# RahisiCore Product Vision

## Vision

Provide one adaptable business management platform that helps
businesses manage operations, inventory, sales and growth.

## Target customers

- General retailers
- Agrovets
- Pharmacies
- Motorcycle spare-parts dealers
- Hardware businesses
- Other stock-based businesses

## Product model

RahisiCore uses one shared business engine.

Industry modules configure additional fields, workflows,
validations and reports without creating separate applications.

## Core users

- Platform administrator
- Business owner
- Business administrator
- Branch manager
- Cashier
- Inventory manager
- Other permission-based staff

## Business hierarchy

Platform
  -> User accounts
  -> Businesses
  -> Branches
  -> Staff memberships
  -> Business operations

A user may belong to multiple businesses.
A business may have multiple branches.

## Commercial model

- Monthly subscriptions
- Annual subscriptions
- Trial subscriptions
- Referral credits
- Renewal discounts
- Subscription entitlements
- Grace periods and renewal reminders

Subscription status belongs to a business subscription,
not simply to an individual device.

## First release

Prioritize a complete, usable general business engine:
1. Accounts and business onboarding
2. Products and categories
3. Branch inventory
4. Stock movements
5. Suppliers and purchases
6. Sales and POS
7. Basic reporting
8. Subscription and trial management

Industry-specific extensions follow the shared core.
EOF

# 5. Architecture
cat > docs/ARCHITECTURE.md <<'EOF'
# RahisiCore Technical Architecture

## Architectural approach

Start with a modular monolith backend and a shared PostgreSQL
database. Avoid premature microservices.

## Applications

Flutter is used for Android and web experiences.

The user interface must adapt to phone, tablet and desktop widths.

## Backend

Planned backend: NestJS with TypeScript.

Responsibilities:
- Authentication
- Authorization
- Tenant context
- Business logic
- Validation
- Subscription enforcement
- Payment verification
- Audit logging
- Reporting
- Synchronization APIs

## Database

PostgreSQL is the primary source of truth.

Important domain entities:

- users
- businesses
- business_memberships
- branches
- roles
- permissions
- products
- product_categories
- product_attributes
- branch_inventory
- stock_movements
- stock_transfers
- suppliers
- purchases
- purchase_items
- customers
- sales
- sale_items
- payments
- expenses
- subscriptions
- subscription_plans
- subscription_entitlements
- referrals
- referral_rewards
- audit_logs

These are conceptual entities. Final tables, constraints and
relationships must be designed and migrated deliberately.

## Multi-tenancy

Every business-owned record must be associated with a business.

Branch-owned records must also be associated with a branch
where appropriate.

The backend derives and verifies tenant access from the
authenticated user's memberships. It must never trust a
business ID supplied by the client without authorization.

Use database constraints and PostgreSQL row-level security
where appropriate, in addition to application authorization.

## Product model

Common product fields should be reusable:
- Name
- SKU
- Barcode
- Category
- Brand
- Unit
- Selling price
- Cost price
- Active status

Industry-specific fields should use validated, typed
extensions or structured attributes.

Inventory quantities belong to branches, not to the
global product catalogue.

Batch and expiry tracking must be supported where relevant.

## Subscription model

Each business has a subscription record with:
- Plan
- Status
- Billing interval
- Trial start and end
- Current period start and end
- Renewal date
- Grace-period status

Entitlements determine access to paid features and limits.

Payment records must be separate from subscription status.
Verified server-side payment events update subscriptions.

## Offline strategy

The server remains the source of truth.

The mobile application will use local persistence and a
synchronization queue for supported offline workflows.

Transactions need unique identifiers and idempotent
server processing to prevent duplicate submissions.

Conflict handling must be explicit.

## Deployment

Target deployment: Linux VPS.

Use separate development, staging and production
environments.

The production database must not be publicly accessible.
EOF

# 6. Security requirements
cat > docs/SECURITY.md <<'EOF'
# RahisiCore Security Requirements

Security is an ongoing engineering responsibility.
No system can be guaranteed impossible to compromise.

## Identity and authentication

- Use established authentication libraries.
- Hash passwords with Argon2id or an appropriately
  configured modern password hashing algorithm.
- Support secure password reset and email verification.
- Use short-lived access tokens and protected refresh flows.
- Add login throttling and abuse detection.
- Introduce MFA for privileged accounts.

## Tenant isolation

- Verify business membership on every protected request.
- Verify branch-level permissions where relevant.
- Never rely on a client-supplied tenant ID alone.
- Test cross-tenant access denial.
- Apply database constraints and suitable row-level security.
- Include tenant isolation tests in CI.

## API security

- Validate all input on the server.
- Use parameterized database operations.
- Enforce authorization independently of UI visibility.
- Rate-limit sensitive endpoints.
- Use HTTPS.
- Protect against replay and duplicate payment processing.
- Keep detailed security logs without logging secrets.

## Payment security

- Never collect or store a customer's M-Pesa PIN.
- Never trust a payment success screen from the client.
- Verify provider callbacks server-side.
- Reconcile payment records.
- Make payment processing idempotent.
- Protect payment credentials in server-side secrets.

## Infrastructure

- Restrict database network access.
- Use SSH keys and a firewall.
- Apply security updates.
- Run services with least privilege.
- Store secrets outside Git.
- Use encrypted backups.
- Test database restoration.
- Monitor availability and suspicious activity.

## Privacy and operations

- Collect only necessary personal data.
- Define retention and deletion procedures.
- Maintain audit trails for sensitive actions.
- Prepare incident response procedures.
- Review applicable Kenyan data protection requirements.

## Release gate

No production release without:
- Authentication tests
- Authorization tests
- Cross-tenant isolation tests
- Backup and restore verification
- HTTPS verification
- Secret scanning
- Dependency review
EOF

# 7. Updated roadmap
cat > docs/DEVELOPMENT_ROADMAP.md <<'EOF'
# RahisiCore Development Roadmap

Status is updated as work is completed and verified.

## Stage 1: Application foundation
- [x] Flutter project created
- [x] GitHub repository connected
- [x] Initial dashboard
- [x] Initial navigation
- [x] Initial theme
- [ ] Responsive desktop navigation
- [ ] Authentication screens
- [ ] Business onboarding
- [ ] Industry selection
- [ ] UI component library

## Stage 2: Domain and architecture
- [ ] Finalize business and branch data model
- [ ] Define membership and permissions
- [ ] Define product and inventory model
- [ ] Define subscription and entitlement model
- [ ] Define API contracts
- [ ] Define migration strategy

## Stage 3: Backend foundation
- [ ] NestJS application
- [ ] PostgreSQL
- [ ] Database migrations
- [ ] Authentication
- [ ] Tenant authorization
- [ ] Branch permissions
- [ ] Audit logging
- [ ] Automated tests

## Stage 4: Universal business engine
- [ ] Business and branch management
- [ ] Product catalogue
- [ ] Categories and units
- [ ] Branch inventory
- [ ] Stock movements
- [ ] Stock transfers
- [ ] Suppliers
- [ ] Purchases
- [ ] Sales and POS
- [ ] Customers
- [ ] Expenses
- [ ] Reports

## Stage 5: Industry modules
- [ ] General retail
- [ ] Agrovet
- [ ] Pharmacy
- [ ] Motorcycle spare parts
- [ ] Hardware

## Stage 6: Subscription and referrals
- [ ] Plans and entitlements
- [ ] Trial provisioning
- [ ] Monthly and annual billing
- [ ] Payment integration
- [ ] Payment verification
- [ ] Renewals and grace periods
- [ ] Referral codes
- [ ] Referral rewards
- [ ] Renewal discounts

## Stage 7: Offline capabilities
- [ ] Local database
- [ ] Offline product access
- [ ] Offline transaction queue
- [ ] Synchronization
- [ ] Conflict resolution
- [ ] Duplicate prevention

## Stage 8: Web administration
- [ ] Responsive web application
- [ ] Branch administration
- [ ] Staff administration
- [ ] Business reports
- [ ] Platform administration

## Stage 9: Production readiness
- [ ] Staging environment
- [ ] Truehost VPS evaluation
- [ ] Domain and HTTPS
- [ ] Firewall and SSH hardening
- [ ] Backups and restoration
- [ ] Monitoring
- [ ] CI/CD
- [ ] Security testing

## Stage 10: Veroon migration
- [ ] Audit existing workflows
- [ ] Map data and features
- [ ] Test import tools
- [ ] Reconcile migrated records
- [ ] Plan controlled cutover
- [ ] Retain verified backups

## Stage 11: Commercial launch
- [ ] Pilot customers
- [ ] Pricing
- [ ] Onboarding and support
- [ ] Customer feedback
- [ ] Subscription launch
- [ ] Performance and cost monitoring

## Release discipline

A task is not complete merely because code exists.
It must be tested, reviewed and documented.
EOF

# 8. Record architectural decisions
cat > docs/DECISIONS.md <<'EOF'
# RahisiCore Architectural Decisions

## DEC-001: One multi-industry platform
Decision: Use one shared application and business engine,
with configurable industry modules.

Reason: Avoid maintaining separate products for each industry.

## DEC-002: Multi-tenant from the beginning
Decision: Support multiple businesses per user and multiple
branches per business.

Reason: This is a core product requirement, not a later add-on.

## DEC-003: Android and web
Decision: Flutter is the initial application technology
for Android and web.

Reason: Reuse application logic and accelerate delivery.

## DEC-004: Modular monolith backend
Decision: Start with NestJS and PostgreSQL as a modular
monolith rather than microservices.

Reason: Lower operational complexity while the product
and customer base are being established.

## DEC-005: Subscription architecture from day one
Decision: Businesses receive subscription records,
plans, entitlements and trial status from onboarding.

Reason: Commercial access rules must be foundational.

Payment gateway integration will be completed before
the first paid commercial launch.

## DEC-006: Monthly and annual subscriptions
Decision: Support both billing intervals.

## DEC-007: Multiple branches
Decision: Branch-aware inventory and permissions are
included in the core domain model.

## DEC-008: Veroon migration
Decision: Veroon-App remains independent until a controlled,
tested migration is approved.

No Veroon production credentials or databases are reused.

## DEC-009: Offline-first workflows
Decision: Support local persistence and synchronization
for appropriate business operations.

The server remains the authoritative source of truth.
EOF

# 9. Reusable developer commands
cat > scripts/dev.sh <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

case "${1:-help}" in
  format)
    dart format lib test
    ;;
  analyze)
    flutter analyze
    ;;
  test)
    flutter test
    ;;
  check)
    dart format --output=none --set-exit-if-changed lib test
    flutter analyze
    flutter test
    ;;
  run)
    flutter run
    ;;
  android)
    flutter devices
    flutter run -d emulator-5554
    ;;
  web)
    flutter run -d web-server --web-hostname 0.0.0.0
    ;;
  doctor)
    flutter doctor -v
    ;;
  status)
    git status --short
    ;;
  help|*)
    echo "RahisiCore development commands:"
    echo "./scripts/dev.sh format"
    echo "./scripts/dev.sh analyze"
    echo "./scripts/dev.sh test"
    echo "./scripts/dev.sh check"
    echo "./scripts/dev.sh run"
    echo "./scripts/dev.sh android"
    echo "./scripts/dev.sh web"
    echo "./scripts/dev.sh doctor"
    echo "./scripts/dev.sh status"
    ;;
esac
EOF

chmod +x scripts/dev.sh

# 10. Protect local secrets and generated files
touch .gitignore

for entry in \
  ".env" \
  ".env.*" \
  "!.env.example" \
  "*.jks" \
  "*.keystore" \
  "secrets/" \
  ".dart_tool/" \
  "build/" \
  ".flutter-plugins" \
  ".flutter-plugins-dependencies"
do
  grep -Fqx "$entry" .gitignore || echo "$entry" >> .gitignore
done

echo
echo "Project documentation and theme updated."
echo "Resolving Flutter dependencies..."

flutter pub get

echo
echo "Formatting Dart files..."
dart format lib test

echo
echo "Running Flutter analysis..."
flutter analyze

echo
echo "Running Flutter tests..."
flutter test

echo
echo "Checking Git changes..."
git status --short

if [[ -n "$(git status --porcelain)" ]]; then
  git add README.md docs scripts lib .gitignore test
  git commit -m "chore: establish RahisiCore product foundation and standards"
  git push
else
  echo "No changes to commit."
fi

echo
echo "======================================"
echo " RAHISICORE FOUNDATION UPDATE COMPLETE"
echo "======================================"
