#!/usr/bin/env bash
# Idempotent, non-interactive environment setup for remote/cloud dev VMs.
# Installs Node 24 (if missing), dependencies, starts Postgres + Redis,
# syncs the Prisma schema and seeds demo data. Run from the repo root.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

# --- Node.js 24+ (README requirement) -------------------------------------
NODE_DIR="$HOME/.local/node24"
[ -x "$NODE_DIR/bin/node" ] && export PATH="$NODE_DIR/bin:$PATH"
node_major() { local v; v=$(node -v 2>/dev/null | sed -E 's/^v([0-9]+).*/\1/'); echo "${v:-0}"; }
if [ "$(node_major)" -lt 24 ]; then
  if [ ! -x "$NODE_DIR/bin/node" ]; then
    V=$(curl -fsSL https://nodejs.org/dist/index.json | jq -r '[.[]|select(.version|startswith("v24."))][0].version')
    tmp=$(mktemp -d)
    curl -fsSL "https://nodejs.org/dist/$V/node-$V-linux-x64.tar.xz" -o "$tmp/node.tar.xz"
    mkdir -p "$NODE_DIR"
    tar -xJf "$tmp/node.tar.xz" -C "$NODE_DIR" --strip-components=1
    rm -rf "$tmp"
  fi
  export PATH="$NODE_DIR/bin:$PATH"
fi
sed -i '/case \$- in/,/esac/d' ~/.bashrc 2>/dev/null || true
if [ -x "$NODE_DIR/bin/node" ]; then
  L='export PATH="$HOME/.local/node24/bin:$PATH"'
  grep -qxF "$L" ~/.bashrc 2>/dev/null || echo "$L" >> ~/.bashrc
fi
export COREPACK_ENABLE_DOWNLOAD_PROMPT=0
grep -qxF 'export COREPACK_ENABLE_DOWNLOAD_PROMPT=0' ~/.bashrc 2>/dev/null || echo 'export COREPACK_ENABLE_DOWNLOAD_PROMPT=0' >> ~/.bashrc
corepack enable --install-directory "$(dirname "$(command -v node)")" 2>/dev/null || corepack enable || true

# --- Env file & dependencies -----------------------------------------------
[ -f apps/server/.env ] || cp .env.example apps/server/.env
corepack pnpm install --frozen-lockfile

# --- Databases (Postgres :5433, Redis :6379) -------------------------------
docker compose up -d --wait postgres redis

# --- Schema & seed ---------------------------------------------------------
# NOTE: prisma/migrations currently lags schema.prisma (e.g. Country/Province
# tables, Commander.assignedSkills), so `db push` is used to sync the dev DB,
# matching what tests/setupTestDb.ts does.
(
  cd apps/server
  corepack pnpm exec prisma db push --skip-generate --accept-data-loss
  corepack pnpm prisma:seed
)

# Shared package must be built for the server/web dev servers to resolve it.
corepack pnpm --filter @frontier/shared build
