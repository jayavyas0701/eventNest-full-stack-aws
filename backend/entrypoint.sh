#!/bin/bash
set -e

# Load environment variables from .env if it exists
if [ -f /app/.env ]; then
    export $(grep -v '^#' /app/.env | xargs)
fi

echo "================================================"
echo "  EventNest Backend — Starting up"
echo "================================================"

# 1. Wait for PostgreSQL to be truly ready (not just accepting connections)
echo "⏳ Waiting for database..."
for i in $(seq 1 30); do
    if python -c "
import asyncio, sys
from prisma import Prisma
async def check():
    db = Prisma()
    try:
        await db.connect()
        await db.disconnect()
        return True
    except:
        return False
sys.exit(0 if asyncio.run(check()) else 1)
" 2>/dev/null; then
        echo "✅ Database is ready"
        break
    fi
    echo "   Attempt $i/30 — retrying in 2s..."
    sleep 2
done

# 2. Generate Prisma client (needed if volume mount overwrites build artifacts)
echo "🔧 Generating Prisma client..."
prisma generate

# 3. Push schema to database
echo "📐 Pushing schema to database..."
prisma db push --skip-generate

# 4. Seed only if the database is empty (check if any users exist)
NEEDS_SEED=$(python -c "
import asyncio
from prisma import Prisma
async def check():
    db = Prisma()
    await db.connect()
    count = await db.user.count()
    await db.disconnect()
    print('no' if count > 0 else 'yes')
asyncio.run(check())
" 2>/dev/null || echo "yes")

if [ "$NEEDS_SEED" = "yes" ]; then
    echo "🌱 Seeding database with mock data..."
    python seed.py
else
    echo "📦 Database already has data — skipping seed"
fi

# 5. Start the server
echo ""
echo "🚀 Starting Flask on port 5000..."
echo "================================================"

exec gunicorn \
    --bind 0.0.0.0:5000 \
    --workers "${GUNICORN_WORKERS:-2}" \
    --reload \
    --access-logfile - \
    --error-logfile - \
    run:app
