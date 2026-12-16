import Foundation

/// "What did I actually do today?" — the day told as activities, not apps.
///
/// The timeline stores one row per window change: 1,100 rows on a busy day,
/// most under ten seconds, labelled by app. Adding those up per app says
/// "Safari 91 minutes", which is true and tells you nothing. This turns the
/// same rows into the things you did — a ChatGPT conversation about matrices,
/// a chat with one friend, the StudyWell quests page — each with a kind
/// (study, building, chat, …), how long it held you, and how often you came
/// back to it. On top of that it finds your focus blocks and the patterns
/// worth saying out loud, and words them plainly.
///
/// Everything is computed from data already on disk, on the Mac; nothing is
/// sent anywhere.
enum Story {

    // MARK: - Kinds

    struct Kind {
        let id: String, label: String, emoji: String, color: String
    }

    /// Fixed order = fixed colours (validated against the dashboard's dark
    /// panel). "Other" is the neutral that never competes with the rest.
    static let kinds: [Kind] = [
        Kind(id: "study", label: "Studying", emoji: "📚", color: "#338ced"),
        Kind(id: "build", label: "Building & coding", emoji: "🛠️", color: "#e76624"),
        Kind(id: "chat", label: "Chatting", emoji: "💬", color: "#00a888"),
        Kind(id: "fun", label: "Entertainment", emoji: "🎬", color: "#d28e05"),
        Kind(id: "shop", label: "Shopping", emoji: "🛒", color: "#e24d8b"),
        Kind(id: "work", label: "Work & admin", emoji: "📨", color: "#0aac23"),
        Kind(id: "plan", label: "Planning & tracking", emoji: "✅", color: "#9887ef"),
        Kind(id: "other", label: "Other", emoji: "•", color: "#5b6274"),
    ]
    static func kind(_ id: String) -> Kind { kinds.first { $0.id == id } ?? kinds.last! }

    private static let chatApps = ["messages", "telegram", "whatsapp", "discord", "signal", "messenger", "instagram"]
    private static let buildApps = ["xcode", "terminal", "iterm", "visual studio code", "cursor", "github desktop",
                                    "pycharm", "intellij", "android studio", "sublime", "warp", "docker"]
    /// Words that mean you were making something. Checked before the
    /// planning words: "Build StudyWell journal report script" is building
    /// StudyWell, not checking it.
    private static let buildWords = ["build", "script", "code", "coding", "github", "localhost", "127.0.0.1", " api",
                                     "deploy", "bug", "debug", "fix ", "mcp", "swift", "javascript",
                                     "repo", "pull request", "claude code", "codex", "figma", "export"]
    private static let planWords = ["studywell", "mitthuai", "quests", "journal", "calendar", "reminders",
                                    "todo", "to-do", "ticktick", "todoist", "planner", "log productivity", "habit"]
    private static let shopWords = ["amazon.", "amazon.in", "flipkart", "myntra", "meesho", "ajio", "nykaa",
                                    "add to cart", "shopping cart", "croma", "reliance digital"]

    /// Which kind of thing this window was. Your own rule decides first, so
    /// a correction in Rules carries into the story too.
    static func classify(app: String, title: String, url: String?, store: Store) -> String {
        if let cat = store.ruleCategory(app: app, title: title) {
            switch cat {
            case "Study": return "study"
            case "Entertainment": return "fun"
            case "Work": return "work"
            default: break
            }
        }
        let a = app.lowercased(), t = title.lowercased(), u = (url ?? "").lowercased()
        let hay = t + " " + u
        if chatApps.contains(where: { a.contains($0) }) { return "chat" }
        if buildApps.contains(where: { a.contains($0) }) { return "build" }
        if buildWords.contains(where: { t.contains($0) }) { return "build" }
        if planWords.contains(where: { hay.contains($0) || a.contains($0) }) { return "plan" }
        if shopWords.contains(where: { hay.contains($0) }) { return "shop" }
        if Extractors.looksLikeEntertainment(title: title, url: url) { return "fun" }
        if Extractors.studyVerdict(app: app, title: title, url: url, store: store).study { return "study" }
        if u.contains("localhost") || u.contains("127.0.0.1") || u.contains("github.com") { return "build" }
        switch Extractors.heuristicCategory(app: app, title: title, url: url) {
        case "Entertainment": return "fun"
        case "Work": return "work"
        case "Study": return "study"
        default: return "other"
        }
    }

    // MARK: - Rows

    struct Event {
        let start: Double, end: Double, secs: Double
        let app: String, label: String, key: String, kind: String
    }

    /// The name you'd give this window: browser furniture off, the Safari
    /// profile prefix off, chat-list clutter off; a blank title becomes
    /// "browsing in Safari".
    static func label(app: String, title: String, url: String?, store: Store) -> String {
        var t = Extractors.pageTitle(app: app, title: title, store: store)
        t = Extractors.cleanTitle(t, app: app)
        t = ReminderScheduler.chatListClean(t)
        t = t.unicodeScalars.filter { !"\u{200E}\u{200F}\u{2066}\u{2067}\u{2068}\u{2069}".unicodeScalars.contains($0) }
            .map(String.init).joined()
        if let r = t.range(of: #"\s*\(\d[\d,]*\)\s*$"#, options: .regularExpression) { t.removeSubrange(r) }
        if let r = t.range(of: " @ ") { t = String(t[..<r.lowerBound]) }
        t = t.trimmingCharacters(in: .whitespaces)
        // A title that is just an address reads better as its site.
        if t.hasPrefix("http://") || t.hasPrefix("https://"), let host = URL(string: t)?.host {
            t = host.replacingOccurrences(of: "www.", with: "")
        }
        let blank = ["", "start page", "new tab", "newtab", "favourites", "favorites", "untitled", app.lowercased()]
        if blank.contains(t.lowercased()) {
            let browserPages = ["chrome://", "about:", "favorites://", "edge://", "safari-resource:"]
            if let u = url, !browserPages.contains(where: { u.hasPrefix($0) }), let host = URL(string: u)?.host {
                return host.replacingOccurrences(of: "www.", with: "")
            }
            let browsers = ["safari", "google chrome", "firefox", "arc", "brave browser", "microsoft edge"]
            return browsers.contains(app.lowercased()) ? "\(app) — new tabs & untitled pages" : app
        }
        return String(t.prefix(90))
    }

    static func events(store: Store, from: Double, to: Double) -> [Event] {
        let rows = store.db.query("""
            SELECT ts_start, ts_end, duration, app, title, url FROM events
            WHERE ts_start >= ? AND ts_start < ? AND is_idle = 0
              AND duration > 0.5 AND duration <= 21600
              AND app NOT IN ('Idle', 'Paused', 'loginwindow', 'ScreenSaverEngine')
            ORDER BY ts_start ASC
            """, [from, to])
        // A day repeats the same few hundred windows; judge each once.
        var cache: [String: (String, String)] = [:]
        return rows.map { r in
            let app = r.str("app"), title = r.str("title")
            let url = r.str("url").isEmpty ? nil : r.str("url")
            let ck = app + "\u{1}" + title + "\u{1}" + (url ?? "")
            let (lbl, kind): (String, String)
            if let hit = cache[ck] { (lbl, kind) = hit } else {
                let l = label(app: app, title: title, url: url, store: store)
                let k = classify(app: app, title: title, url: url, store: store)
                cache[ck] = (l, k); (lbl, kind) = (l, k)
            }
            return Event(start: r.double("ts_start"), end: r.double("ts_end"), secs: r.double("duration"),
                         app: app, label: lbl, key: lbl.lowercased(), kind: kind)
        }
    }

    // MARK: - Focus blocks

    struct Block { var kind: String, start: Double, end: Double, secs: Double, interrupt: Double, top: [String: Double] }

    /// One kind held, forgiving peeks elsewhere that add up to under 90 s,
    /// broken by a five-minute pause.
    static func focusBlocks(_ evs: [Event]) -> [Block] {
        var blocks: [Block] = []
        var cur: Block? = nil
        for e in evs {
            if var b = cur, e.start - b.end <= 300 {
                if e.kind == b.kind {
                    b.end = e.end; b.secs += e.secs; b.interrupt = 0
                    b.top[e.label, default: 0] += e.secs
                    cur = b; continue
                }
                b.interrupt += e.secs
                if b.interrupt < 90 { cur = b; continue }
                blocks.append(b)
            } else if let b = cur { blocks.append(b) }
            cur = Block(kind: e.kind, start: e.start, end: e.end, secs: e.secs, interrupt: 0, top: [e.label: e.secs])
        }
        if let b = cur { blocks.append(b) }
        return blocks
    }

    // MARK: - Week and month

    /// What one day boils down to, for the week and month views. Past days
    /// never change, so they are remembered; today is always recomputed.
    struct DaySum {
        var date = "", active = 0.0, switches = 0
        var kinds: [String: Double] = [:]
        var acts: [String: (kind: String, secs: Double)] = [:]
        var studyByHour: [Int: Double] = [:]
        var bestFocus = 0.0, bestFocusKind = "", bestFocusWhat = ""
        var chat: [String: Int] = [:]       // chat → visits
    }
    private static var dayCache: [String: DaySum] = [:]
    private static let cacheLock = NSLock()

    static func daySum(store: Store, date: String) -> DaySum {
        let isPast = date < isoToday()
        if isPast {
            cacheLock.lock(); defer { cacheLock.unlock() }
            if let hit = dayCache[date] { return hit }
        }
        let (s, e) = bounds(date)
        let evs = events(store: store, from: s, to: e)
        var d = DaySum(date: date)
        let cal = Calendar.current
        var lastEnd: [String: Double] = [:]
        for (i, ev) in evs.enumerated() {
            d.active += ev.secs
            d.kinds[ev.kind, default: 0] += ev.secs
            let prev = d.acts[ev.key]
            d.acts[ev.key] = (ev.kind, (prev?.secs ?? 0) + ev.secs)
            if i > 0 && evs[i - 1].key != ev.key { d.switches += 1 }
            if ev.kind == "study" {
                d.studyByHour[cal.component(.hour, from: Date(timeIntervalSince1970: ev.start)), default: 0] += ev.secs
            }
            if ev.kind == "chat" {
                if ev.start - (lastEnd[ev.label] ?? -1e12) > 60 { d.chat[ev.label, default: 0] += 1 }
                lastEnd[ev.label] = ev.end
            }
        }
        // Labels are keys lowercased; keep a readable one.
        var pretty: [String: (kind: String, secs: Double)] = [:]
        for ev in evs where pretty[ev.label] == nil { pretty[ev.label] = d.acts[ev.key] }
        d.acts = pretty
        if let b = focusBlocks(evs).filter({ ["study", "build", "work"].contains($0.kind) }).max(by: { $0.secs < $1.secs }) {
            d.bestFocus = b.secs; d.bestFocusKind = b.kind
            d.bestFocusWhat = b.top.max { $0.value < $1.value }?.key ?? ""
        }
        if isPast { cacheLock.lock(); dayCache[date] = d; cacheLock.unlock() }
        return d
    }

    /// A week (7 days ending on `date`'s week, Monday first) or a calendar
    /// month, as numbers and short insights — not paragraphs.
    static func period(store: Store, date: String, kind period: String) -> [String: Any] {
        let cal = Calendar.current
        let anchor = dateFrom(date)
        var start: Date, days: Int, title: String
        if period == "month" {
            let comps = cal.dateComponents([.year, .month], from: anchor)
            start = cal.date(from: comps)!
            days = cal.range(of: .day, in: .month, for: start)!.count
            let f = DateFormatter(); f.dateFormat = "LLLL yyyy"
            title = f.string(from: start)
        } else {
            var c = Calendar(identifier: .gregorian); c.firstWeekday = 2
            start = c.dateInterval(of: .weekOfYear, for: anchor)!.start
            days = 7
            let f = DateFormatter(); f.dateFormat = "d MMM"
            title = "Week of " + f.string(from: start)
        }
        let today = isoToday()
        func iso(_ d: Date) -> String { isoDay(d) }
        let dates = (0..<days).map { iso(cal.date(byAdding: .day, value: $0, to: start)!) }
        let sums = dates.map { $0 <= today ? daySum(store: store, date: $0) : DaySum(date: $0) }

        // The same span just before, for "more or less than last week/month".
        let prevStart: Date = period == "month" ? cal.date(byAdding: .month, value: -1, to: start)!
                                                 : cal.date(byAdding: .day, value: -7, to: start)!
        // Like for like: a span still in progress is compared with the same
        // number of days of the one before (1–16 Dec against 1–16 Nov), not
        // with all of it.
        let fullPrev = period == "month" ? cal.range(of: .day, in: .month, for: prevStart)!.count : 7
        let elapsed = dates.filter { $0 <= today }.count
        let prevDays = min(fullPrev, max(elapsed, 1))
        let prev = (0..<prevDays).map { daySum(store: store, date: iso(cal.date(byAdding: .day, value: $0, to: prevStart)!)) }

        func total(_ list: [DaySum], _ k: String? = nil) -> Double {
            list.reduce(0) { $0 + (k == nil ? $1.active : ($1.kinds[k!] ?? 0)) }
        }
        let activeDays = sums.filter { $0.active >= 1800 }
        let prevActiveDays = prev.filter { $0.active >= 1800 }
        var kindTotals: [String: Double] = [:]
        for d in sums { for (k, v) in d.kinds { kindTotals[k, default: 0] += v } }

        // Top things across the span.
        var acts: [String: (kind: String, secs: Double, days: Int)] = [:]
        for d in sums { for (l, a) in d.acts {
            let p = acts[l]; acts[l] = (a.kind, (p?.secs ?? 0) + a.secs, (p?.days ?? 0) + 1)
        } }
        let topActs = acts.sorted { $0.value.secs > $1.value.secs }.prefix(8)

        // Streak of days with at least 30 minutes of study.
        var bestStreak = 0, run = 0
        for d in sums where d.date <= today {
            if (d.kinds["study"] ?? 0) >= 1800 { run += 1; bestStreak = max(bestStreak, run) } else { run = 0 }
        }
        var studyByHour: [Int: Double] = [:]
        for d in sums { for (h, v) in d.studyByHour { studyByHour[h, default: 0] += v } }
        let bestStudyDay = sums.max { ($0.kinds["study"] ?? 0) < ($1.kinds["study"] ?? 0) }
        let bestFocus = sums.max { $0.bestFocus < $1.bestFocus }
        var weekday: [Int: (secs: Double, n: Int)] = [:]
        for d in activeDays {
            let w = cal.component(.weekday, from: dateFrom(d.date))
            let p = weekday[w] ?? (0, 0); weekday[w] = (p.secs + (d.kinds["study"] ?? 0), p.n + 1)
        }
        let bestWeekday = weekday.filter { $0.value.n > 0 }.max { $0.value.secs / Double($0.value.n) < $1.value.secs / Double($1.value.n) }
        var chats: [String: Int] = [:]
        for d in sums { for (c, v) in d.chat { chats[c, default: 0] += v } }
        let topChat = chats.max { $0.value < $1.value }

        // Short insights: a number and a few words each.
        var cards: [[String: Any]] = []
        func card(_ icon: String, _ value: String, _ label: String, _ delta: Double? = nil, _ tone: String = "info") {
            var c: [String: Any] = ["icon": icon, "value": value, "label": label, "tone": tone]
            if let d = delta { c["delta"] = d }
            cards.append(c)
        }
        func change(_ now: Double, _ before: Double) -> Double? {
            guard before >= 1800 || now >= 1800 else { return nil }
            guard before > 0 else { return nil }
            return (now - before) / before
        }
        let study = kindTotals["study"] ?? 0
        let perDay = activeDays.isEmpty ? 0 : total(activeDays) / Double(activeDays.count)
        let prevPerDay = prevActiveDays.isEmpty ? 0 : total(prevActiveDays) / Double(prevActiveDays.count)
        card("📚", dur(study), "studied", change(study, total(prev, "study")), study >= 1800 * Double(max(activeDays.count, 1)) ? "good" : "info")
        card("⏱️", dur(perDay), "on the Mac per active day", change(perDay, prevPerDay))
        card("🔥", "\(bestStreak) day\(bestStreak == 1 ? "" : "s")", "best study streak (30+ min)", nil, bestStreak >= 3 ? "good" : "info")
        if let b = bestFocus, b.bestFocus > 0 {
            card("🎯", dur(b.bestFocus), "longest focus · " + shortDay(b.date), nil, b.bestFocus >= 1500 ? "good" : "warn")
        }
        let chat = kindTotals["chat"] ?? 0
        card("💬", dur(chat), "chatting", change(chat, total(prev, "chat")), chat > study ? "warn" : "info")
        let fun = kindTotals["fun"] ?? 0
        if fun >= 600 { card("🎬", dur(fun), "entertainment", change(fun, total(prev, "fun"))) }
        let tools = (kindTotals["build"] ?? 0) + (kindTotals["plan"] ?? 0)
        if tools >= 1800 { card("🛠️", dur(tools), "building & tracking tools", change(tools, total(prev, "build") + total(prev, "plan")), tools > study * 1.3 ? "warn" : "info") }

        // Facts that need a sentence, kept to a line each.
        var facts: [[String: String]] = []
        if let d = bestStudyDay, (d.kinds["study"] ?? 0) >= 600 {
            facts.append(["icon": "🏆", "text": "Best study day: \(longDay(d.date)) — \(dur(d.kinds["study"] ?? 0))"])
        }
        if let h = studyByHour.max(by: { $0.value < $1.value }), h.value >= 900 {
            facts.append(["icon": "🕘", "text": "You study best around \(hourName(h.key))"])
        }
        if let w = bestWeekday, w.value.secs >= 900 {
            let names = DateFormatter().weekdaySymbols ?? []
            facts.append(["icon": "📅", "text": "\(names[w.key - 1])s are your strongest study days"])
        }
        if let c = topChat, c.value >= 30 {
            facts.append(["icon": "💬", "text": "\(c.key) pulled you back \(c.value) times"])
        }
        if tools > study * 1.3 && study >= 1800 {
            facts.append(["icon": "⚖️", "text": "Tools took \(dur(tools)) vs \(dur(study)) of study"])
        }
        let zero = sums.filter { $0.date <= today && $0.active >= 1800 && ($0.kinds["study"] ?? 0) < 300 }.count
        if zero >= 2 { facts.append(["icon": "🕳️", "text": "\(zero) active days with almost no study"]) }

        return [
            "period": period, "title": title, "start": dates.first!, "end": dates.last!,
            "kinds": kindsJSON(kindTotals),
            "days": sums.map { d -> [String: Any] in
                ["date": d.date, "active": d.active, "kinds": d.kinds, "future": d.date > today,
                 "focus": d.bestFocus, "switches": d.switches]
            },
            "cards": cards, "facts": facts,
            "study_by_hour": (0..<24).map { studyByHour[$0] ?? 0 },
            "top": topActs.map { ["label": $0.key, "kind": $0.value.kind, "secs": $0.value.secs, "days": $0.value.days] },
            "active_days": activeDays.count,
        ]
    }

    static func isoToday() -> String { isoDay(Date()) }
    static func isoDay(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.timeZone = TimeZone.current
        return f.string(from: d)
    }
    static func dateFrom(_ s: String) -> Date {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.timeZone = TimeZone.current
        return f.date(from: s) ?? Date()
    }
    private static func shortDay(_ s: String) -> String {
        let f = DateFormatter(); f.dateFormat = "EEE d MMM"; return f.string(from: dateFrom(s))
    }
    private static func longDay(_ s: String) -> String {
        let f = DateFormatter(); f.dateFormat = "EEEE d MMM"; return f.string(from: dateFrom(s))
    }

    // MARK: - The story

    static func build(store: Store, date: String) -> [String: Any] {
        let (dayStart, dayEnd) = bounds(date)
        let evs = events(store: store, from: dayStart, to: dayEnd)
        guard !evs.isEmpty else {
            return ["date": date, "empty": true, "headline": "Nothing recorded on this day.",
                    "kinds": kindsJSON([:]), "activities": [], "insights": [], "slots": []]
        }

        let active = evs.reduce(0) { $0 + $1.secs }
        var byKind: [String: Double] = [:]
        for e in evs { byKind[e.kind, default: 0] += e.secs }

        // Activities: same thing, wherever in the day; a "visit" is a return
        // to it after more than a minute elsewhere.
        struct Act { var apps: [String: Double] = [:], label = "", kind = "", secs = 0.0, visits = 0, first = 0.0, last = 0.0, lastEnd = -1e12
            var app: String { apps.max { $0.value < $1.value }?.key ?? "" } }
        var acts: [String: Act] = [:]
        for e in evs {
            var a = acts[e.key] ?? Act(label: e.label, kind: e.kind, first: e.start)
            a.secs += e.secs
            a.apps[e.app, default: 0] += e.secs
            if e.start - a.lastEnd > 60 { a.visits += 1 }
            a.lastEnd = e.end
            a.last = e.end
            acts[e.key] = a
        }
        let ranked = acts.values.sorted { $0.secs > $1.secs }

        // Switching: every change of activity, and how many stops were glances.
        var switches = 0
        for i in 1..<evs.count where evs[i].key != evs[i - 1].key { switches += 1 }
        let glances = evs.filter { $0.secs < 10 }.count

        // Focus blocks: one kind held, forgiving peeks elsewhere that add up
        // to under 90 s, broken by a five-minute pause.
        let blocks = focusBlocks(evs)
        let deep = blocks.filter { ["study", "build", "work"].contains($0.kind) }.max { $0.secs < $1.secs }
        let longestAny = blocks.max { $0.secs < $1.secs }

        // Hours: minutes per kind and how jumpy each hour was.
        var hours: [Int: (secs: [String: Double], switches: Int)] = [:]
        let cal = Calendar.current
        for (i, e) in evs.enumerated() {
            let h = cal.component(.hour, from: Date(timeIntervalSince1970: e.start))
            var slot = hours[h] ?? ([:], 0)
            slot.secs[e.kind, default: 0] += e.secs
            if i > 0 && evs[i - 1].key != e.key { slot.switches += 1 }
            hours[h] = slot
        }
        let busiestSwitchHour = hours.max { $0.value.switches < $1.value.switches }
        let bestStudyHour = hours.max { ($0.value.secs["study"] ?? 0) < ($1.value.secs["study"] ?? 0) }

        // Ten-minute strip of the day, coloured by what held each slot.
        let firstTs = evs.first!.start, lastTs = evs.map { $0.end }.max()!
        // Start on a whole hour of *local* time — rounding the raw timestamp
        // lands on :30 in India.
        let firstDate = Date(timeIntervalSince1970: firstTs)
        let stripStart = cal.date(bySettingHour: cal.component(.hour, from: firstDate), minute: 0, second: 0,
                                  of: firstDate)?.timeIntervalSince1970 ?? firstTs
        var slots: [[String: Any]] = []
        var t = stripStart
        while t < lastTs {
            var k: [String: Double] = [:]
            for e in evs where e.end > t && e.start < t + 600 {
                k[e.kind, default: 0] += min(e.end, t + 600) - max(e.start, t)
            }
            let top = k.max { $0.value < $1.value }
            slots.append(["ts": t, "kind": (top?.value ?? 0) >= 60 ? top!.key : "", "secs": k.values.reduce(0, +)])
            t += 600
        }

        // The week before, for "more or less than usual".
        var weekKind: [String: Double] = [:]
        var weekDays = 0
        for d in 1...7 {
            let s = dayStart - Double(d) * 86400
            let w = events(store: store, from: s, to: s + 86400)
            let total = w.reduce(0) { $0 + $1.secs }
            guard total >= 1800 else { continue }
            weekDays += 1
            for e in w { weekKind[e.kind, default: 0] += e.secs }
        }
        let weekAvg = weekDays > 0 ? weekKind.mapValues { $0 / Double(weekDays) } : [:]

        // MARK: Words
        let topKind = byKind.filter { $0.key != "other" }.max { $0.value < $1.value }
        let busy = active >= 5 * 3600 ? "A full day" : active >= 2 * 3600 ? "A steady day" : "A light day"
        var headline = "\(busy): \(dur(active)) on your Mac"
        if let tk = topKind, tk.value >= 600 { headline += ", mostly \(kind(tk.key).label.lowercased())" }
        headline += "."

        var summary = "You were on from \(clock(firstTs)) to \(clock(lastTs))."
        let named = ranked.filter { $0.secs >= 300 }.prefix(3)
        if !named.isEmpty {
            summary += " The biggest things were " + list(named.map { "\(kind($0.kind).emoji) \(short($0.label)) (\(dur($0.secs)))" }) + "."
        }

        var insights: [[String: String]] = []
        func say(_ icon: String, _ text: String, tone: String = "info") { insights.append(["icon": icon, "text": text, "tone": tone]) }

        if let d = deep, d.secs >= 15 * 60 {
            let what = d.top.max { $0.value < $1.value }?.key ?? ""
            say("🎯", "Your best focus: \(dur(d.secs)) of \(kind(d.kind).label.lowercased()) from \(clock(d.start)) to \(clock(d.end))" +
                (what.isEmpty ? "." : ", on “\(what)”."), tone: "good")
        } else if let l = longestAny {
            say("🎯", "You never stayed on one kind of work for 15 minutes. Your longest stretch on anything was \(dur(l.secs)) of \(kind(l.kind).label.lowercased()).", tone: "warn")
        }

        let study = byKind["study"] ?? 0, tools = (byKind["build"] ?? 0) + (byKind["plan"] ?? 0)
        if study >= 300, let bh = bestStudyHour, (bh.value.secs["study"] ?? 0) >= 300 {
            say("📚", "You studied \(dur(study)) in all; most of it in the \(hourName(bh.key)) hour.")
        } else if study < 300 && active >= 3600 {
            say("📚", "Almost no studying today (\(dur(study))).", tone: "warn")
        }
        if study >= 300 && tools > study * 1.3 {
            say("🛠️", "You spent more time on building and tracking your study tools (\(dur(tools))) than on studying itself (\(dur(study))).", tone: "warn")
        }

        let perHour = active > 0 ? Double(switches) / (active / 3600) : 0
        if switches >= 100 {
            var s = "You switched between things \(switches) times — about once every \(Int(active / Double(max(switches, 1))))s of screen time"
            if let bs = busiestSwitchHour, bs.value.switches >= 60 {
                s += ". The jumpiest hour was \(hourRange(bs.key)), with \(bs.value.switches) switches"
            }
            say("🔀", s + ".", tone: perHour > 120 ? "warn" : "info")
        }
        if evs.count >= 200 {
            say("👀", "\(glances) of your \(evs.count) stops lasted under 10 seconds — glances, not work.")
        }

        if let chat = ranked.filter({ $0.kind == "chat" }).max(by: { $0.visits < $1.visits }), chat.visits >= 15 {
            say("💬", "You went back to \(chat.label) (\(chat.app)) \(chat.visits) times, \(dur(chat.secs)) in all — it ran through the whole day.", tone: "warn")
        }
        if let chk = ranked.filter({ $0.kind == "plan" }).max(by: { $0.visits < $1.visits }),
           chk.visits >= 15, chk.secs / Double(chk.visits) < 90 {
            say("✅", "You opened \(chk.label) \(chk.visits) times, about \(Int(chk.secs / Double(chk.visits)))s each — checking more than doing.")
        }
        let fun = byKind["fun"] ?? 0
        if fun >= 3600 { say("🎬", "Entertainment took \(dur(fun)).", tone: "warn") }
        else if active >= 3600 { say("🎬", "Entertainment stayed small: \(dur(fun)).", tone: "good") }
        if let shop = ranked.filter({ $0.kind == "shop" }).first, (byKind["shop"] ?? 0) >= 600 {
            say("🛒", "Shopping took \(dur(byKind["shop"] ?? 0)) — mostly \(short(shop.label)).")
        }

        if weekDays >= 3 {
            var deltas: [String] = []
            for k in ["study", "build", "chat", "fun"] {
                let today = byKind[k] ?? 0, usual = weekAvg[k] ?? 0
                guard max(today, usual) >= 900 else { continue }
                if today > usual * 1.4 { deltas.append("more \(kind(k).label.lowercased()) (\(dur(today)) vs \(dur(usual)))") }
                else if today < usual * 0.6 { deltas.append("less \(kind(k).label.lowercased()) (\(dur(today)) vs \(dur(usual)))") }
            }
            if !deltas.isEmpty { say("📈", "Compared with your usual day this past week: " + list(deltas) + ".") }
        }

        // One thing to try tomorrow — aimed at the biggest problem.
        let focusHour = bestStudyHour.flatMap { ($0.value.secs["study"] ?? 0) >= 300 ? $0.key : nil }
        var tip: String
        if (deep?.secs ?? 0) < 15 * 60 || perHour > 120 {
            tip = "Pick one thing and give it 25 minutes with chats closed" + (focusHour.map { ", around \(hourName($0))" } ?? "") + "."
        } else if study >= 300 && tools > study * 1.3 {
            tip = "Study first, then work on your tools — your tools are winning the day."
        } else if study < 300 {
            tip = "Put one study block on the calendar for tomorrow — even 30 minutes."
        } else {
            tip = "Good day. Repeat your best block" + (focusHour.map { " at the same time (\(hourName($0)))" } ?? "") + "."
        }

        return [
            "date": date,
            "empty": false,
            "headline": headline,
            "summary": summary,
            "tip": tip,
            "active_secs": active,
            "first_ts": firstTs, "last_ts": lastTs,
            "switches": switches, "glances": glances, "stops": evs.count,
            "kinds": kindsJSON(byKind),
            "week_avg": weekAvg, "week_days": weekDays,
            "insights": insights,
            "slots": slots,
            "activities": ranked.prefix(40).map { a -> [String: Any] in
                ["label": a.label, "app": a.app, "kind": a.kind, "secs": a.secs,
                 "visits": a.visits, "first": a.first, "last": a.last]
            },
            "blocks": blocks.filter { $0.secs >= 600 }.sorted { $0.secs > $1.secs }.prefix(6).map { b -> [String: Any] in
                ["kind": b.kind, "start": b.start, "end": b.end, "secs": b.secs,
                 "top": b.top.max { $0.value < $1.value }?.key ?? ""]
            },
        ]
    }

    // MARK: - Helpers

    private static func kindsJSON(_ secs: [String: Double]) -> [[String: Any]] {
        return kinds.map { ["id": $0.id, "label": $0.label, "emoji": $0.emoji, "color": $0.color, "secs": secs[$0.id] ?? 0] }
    }

    private static func bounds(_ date: String) -> (Double, Double) {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        fmt.timeZone = TimeZone.current
        let d = Calendar.current.startOfDay(for: fmt.date(from: date) ?? Date())
        return (d.timeIntervalSince1970, d.timeIntervalSince1970 + 86400)
    }

    static func dur(_ s: Double) -> String {
        let m = Int((s / 60).rounded())
        if m < 1 { return "<1 min" }
        return m >= 60 ? "\(m / 60)h \(m % 60)m" : "\(m) min"
    }

    private static func clock(_ ts: Double) -> String {
        let f = DateFormatter(); f.dateFormat = "h:mm a"
        return f.string(from: Date(timeIntervalSince1970: ts))
    }

    private static func hourName(_ h: Int) -> String {
        let h12 = h % 12 == 0 ? 12 : h % 12
        return "\(h12) \(h < 12 ? "AM" : "PM")"
    }

    private static func hourRange(_ h: Int) -> String {
        let a = h % 12 == 0 ? 12 : h % 12, b = (h + 1) % 12 == 0 ? 12 : (h + 1) % 12
        return "\(a)–\(b) \((h + 1) < 12 || h + 1 == 24 ? "AM" : "PM")"
    }

    /// A long product or page title, cut at a word near 45 characters.
    private static func short(_ s: String) -> String {
        guard s.count > 48 else { return s }
        let cut = String(s.prefix(45))
        return (cut.range(of: " ", options: .backwards).map { String(cut[..<$0.lowerBound]) } ?? cut)
            .trimmingCharacters(in: CharacterSet(charactersIn: " ,|-–")) + "…"
    }

    private static func list(_ items: [String]) -> String {
        guard items.count > 1 else { return items.first ?? "" }
        return items.dropLast().joined(separator: ", ") + " and " + items.last!
    }
}
