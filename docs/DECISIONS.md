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
