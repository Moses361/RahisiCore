# RAHISICORE SECURITY REQUIREMENTS

Security must be implemented and tested throughout development.

## Authentication

- Use established authentication libraries.
- Hash passwords with Argon2id or an appropriately
  configured modern password hashing algorithm.
- Implement secure password reset and email verification.
- Use short-lived access tokens and protected refresh flows.
- Rate-limit login and recovery endpoints.
- Add multi-factor authentication for privileged accounts.

## Authorization and tenant isolation

- Verify business membership on every protected request.
- Verify branch-level permissions where appropriate.
- Never rely only on client-side access restrictions.
- Test cross-tenant and cross-branch access denial.
- Apply database constraints and suitable row-level security.

## API security

- Validate inputs on the server.
- Use parameterized database operations.
- Apply rate limits.
- Require HTTPS.
- Keep sensitive information out of logs.
- Review dependencies and security updates.

## Payments

- Never collect or store an M-Pesa PIN.
- Never trust a client-side payment success message.
- Verify payment callbacks server-side.
- Prevent duplicate payment processing.
- Protect provider credentials in server-side secrets.

## Infrastructure

- Restrict database network access.
- Use SSH keys and firewall rules.
- Apply operating-system updates.
- Use least-privilege service accounts.
- Keep secrets out of Git.
- Maintain encrypted backups.
- Test restoration.
- Monitor application availability and suspicious activity.

## Production release checks

- Authentication tests
- Authorization tests
- Cross-tenant isolation tests
- HTTPS verification
- Backup restoration test
- Secret scanning
- Dependency review
- Payment verification tests

No system can be guaranteed impossible to compromise.
Security requires continuous monitoring and maintenance.
