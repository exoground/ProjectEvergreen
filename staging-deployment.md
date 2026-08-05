# Evergreen staging deployment runbook

Do not use production credentials or production customer data for this runbook.

## Prerequisites

- A dedicated Supabase staging project.
- Docker Desktop running, with a local Postgres/Supabase test runtime available.
- Supabase CLI installed and authenticated to the staging project.
- Node.js available on `PATH`; if not, set `NODE_BIN` to the Node executable for shell-based tests.
- Empty staging environment variables for the dashboard only: `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY`. Do not add third-party publishing, SMS, payment, or model credentials.

## Apply and verify

1. From a clean checkout, run `supabase db reset` against a local empty database. This must apply migrations `0001` through `0016` without manual SQL edits.
2. Run `supabase db push` against the dedicated staging project.
3. Run the repository tests:

   ```sh
   pnpm test:foundation
   pnpm test:ceo
   pnpm test:sales-schema
   pnpm test:operations-schema
   pnpm test:customer-success
   pnpm test:marketing
   pnpm test:agent-quality
   pnpm test:simulation:storm
   pnpm test:simulation:high-value-lead
   pnpm test:simulation:angry-customer
   pnpm test:simulation:ai-failure
   ```

4. Run RLS integration tests against staging for every named agent role. Verify denied cross-domain queries explicitly, not only allowed reads.
5. Import workflow contracts as inactive. Keep every workflow inactive and do not configure external credentials.
6. Test the `all`, `marketing_publishing`, and `customer_communications` kill-switch scopes with synthetic events only. Confirm each affected workflow exits before preparation or sending.
7. Capture migration output, test output, role-denial evidence, and synthetic-event evidence in the staging release record.

## Release gate

Do not enable any workflow, public posting, customer communication, or production credential until migration, RLS, kill-switch, and Governance-pause checks have all passed on staging.
