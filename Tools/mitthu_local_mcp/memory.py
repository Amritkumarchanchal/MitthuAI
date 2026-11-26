"""Read Mitthu's captured text and detected media without remote embeddings."""

from datetime import datetime
from html import unescape
import re
import sqlite3
import unicodedata

EXCERPT_LIMIT = 500
CAPTURE_LIMIT = 2400
WORD = re.compile(r"[^\W_]+", flags=re.UNICODE)
URL = re.compile(
    r"(?:\b(?:https?|ftp|file)://[^\s<>\x22\x27\x60]+"
    r"|\b(?:https?|ftp|file)%3a%2f%2f[^\s<>\x22\x27\x60]+"
    r"|\b(?:mailto|tel):[^\s<>\x22\x27\x60]+"
    r"|(?<![\w@])\bwww\.[^\s<>\x22\x27\x60]+"
    r"|(?<![\w@])\b(?:[a-z0-9-]+\.)+[a-z]{2,24}(?::\d{1,5})?[/#?][^\s<>\x22\x27\x60]*"
    r"|(?<![\w@])\b(?:[a-z0-9-]+\.)+(?:com|org|net|edu|gov|co|in|io|ai|dev|app)\b"
    r"(?![\w.-]))",
    flags=re.IGNORECASE,
)
URL_PARAMETER = re.compile(
    r"(?<![\w-])(?:access[_-]?token|refresh[_-]?token|oauth[_-]?token|api[_-]?key|"
    r"token|session[_-]?id|signature)\s*=\s*(?:\x22[^\x22]*\x22|\x27[^\x27]*\x27|[^\s&#<>\x60]+)",
    flags=re.IGNORECASE,
)


def redact_urls(text: str) -> str:
    """Remove common URL forms and obvious URL credential parameters."""
    text = unescape(text).replace("\\/", "/")
    text = URL.sub("[link omitted]", text)
    return URL_PARAMETER.sub("[link parameter omitted]", text)


def _clip(text: str, limit: int) -> str:
    return text if len(text) <= limit else text[:limit - 1].rstrip() + "…"


def _timestamp(value: float, zone=None) -> str:
    return datetime.fromtimestamp(value, tz=zone).astimezone(zone).isoformat(timespec="seconds")


def _bounds(start: datetime, end: datetime) -> tuple[float, float]:
    if start.utcoffset() is None or end.utcoffset() is None:
        raise ValueError("Use timezone-aware start and end times.")
    start_ts, end_ts = start.timestamp(), end.timestamp()
    if start_ts >= end_ts:
        raise ValueError("Start must precede end.")
    return start_ts, end_ts


def _limit(value: int, maximum: int) -> int:
    if type(value) is not int or not 1 <= value <= maximum:
        raise ValueError(f"Limit must be from 1 to {maximum}.")
    return value


def _terms(query: str) -> list[str]:
    # Re-tokenize the user input instead of passing FTS operators through.
    # Quote every term as a literal, and bind the complete expression in SQL.
    normalized = unicodedata.normalize("NFKC", query[:1000]).casefold()
    return list(dict.fromkeys(word for word in WORD.findall(normalized) if len(word) <= 64))[:8]


def _excerpt(text: str, terms: list[str]) -> tuple[str, bool]:
    text = " ".join(redact_urls(text).split())
    if len(text) <= EXCERPT_LIMIT:
        return text, False
    matches = set(terms)
    first_match = next(
        (item.start() for item in WORD.finditer(text) if item.group().casefold() in matches), 0
    )
    start = min(max(0, first_match - 120), len(text) - EXCERPT_LIMIT)
    if start:
        boundary = text.rfind(" ", 0, start)
        if boundary >= start - 40 and boundary >= 0:
            start = boundary + 1
    prefix = "…" if start else ""
    return prefix + _clip(text[start:], EXCERPT_LIMIT - len(prefix)), True


def _capture_meta(row: sqlite3.Row, include_titles: bool, zone=None) -> dict:
    output = {
        "capture_id": row["id"],
        "captured_at": _timestamp(row["ts"], zone),
        "app": _clip(redact_urls(row["app"] or ""), 100),
    }
    if include_titles:
        output["title"] = _clip(redact_urls(row["title"] or ""), 180)
    return output


def search(
    connection: sqlite3.Connection,
    query: str,
    start: datetime,
    end: datetime,
    limit: int = 6,
    include_titles: bool = False,
) -> dict:
    """Search the local FTS index within a half-open time range."""
    limit = _limit(limit, 20)
    start_ts, end_ts = _bounds(start, end)
    terms = _terms(query)
    if not terms:
        raise ValueError("Enter at least one word to search for.")
    literals = [f'"{term}"' for term in terms]
    columns = "c.id, c.ts, c.app, c.text"
    if include_titles:
        columns += ", c.title"
    sql = f"""
        SELECT {columns}
        FROM chunks_fts JOIN chunks c ON c.id = chunks_fts.rowid
        WHERE chunks_fts MATCH ? AND c.ts >= ? AND c.ts < ?
        ORDER BY bm25(chunks_fts), c.ts DESC, c.id DESC
        LIMIT ?
    """
    try:
        rows = connection.execute(sql, (" AND ".join(literals), start_ts, end_ts, limit)).fetchall()
        match_mode = "all_terms"
        if not rows and len(terms) > 1:
            rows = connection.execute(sql, (" OR ".join(literals), start_ts, end_ts, limit)).fetchall()
            match_mode = "any_term"
    except sqlite3.OperationalError as error:
        if "chunks_fts" not in str(error) and "fts5" not in str(error):
            raise
        raise ValueError("Mitthu's local text index is unavailable. Open MitthuAI and try again.") from error
    results = []
    for row in rows:
        excerpt, truncated = _excerpt(row["text"] or "", terms)
        results.append({
            **_capture_meta(row, include_titles, start.tzinfo),
            "excerpt": excerpt,
            "excerpt_truncated": truncated,
        })
    return {
        "start": start.isoformat(timespec="seconds"),
        "end": end.isoformat(timespec="seconds"),
        "match_mode": match_mode,
        "results": results,
    }


def get_capture(
    connection: sqlite3.Connection, capture_id: int, include_titles: bool = False, zone=None,
) -> dict:
    """Read a bounded excerpt of a saved capture by its source ID."""
    if type(capture_id) is not int or capture_id < 1:
        raise ValueError("Use a positive capture_id returned by Mitthu.")
    columns = "id, ts, app, text" + (", title" if include_titles else "")
    row = connection.execute(f"SELECT {columns} FROM chunks WHERE id = ?", (capture_id,)).fetchone()
    if not row:
        return {"found": False, "capture_id": capture_id}
    text = redact_urls(row["text"] or "")
    return {
        "found": True,
        **_capture_meta(row, include_titles, zone),
        "text": _clip(text, CAPTURE_LIMIT),
        "text_truncated": len(text) > CAPTURE_LIMIT,
    }


def detected_media(
    connection: sqlite3.Connection,
    start: datetime,
    end: datetime,
    limit: int = 10,
    include_titles: bool = False,
) -> dict:
    """List watched facts first seen in this range, excluding dismissed detections."""
    limit = _limit(limit, 30)
    start_ts, end_ts = _bounds(start, end)
    columns = "id, created_ts, watch_secs" + (", title" if include_titles else "")
    rows = connection.execute(f"""
        SELECT {columns} FROM facts
        WHERE kind = 'watched' AND COALESCE(status, 'open') <> 'dismissed'
          AND created_ts >= ? AND created_ts < ?
        ORDER BY created_ts DESC, id DESC LIMIT ?
    """, (start_ts, end_ts, limit + 1)).fetchall()
    results = []
    for row in rows[:limit]:
        result = {
            "fact_id": row["id"],
            "first_seen_at": _timestamp(row["created_ts"], start.tzinfo),
            "watch_seconds": max(0, row["watch_secs"] or 0),
        }
        if include_titles:
            result["title"] = _clip(redact_urls(row["title"] or ""), 180)
        results.append(result)
    return {
        "start": start.isoformat(timespec="seconds"),
        "end": end.isoformat(timespec="seconds"),
        "results": results,
        "has_more": len(rows) > limit,
    }
