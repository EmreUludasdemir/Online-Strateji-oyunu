# Frontier Dominion (Bozkır Kağanlığı) — Agent Kuralları

Bu depo, sunucu-otoriter (server-authoritative) bir çevrimiçi strateji oyunu monoreposudur (`pnpm` workspace, Node.js 24+).

## Mimari ve Paketler

- `packages/shared` (`@frontier/shared`): Sabitler (`src/game.ts`), DTO tipleri (`src/types.ts`) ve Zod doğrulama şemaları (`src/schemas.ts`). **Burada değişiklik yaptıktan sonra mutlaka `corepack pnpm --filter @frontier/shared build` çalıştırın.**
- `apps/server` (`@frontier/server`): Express 5 REST API + `ws` gerçek zamanlı bildirimler (`port 3101`), Prisma 6 + PostgreSQL (`port 5433`), Redis (`port 6379`).
  - Şehir/Oba katmanı: `src/game/` (`constants.ts`, `content.ts`, `engine.ts`, `reconcile.ts`, `commands.ts`, `queries.ts`, `service.ts`, `events.ts`, `world.ts`, `progression.ts`).
  - Grand Strategy katmanı (ülke, eyalet, savaş, günlük tick): `src/grand/` (`engine.ts`, `service.ts`, `seed.ts`) ve `src/routes/grand.ts`.
- `apps/web` (`@frontier/web`): React 19, Vite 7 (`port 5173`), TanStack Query v5, Phaser 3 (`WorldMap.tsx`, `phaserRuntime.ts`), CSS Modules (`*.module.css` + `src/styles/tokens.css`).

## Değişmez Kurallar (Invariants)

1. **Sunucu Otoritesi ve Denge Senkronu**:
   - Kaynak üretimi, bina/asker/araştırma kuyrukları, yürüyüş (march) süreleri ve savaş çözümü yalnızca sunucuda hesaplanır (`apps/server/src/game/engine.ts` + `reconcile.ts`).
   - Maliyet veya üretim katsayıları güncellendiğinde `apps/server/src/game/constants.ts` ile istemci önizleme dosyası `apps/web/src/lib/balanceConfig.ts` **birebir senkron** tutulmalıdır.
2. **Saf Oyun Matematiği**:
   - `apps/server/src/game/engine.ts` ve `apps/server/src/grand/engine.ts` saf (pure) ve deterministik kalmalıdır; bu dosyalara Prisma, I/O veya `Date.now()` bağımlılığı eklemeyin (zamanı parametre olarak geçin).
3. **Arayüz Dili ve Tasarım Referansları**:
   - Kullanıcıya görünen oyun terimleri `apps/web/src/lib/i18n.ts` içindeki **Bozkır Kağanlığı** Türkçe sözlüğünü takip eder (*Oba*, *Harita*, *Akın*, *Toy*, *Ulak*, *Pazar*, *Başbuğlar*, *Odun/Taş/Erzak/Altın*).
   - Yeni ekran veya bileşen tasarlarken kök dizindeki `Tasarımlar/` klasöründeki referans ekranları ve `apps/web/src/components/ui/` primitiflerini kullanın.
4. **Oyun Doğrulama Kancaları**:
   - `apps/web/src/components/GameLayout.tsx` içindeki `window.render_game_to_text()` ve `window.advanceTime(ms)` kancalarını bozmayın veya kaldırmayın; Playwright smoke süitleri (`scripts/smoke_*.mjs`) bunlara bağımlıdır.
5. **Veritabanı ve Test Güvenliği**:
   - `apps/server/prisma/migrations` şu an `schema.prisma` gerisindedir (`Country`, `Province`, `War` tabloları ve `Commander.assignedSkills`). Yeni migration üretilene kadar yerel geliştirme veritabanını `corepack pnpm --filter @frontier/server prisma:push` ile senkronize edin.
   - `.env` dosyalarını ve gizli anahtarları asla versiyon kontrolüne eklemeyin. Demo hesaplar: `demo_alpha`, `demo_beta`, `demo_gamma` (şifre: `demo12345`).

## Temel Komutlar

- Bağımlılıklar & Ortam: `bash scripts/env-setup.sh` (veya `docker compose up -d postgres redis`)
- Geliştirme Sunucuları: `corepack pnpm dev` (Web: `http://localhost:5173`, API: `http://localhost:3101`)
- Derleme: `corepack pnpm build`
- Birim & Entegrasyon Testleri: `corepack pnpm test`
- E2E Smoke Testleri: `corepack pnpm smoke:e2e`, `corepack pnpm smoke:field-command`, `corepack pnpm smoke:alpha`
