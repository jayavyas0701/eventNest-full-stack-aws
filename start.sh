#!/bin/bash
# ============================================================
#  EventNest — Local Development Start Script
#  Usage: ./start.sh [docker|manual|reset]
# ============================================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

banner() {
    echo ""
    echo -e "${CYAN}🎫 ═══════════════════════════════════════${NC}"
    echo -e "${CYAN}   EventNest — Local Development          ${NC}"
    echo -e "${CYAN}═══════════════════════════════════════════${NC}"
    echo ""
}

# ─── Docker Mode ─────────────────────────────────────────

start_docker() {
    echo -e "${GREEN}▶ Starting with Docker Compose...${NC}"
    echo ""

    if ! command -v docker &> /dev/null; then
        echo -e "${RED}✗ Docker is not installed. Install it from https://docker.com${NC}"
        exit 1
    fi

    docker-compose up --build -d

    echo ""
    echo -e "${GREEN}✅ All services are running!${NC}"
    echo ""
    echo -e "  Frontend:  ${CYAN}http://localhost:5173${NC}"
    echo -e "  Backend:   ${CYAN}http://localhost:5000/api/health${NC}"
    echo -e "  Database:  ${CYAN}localhost:5432${NC} (eventnest)"
    echo ""
    echo -e "  ${YELLOW}View logs:${NC}  docker-compose logs -f"
    echo -e "  ${YELLOW}Stop:${NC}       docker-compose down"
    echo -e "  ${YELLOW}Reset DB:${NC}   ./start.sh reset"
    echo ""
    echo -e "  ${CYAN}Test Accounts (password: password123):${NC}"
    echo "    Admin:     admin@eventnest.com"
    echo "    Organizer: organizer1@eventnest.com"
    echo "    Attendee:  attendee1@eventnest.com"
}

# ─── Manual Mode ─────────────────────────────────────────

check_prereqs() {
    local missing=()

    if ! command -v python3 &> /dev/null && ! command -v python &> /dev/null; then
        missing+=("Python 3.11+")
    fi
    if ! command -v node &> /dev/null; then
        missing+=("Node.js 18+")
    fi
    if ! command -v psql &> /dev/null && ! docker ps &> /dev/null; then
        missing+=("PostgreSQL 15 (or Docker for DB)")
    fi

    if [ ${#missing[@]} -ne 0 ]; then
        echo -e "${RED}✗ Missing prerequisites: ${missing[*]}${NC}"
        echo "  Install them and try again, or use: ./start.sh docker"
        exit 1
    fi
}

# Detect python command
get_python() {
    if command -v python3 &> /dev/null; then echo "python3";
    else echo "python"; fi
}

start_manual() {
    echo -e "${GREEN}▶ Starting in manual mode...${NC}"
    echo ""
    check_prereqs

    PYTHON=$(get_python)
    PIP="$PYTHON -m pip"

    # ── 1. Database ──────────────────────────────────────
    echo -e "${YELLOW}[1/5] Database${NC}"

    if psql -U postgres -h localhost -d eventnest -c "SELECT 1" &> /dev/null; then
        echo "  ✓ PostgreSQL is running and eventnest DB exists"
    else
        echo "  Starting PostgreSQL via Docker..."
        docker run -d --name eventnest-db \
            -e POSTGRES_USER=postgres \
            -e POSTGRES_PASSWORD=postgres \
            -e POSTGRES_DB=eventnest \
            -p 5432:5432 \
            postgres:15-alpine 2>/dev/null || true

        echo "  ⏳ Waiting for PostgreSQL to be ready..."
        for i in $(seq 1 20); do
            if docker exec eventnest-db pg_isready -U postgres &> /dev/null; then
                echo "  ✓ PostgreSQL is ready"
                break
            fi
            sleep 1
        done
    fi

    # ── 2. Backend dependencies ──────────────────────────
    echo -e "${YELLOW}[2/5] Backend dependencies${NC}"
    cd backend

    if [ ! -d "venv" ]; then
        echo "  Creating virtual environment..."
        $PYTHON -m venv venv
    fi

    source venv/bin/activate 2>/dev/null || source venv/Scripts/activate 2>/dev/null
    echo "  Installing Python packages..."
    $PIP install -q -r requirements.txt

    # ── 3. Database setup ────────────────────────────────
    echo -e "${YELLOW}[3/5] Database schema & seed${NC}"

    # Copy .env if not present
    if [ ! -f ".env" ]; then
        cp .env.example .env
        echo "  ✓ Created .env from .env.example"
    fi

    echo "  Generating Prisma client..."
    prisma generate 2>/dev/null

    echo "  Pushing schema to database..."
    prisma db push --skip-generate 2>/dev/null

    # Seed only if empty
    USER_COUNT=$($PYTHON -c "
import asyncio
from prisma import Prisma
async def c():
    db=Prisma(); await db.connect()
    n=await db.user.count(); await db.disconnect()
    print(n)
asyncio.run(c())
" 2>/dev/null || echo "0")

    if [ "$USER_COUNT" = "0" ]; then
        echo "  Seeding mock data..."
        $PYTHON seed.py
    else
        echo "  ✓ Database already seeded ($USER_COUNT users)"
    fi

    # ── 4. Start Backend ─────────────────────────────────
    echo -e "${YELLOW}[4/5] Starting backend${NC}"
    $PYTHON run.py &
    BACKEND_PID=$!
    echo "  ✓ Flask running on http://localhost:5000 (PID: $BACKEND_PID)"

    cd ..

    # ── 5. Start Frontend ────────────────────────────────
    echo -e "${YELLOW}[5/5] Starting frontend${NC}"
    cd frontend

    if [ ! -d "node_modules" ]; then
        echo "  Installing npm packages..."
        npm install --silent
    fi

    echo "  ✓ Vite starting on http://localhost:5173"
    echo ""
    echo -e "${GREEN}═══════════════════════════════════════════${NC}"
    echo -e "${GREEN}  ✅ EventNest is running!${NC}"
    echo ""
    echo -e "  Frontend:  ${CYAN}http://localhost:5173${NC}"
    echo -e "  Backend:   ${CYAN}http://localhost:5000/api/health${NC}"
    echo ""
    echo -e "  ${CYAN}Test Accounts (password: password123):${NC}"
    echo "    Admin:     admin@eventnest.com"
    echo "    Organizer: organizer1@eventnest.com"
    echo "    Attendee:  attendee1@eventnest.com"
    echo ""
    echo -e "  ${YELLOW}Press Ctrl+C to stop all services${NC}"
    echo -e "${GREEN}═══════════════════════════════════════════${NC}"
    echo ""

    # Trap Ctrl+C to kill backend
    trap "echo ''; echo 'Stopping...'; kill $BACKEND_PID 2>/dev/null; exit 0" INT TERM

    npm run dev

    # Cleanup on exit
    kill $BACKEND_PID 2>/dev/null
}

# ─── Reset ───────────────────────────────────────────────

reset_db() {
    echo -e "${YELLOW}⚠ Resetting database — this deletes all data${NC}"
    read -p "Are you sure? (y/N): " confirm
    if [ "$confirm" != "y" ] && [ "$confirm" != "Y" ]; then
        echo "Cancelled."
        exit 0
    fi

    if docker ps --format '{{.Names}}' | grep -q "eventnest"; then
        echo "Removing Docker volumes..."
        docker-compose down -v
        echo "Restarting..."
        start_docker
    else
        echo "Dropping and recreating database..."
        cd backend
        source venv/bin/activate 2>/dev/null || source venv/Scripts/activate 2>/dev/null
        prisma db push --force-reset
        $(get_python) seed.py
        echo -e "${GREEN}✅ Database reset and reseeded${NC}"
    fi
}

# ─── Main ────────────────────────────────────────────────

banner

case "${1:-docker}" in
    docker)
        start_docker
        ;;
    manual)
        start_manual
        ;;
    reset)
        reset_db
        ;;
    *)
        echo "Usage: ./start.sh [docker|manual|reset]"
        echo ""
        echo "  docker  — Run everything via Docker Compose (default)"
        echo "  manual  — Run backend + frontend directly (needs Python, Node)"
        echo "  reset   — Wipe database and reseed mock data"
        exit 1
        ;;
esac
