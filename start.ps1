# ============================================================
#  EventNest — Local Development Start Script (Windows)
#  Usage: .\start.ps1 [docker|manual|reset]
# ============================================================

param([string]$Mode = "docker")

function Write-Banner {
    Write-Host ""
    Write-Host "  EventNest — Local Development" -ForegroundColor Cyan
    Write-Host "  =============================" -ForegroundColor Cyan
    Write-Host ""
}

function Start-Docker {
    Write-Host "Starting with Docker Compose..." -ForegroundColor Green

    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
        Write-Host "Docker is not installed. Get it from https://docker.com" -ForegroundColor Red
        exit 1
    }

    docker-compose up --build -d

    Write-Host ""
    Write-Host "All services are running!" -ForegroundColor Green
    Write-Host "  Frontend:  http://localhost:5173" -ForegroundColor Cyan
    Write-Host "  Backend:   http://localhost:5000/api/health" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  View logs:  docker-compose logs -f" -ForegroundColor Yellow
    Write-Host "  Stop:       docker-compose down" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  Test Accounts (password: password123):"
    Write-Host "    Admin:     admin@eventnest.com"
    Write-Host "    Organizer: organizer1@eventnest.com"
    Write-Host "    Attendee:  attendee1@eventnest.com"
}

function Start-Manual {
    Write-Host "Starting in manual mode..." -ForegroundColor Green

    # 1. Database
    Write-Host "[1/5] Database" -ForegroundColor Yellow
    $dbRunning = docker ps --filter "name=eventnest-db" --format "{{.Names}}" 2>$null
    if (-not $dbRunning) {
        Write-Host "  Starting PostgreSQL via Docker..."
        docker run -d --name eventnest-db `
            -e POSTGRES_USER=postgres `
            -e POSTGRES_PASSWORD=postgres `
            -e POSTGRES_DB=eventnest `
            -p 5432:5432 `
            postgres:15-alpine 2>$null

        Write-Host "  Waiting for PostgreSQL..."
        Start-Sleep -Seconds 5
    }
    Write-Host "  PostgreSQL is ready" -ForegroundColor Green

    # 2. Backend
    Write-Host "[2/5] Backend dependencies" -ForegroundColor Yellow
    Push-Location backend

    if (-not (Test-Path "venv")) {
        python -m venv venv
    }
    & .\venv\Scripts\Activate.ps1
    pip install -q -r requirements.txt

    # 3. DB setup
    Write-Host "[3/5] Database schema" -ForegroundColor Yellow
    if (-not (Test-Path ".env")) { Copy-Item .env.example .env }
    prisma generate 2>$null
    prisma db push --skip-generate 2>$null

    $userCount = python -c "
import asyncio
from prisma import Prisma
async def c():
    db=Prisma(); await db.connect()
    n=await db.user.count(); await db.disconnect()
    print(n)
asyncio.run(c())
" 2>$null

    if ($userCount -eq "0" -or -not $userCount) {
        Write-Host "  Seeding mock data..."
        python seed.py
    } else {
        Write-Host "  Database already seeded ($userCount users)"
    }

    # 4. Start backend in background
    Write-Host "[4/5] Starting backend" -ForegroundColor Yellow
    $backendJob = Start-Job -ScriptBlock {
        Set-Location $using:PWD
        & .\venv\Scripts\Activate.ps1
        python run.py
    }
    Write-Host "  Flask running on http://localhost:5000"
    Pop-Location

    # 5. Frontend
    Write-Host "[5/5] Starting frontend" -ForegroundColor Yellow
    Push-Location frontend
    if (-not (Test-Path "node_modules")) { npm install --silent }

    Write-Host ""
    Write-Host "  EventNest is running!" -ForegroundColor Green
    Write-Host "  Frontend:  http://localhost:5173" -ForegroundColor Cyan
    Write-Host "  Backend:   http://localhost:5000/api/health" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  Press Ctrl+C to stop" -ForegroundColor Yellow

    try { npm run dev }
    finally {
        Stop-Job $backendJob -ErrorAction SilentlyContinue
        Remove-Job $backendJob -ErrorAction SilentlyContinue
        Pop-Location
    }
}

# ─── Main ────────────────────────────────────────────────
Write-Banner

switch ($Mode) {
    "docker"  { Start-Docker }
    "manual"  { Start-Manual }
    "reset"   {
        Write-Host "Resetting database..." -ForegroundColor Yellow
        docker-compose down -v
        Start-Docker
    }
    default   {
        Write-Host "Usage: .\start.ps1 [docker|manual|reset]"
    }
}
