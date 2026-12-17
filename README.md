# MitthuAI 🦜

**Your Mac's memory.** MitthuAI is a small menu-bar app that quietly notes what
you do on your Mac: which app is in front, the window title, and (if you allow
it) the text on screen. From that it builds:

- **Story**: your day told as activities ("37 min on *GATE English Roadmap*,
  41 visits to one chat"), with focus blocks, plain-language conclusions, and
  Week / Month views
- **Today & Trends**: screen time, focus vs multitasking, top apps, a timeline
- **Search**: find anything you saw on screen, by meaning or by words
- **Brain**: deadlines, bills and videos it noticed, with reminders that tell
  you where and when you saw them
- **Revision reminders** for study material (1 / 3 / 7 / 14 / 30 days)
- An **MCP server**, so Claude can search your memory

**Everything stays on your Mac.** Data lives in one SQLite file on your disk.
The dashboard is served only on `127.0.0.1` behind a private token. There's no
account, no cloud, and no telemetry. The optional AI features send only what
you switch on (see [Optional extras](#optional-extras)).

---

## Contents

1. [What you need](#1-what-you-need)
2. [Install](#2-install)
3. [First run: permissions](#3-first-run-permissions)
4. [Using it](#4-using-it)
5. [Updating](#5-updating)
6. [Optional extras](#optional-extras)
7. [Troubleshooting](#troubleshooting)
8. [Uninstall](#uninstall)
9. [For developers](#for-developers)

---

## 1. What you need

| | |
|---|---|
| **Mac** | macOS 12 Monterey or newer, Apple Silicon or Intel. macOS 13+ is recommended so "Open at Login" uses the modern login items. |
| **Apple's command line tools** | Free from Apple, about a 1 GB download. This gives you `git` and the Swift compiler. The full Xcode app is **not** needed. |
| **Disk** | About 50 MB for the app. Data grows slowly, about 1–3 MB a day with screen-text capture on. |
| **Nothing else** | No Homebrew, Node, Python or accounts. |

**Check for the command line tools.** Open **Terminal** (⌘ Space, type
"Terminal") and run:

```bash
xcode-select -p
```

If it prints a path such as `/Library/Developer/CommandLineTools`, you're set.
If it shows an error, install the tools, click **Install** in the window that
appears, and wait for it to finish:

```bash
xcode-select --install
```

---

## 2. Install

Run these in Terminal, one at a time.

**a) Download the code**

```bash
git clone https://github.com/Amritkumarchanchal/MitthuAI.git
```

```bash
cd MitthuAI
```

**b) Recommended, once per Mac: create a signing certificate.** This lets
macOS remember the permission you grant in step 3. Without it, macOS treats
every rebuild as a new app and asks again after each update.

```bash
./Tools/make-signing-cert.sh
```

It creates a certificate called *MitthuAI Local Signing* in your login
keychain. It's used only to sign this app on this Mac: nothing is uploaded and
no system trust settings change. To remove it later, open Keychain Access →
login → My Certificates and delete it.

**c) Build and install**

```bash
./build.sh
```

This takes about a minute. It compiles the app, signs it, copies it to
**/Applications/MitthuAI.app** and starts it. When it finishes you'll see
`✓ installed and started: /Applications/MitthuAI.app`.

> Seeing `! ad-hoc: macOS will ask for Accessibility again after this build`?
> You skipped step b. It still works, but run step b and then `./build.sh`
> again so the permission sticks.

---

## 3. First run: permissions

A 🦜 parrot appears in the **menu bar** at the top right of the screen. There's
no Dock icon and no window; that's normal.

**Accessibility (required).** This is how MitthuAI reads window titles and
on-screen text.

1. MitthuAI opens **System Settings → Privacy & Security → Accessibility** for
   you.
2. Turn on the switch next to **MitthuAI**. If MitthuAI isn't listed, click
   **+** and choose `/Applications/MitthuAI.app`.
3. That's it. MitthuAI notices and **restarts itself** within a few seconds.

macOS doesn't let any app turn this on by itself; you have to click it once. If
you made the certificate in step 2b, you won't be asked again after updates.

**Optional prompts you may see later:**

| Prompt | What it's for | If you say no |
|---|---|---|
| **"MitthuAI wants to control Safari/Chrome"** (Automation) | Reading the address of the current browser tab | Pages are still recorded by title, just without links |
| **Notifications** | Deadline and revision reminders | No pop-ups; reminders still show in the dashboard |

Then click 🦜 → **Open Dashboard**. Use your Mac normally for a few minutes and
the pages start filling in.

---

## 4. Using it

Open the dashboard from 🦜 → **Open Dashboard**. It opens in your browser at
`http://localhost:4789/` with your private token attached, so open it from the
menu rather than typing the address.

| Tab | What it shows |
|---|---|
| **Today** | Screen time, idle time, focus score, top apps, and a timeline. Tap a chip (Study / Work / Entertainment / Other) to correct a row. |
| **Story** | The day as activities: what you did, how long, how often you came back, your best focus block, and conclusions. Switch **Day · Week · Month**; move with ← →, a two-finger swipe, or the date picker. In Week/Month, click a day's column to open it. |
| **Trends** | Category totals over weeks and months. |
| **Search** | Search everything you've seen on screen. |
| **Brain** | Deadlines, bills, watched videos and notes it picked up. 📚 marks study material on a revision ladder. How items are found and when they remind you: [docs/REMINDERS.md](docs/REMINDERS.md), controlled in Settings → Deadlines & reminders. |
| **History** | Revision calendar with `.ics` export and Google Calendar links. |
| **Rules** | "App + title contains … → category". Applies from now on; tick *also apply to past activity* to re-tag history. |
| **Settings** | Two panes, switched at the top. **General:** pause, Open at Login, where deadlines are looked for and when you're reminded, quiet hours, revision steps, excluded apps, capture switches, video sources, AI, delete a date range, MCP setup. **🦜 Pet:** everything about Mitthu (below). |

**Menu bar 🦜:** Open Dashboard · Pause / Resume Tracking · Show Mitthu on the
desktop · Open at Login · Quit MitthuAI.

### Mitthu, the desktop parrot

A small 3D parrot sits in a corner of your desktop (still by default — drag it
anywhere). It knows your day from MitthuAI's own data and talks to you in a
glass bubble beside it:

- **Click it** for today: time on what matters to you as a small chart, your
  plans, what's due with hours left, what to revise. On a busy day it leads
  with *x/y done* and the pending list — click a task to mark it done.
- **Reminders from Brain** come from Mitthu instead of banners, on time, with
  **Open** (the mail or page it came from), **Done**, **Snooze**.
- **Follow-ups:** a few days before a deadline — *"Hey, just a follow-up — did
  you do this? You opened it in Gmail on 16 Dec."* **Done ✓**, **Not for me**
  (removes it), **See it**, or a new date — all clicks, no typing.
- **One-click questions** only when it's unsure: a video (*study, work or
  fun?* — study keeps rewatch reminders), 30+ minutes on something new or
  uncategorised (*what was it?* — remembered as a rule), a date that reads two
  ways, a missed rewatch.
- **Weekly and monthly recaps** of what you achieved. Every step it takes also
  appears in the History tab, linked to its item.
- **With AI on** (your local model, or your Claude subscription through Claude
  Code), it decides what's worth saying, which deadlines are real, whether
  you're on track, and connects the dots across what you studied this week.
  It also reads newly captured lines for exam dates and work deadlines.

Everything is in **Settings → 🦜 Pet**, including a **Log** of every message
and every exchange with the AI, word for word. How it decides, and what is
sent where: [docs/MITTHU.md](docs/MITTHU.md).

**How the Story is made.** No AI is needed. MitthuAI groups your recorded
window titles into activities and sorts them into kinds with simple word lists
(chat apps → Chatting, "lecture", course codes → Studying, and so on). Your own
Rules always win. Then it counts focus blocks, switches and glances, and writes
fill-in-the-blank conclusions that appear only when they're true for that day.
It's only as good as the titles: an app whose window is just called "Claude"
lands in *Other*. Fix those with a Rule.

---

## 5. Updating

When there's new code:

```bash
cd MitthuAI
```

```bash
git pull
```

```bash
./build.sh
```

`build.sh` quits the running copy, installs the new one and starts it. Your
data, settings, rules and token are kept. They live in
`~/Library/Application Support/MitthuAI/`, which the build never touches.

---

## Optional extras

### AI insights on the Story page

Settings → **AI insights** adds an **Ask AI** button to the Day, Week and Month
stories. It works with any **OpenAI-compatible** server:

| Server | Base URL | Key? | Cost |
|---|---|---|---|
| [LM Studio](https://lmstudio.ai) (local) | `http://localhost:1234/v1` | no | free, runs on your Mac |
| [Ollama](https://ollama.com) (local) | `http://localhost:11434/v1` | no | free, runs on your Mac |
| OpenAI | `https://api.openai.com/v1` | yes | your OpenAI account |
| OpenRouter | `https://openrouter.ai/api/v1` | yes | your OpenRouter account |
| Groq | `https://api.groq.com/openai/v1` | yes | your Groq account |

Pick a preset, type the model name (for example `llama3.2` or `gpt-4o-mini`),
add a key if needed, then press **Test**.

**It's designed to cost very little:**
- It runs only when you press the button, never in the background.
- It sends only a short summary the page already worked out (totals, top
  activities, facts): about 400 tokens. It never sends your screen text.
  Answers are capped at 300 tokens.
- Every answer is saved. A finished day, week or month is asked **once**. Today
  is re-asked only after the numbers change and 30 minutes have passed. ↻ forces
  a new answer.
- Keys are stored in the **macOS Keychain**, not in the database.

For local models, start LM Studio's local server (or Ollama) and load a model
first. Very small models sometimes don't reply in the right format; a bigger one
fixes that.

### Better search (embeddings)

Search uses Apple's on-device embeddings by default. Settings → *Search
quality* can use OpenAI `text-embedding-3-small` with your own key instead.
This **sends captured screen text to OpenAI**, so it's off unless you turn it
on.

### Connect Claude (MCP)

Settings shows these commands with your token filled in. For Claude Code:

```bash
claude mcp add --transport http mitthuai http://localhost:4789/mcp --header "Authorization: Bearer <your-token>"
```

Claude Desktop uses the same address through `npx mcp-remote`; Settings shows
the exact config. Claude gets these tools: `search_memory`, `get_timeline`,
`get_important`, `get_daily_digest`, `create_reminder`, `complete_item`,
`add_revision`.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| No bird in the menu bar, and MitthuAI isn't in Force Quit | It's a menu-bar app, so Force Quit doesn't list it. Open MitthuAI again from Applications: if the icon is hidden, it offers **Open Dashboard**, **Menu Bar Settings** and **Quit**. Right-clicking the parrot gives the same menu, and Settings → General has a **Quit** button. On macOS 26, check System Settings → Menu Bar to see whether MitthuAI is allowed. To stop it from Terminal, run `pkill -x MitthuAI`. A new install quits any older copy that's still running. |
| `xcrun: error: invalid active developer path` | The command line tools are missing; run `xcode-select --install`. |
| `./build.sh: Permission denied` | Run `chmod +x build.sh Tools/*.sh` once. |
| No 🦜 in the menu bar | The menu bar may be full. Quit a few menu-bar apps, or check Activity Monitor for "MitthuAI". If it isn't running, `open /Applications/MitthuAI.app`. |
| Story / Today stay empty, or every title is blank | Accessibility isn't allowed. In System Settings → Privacy & Security → Accessibility, remove any old MitthuAI entry with **–**, add `/Applications/MitthuAI.app` with **+**, and turn it on. |
| Asked for Accessibility after **every** update | Run `./Tools/make-signing-cert.sh`, then `./build.sh`, and allow it one last time. |
| Dashboard says *403* or *unauthorized* | Open it from 🦜 → **Open Dashboard**, which attaches your token, rather than typing the address. |
| Browser tabs have no links | Allow MitthuAI in System Settings → Privacy & Security → Automation. |
| No reminders pop up | Allow notifications in System Settings → Notifications → MitthuAI. With Mitthu on the desktop, reminders come from Mitthu instead (Settings → 🦜 Pet). |
| Mitthu's AI says "isn't signed in" or "no answer" | Claude: open Terminal, run `claude`, type `/login` once. Local model: start LM Studio (or Ollama) with the model loaded. Settings → 🦜 Pet → Log shows each attempt and its error. |
| Junk deadlines or reminders | Settings → Deadlines & reminders: switch off that kind of place, or add the site/app to *Never look on these sites or apps*. Full logic: [docs/REMINDERS.md](docs/REMINDERS.md). |
| A site or app is recorded as the wrong kind | Add a Rule (Rules tab), or tap the chip on the Today timeline. |
| You don't want something recorded | Settings → *Excluded apps*, or 🦜 → **Pause Tracking**. Password managers are excluded by default, and password fields and private browser windows are never read. |
| AI says "couldn't reach" | For local servers, make sure LM Studio/Ollama is running and a model is loaded. Check the base URL ends in `/v1`. |

---

## Uninstall

1. 🦜 → **Quit MitthuAI**.
2. Delete the app:

   ```bash
   rm -rf /Applications/MitthuAI.app
   ```

3. Delete your data. This can't be undone:

   ```bash
   rm -rf ~/Library/Application\ Support/MitthuAI
   ```

4. Optional clean-up:
   - **Accessibility:** System Settings → Privacy & Security → Accessibility:
     select MitthuAI and click **–**.
   - **Login item:** System Settings → General → Login Items: remove MitthuAI.
     If you're on macOS 12, also delete
     `~/Library/LaunchAgents/com.mitthuai.app.launchatlogin.plist`.
   - **Certificate:** Keychain Access → login → My Certificates: delete
     *MitthuAI Local Signing*.

---

## For developers

**Layout.** It's plain Swift against system frameworks, built with `swiftc`;
there's no Xcode project.

```
Sources/MitthuAI/     the app (one module, every .swift file is compiled)
  Tracker.swift         1 s sampling: front app, window, idle → events
  ContentCapture.swift  10 s: on-screen text → chunks (deduplicated)
  Extractors.swift      deadlines, bills, videos, study vs entertainment
  DateParse.swift       deadline dates (NSDataDetector, anchored to the phrase)
  Story.swift           Story page: day / week / month
  AIStory.swift         optional AI read (OpenAI-compatible, cached)
  ReminderScheduler.swift  notifications with source, link and context
  Store.swift           SQLite (WAL) + FTS5 + vectors, migrations, clean-ups
  HttpServer.swift / Api.swift / McpServer.swift   127.0.0.1:4789, REST + MCP
  DashboardHTML.swift   the whole dashboard (one embedded page)
Tools/                icon generator, signing-cert script, bundle checker
relay/                optional Node tunnel for Claude.ai web (see relay/README.md)
docs/RELEASING.md     how releases and the website download work
```

**build.sh options**

| Flag | Effect |
|---|---|
| *(none)* | build for this Mac, install into /Applications, restart it. The copy in `build/` is then removed, so Launchpad and Spotlight show only one MitthuAI |
| `--no-install` | leave the result in `build/MitthuAI.app` only |
| `--universal` | one app for both Apple Silicon and Intel (releases use this) |
| `--dmg` | also make `build/MitthuAI.dmg` (needs `pip3 install dmgbuild`) |
| `--version X.Y.Z` | stamp that version into the app |

Signing uses *MitthuAI Local Signing* when that certificate exists (set
`MITTHUAI_SIGN_IDENTITY` to use another one), and ad-hoc otherwise. CI never
installs and always signs ad-hoc.

`./Tools/verify-bundle.sh build/MitthuAI.app` (after a `--no-install` build) checks the architectures,
`Info.plist` and signature.

**CI and releases.** Every push builds on a macOS runner
([build.yml](.github/workflows/build.yml)). Pushing a `v*` tag publishes a
GitHub Release with the disk image ([release.yml](.github/workflows/release.yml)).
See [docs/RELEASING.md](docs/RELEASING.md).

**Data.** Everything is in `~/Library/Application Support/MitthuAI/mitthuai.db`:
tables `events`, `chunks`, `embeddings`, `facts`, `reminders`, `rules`, and
`settings`. Open it read-only with `sqlite3 -readonly` while the app runs.
