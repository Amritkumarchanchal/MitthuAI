# MitthuAI 🦜 — Complete Website Content & Design Blueprint

> **Website Copy & Content Specification Document**  
> *Use this file as a complete, ready-to-use content blueprint for building the MitthuAI open-source website (Landing page, Features, About Us, Setup & MCP Docs).*

---

## 🌟 Brand Identity & Taglines

- **Product Name:** MitthuAI 🦜 (formerly HelloMac)
- **Primary Tagline:** *Track where you spend your time in a creative, zero-effort way — while giving your Mac a local, intelligent memory.*
- **Secondary Tagline:** *100% Offline, Privacy-First macOS Native Memory & Productivity Engine.*
- **Elevator Pitch:** MitthuAI lives quietly in your menu bar, passively logging screen text and window activity on your Mac. It turns your daily work into searchable memory, automated deadline extraction, spaced-repetition revision schedules, and long-term focus analytics — with native MCP integration for Claude.

---

## 🔝 Top 4 Hero Features (Featured at Top of Home Page)

| # | Hero Feature | Description / Highlight |
|---|---|---|
| 1️⃣ | **Creative Zero-Effort Time & Productivity Tracking** | Passively tracks every app switch, tab title, and active duration without manual toggles. Generates daily, monthly, and yearly analytics with Focus vs. Multitasking scores. |
| 2️⃣ | **Automated Fact & Deadline Extraction ("The Brain")** | On-device text analysis automatically spots bills, deadlines, and meetings from your screen (using `NSDataDetector`). Converts raw text into actionable reminders with 1-click Google Calendar / `.ics` sync. |
| 3️⃣ | **Spaced-Repetition Revision Calendar for Watched Videos** | Automatically detects when you watch educational lectures across *any* portal or app. Enrolls content into a 1/3/7/14/30-day revision schedule so you never forget what you learned. |
| 4️⃣ | **Native MCP Server for Claude Code & Desktop** | Connect your Mac's memory directly to Claude via Model Context Protocol (MCP). Ask Claude: *"What did I do last Tuesday?"*, *"Find that GPU article"*, or *"What bills are due this week?"*. |

---

## ⚡ "Something Crazy" (Unique Magic Factors to Highlight)

1. **Accessibility-Tree Text Mining (Zero Screen-Recording Overhead):**
   Unlike resource-heavy video/screenshot recorders (like Rewind or Recall) that drain your Mac's battery, MitthuAI reads window text natively via macOS Accessibility APIs (`AXReader`). Lightweight (~0% CPU, minimal disk footprint).
2. **Universal Smart Video Detection Engine:**
   Detects videos on **any site or app** (YouTube, Coursera, Moodle, Canvas, custom university portals like IITM, or local players like VLC/IINA) by weighing on-screen timecodes (`12:34 / 45:07`), audio playback, player controls, and display-awake signals — even when the page title never mentions "video"!
3. **100% Offline & Self-Contained:**
   Everything stays local in SQLite on your disk using on-device Apple `NLEmbedding` vectors. Zero cloud uploads, zero telemetry, zero monthly subscriptions.

---

# 📄 Page-by-Page Website Content

---

## Page 1: Home Page (`index.html`)

### 1. Header & Navigation Bar
- **Logo:** 🦜 **MitthuAI**
- **Nav Links:** `Features` | `Analytics` | `Connect Claude` | `About (Open Source)` | `Docs`
- **Action Buttons:** `Download / Build` (Primary CTA) | `⭐ Star on GitHub` (Secondary CTA)

---

### 2. Hero Section
- **Badge:** `Open Source • 100% Offline • Built Natively for macOS`
- **Main Heading:**
  > # Track your time creatively. Give your Mac a local, AI-powered memory.
- **Subheadline:**
  > MitthuAI passively logs what you watch, read, and do on your Mac. Get instant timeline search, automated deadline tracking, spaced-repetition study reminders, and seamless Claude integration — without sending a single byte to the cloud.
- **CTA Buttons:**
  - 🚀 **Get MitthuAI for Mac (Free)** `-> Scroll to Quick Start`
  - 📖 **Read Docs & MCP Guide**
- **Hero Visual Concept:**
  - Split view / UI Mockup showing the Mac Menu Bar Popover 🦜 on the left, and the sleek Local Dashboard (`http://localhost:4789`) on the right displaying the **Today Timeline**, **Focus Score (85% Focus)**, and **Claude MCP query example**.

---

### 3. Problem & Solution Section

#### The Problem:
- ❌ **Tab & Memory Overload:** You watched a critical lecture or read a paper last week, but can't find the tab or link anymore.
- ❌ **Forgotten Deadlines:** Important dates in emails and course portals get buried and missed.
- ❌ **Manual Time Trackers Suck:** Starting and stopping timers manually is tedious and easy to forget.
- ❌ **Privacy Fears:** Cloud-based life recorders stream your screen text to remote servers.

#### The MitthuAI Solution:
- ✅ **Passive & Automatic:** Zero manual effort — MitthuAI logs apps, tabs, and screen text in the background.
- ✅ **100% On-Device:** SQLite on disk, Apple NLEmbedding vectors, local web server. No cloud required.
- ✅ **Actionable Brain:** Turns passive reading into structured reminders, calendar events, and spaced repetition.
- ✅ **AI-Ready via MCP:** Plug your memory straight into Claude Code or Claude Desktop.

---

### 4. Top 4 Hero Features Grid

#### Card 1: 🕒 Creative Time & Productivity Analytics
- **Headline:** Track where you spend time in a creative, effortless way.
- **Body:** Automatically categorize your day into *Study, Work, Entertainment, and Other*. See your focus-vs-multitasking index, top-used apps, and tab-level breakdown over days, months, and years.
- **Visual:** Donut chart showing category breakdown + Focus Index meter (85% Focus score).

#### Card 2: 🧠 Automated Fact & Deadline Extraction
- **Headline:** Never miss a bill, deadline, or assignment again.
- **Body:** On-device date parsing (`NSDataDetector`) automatically detects due dates from emails, forms, and portals. Get automated reminders with 1-click sync to Apple Calendar or Google Calendar.
- **Visual:** Interactive preview card of a captured deadline: *"Last Date to Apply: Sep 12" -> Added to Brain*.

#### Card 3: 📚 Spaced-Repetition Revision Engine
- **Headline:** Remember everything you watch & study.
- **Body:** When you watch a lecture, MitthuAI auto-detects it and enters it into an Ebbinghaus **1/3/7/14/30-day revision ladder**. Retain knowledge effortlessly with timely nudges.
- **Visual:** Calendar view showing revision chips (**Did it ✓**, **Upcoming**, **Missed**).

#### Card 4: 🔌 Native MCP Integration — Connect Claude at Last!
- **Headline:** Give Claude full context of your Mac memory.
- **Body:** Expose your local memory as a first-class MCP tool to Claude Code or Claude Desktop. Ask Claude natural questions like: *"What did I research on GPU memory yesterday?"* or *"Summarize my focus for this week."*
- **Visual:** Terminal snippet showing `claude mcp add ...` and a chat bubble with Claude fetching memory via `search_memory`.

---

### 5. "Something Crazy" Spotlight Section (Deep-Dive Tech Magic)

> ### 🤯 How MitthuAI Does What Other Apps Can't
> 
> 1. **No Battery Drain (AXReader vs OCR Screen Recording):**  
>    Instead of taking 60 screenshots a minute and thrashing your battery with heavy OCR, MitthuAI uses macOS Accessibility APIs (`AXReader`) to extract structured text directly from window DOM trees. Lightweight, instant, and battery-friendly.
> 
> 2. **Smart Video Detection Engine (Scored Multimodality):**  
>    MitthuAI doesn't rely on domain blocklists. It detects video playback anywhere (even inside custom iFrames or local VLC files) by scoring real-time signals:
>    - ⏱️ On-screen timecode (`12:34 / 45:07`): **+3 points**
>    - 🎬 Native video player app (VLC, IINA, QuickTime): **+3 points**
>    - 🔊 System sound playing + display sleep lock: **+4 points**
>    - 🎓 Learning host (`.edu`, `.ac.in`, Moodle, Canvas): **+1 point**
>    *(Threshold of 3+ points identifies a video and starts watch-time tracking).*

---

### 6. Analytics Over Months & Years (Long-Term Productivity)
- **Heading:** High-Level Insights over Months & Years
- **Description:** MitthuAI isn't just for today. Watch your habits evolve over weeks, months, and years.
- **Feature Highlights:**
  - **3-Month & Year-Over-Year Trends:** Compare your study hours in Q1 vs Q2.
  - **Custom Rules Engine:** Teach MitthuAI how to categorize your custom workflows (e.g. `title contains "IITM" -> Study`). Rules automatically retag past history retroactively!
  - **Data Retention & Control:** Purge any date range in 1-click. You own your database (`mitthuai.db`).

---

### 7. Connect Claude (MCP Integration Section)
- **Heading:** Connect your memory to Claude in 30 seconds.
- **Copy:**  
  MitthuAI includes a built-in Model Context Protocol (MCP) server running on `http://127.0.0.1:4789/mcp`.
- **Command Snippet for Claude Code:**
  ```bash
  claude mcp add --transport http mitthuai http://localhost:4789/mcp \
    --header "Authorization: Bearer <your-token>"
  ```
- **Exposed MCP Tools:**
  - `search_memory`: Semantic + keyword search with date filters.
  - `get_timeline`: Daily session breakdowns & top apps.
  - `get_important`: Pending deadlines, bills & active revision ladders.
  - `get_daily_digest`: Readable end-of-day summary.
  - `create_reminder` / `complete_item` / `add_revision`: Full item management.

---

### 8. Footer & Open Source Badge
- **Footer Links:** GitHub Repo • License (MIT) • Privacy Specs • Issues
- **Tagline:** *Crafted with Swift for macOS. 100% Open Source.*

---

## Page 2: Product & Features Deep Dive (`features.html`)

### 1. The Timeline & Dashboard
- **Session Grouping:** Switching tabs inside an app stays as a single timeline row under the primary tab, marked with `· N tabs`.
- **Category Chips:** Instant inline tagging (`Study`, `Work`, `Entertainment`, `Other`).
- **Focus Score:** Real-time ratio of focus time vs. total categorized activity.

### 2. Hybrid Semantic + Keyword Search Engine
- **BM25 + Vector Fusion:** Reciprocal-Rank Fusion (RRF) combines exact keyword matches with Apple on-device semantic vectors (`NLEmbedding`).
- **Optional OpenAI Turbo Mode:** Paste an OpenAI key for `text-embedding-3-small` (multilingual support, stored safely in macOS Keychain).
- **Suppression of Near-Duplicates:** Cosine similarity > 0.95 suppresses redundant screen captures to save disk space.

### 3. The "Brain" Task & Deadline Manager
- **Contextual Date Recognition:** Distinguishes between historical mentions and actionable deadlines ("Last Date to Apply: Sep 12" vs "Published in 2021").
- **Sender Attribution:** Email deadlines capture sender details and Google Meet/Zoom/Teams links automatically.
- **Calendar Export:** Export `.ics` files for Apple Calendar/Outlook or click **+ GCal** for 1-click Google Calendar entry.

---

## Page 3: About Us & Open Source Philosophy (`about.html`)

### Why We Built MitthuAI
- Most productivity trackers sell your data or lock your memory behind monthly cloud subscriptions.
- We wanted a tool that treats your computer as **your personal extension** — private, fast, lightweight, and completely under your control.

### Core Principles:
1. **Local-First, Always:** Your memory database (`mitthuai.db`) lives on your hard drive. No remote servers receive your screen text.
2. **Pure Swift Native Engine:** Built with zero heavy electron dependencies. Fast startup, minimal CPU usage, native macOS feel.
3. **Open Source & Hackable:** Inspect every line of code, add custom extractors, or build your own client on top of our REST & MCP APIs.

---

## Page 4: Setup & Documentation (`docs.html`)

### Quick Start (Under 2 Minutes)
```bash
# 1. Clone the repository
git clone https://github.com/insticonnect/HelloMac.git
cd HelloMac

# 2. Build the native Swift app
./build.sh

# 3. Launch MitthuAI
open build/MitthuAI.app
```

### Required macOS Permissions
1. **Accessibility (Required):** Allows MitthuAI to read window titles and on-screen text via `AXReader`.
2. **Automation (Optional):** Enables tab-level URL reading in Safari, Chrome, Brave, Edge, Arc, and Vivaldi.
3. **Notifications (Optional):** Sends desktop notifications for deadlines and spaced-repetition study items.

---

## 🎨 Recommended UI & Website Styling Guidelines

- **Theme:** Dark Mode default with vibrant glassmorphism highlights (Deep Slate / Obsidian background `#0B0F19`, Electric Emerald `#10B981` focus accents, Violet `#8B5CF6` AI/MCP accents).
- **Typography:** Modern Sans-Serif (Inter / Outfit / SF Pro Display).
- **Interactivity:** Animated focus charts, interactive timeline demo, copy-to-clipboard buttons for terminal commands.

---
*Created for MitthuAI website implementation.*
