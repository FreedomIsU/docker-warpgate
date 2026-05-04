#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────
#  setup.sh — Quick Warpgate Docker setup
#  Usage: bash scripts/setup.sh
# ─────────────────────────────────────────────────────────
set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

info()  { echo -e "${GREEN}[INFO]${NC} $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*" >&2; exit 1; }

# ── Dependency checks ────────────────────────────────────
info "Checking dependencies..."

command -v docker &>/dev/null || error "Docker is not installed. See: https://docs.docker.com/get-docker/"
docker compose version &>/dev/null 2>&1 || error "Docker Compose v2 not found. See: https://docs.docker.com/compose/"

# ── Create .env ──────────────────────────────────────────
if [ ! -f .env ]; then
  info "Creating .env from .env.example..."
  cp .env.example .env
  warn "Review .env and adjust ports or log level if needed."
else
  info ".env already exists, skipping."
fi

# ── Ensure config directory exists ───────────────────────
info "Ensuring config directory exists..."
mkdir -p config

# ── Start containers ─────────────────────────────────────
info "Starting Warpgate..."
docker compose up -d

# ── Wait for readiness ───────────────────────────────────
info "Waiting for Warpgate to become ready (up to 30s)..."
RETRIES=10
until docker compose exec -T warpgate curl -fsk https://localhost:8888/api/health &>/dev/null; do
  RETRIES=$((RETRIES - 1))
  [ $RETRIES -le 0 ] && { warn "Health check timed out. Check logs: docker compose logs"; break; }
  sleep 3
done

# ── Print next steps ─────────────────────────────────────
HOST_IP=$(hostname -I 2>/dev/null | awk '{print $1}' || echo "<your-server-ip>")
HTTPS_PORT=$(grep HTTPS_PORT .env 2>/dev/null | cut -d= -f2 || echo "8888")

echo ""
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}  Warpgate is up and running!${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo "  Admin UI:  https://${HOST_IP}:${HTTPS_PORT}"
echo ""
echo "  Create your first admin user:"
echo ""
echo "    docker exec -it warpgate warpgate \\"
echo "      --config /data/warpgate.yaml \\"
echo "      create-user --username admin --role admin"
echo ""
echo "  Useful commands:"
echo "    docker compose logs -f        # stream logs"
echo "    docker compose stop           # stop containers"
echo "    docker compose down -v        # remove containers + data"
echo ""
