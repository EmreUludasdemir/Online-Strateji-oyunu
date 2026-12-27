---
name: frontier-grand-strategy
description: >-
  Use when developing or extending the Grand Strategy layer of Frontier Dominion: countries,
  provinces, province ownership/cores, terrain, diplomacy relations, wars, armies, daily world
  ticks (apps/server/src/grand/, routes/grand.ts), or political map rendering (apps/web/src/lib/politicalMap.ts).
---

# Grand Strategy Layer (Countries, Provinces, Diplomacy & Wars)

Frontier Dominion includes an expanding EU4-style grand-strategy domain alongside city-level RTS gameplay. Keep this layer clean, deterministic, and loosely coupled to city mechanics.

## Key Modules

- **Prisma Models (`apps/server/prisma/schema.prisma`)**:
  - Enums: `ProvinceTerrain` (`PLAINS`, `STEPPE`, `FOREST`, `HILLS`, `MOUNTAIN`, `COAST`), `CountryRelationKind` (`NEUTRAL`, `RIVAL`, `TRUCE`, `ALLIANCE`, `WAR`), `WarStatus` (`ACTIVE`, `ATTACKER_VICTORY`, `DEFENDER_VICTORY`, `WHITE_PEACE`).
  - Models: `Country`, `Province`, `ProvinceOwnership`, `CountryRelation`, `Army`, `War`, `WorldTick`.
- **Pure Domain Math (`apps/server/src/grand/engine.ts`)**:
  - Houses pure economy/manpower/combat tick math (`getProvinceIncome`, `getProvinceManpowerGrowth`, `getCountryIncome`, `getCountryManpowerGrowth`, `GRAND_START_DATE`).
  - **Rule**: Never import Prisma or side-effecting modules in `apps/server/src/grand/engine.ts`. All formulas must take plain input interfaces and return deterministic rounded numbers.
- **Persistence & Tick Orchestration (`apps/server/src/grand/service.ts` & `seed.ts`)**:
  - `getGrandState()`, `runWorldTick()`, `claimProvince(countryId, provinceId)`, `declareWar(attackerId, defenderId)`.
  - Uses Prisma transactions to advance `WorldTick`, update `Country.treasury` and `Country.manpower` (capped at `manpowerCap`), and mutate `CountryRelation` / `War`.
- **HTTP API (`apps/server/src/routes/grand.ts`)**:
  - Mounted under `/api/grand` (`GET /state`, `POST /tick`, `POST /countries/:id/claim`, `POST /wars/declare`) behind `requireAuth`.
- **Frontend Political Map (`apps/web/src/lib/politicalMap.ts`)**:
  - Computes territory coloring, border adjacency, and sovereignty overlays; tested in `apps/web/src/lib/politicalMap.test.ts`.

## Workflow for New Grand Strategy Mechanics

1. **Design Pure Math First**: Add pure functions + constants to `apps/server/src/grand/engine.ts` (e.g., terrain combat modifiers, stability effects on tax, war exhaustion, truce timers, siege progress) and unit-test them directly.
2. **Schema Changes**: If adding fields/tables to `schema.prisma`, sync locally with `corepack pnpm --filter @frontier/server prisma:push` and update `apps/server/src/grand/seed.ts` so initial map provinces/countries stay valid.
3. **Transactional Service**: Implement state transitions inside `prisma.$transaction` in `apps/server/src/grand/service.ts` (validate ownership, symmetric/directional `CountryRelation` consistency, active truce checks, etc.).
4. **Route & Client Wiring**: Validate inputs with Zod in `apps/server/src/routes/grand.ts`, expose typed client calls in `apps/web/src/api.ts`, and update political map helpers/tests (`apps/web/src/lib/politicalMap.ts`).
5. **Verify**: Run `corepack pnpm test` to verify both server grand-strategy tests and web `politicalMap.test.ts`.
