"""Helper to run async Prisma operations within Flask's synchronous context."""
import asyncio
from prisma import Prisma


def run_async(coro):
    """Run a coroutine that already has an active Prisma client."""
    loop = asyncio.new_event_loop()
    asyncio.set_event_loop(loop)
    try:
        return loop.run_until_complete(coro)
    finally:
        try:
            pending = asyncio.all_tasks(loop)
            if pending:
                loop.run_until_complete(asyncio.gather(*pending, return_exceptions=True))
        finally:
            loop.close()


def get_db():
    """Return a helper that connects, runs a query, and disconnects cleanly."""
    return _DBProxy()


class _DBProxy:
    """
    Wraps Prisma so each query connects and disconnects in one clean loop.
    Usage is identical to before: db.user.find_unique(...) etc.
    """
    def __getattr__(self, model_name):
        return _ModelProxy(model_name)


class _ModelProxy:
    def __init__(self, model_name):
        self._model_name = model_name

    def __getattr__(self, action_name):
        model_name = self._model_name
        action = action_name

        def method(**kwargs):
            async def _run():
                db = Prisma()
                await db.connect()
                try:
                    model = getattr(db, model_name)
                    fn = getattr(model, action)
                    return await fn(**kwargs)
                finally:
                    await db.disconnect()
            return _run()

        return method