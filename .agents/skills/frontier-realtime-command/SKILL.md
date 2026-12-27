---
name: frontier-realtime-command
description: >-
  Use when implementing or debugging server-authoritative game actions, REST endpoints,
  Prisma state transactions, city/world reconciliation, WebSocket notifications, or React Query
  mutations in Frontier Dominion (apps/server/src/routes, game/commands.ts, reconcile.ts, events.ts, apps/web/src/api.ts).
---

# Server-Authoritative Commands & Realtime Sync

Every state-changing player action in Frontier Dominion follows a strict authoritative pipeline: validate -> reconcile lazy timers -> execute transactional mutation -> emit WebSocket invalidations -> refresh React Query caches.

## Implementing a New Command End-to-End

1. **Contract & Validation (`packages/shared`)**:
   - Define request/response DTOs in `packages/shared/src/types.ts`.
   - Add a Zod request schema in `packages/shared/src/schemas.ts`.
   - If introducing a new WebSocket event, add the event literal to `SOCKET_EVENT_TYPES` in `packages/shared/src/game.ts` and `SocketEnvelope` union in `packages/shared/src/types.ts`.
   - Build shared types: `corepack pnpm --filter @frontier/shared build`.

2. **Reconcile Before Mutating (`apps/server/src/game/reconcile.ts` & `commands.ts`)**:
   - Inside a `prisma.$transaction`, always reconcile pending resource growth and completed timers (`syncCityStateTx` / `reconcileWorld`) **before** checking resource/troop affordability or queue availability.
   - Use `HttpError` (from `apps/server/src/lib/http.ts`) with explicit status codes (`400`, `403`, `404`, `409`) for domain rule rejections (e.g., active queue busy, insufficient resources, peace shield active).
   - For retriable or store/critical mutations, support `IdempotencyKey` where applicable.

3. **Service Facade & Event Emission (`apps/server/src/game/service.ts` & `events.ts`)**:
   - Expose the command through `apps/server/src/game/service.ts`.
   - Emit targeted WebSocket notifications **after** the DB transaction commits using helpers in `apps/server/src/game/events.ts` (`emitCityUpdated`, `emitMarchCreated`, `emitMarchUpdated`, `emitAllianceUpdated`, `emitMapUpdated`, `emitReportCreated`, etc.). Prefer `notifyUsers(affectedUserIds, ...)` over global `broadcast(...)` unless public map state changed.

4. **Express Route & Rate Limiting (`apps/server/src/routes/`)**:
   - Register the endpoint in `apps/server/src/routes/game.ts` (or `alliance.ts`, `store.ts`).
   - Guard state mutations with `requireAuth` and `mutationRateLimit` (`createRateLimit` configured via `COMMAND_RATE_LIMIT_MAX`).
   - Parse params/body with `parseOrThrow(schema, request.body)`.

5. **Web API Client & Socket Invalidation (`apps/web/src/`)**:
   - Add a typed fetch wrapper in `apps/web/src/api.ts`.
   - Wire `useMutation` in the React page/component and invalidate relevant TanStack Query keys.
   - Ensure `apps/web/src/lib/socketEvents.ts` maps any new `SocketEnvelope["type"]` to the matching query invalidations (and add a case in `apps/web/src/lib/socketEvents.test.ts`).

6. **Verification**:
   - Write an integration test using `supertest` against `app` in `apps/server/tests/`.
   - Run `corepack pnpm --filter @frontier/server test` and `corepack pnpm --filter @frontier/web test`.
