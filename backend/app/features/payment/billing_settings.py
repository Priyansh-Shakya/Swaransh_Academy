from datetime import date

from fastapi import HTTPException

BILLING_START_DATE_QUERY = """
SELECT value FROM public.config WHERE key = 'billing_start_date'
"""


async def get_billing_start_date(db) -> date:
    value = await db.fetchval(BILLING_START_DATE_QUERY)
    if value is None:
        raise HTTPException(500, "Billing start date is not configured.")
    try:
        return date.fromisoformat(value)
    except ValueError as exc:
        raise HTTPException(500, "Configured billing start date is invalid.") from exc


async def set_billing_start_date(db, start_date: date) -> date:
    await db.execute(
        """
        INSERT INTO public.config (key, value)
        VALUES ('billing_start_date', $1)
        ON CONFLICT (key) DO UPDATE SET value = EXCLUDED.value
        """,
        start_date.isoformat(),
    )
    return start_date
