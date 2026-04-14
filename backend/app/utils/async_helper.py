"""Helper to run async Prisma operations within Flask's synchronous context."""
import asyncio
from prisma import Prisma

_db = None
_loop = None


def get_db() -> Prisma:
    """Get or create the Prisma client, connected and ready."""
    global _db, _loop

    if _loop is None or _loop.is_closed():
        _loop = asyncio.new_event_loop()

    if _db is None:
        _db = Prisma()

    if not _db.is_connected():
        _loop.run_until_complete(_db.connect())

    return _db


def run_async(coro):
    """Run an async coroutine in the dedicated event loop."""
    global _loop
    if _loop is None or _loop.is_closed():
        _loop = asyncio.new_event_loop()
    return _loop.run_until_complete(coro)
