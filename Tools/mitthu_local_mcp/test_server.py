"""Run with the MCP environment's python -B Tools/mitthu_local_mcp/test_server.py."""

from datetime import datetime
from hashlib import sha256
from pathlib import Path
import sqlite3
import sys
import time
from tempfile import TemporaryDirectory
import unittest
from zoneinfo import ZoneInfo

from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client


ZONE = ZoneInfo("America/New_York")
SERVER = Path(__file__).with_name("server.py").resolve()


def epoch(value):
    return datetime.fromisoformat(value).replace(tzinfo=ZONE).timestamp()


def create_fixture(path):
    with sqlite3.connect(path) as conn:
        conn.executescript("""
        CREATE TABLE events(id INTEGER PRIMARY KEY, ts_start REAL, ts_end REAL,
                            app TEXT, title TEXT, url TEXT, is_idle INTEGER, category TEXT);
        CREATE TABLE chunks(id INTEGER PRIMARY KEY, ts REAL, app TEXT, title TEXT, url TEXT, text TEXT);
        CREATE VIRTUAL TABLE chunks_fts USING fts5(text, content='chunks', content_rowid='id');
        CREATE TABLE facts(id INTEGER PRIMARY KEY, kind TEXT, title TEXT, due_ts REAL, created_ts REAL,
                           status TEXT, watch_secs REAL, needs_review INTEGER);
        CREATE TABLE reminders(id INTEGER PRIMARY KEY, fact_id INTEGER, fire_ts REAL, status TEXT);
        CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT);
        """)
        events = [
            (1, "2026-10-31T23:55", "2026-11-01T00:10", "Reader", "Class", "", 0, "Study"),
            (2, "2026-11-01T10:00", "2026-11-01T10:15", "Reader", "https://example.org/?token=synthetic", "", 0, "Study"),
            (3, "2026-11-01T10:15", "2026-11-01T10:20", "Idle", "", "", 1, "Idle"),
            (4, "2026-11-01T23:50", "2026-11-02T00:10", "Editor", "Problem set", "", 0, "Coding"),
        ]
        conn.executemany("INSERT INTO events VALUES (?,?,?,?,?,?,?,?)", [
            (i, epoch(start), epoch(end), *rest) for i, start, end, *rest in events
        ])
        conn.execute("INSERT INTO chunks VALUES (1,?,'Reader','Lecture','https://example.org',?)",
                     (epoch("2026-11-01T10:02"), "CDF derivative notes at https://example.org/?token=synthetic"))
        conn.execute("INSERT INTO chunks VALUES (2,?,'Reader','Yesterday',NULL,'CDF basics')",
                     (epoch("2026-10-31T10:02"),))
        conn.execute("INSERT INTO chunks_fts(chunks_fts) VALUES ('rebuild')")
        conn.execute("INSERT INTO facts VALUES (1,'watched','Lecture',NULL,?,'open',600,0)",
                     (epoch("2026-11-01T10:15"),))
        conn.execute("INSERT INTO facts VALUES (2,'deadline','Task',? ,?,'open',0,1)",
                     (time.time() - 60, epoch("2026-11-01T10:15")))


class LocalMCPTest(unittest.IsolatedAsyncioTestCase):
    async def test_read_only_tools(self):
        with TemporaryDirectory() as tmp:
            fixture = Path(tmp) / "mitthu.sqlite"
            create_fixture(fixture)
            checksum = sha256(fixture.read_bytes()).digest()
            config = StdioServerParameters(
                command=sys.executable,
                args=["-B", str(SERVER), "--database", str(fixture), "--timezone", ZONE.key],
            )
            async with stdio_client(config) as (reader, writer), ClientSession(reader, writer) as client:
                await client.initialize()
                tools = (await client.list_tools()).tools
                self.assertEqual(len(tools), 8)
                self.assertTrue(all(tool.annotations.readOnlyHint for tool in tools))

                async def call(tool, **args):
                    result = await client.call_tool(tool, args)
                    self.assertFalse(result.isError, result.content)
                    self.assertIsNotNone(result.structuredContent)
                    return result.structuredContent

                summary = await call("review_day", date="2026-11-01", topic="CDF")
                self.assertEqual(list(summary)[:2], ["day", "week_context"])
                self.assertEqual(summary["day"]["active_seconds"], 35 * 60)
                self.assertEqual(summary["day"]["idle_seconds"], 5 * 60)
                self.assertTrue(summary["day"]["start"].endswith("-04:00"))
                self.assertTrue(summary["day"]["end_exclusive"].endswith("-05:00"))
                day = await call("get_activity", period="day", date="2026-11-02")
                self.assertEqual(day["active_seconds"], 10 * 60)
                comparison = await call("compare_activity", period="day", first="2026-11-01", second="2026-11-02")
                self.assertEqual(comparison["change_second_minus_first"]["active_seconds"], -25 * 60)
                latest = await call("latest_activity", date="2026-11-01", limit=1)
                self.assertEqual(latest["items"][0]["event_id"], 4)
                self.assertEqual(latest["next_offset"], 1)
                with_titles = await call("latest_activity", date="2026-11-01", limit=5, include_titles=True)
                title = next(row["title"] for row in with_titles["items"] if row["event_id"] == 2)
                self.assertNotIn("example.org", title)
                found = await call("search_activity", query="CDF derivative", date="2026-11-01")
                self.assertEqual([row["capture_id"] for row in found["results"]], [1])
                full = await call("get_capture", capture_id=1)
                self.assertNotIn("synthetic", full["text"])
                self.assertTrue(full["captured_at"].endswith("-05:00"))
                media = await call("get_detected_media", date="2026-11-01")
                self.assertEqual(media["results"][0]["watch_seconds"], 600)
                important = await call("important_items")
                self.assertTrue(important["deadlines"][0]["needs_review"])
            self.assertEqual(sha256(fixture.read_bytes()).digest(), checksum)


if __name__ == "__main__":
    unittest.main()
