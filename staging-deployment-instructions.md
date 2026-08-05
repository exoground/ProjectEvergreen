# Evergreen staging deployment instructions

Use a dedicated staging Supabase project only. Do not configure production credentials, customer data, public posting, or outbound communications.

1. Start Docker Desktop and install the Supabase CLI.
2. From a clean checkout, run `supabase db reset` against an empty local database. All migrations `0001`–`0016` must apply without manual edits.
3. Link only the staging project and run `supabase db push`.
4. Run every repository test, including the quality gate and all four business simulations.
5. Execute live RLS tests under each agent role, proving expected denials as well as expected access.
6. Import workflow contracts as inactive. Do not configure third-party credentials.
7. Send synthetic events only to validate the `all`, `marketing_publishing`, and `customer_communications` kill-switch scopes.
8. Record migration output, RLS-denial evidence, and synthetic-event results before considering activation.

Do not enable a workflow until all staging checks pass.
