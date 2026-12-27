---
name: frontier-game-content
description: >-
  Use when adding, modifying, or rebalancing game content in Frontier Dominion (Bozkır Kağanlığı):
  new BuildingType, TroopType, ResearchType, commander templates/skill trees, inventory items,
  tasks, store packages, or live events across shared types, Prisma schema, server engine/constants,
  and web balance previews/UI.
---

# Frontier Game Content & Economy Balancing

Use this runbook whenever introducing new playable content or tuning economy/combat formulas so server authority and client previews never drift out of sync.

## 8-Step End-to-End Checklist (Buildings, Troops, Research)

1. **Shared Enum & Labels (`packages/shared`)**:
   - Add the identifier to `BUILDING_TYPES`, `TROOP_TYPES`, or `RESEARCH_TYPES` in `packages/shared/src/game.ts`.
   - Update any label maps or DTO unions in `packages/shared/src/game.ts` and `packages/shared/src/types.ts` (Zod schemas in `packages/shared/src/schemas.ts` derive automatically from the `as const` tuples, e.g., `z.enum(BUILDING_TYPES)`).
   - Rebuild the shared package immediately:
     `corepack pnpm --filter @frontier/shared build`

2. **Prisma Enum (`apps/server/prisma/schema.prisma`)**:
   - Add the exact enum member to `enum BuildingType`, `enum TroopType`, or `enum ResearchType` in `apps/server/prisma/schema.prisma`.
   - Sync the dev DB and regenerate Prisma Client:
     `cd apps/server && corepack pnpm exec prisma db push && corepack pnpm prisma:generate`

3. **Server Constants (`apps/server/src/game/constants.ts`)**:
   - `BuildingType`: populate `UPGRADE_COST_BASE`, `PRODUCTION_PER_MINUTE_PER_LEVEL`, and duration/prerequisite tables.
   - `TroopType`: populate `STARTING_TROOPS`, `TROOP_BASE_COST`, `TROOP_BASE_DURATION_SECONDS`, `TROOP_ATTACK`, `TROOP_DEFENSE`, `TROOP_SPEED`, and `TROOP_CARRY`.
   - `ResearchType`: populate `RESEARCH_BASE_COST`, `RESEARCH_BASE_DURATION_SECONDS`, and max level caps.

4. **Pure Domain Formulas (`apps/server/src/game/engine.ts`)**:
   - Wire mechanical effects into pure functions (`getProductionPerMinute`, `getUpgradeDurationMs`, `getTrainingDurationMs`, `getResearchDurationMs`, `getVisionRadius`, `getStructuralDefense`, `getHospitalHealingCapacity`, `getAttackPower`, `getDefensePower`, `resolveBattle`).
   - Keep `engine.ts` 100% pure (no Prisma, no `Date.now()`).

5. **Seed, Backfill & Progression (`apps/server/src/game/`)**:
   - Ensure new accounts and existing demo accounts receive initial rows (`Building`, `TroopGarrison`, `ResearchLevel`) in `apps/server/src/game/commands.ts` (city creation / demo backfill) and `apps/server/prisma/seed.ts`.
   - If tied to tasks or milestones, update `apps/server/src/game/progression.ts` and `apps/server/src/game/content.ts` (`COMMANDER_TEMPLATES`, `ITEM_KEYS`, `LIVE_EVENT_KEYS`).

6. **Client Balance Mirror (`apps/web/src/lib/balanceConfig.ts` & `balanceHelpers.ts`)**:
   - Mirror `UPGRADE_COST_BASE`, `PRODUCTION_PER_MINUTE_PER_LEVEL`, `TROOP_BASE_COST`, `RESEARCH_BASE_COST`, and `getBuildingMaxLevelByTownHall()` in `apps/web/src/lib/balanceConfig.ts`.
   - Verify helper calculations in `apps/web/src/lib/balanceHelpers.ts`.

7. **Turkish Copy, Icons & Pages (`apps/web/src/`)**:
   - Add Turkish display names and descriptions in `apps/web/src/lib/i18n.ts` (Bozkır Kağanlığı terminology).
   - For buildings, register an icon/badge in `apps/web/src/components/ui/buildingIcons.ts`.
   - Surface in the corresponding page (`CityPage.tsx`, `ArmyPage.tsx`, `ResearchPage.tsx`, `CommanderPage.tsx`, `MarketPage.tsx`).

8. **Verification**:
   - Add unit tests for formula edge cases in `apps/server/tests/` and `apps/web/src/lib/balanceHelpers.test.ts`.
   - Run `corepack pnpm build && corepack pnpm test`.
