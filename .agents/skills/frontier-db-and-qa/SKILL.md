---
name: frontier-db-and-qa
description: >-
  Use when managing Prisma schema/migrations, seeding demo or closed-alpha users, debugging
  PostgreSQL/Redis state, running Vitest unit/integration tests, or executing Playwright E2E
  smoke suites in Frontier Dominion.
---

# Database, Prisma & QA Verification Runbook

Use this skill to manage PostgreSQL/Prisma state, run targeted or full test suites, and verify end-to-end playability.

## 1. Infrastructure & Ports

- **PostgreSQL 17**: `localhost:5433` (`frontier_dominion`, schemas: `public` for dev, `test` for Vitest via `TEST_DATABASE_URL`).
- **Redis 7**: `localhost:6379` (used when `REALTIME_ADAPTER=redis`).
- **API + WebSocket**: `http://localhost:3101` (`apps/server`).
- **Web Vite Dev Server**: `http://localhost:5173` (`apps/web`).
- Start containers: `docker compose up -d --wait postgres redis` (add `jaeger` on `:16686` / `:4318` only when testing `OTEL_ENABLED=true`).

## 2. Prisma Schema, Drift Note & Seeding

- **Current Migration Drift**: `apps/server/prisma/migrations/` lags behind `apps/server/prisma/schema.prisma` (specifically `Commander.assignedSkills` and the Grand Strategy `Country`/`Province`/`War`/`WorldTick` models).
  - For local dev DB sync, run:
    `cd apps/server && corepack pnpm exec prisma db push --skip-generate && corepack pnpm prisma:generate`
  - Before production deployment, generate a catch-up migration from `apps/server` using `prisma migrate dev --name <descriptive_name>` against a clean shadow database and verify `prisma migrate deploy` + `prisma:seed` succeeds from scratch.
- **Idempotent Demo Seed**:
  - `corepack pnpm db:seed` creates `demo_alpha`, `demo_beta`, `demo_gamma` (password: `demo12345`) and alliance `Bronze Concord [BRZ]`.
  - Closed-alpha provisioning: `corepack pnpm alpha:provision`.

## 3. Unit & Integration Tests (Vitest)

- **Full Suite**: `corepack pnpm test` (runs `@frontier/server` then `@frontier/web`).
- **Server Tests (`apps/server/tests/`)**:
  - `apps/server/tests/setupTestDb.ts` resets the `schema=test` PostgreSQL schema via `prisma db push --force-reset --skip-generate` before Vitest runs.
  - Run a single server test file:
    `cd apps/server && corepack pnpm exec tsx tests/setupTestDb.ts && corepack pnpm exec vitest run tests/<file>.test.ts`
- **Web Tests (`apps/web/src/**/*.test.ts(x)`)**:
  - Uses `jsdom` and `apps/web/src/test/testHarness.tsx`.
  - Run a single web test file:
    `cd apps/web && corepack pnpm exec vitest run src/<path>.test.tsx`

## 4. Playwright Smoke & E2E Suites (`scripts/`)

Ensure `docker compose up -d postgres redis` is running, DB is pushed/seeded, and check whether the script spawns or expects `:3101` / `:5173`:

- `corepack pnpm smoke:e2e` (`scripts/smoke_e2e_suite.mjs`): Full core gameplay loop E2E verification.
- `corepack pnpm smoke:field-command` (`scripts/smoke_field_command_suite.mjs`): World map, marches, battle windows, scouts, rallies, and field HUD checks.
- `corepack pnpm smoke:alpha-access` & `corepack pnpm smoke:alpha`: Closed-alpha login-only gate (`LAUNCH_PHASE=closed_alpha`, `REGISTRATION_MODE=login_only`) and alpha readiness suite.
- `corepack pnpm smoke:release-demo` (`scripts/smoke_release_demo.mjs`): End-to-end release demo walkthrough.

All smoke scripts rely on `scripts/smoke_support.mjs`, browser console/network error capture, and `window.render_game_to_text()` in `GameLayout.tsx`.
