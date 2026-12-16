# Mitthu — how the desktop parrot decides

Mitthu is the pet that lives on your desktop. It has no data of its own: it
reads what MitthuAI already recorded — Brain (deadlines, bills, tasks, watched
videos and their revision steps) and the day as the Story page sees it (study,
work, chat, entertainment, focus blocks). Every setting below is in
**Settings → 🦜 Pet**, and everything it does is written to the **Log** there.

## What matters most

**Auto** (default), **Study**, **Work** or **Both**. Auto looks at the last
two weeks: mostly study → Study; mostly work or coding → Work; otherwise Both.
It decides which time counts as progress (the chart, the cheer, focus wins),
what the AI treats as important, and what the AI's daily line is about.

## When it speaks

| What | When | Held by |
|---|---|---|
| **Reminders from Brain** | At the times set in Settings → General → Deadlines & reminders | Quiet hours only |
| **Plans** you told it ("study 4–6 pm") | At the start; if 10 of 15 minutes go to videos or chat; a recap at the end | Pause, you being away |
| **Follow-ups** on deadlines | Once a day per item, from N days before (default 3) until 3 days after; at most 3 a day | Pause, active hours, you being away |
| **Missed rewatch** | A revision step reminded a day ago and not done | Same as follow-ups |
| **Video question** | A video watched 5+ min in the last 18 h that no rule or hand tag settled; up to 3 a day | Same as follow-ups |
| **Quick check** | An item it isn't sure of: a date that reads two ways, or one the AI flagged | Gap, daily limit |
| **Its own messages** (morning plan, progress cheer, fresh start, focus win, evening recap) | Each in its window, when its condition holds | Gap (30 min), daily limit (8), active hours, pause, you being away |

**Mute today** and **Snooze** stop everything except reminders and plans.

## Buttons

- **Reminders:** *Open* goes to the source — the page it came from, else the
  app it was seen in, else Brain. *Brain*, *Done*, *Snooze*, *Mute*. Clicking
  the message opens the source too.
- **Follow-up:** *Done ✓* marks it done in Brain. *Not yet* asks again
  tomorrow. *Not for me* removes it. *See it* opens the mail or page, and the
  bubble stays so you can answer. *New date:* Tomorrow · In 3 days · Next week
  (same time of day; reminders move with it), or *Other ›* for any date in
  Brain. Everything is a click; no typing.
- **Video:** *📚 Study* keeps (or adds) the rewatch reminders. *💼 Work* and
  *🎬 Fun* cancel them, and Fun takes it out of Brain. The answer also re-tags
  that video's time on the Story page and remembers the title.
- **Quick check:** *See it*, *Yes, right*, *Not mine*, or a new date.
- **Brain ›** on any question opens the dashboard for anything the bubble
  can't do.

## With AI (optional)

Turn on **Use AI** in Settings → 🦜 Pet. Two kinds of data can go to a model,
and you choose the model for each:

1. **A summary of your day**, at most every 2 hours and only when something
   changed. It has totals per kind of activity, the titles of your biggest
   things, plans, open deadlines this week (title, due, time left, time spent
   on related things, where seen), revisions due, and what Mitthu already said
   today. It never has screen text, and chat names are replaced by "a chat".
   The model decides whether there's one thing worth saying, which deadlines
   are real, whether each is on track, and writes one line: connecting the
   dots across your week's study, or a suggestion for work.
2. **New screen lines that may hold a deadline**, about once an hour. These
   are only the lines captured since the last read, only from the places
   switched on in Deadlines & reminders, and only lines with a date or a
   deadline word (40 at most). The model returns real exam dates, work
   deadlines, bills and appointments; they go to Brain like any other item.
   Ones it's unsure of become a Quick check. Best on a **local model**, where
   nothing leaves your Mac.

The model also reads each reminder before Mitthu shows it. It may reword it,
mark it important, or hold it back as noise; held-back ones stay in the Log
with **It matters** to undo.

**Which model:** *My AI insights model* is whatever is set up in Settings →
General → AI insights (LM Studio, Ollama, or any OpenAI-compatible server).
*Claude — my subscription* runs Claude Code headless (`claude -p`, no tools,
no session saved). It needs `claude` installed and signed in once
(`claude` → `/login` in Terminal). If the model doesn't answer, Mitthu falls
back to its rules and nothing is lost.

## Where it's kept

- **Settings:** the `mitthu_settings` row in MitthuAI's own database.
- **Log:** the `mitthu_log` table, 90 days. It holds each message, question
  and answer, and for AI exchanges the exact text sent and the raw reply.
- **What you told it:** the `mitthu_memory` table (plans and notes). Exams,
  deadlines and tasks you tell it go to Brain.

All of it lives in `~/Library/Application Support/MitthuAI/`.
