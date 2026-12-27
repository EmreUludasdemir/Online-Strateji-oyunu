---
name: frontier-map-and-ui
description: >-
  Use when building or styling frontend pages, HUD components, CSS Modules, themes, or the Phaser 3
  world map in Frontier Dominion (apps/web/src/components/WorldMap.tsx, phaserRuntime.ts, pages/*,
  styles/tokens.css, lib/i18n.ts, and Tasarımlar/ design mockups).
---

# Phaser 3 World Map & Bozkır Kağanlığı UI Development

Use this skill whenever working on the React 19 + Phaser 3 client (`apps/web`).

## 1. Design System & References (`Tasarımlar/`)

- Check the root `Tasarımlar/` directory before creating or restyling screens. It contains visual mockups/references for:
  - `Şehir Dashboard` (`DashboardPage.tsx`, `CityPage.tsx`)
  - `Global Map (Dünya Haritası)` (`MapPage.tsx`, `WorldMap.tsx`)
  - `Commander Profile (Komutan Profili)` (`CommanderPage.tsx`, `CommanderSkillTree.tsx`)
  - `Grand Alliance (Büyük İttifak) ekranını` (`AlliancePage.tsx`, `AllianceRolesPage.tsx`)
  - `War Council (Savaş Konseyi)` (`ReportsPage.tsx`, `ArmyPage.tsx`, `BattleWindowPanel.tsx`)
  - `Imperial Research`, `Imperial Market`, `Imperial Leaderboard`, `mperial Message Center`
- **Design Tokens & Themes**: Use CSS variables from `apps/web/src/styles/tokens.css` and `global.css` via CSS Modules (`*.module.css`). Every surface must remain legible across all three themes managed by `ThemeProvider.tsx`: **day**, **night**, and **high-contrast**, plus mobile viewports (`390px` width with `MobileBottomNav.tsx` and `BottomSheet.tsx`).
- **UI Primitives**: Reuse `apps/web/src/components/ui/` (`CommandSurface`, `SectionCard`, `PageHero`, `PageNotice`, `ResourcePill`, `TimerChip`, `Badge`, `Button`, `IconButton`, `BottomSheet`, `InboxDrawer`, `ToastStack`, `Tooltip`, `EmptyState`).
- **Terminology (`apps/web/src/lib/i18n.ts`)**: Keep player-facing copy consistent with the **Bozkır Kağanlığı** Turkish lexicon (*Oba*, *Harita*, *Akın*, *Toy*, *Ulak*, *Pazar*, *Başbuğlar*, *Buyruk Zinciri*, *Sefer Kolları*, *Odun*, *Taş*, *Erzak*, *Altın*).

## 2. Phaser 3 World Map Architecture

- **Files**:
  - `apps/web/src/components/WorldMap.tsx` & `WorldMap.module.css`: React wrapper, camera/filter controls, tile selection, march trajectories, scout trails, and report balloons.
  - `apps/web/src/components/phaserRuntime.ts`: Phaser scene lifecycle and WebGL/Canvas rendering bridge (aliased via `emptyModule.ts` in Vitest jsdom runs where needed).
  - `apps/web/src/components/worldMapData.ts`, `worldMapShared.ts`, `worldRegions.ts`, `kingdomMap.ts`: Chunked `64x64` logical grid transformation, fog-of-war states (`VISIBLE`, `DISCOVERED`, `HIDDEN`), POIs (`BARBARIAN_CAMP`, `RESOURCE_NODE`), and region boundaries.
- **Performance & Leaks**:
  - Clean up Phaser game/scene instances, resize observers, and pointer listeners on unmount.
  - Query world chunks via `/api/game/world/chunk?centerX=&centerY=&radius=` rather than loading all `64x64` tiles blindly.

## 3. Mandatory Browser Validation Hooks

- `apps/web/src/components/GameLayout.tsx` exposes `window.render_game_to_text()` (JSON snapshot of HUD, route, city resources, queues, map selection, active marches) and `window.advanceTime(ms)`.
- Whenever you add critical HUD or map state, keep `render_game_to_text()` accurate and never break its JSON structure.
- Verify UI changes both with `corepack pnpm --filter @frontier/web test` and visually in headless Chrome (via the `frontier-playwright` MCP server or `corepack pnpm smoke:field-command`).
