"""Read Mitthu's persisted foreground events with clipped calendar boundaries."""

from collections import defaultdict
from datetime import datetime
import sqlite3

from memory import redact_urls

COVERAGE = (
    "Saved foreground segments only. The current segment may not be saved yet. "
    "Active seconds describe foreground activity, not attention or productivity. "
    "Idle time reflects saved idle segments; gaps may also mean tracking was paused or unavailable."
)
PRIVATE_TITLE_MARKERS = ("private browsing", "incognito", "(private)")
DEFAULT_EXCLUDED_APPS = {"1password", "1password 7", "keychain access", "passwords", "bitwarden", "keepassxc"}


def _bounds(start: datetime, end: datetime) -> tuple[float, float]:
    if start.utcoffset() is None or end.utcoffset() is None:
        raise ValueError("Activity period boundaries must include a timezone.")
    left, right = start.timestamp(), end.timestamp()
    if left >= right:
        raise ValueError("Activity period end must follow the start.")
    return left, right


def _time(epoch: float | None, start: datetime) -> str | None:
    if epoch is None:
        return None
    return datetime.fromtimestamp(epoch, tz=start.tzinfo).isoformat()


def _ranked(totals: dict[str, float], key: str) -> list[dict[str, str | float]]:
    return [
        {key: name, "seconds": round(seconds, 3)}
        for name, seconds in sorted(totals.items(), key=lambda item: (-item[1], item[0]))
    ]


def summarize(connection: sqlite3.Connection, start: datetime, end: datetime) -> dict:
    """Sum saved half-open event overlaps and report top apps and stored categories."""
    left, right = _bounds(start, end)
    rows = connection.execute(
        """
        SELECT COALESCE(is_idle, 0) = 1 AS idle,
               COALESCE(NULLIF(app, ''), 'Unknown') AS app_name,
               COALESCE(NULLIF(category, ''), 'Uncategorized') AS category_name,
               SUM(MIN(ts_end, :right) - MAX(ts_start, :left)) AS seconds,
               COUNT(*) AS event_count,
               MIN(ts_start) AS first_start,
               MAX(ts_end) AS last_end
        FROM events
        WHERE ts_start < :right AND ts_end > :left AND ts_end > ts_start
        GROUP BY idle, app_name, category_name
        """,
        {"left": left, "right": right},
    )
    by_app: dict[str, float] = defaultdict(float)
    by_category: dict[str, float] = defaultdict(float)
    idle_seconds = 0.0
    event_count = 0
    first_start = None
    last_end = None
    for row in rows:
        event_count += row["event_count"]
        first_start = row["first_start"] if first_start is None else min(first_start, row["first_start"])
        last_end = row["last_end"] if last_end is None else max(last_end, row["last_end"])
        if row["idle"]:
            idle_seconds += row["seconds"]
        else:
            by_app[row["app_name"]] += row["seconds"]
            by_category[row["category_name"]] += row["seconds"]

    return {
        "start": start.isoformat(),
        "end_exclusive": end.isoformat(),
        "active_seconds": round(sum(by_app.values()), 3),
        "idle_seconds": round(idle_seconds, 3),
        "event_count": event_count,
        "first_event_start": _time(first_start, start),
        "last_event_end": _time(last_end, start),
        "first_recorded_at_in_period": _time(max(first_start, left), start) if first_start is not None else None,
        "last_recorded_at_in_period": _time(min(last_end, right), start) if last_end is not None else None,
        "by_category": _ranked(by_category, "category"),
        "top_apps": _ranked(by_app, "app")[:12],
        "coverage": COVERAGE,
    }


def _excluded_title_apps(connection: sqlite3.Connection) -> set[str]:
    # Tracker can retain foreground titles even for apps excluded from text capture.
    row = connection.execute("SELECT value FROM settings WHERE key = 'excluded_apps'").fetchone()
    apps = row[0] if row is not None else None
    configured = {app.strip().casefold() for app in (apps or "").splitlines() if app.strip()}
    return DEFAULT_EXCLUDED_APPS | configured


def latest(
    connection: sqlite3.Connection,
    start: datetime,
    end: datetime,
    limit: int = 10,
    offset: int = 0,
    include_titles: bool = False,
) -> dict:
    """Return the latest saved foreground segments intersecting the requested period."""
    left, right = _bounds(start, end)
    if isinstance(limit, bool) or not isinstance(limit, int) or not 1 <= limit <= 50:
        raise ValueError("Activity limit must be an integer from 1 through 50.")
    if isinstance(offset, bool) or not isinstance(offset, int) or not 0 <= offset <= 1_000_000:
        raise ValueError("Activity offset must be an integer from 0 through 1,000,000.")
    excluded_apps = _excluded_title_apps(connection) if include_titles else set()
    title_column = "title" if include_titles else "NULL AS title"
    rows = connection.execute(
        f"""
        SELECT id, ts_start, ts_end, app, category, is_idle, {title_column}
        FROM events
        WHERE ts_start < :right AND ts_end > :left AND ts_end > ts_start
        ORDER BY ts_end DESC, ts_start DESC, id DESC
        LIMIT :fetch OFFSET :offset
        """,
        {"left": left, "right": right, "fetch": limit + 1, "offset": offset},
    ).fetchall()

    items = []
    for row in rows[:limit]:
        clipped_start = max(row["ts_start"], left)
        clipped_end = min(row["ts_end"], right)
        idle = row["is_idle"] == 1
        app = "Idle" if idle else row["app"] or "Unknown"
        item = {
            "event_id": row["id"],
            "start": _time(clipped_start, start),
            "end": _time(clipped_end, start),
            "seconds": round(clipped_end - clipped_start, 3),
            "app": app,
            "category": "Idle" if idle else row["category"] or "Uncategorized",
            "is_idle": idle,
        }
        title = row["title"] or ""
        if (
            include_titles and title and not idle and app.casefold() not in excluded_apps
            and not any(marker in title.casefold() for marker in PRIVATE_TITLE_MARKERS)
        ):
            item["title"] = redact_urls(title)[:280]
        items.append(item)

    return {
        "start": start.isoformat(),
        "end_exclusive": end.isoformat(),
        "items": items,
        "next_offset": offset + limit if len(rows) > limit else None,
        "coverage": COVERAGE,
    }
