# How MitthuAI finds deadlines and reminds you

This is the whole logic, in order. Everything marked ⚙️ can be changed in
**Settings → Deadlines & reminders**.

MitthuAI makes two kinds of reminder:

| Kind | Comes from | Example |
|---|---|---|
| **Deadline / bill** | a line on your screen that says something is due on a date | "Last date to apply: Sep 12, 2026" |
| **Revision** | a study video you watched | an IITM lecture → revise after 1, 3, 7, 14 and 30 days |

---

## Part 1: Finding a deadline

Every 10 seconds MitthuAI reads the text of the window in front (the same
text that powers Search). For deadlines it then goes through these gates.
A line has to pass **all** of them.

### Gate 1: Is this a place that has real deadlines?

| Place | Default | Why |
|---|---|---|
| ⚙️ **Mail**: Mail, Outlook, Spark, Gmail/Outlook in a browser | **on** | Most of the deadlines you kept came from mail |
| ⚙️ **Web pages**: course portals, application and bill pages | **on** | Study portals: "Due Jul 29, 2026" |
| ⚙️ **Chats**: Messages, WhatsApp, Telegram, Slack, Discord… | **off** | Of 194 found in chats, none were kept |
| ⚙️ **Other apps**: Notes, Journal, editors, Shortcuts… | **off** | Of about 70 found, 3 were kept |
| MitthuAI's own dashboard | **never** | Reading it turned Brain's own list back into new "deadlines" |
| Finder, App Store, System Settings, Activity Monitor | **never** | File names and system text, never something to do |
| ⚙️ **Ignore list** | `github.com`, `gitlab.com`, `stackoverflow.com`, `chatgpt.com`, `claude.ai`, `gemini.google.com`, `perplexity.ai` | Code, commit messages and AI answers say "due" all the time without a real deadline |

The ignore list takes domains (`github.com` also covers `gist.github.com`)
and app names (`Journal`).

### Gate 2: Does the line say there's something to do by a date?

One of these must be true:

- **A deadline word**, in a line of at most 45 words: *due, deadline, last
  date, expires, expiry, renew, overdue, pending, pay by, payment due, submit
  by, apply by, closes on, valid till, valid until*.
  Words are matched whole, so "Duet" doesn't count as "due".
- ⚙️ **A spoken date next to an action**, in a line of at most 25 words. The
  spoken date is *tomorrow, this week, next week, this weekend, this/next
  Monday…Sunday, in N days*. The action is *meet, call, sync, zoom, session,
  interview, join, attend, register, apply, submit, pay, renew, exam, test,
  quiz, class, lecture, assignment, book, start, close…*, or a phrase such as
  *google meet, microsoft teams, last chance, catch up, 1:1*.
  Example: "Join the call tomorrow at 5". Turn off **Also catch spoken dates**
  to keep only lines with a deadline word.

"Today" and "tonight" alone don't count. A line seen today that says "today"
is almost always chatter ("Top 5 stories to read today").

### Gate 3: Is it junk dressed as a deadline?

The line is thrown out if it is:

- **Promotional**: *shop now, buy now, % off, save …%, discount, coupon, sale,
  deal, offer ends, limited time, hurry, free trial, upgrade now, unsubscribe,
  newsletter, sponsored, promo, bonus, claim your, cart, checkout…*
- **"Due to …"**, which gives a reason, not a deadline: "due to heavy rain".
- **A fragment** of fewer than 3 words or 15 characters, such as
  "Expires today".
- **Chat furniture**: timestamps such as "[6:32 PM]" are removed first.

### Gate 4: Which date?

- The date is read with Apple's own date reader, the one behind "Add to
  Calendar". The date taken is **the one right after the deadline word**: in
  "…open for Sep 2026 term, Last date to Apply: Sep 12, 2026" that's the 12th.
- If the date sits on the next line ("Last date to apply:" on one line,
  "Sep 12" on the next), the two lines are read together.
- **No time given → 9 AM.** If that's already past today, the time becomes an
  hour from now.
- **A written year is trusted.** A 2024 mail is stale and is dropped, not
  moved to 2025.
- A past date **without** a year rolls to next year.
- More than **2 years ahead → ignored**.
- **12/09/2026-style dates** are marked **check date** in Brain. ⚙️ *Dates →
  Numeric dates mean* sets day-first or month-first.
- No date found at all → the line is skipped. If you've switched on *Let
  Apple's on-device model read tricky dates*, the model gets that single line,
  and its answer is checked against the text.

### Gate 5: Is it new?

- One item **per kind per due day per screen**. A mail's subject, heading and
  body count as one.
- Nothing that's already in Brain (similar title, same day).
- ⚙️ At most **6 new items per hour**, a safety net against a page full of
  dates.
- A line with an amount (₹, Rs, $, €, £) is filed as a **bill**; everything
  else is a **deadline**.

The item keeps where you saw it (the app, the page or chat, the link, and the
sender for mail), so the reminder can tell you.

---

## Part 2: When a deadline reminds you

| Setting | Default | What it does |
|---|---|---|
| ⚙️ **The day before** | on | A nudge 24 hours before the due time |
| ⚙️ **On the day** | at the due time | Or 1 hour before, 3 hours before, or none |
| ⚙️ **Skip a reminder within … of seeing it** | 2 h | A nudge right after you read the item only repeats it |
| ⚙️ **Quiet hours** | 10 PM – 8 AM | Nothing pops up; anything due waits until quiet hours end |

When you change the timing, the upcoming reminders of items already in Brain
are re-planned too. Ones already shown stay shown.

Setting a date by hand with 📅 in Brain uses the same timing, without the
"too soon" rule: you chose it yourself.

**What a reminder shows:**
- the header: *Deadline tomorrow* / *Bill due on Sat 20 Dec*
- where it came from: *Mail · subject · sender*, or *Safari · page*
- the line itself
- when you saw it: *Seen Mon 14 Dec (2 days ago)*

Clicking it opens the page or mail link. For a meeting it opens the meeting
link, otherwise the app it came from, otherwise Brain.

---

## Part 3: Revision reminders

1. A video counts as watched after about a minute of real playback, judged by
   the player on screen, its controls, audio, and the screen staying awake.
2. It's put on the revision ladder **only if it looks like study**. Study
   means a course code (such as W2_L4), a subject word (*lecture, matrix,
   probability, GATE…*), or a learning site. *#shorts, trailer, full movie*,
   music and news are not study. Your Rules can mark a source as study or
   not.
3. ⚙️ **Revision reminders for study videos**: on, after **1, 3, 7, 14, 30**
   days. Change the list (for example `2, 5, 12`) or switch it off.

In Brain, 📚 means a video is on the ladder and 🎬 means it was just watched.

---

## Part 4: Fixing what it got wrong

| In Brain | Does |
|---|---|
| ✕ | Dismiss: cancels its reminders |
| done | Done: cancels its reminders |
| 📅 | Set or fix the date |
| ✎ note | Add your own words, shown in the reminder |

If a whole site or app keeps producing junk, add it to the **ignore list**.

**Seeing why.** Settings → *Recent detections (videos & dates)* lists what was kept or skipped
and why, for example "skipped promotional ('% off')" or "date 2026-12-31
from 'Dec 31, 2027'".

**One-time clean-ups.** When the rules get stricter, an automatic one-time
clean-up dismisses old items the new rules wouldn't have made. They're
dismissed, not deleted, and their ids are kept in the settings table
(`junk_cleanup_v4_ids`, `junk_cleanup_v5_ids`).
