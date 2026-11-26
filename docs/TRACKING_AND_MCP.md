# How Mitthu tracking and retrieval work

## Three kinds of evidence

1. **Activity events** describe the foreground app, window and category over a time interval. The tracker checks the foreground context about once per second. An app, window, URL or idle change can close the current segment and write a row to SQLite. Pressing pause or quitting also closes the open segment. A running segment appears in MCP only after the tracker saves it. [Tracker implementation](../Sources/MitthuAI/Tracker.swift)
2. **Screen-text captures** are periodic Accessibility snapshots and captures triggered by window changes. The capture pipeline drops short or duplicate material, splits longer text into chunks, and indexes the text with SQLite FTS5. Captures give timestamped evidence about what appeared onscreen, with gaps between observations. [Capture pipeline](../Sources/MitthuAI/ContentCapture.swift) · [Store schema](../Sources/MitthuAI/Store.swift)
3. **Extracted facts and reminders** include detected videos, possible bills or deadlines, and spaced-repetition steps. Video detection combines foreground dwell with player signals. A stored video's watch seconds can accumulate across visits. Extracted due dates can need review. A delivered reminder and a completed revision represent separate events. [Extraction](../Sources/MitthuAI/Extractors.swift) · [Reminder scheduling](../Sources/MitthuAI/ReminderScheduler.swift)

The desktop dashboard also lets you recategorize events, define rules, review extracted items, and inspect reminder history. Once saved, historical categories can change if you edit a rule or manually tag a session. [Dashboard API](../Sources/MitthuAI/Api.swift) · [Store rules](../Sources/MitthuAI/Store.swift)

## Interpreting time

Mitthu generally marks the user idle after five minutes without input. A display-sleep assertion can keep the activity classified as active. A category reflects a rule or manual label. These signals describe foreground attribution. Gaps can come from pauses, app state, timing or permissions. They do not establish attention, productivity, or what happened away from the Mac.

The existing dashboard groups short adjacent events into sessions for display. Its date-based overview selects events by their start date. Mitthu Local instead calculates elapsed seconds from event boundaries and clips each overlap to the requested local calendar date or range. A segment from 11:55 PM to 12:10 AM contributes five minutes to the first day and ten to the next. Calendar bounds follow the selected timezone, including daylight-saving transitions. Period totals include only saved events. The newest-events tool sorts saved segments directly and includes coverage timestamps. [Daily aggregation and session merging](../Sources/MitthuAI/Store.swift)

## Why the local MCP is a separate connection

Mitthu's native MCP is an authenticated HTTP endpoint, with an optional account relay for remote clients. The native endpoint exposes reminder creation, task completion and revision enrollment in addition to reads. Its hybrid search combines full-text ranking and embeddings, and its optional Turbo setting can use OpenAI for an embedding. [Native MCP](../Sources/MitthuAI/McpServer.swift) · [Relay](../Sources/MitthuAI/RelayClient.swift) · [Embedding configuration](../Sources/MitthuAI/Embeddings.swift)

The separate Mitthu Local adapter opens the live SQLite database in read-only mode and uses a consistent snapshot for each request. It exposes only fixed tools and parameterized queries. Search uses FTS5 keyword matching with a broader fallback when all search terms produce no results. It makes no HTTP or embedding calls, uses limited excerpts, and defaults activity summaries to app and category metadata. When asked about a specific day, it separates that day's totals and evidence from the rest of the week.

Capture settings skip secure Accessibility fields and apply app and private-window heuristics to captured text. The foreground tracking path keeps separate metadata. The adapter can still surface previously stored material when a local model requests it. Mitthu's date-range purge removes matching events and text chunks, while derived facts and reminders have their own lifecycle. [Privacy filters](../Sources/MitthuAI/AXReader.swift) · [Purge behavior](../Sources/MitthuAI/Store.swift)

[Install and use Mitthu Local MCP](LOCAL_MCP.md)
