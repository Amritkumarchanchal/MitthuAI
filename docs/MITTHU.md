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
| **What was this?** | 30+ min today (adjustable) on something it's unsure of (Other), or on something **new** — not seen in the last 30 days — that no rule covers. Shares the 3-a-day budget with videos | Same as follow-ups |
| **Weekly / monthly recap** | Sunday from 6 PM (or Monday morning), and the last day of the month from 6 PM (or the 1st–2nd) | Gap, daily limit |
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
- **What was this?** *📚 Study*, *💼 Work*, *🎬 Fun*, or *Leave it*. The
  answer re-tags today's time on it and becomes a rule ("app + title contains
  …"), so it's known from then on. Rules are listed, and can be removed, in the
  Rules tab.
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

**Which model:** one AI for everything, set in Settings → General → AI. The
Story page and all of Mitthu (checks, answers, titles, recaps, deadline
reading) use it. Pick either *A model server*, meaning LM Studio, Ollama or
any OpenAI-compatible server (local keeps everything on this Mac), or
*Claude — my subscription*, or *Gemini — my Google account*. The Gemini
option runs Antigravity CLI headless (`agy -p`, sandboxed, in an empty
folder) and needs Antigravity installed and signed in once (`agy login`). The Claude option runs Claude Code headless
(`claude -p`, no tools, no session saved) and needs `claude` installed and
signed in once (`claude` → `/login` in Terminal). If the model doesn't answer,
Mitthu falls back to its rules and nothing is lost.

## New in Brain, meetings, and the end of your day

- **New in Brain:** the moment a deadline, bill, task or meeting lands in
  Brain (found in mail, a page or a chat, or by the AI), Mitthu says it within
  a minute, with its short title, due date and source a click away. Four or
  more at once come as one list. Only pause and talking off hold it back, not
  the gap, daily limit or active hours. Things you add yourself aren't repeated.
  The first "🔥 Don't lose this one" for an item waits half an hour after it
  arrives, so one new item is one bubble, not two in a row.
- **Before the next bubble:** a message waiting its turn is checked first, 2
  seconds after the one before closes. If you've meanwhile marked its item
  done, removed it, or answered a bubble about it in the last 10 minutes, it's
  dropped (the log says "Not shown — why").
- **A site's front page** talks to everyone: there, "tomorrow" alone doesn't
  make a task; it needs a deadline word ("due", "last date"). What the AI
  finds on screen goes through the same email checks as the rules: nothing
  from an email you dropped, nothing new from one already in Brain.
- **Meetings:** a reminder 15 minutes before (adjustable, or off). A meeting
  just happens, so there are no follow-ups and no "did you do it?" afterwards.
  It closes in Brain 3 hours after it starts.
- **End-of-day round:** Mitthu learns when your day usually ends, from the
  median time of your last activity over the last 2 weeks (your active hours'
  end until it has 4 days of data). Half an hour before that, it looks at your
  day and goes through everything still on its mind, one item at a time:
  overdue, due this week, rewatches, and items it's unsure of. The AI orders
  and words them. Each item has *Done ✓*, *Next ›*, *See it*, a new date, or
  *Stop*. *Start tonight's round now* in Settings → Pet runs it on demand.

## Ask Mitthu (double-click)

Double-click the parrot to ask anything. One-click questions sit ready (*What
should I do next?*, *Am I on track for my deadlines?*, *What did I study this
week?*, *What's coming up this month?*), or type your own. The question goes to
the AI with what MitthuAI knows: today, this week, Brain deadlines for the next
30 days and what you told Mitthu. The answer shows in the same panel, with the
Brain items it mentions linked to their source. A single click still opens the
day card. Each question and answer is logged and shows in History.

## Short titles and your name

Before items are shown, the AI rewrites each upcoming Brain item's title as the
shortest one you'd understand at a glance, for example "**Application
deadline:** 28 December 2026" becomes "ACM-ARM application". They're stored in
`mitthu_titles`, written again if the original changes, and used on the card,
in follow-ups, checks, reminders and answers. Without AI, the title is shown
with Markdown and list noise taken off.

Mitthu calls you by your name, never "friend". If no name is set, it asks once,
*What should I call you?*. Change it any time in Settings → Pet.

The click card also lists Brain items due in 8–30 days under **Coming up**. A
click opens the source.

## Recaps

Time on what matters this week (or month) against the one before, deadlines
done, rewatches done, and the best day, all from the Story page's own numbers.
With AI on, the model writes what you achieved and one thing for next time,
and is told never to invent numbers. *Show this week's recap* in Settings → Pet
makes one on demand.

## What the AI is told

Every request carries the same three things after its own instructions. You
can see them word for word in Settings → Pet → *What the AI is told*:

1. **A glossary:** what each kind of time means (study, coding, work,
   planning, chat, entertainment, shopping, other), what a focus block is,
   where deadlines come from, how revision steps are spaced, and that times are
   local.
2. **About me**, in your own words, from Settings → Pet. For example: "Preparing
   for GATE 2027. StudyWell is my own project (work)."
3. **Your own tags:** the last 15 "title contains → kind" rules, so the model
   reads your day the way you've labelled it.

## Lines written ahead

With **Let the AI write Mitthu's questions** on, about once an hour the model
writes the lines Mitthu may need soon: follow-ups, missed rewatches, video
questions, and items it's unsure of. Each names the thing, where it came from
and the day, so you read it and know at once what it's about. They're stored
(`mitthu_lines`, kept 4 days) and shown when the moment comes, with the live
"time left" added. Without AI, or if nothing was written yet, the plain wording
is used. *Lines written ahead* in Settings → Pet lists them.

## Links

Every reminder, follow-up and History entry links to where the item came from.
If the saved link is MitthuAI's own dashboard, the same item seen elsewhere is
used instead. A Gmail list view (`#inbox`) becomes a Gmail search for the item,
so it opens that mail directly. The AI's deadline reading skips product and
landing pages (marketing `utm_` tags, `/product`, `/pricing`…), whose sample
inboxes aren't yours.

## ✨ Insights

Settings has a third pane, **✨ Insights**: everything the AI worked out,
kept and grouped by week and day. That's each daily line (connecting the dots,
or a suggestion for work), what mattered most and deadlines running behind
(each linked to its source), deadlines found in what you read, reminders held
back as noise (with *It matters*), and the weekly and monthly recaps. Filter
by Study · Work · Deadlines · Recaps, and look back 7 days to a year. It's
built from the log, so it keeps as long as the log does (90 days).

## History

Each day in the History tab ends with **🦜 Mitthu, step by step**: every
question it asked, what you answered, plans, recaps, what it found or held
back, and what it said. Each step links to its item.

## Where it's kept

- **Settings:** the `mitthu_settings` row in MitthuAI's own database.
- **Log:** the `mitthu_log` table, 90 days. It holds each message, question
  and answer, and for AI exchanges the exact text sent and the raw reply.
- **What you told it:** the `mitthu_memory` table (plans and notes). Exams,
  deadlines and tasks you tell it go to Brain.
- **Lines written ahead:** `mitthu_lines`.

All of it lives in `~/Library/Application Support/MitthuAI/`.

## Screen reads (hourly notes)

1 to 12 times an hour (Settings → 🦜 Pet → AI → 📝 Screen reads; default
once), the AI chosen in Settings → General → AI reads what's new on your
screen since the last read — the hour cut into equal slices, e.g. 10× =
every 6 minutes. Before each read it gets the **context file**
(`~/Library/Application Support/MitthuAI/mitthu-context.md`, also in
Brain → 📅 Days): today's notes so far, what's due in the next 14 days, what
it already told you, and About me. A topic that continues updates its note
instead of adding a new one. When it notices something worth saying — a link
between what you're doing and a deadline, a pattern — Mitthu tells you
(💡 Tell me what it notices). The hourly AI cap never drops below the reads
plus two.

Each read covers its slice of and writes it up as short notes — one per topic,
with a title, a 30-word summary, study/work/fun, tags, time spent and a
link. The same read finds deadlines and files them in Brain, so the
separate deadline reader steps aside while this is on.

- **What's sent:** pages grouped by app and title, with up to 6 lines each
  (dated lines first), about 9 KB at most. Chats, localhost and product
  pages are left out.
- **Read up to:** Mitthu remembers how far it has read
  (Brain → 📅 Days shows it). After sleep it catches up on at most the last
  6 hours, one hour per run. A failed hour is skipped rather than retried
  forever.
- **Budget:** background AI work (hourly notes, checks, titles, lines
  ahead) stays within *AI calls / hour* (default 6). What you ask always goes.
- **Where they're used:** Brain → 📅 Days, hour by hour. Ask finds the
  notes closest to your question by meaning (on-device fingerprints) and
  sends those instead of raw screen text. Smart checks get today's notes.
- **Turn off:** Settings → 🦜 Pet → AI → 📝 Hourly notes.

## Week and month files

After every screen read Mitthu rewrites two plain files next to the context
file: `mitthu-week.md` (this week, day by day: time per kind, each note with
its summary, what got done, what's still open) and `mitthu-month.md` (the
same for the month, titles only). Read them in Brain → 📅 Days → 🗓 This week
/ 📆 This month. The context file also gets one line for each earlier day
of the week, so a read never loses the week's thread.

## Keep reminding (urgent items)

Deadlines and bills due within 3 days (or up to 2 days late), anything you
added yourself with a date, and anything the AI called important come back
every 1–4 h (🔥 Keep reminding) until you pick a button: ✅ Done, ⏰ 1 h,
🌙 Tonight (an hour before your usual end of day), 🗓 Tomorrow (10 AM) or
🙅 Drop. They respect active hours, pause and away, but not the gap between
messages. At most one urgent reminder every 20 minutes.

Before it repeats, Mitthu checks what you did. If you opened that email since
it last came up, the next reminder is "👀 You opened it at 8:04 PM — done,
keep it, or drop it?" with ✅ Done, 📌 Keep (quiet until the morning of the
day it's due) and 🙅 Drop.

One email is one Brain item. When an email is already in Brain (or you
dropped it), opening it adds nothing new from its body, and its inbox row
doesn't come back as a new item. 🙅 Drop removes every item from that email.
Course and signup ads ("Final call", "live program", "batch starts", "signup
offer") are not deadlines. A line with no deadline word that counts only
because of "tomorrow" or a weekday is due on that day, not on a number that
sits beside a month in a name ("Super 30 December batch").

## Casual questions

Now and then a screen read asks one curious question about what you're doing,
with 2–4 short answers to tap (💬 Casual questions, 1–8 a day, at least 90
min apart). Your answer goes into the context file ("They told you today"),
so later reads and Ask know it.

## One session a day

With Claude Code or Antigravity, the day's screen reads share one
conversation (🧵 One session a day), so each read builds on the last. The
whole thread is resent each time (Antigravity: a second turn ~26k tokens vs
~13k), so a new thread starts every 12 reads; the context file carries
everything across. Not used with a model server.

## Saved state

Mitthu's saved state (how far it has read, snoozes, what it asked, where you
dragged it) loads over the defaults, so a newer version that adds a field
keeps the rest instead of starting over.

## Regular updates

Every 15 minutes (⏱ Regular updates: 10–60 min), one short update:
📊 today so far, 🕒 what you usually do at this hour (last 14 days) against
now, 📈 this week against last week by the same point, or 📅/⏳ the meeting
or deadline coming up. A meeting in the next 3 hours goes first; from 6 PM
the week comparison leads; otherwise they take turns. The numbers are worked
out on the Mac. Every 30 minutes the AI writes the next half hour's updates
ahead, each with its show time, in your voice and framed by your goal; when
none is ready, the built-in wording shows. Quiet outside active hours,
while paused or away, and within 5 minutes of another message.

Before an update goes out, the Mac checks that it still fits what you're on
right now (the last 15 minutes, counting the window still open). A line
written ahead is dropped when you've started on your goal since it was
written, or left it, or done 10+ more minutes of it, or when the day's numbers,
your current activity or the item being counted down to have changed. Then the
AI writes it fresh from this minute's facts, if the hourly AI budget allows;
otherwise the built-in wording shows. Either way, while you're on your goal it
cheers you on instead of telling you to start. The log says which happened
("still fits", "written just now (why)", "built-in").

Updates speak only when something is new, so many slots stay quiet. Each
type remembers the gist of what it last told today (study time to the
quarter hour, the week to the half hour, which break, what you're on). It
comes back only when that gist has changed and its wait is over: right now
30 min, today so far 30, break 30, the usual time of day 60, best stretch 60,
coming up 90, week 120. There are seven types:
- 📊 today so far
- 👀 right now, by name
- 🕒 usual time of day
- 📈 week
- 📅/⏳ coming up
- 🏆 best stretch on your goal today
- ☕ break since you were last on it

The AI gets only the facts for that slot, plus everything already told today.
It must not repeat any of it, and may answer "nothing new", which keeps the
slot quiet. Only about one update in three may ask a question or push you to
do something (never while you're on your goal), and your name is used about
once in four. Before anything is shown, the Mac compares it with what was said
today. If it's too close, it asks the AI once more or stays quiet. Chats are
"a chat" in everything the AI sees.

## Testing

Pet settings → 🗣 Messages → 🧪 Testing (off by default). While it's on:

- Every bubble has 👍 and 👎 in its corner. After a tap, the bubble asks why:
  ready-made reasons (liked: Helpful, Good words, Right time, Funny; disliked:
  Wrong, Bad time, Too long, Hard words, Not useful, Repeats), or write your
  own and press Return. Skip saves just the vote. The message's own buttons
  keep working.
- A 🧪 Testing tab appears in the dashboard: everything the pet said (today,
  3 or 7 days), each with how it was made and "Why it said this" (what the AI
  was given and what it replied). Rate, re-rate (tap again to take it back),
  pick a reason or write one here too.
- Regular updates can come every 5 minutes, and the hourly AI cap rises to 30.
  Turning Testing off puts 5-minute updates back to 15.
- 📤 Send to us saves a Markdown report of the new feedback, with the setup
  it was given under (AI, voice, goal, update gap), to
  `~/Library/Application Support/MitthuAI/testing/` for the next build
  session, and marks it sent. Nothing is uploaded. 📋 Copy and ⬇️ Download
  give the full report.
- "How it works now" draws the current flow: screen → screen reads → Brain;
  facts → written ahead → fit check → shown or rewritten → bubble; the other
  messages; and the testing loop.

Feedback lives in the `mitthu_feedback` table, tied to the log line that said it.

