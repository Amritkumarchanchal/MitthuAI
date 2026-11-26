# Mitthu Local MCP

Mitthu Local gives LM Studio and other MCP clients read-only access to saved Mac activity. It runs over stdio and reads the existing Mitthu SQLite database. It uses the local FTS5 text index for searches. The process needs no local HTTP listener, bearer token, relay, or embedding provider.

## What the tools see

| Tool | Result |
| --- | --- |
| `review_day` | The selected day's saved activity first, then activity from the other days of its Monday–Sunday week. Add a topic for related screen-text evidence. |
| `get_activity` | Active and idle seconds, category and app totals, and event coverage for a day, week, month, or inclusive date range. Optional daily, weekly, or monthly breakdown. |
| `compare_activity` | Compare two days, calendar weeks, or months and see the change in recorded seconds. |
| `latest_activity` | Newest saved segments by end time, with pagination. Window titles are opt-in. |
| `search_activity` | Bounded keyword matches from captured text in a selected period. Result timestamps and capture IDs are suitable for citations. |
| `get_capture` | A bounded excerpt for a specific capture ID, with source app and timestamp. |
| `get_detected_media` | Stored video detections first seen during a period, with cumulative estimated foreground watch time. Titles are opt-in. |
| `important_items` | Open deadlines and pending reminders, including overdue items and dates that Mitthu flagged for review. |

Try asking **“Review 25 November 2026, then add one relevant point from the rest of that week”**, **“Show my last three saved activities today”**, or **“Compare last week's activity with this week's, as recorded so far.”** For screen-text search, specify a topic and a date or period.

The database contains captured activity. Choose a local model and share only the evidence relevant to your question. The server omits URL columns and bounds excerpts. Text captured from apps can still contain personal information. Window titles use additional filtering and are optional. The tools treat captured text as user data.

## Install for LM Studio

You need Python 3.11 or newer and a Mitthu installation that has recorded some activity. From the repository folder:

```sh
runtime="$HOME/Library/Application Support/MitthuAI/MCP/.venv"
python3 -m venv "$runtime"
"$runtime/bin/python" -m pip install -r Tools/mitthu_local_mcp/requirements.txt
"$runtime/bin/python" -B Tools/mitthu_local_mcp/server.py --help
```

In **LM Studio → Program → Install → Edit mcp.json**, add this entry inside `mcpServers`. Replace both sample paths with absolute paths for your Mac.

```json
"mitthu-local": {
  "command": "/Users/you/Library/Application Support/MitthuAI/MCP/.venv/bin/python",
  "args": ["-B", "/absolute/path/to/MitthuAI/Tools/mitthu_local_mcp/server.py"]
}
```

Open a fresh chat with a tool-capable local model, enable **Mitthu Local**, and approve the requested tool call. MitthuAI needs to run to collect new events. The MCP can read previously saved data while the tracker is closed.

The default database is `~/Library/Application Support/MitthuAI/mitthuai.db`. To test with a fixture, append `"--database", "/absolute/path/to/fixture.db"` to the arguments. Dates use the Mac's timezone unless you pass `--timezone` with an IANA timezone name.

If a current activity seems missing, switch to another window and try again. Mitthu writes the open segment when an activity transition closes it. A paused tracker, missing Accessibility permission, or missing captures can also leave gaps. [LM Studio MCP setup](https://lmstudio.ai/docs/app/mcp)
