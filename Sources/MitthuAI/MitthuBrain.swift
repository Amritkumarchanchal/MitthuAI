import Foundation
import CoreGraphics

// Mitthu's brain: what it knows about your day, and when it speaks.
//
// The StudyWell buddy (buddy.py) watched quests and XP. Mitthu watches what
// MitthuAI already records: deadlines and bills in Brain, revision steps for
// study videos, and the day as the Story page sees it (study, chat,
// entertainment, focus blocks). Nothing here leaves the Mac unless you turn
// on smart mode, and then only a short digest (see `digest`).

// MARK: - Settings

struct MitthuMessage: Codable, Equatable {
    var id: String
    var enabled: Bool
    var start: String       // "HH:mm", local
    var end: String
    var threshold: Int      // minutes, meaning depends on the message
    var text: String
}

/// A check-in question Mitthu asks on the desktop. Answers become Brain items
/// (exams, deadlines, tasks) or plans (when you'll study or work).
struct MitthuQuestion: Codable, Equatable {
    var id: String
    var enabled: Bool
    var text: String
    var audience: String    // study, work or any — matched against "what matters most"
    var every: Int          // days between asking
    var from: String        // "HH:mm" window for asking
    var until: String
}

struct MitthuSettings: Codable, Equatable {
    // On the desktop
    var visible = true              // keep Mitthu on the desktop
    var petName = "Mitthu"
    var name = ""                   // what Mitthu calls you; empty = it asks once
    var pet = "🦜"
    var position = "bottom-right"   // bottom-right, bottom-left, top-right, top-left
    var size = 2                    // 1 small, 2 medium, 3 large
    var motion = false              // walk, play, nap and breathe. Off = a still pet
    var tracking = false            // eyes and head follow the pointer (with motion)
    var reactionMotion = false      // a short cheer or nod when it speaks, even when still
    var surface = "glass"           // glass, frost, solid
    var seconds = 15                // how long a message stays
    // Click
    var clickSummary = true
    var clickStyle = "terminal"     // terminal (typing) or instant
    var clickSpeed = "normal"       // fast, normal, slow
    // What matters most to you: auto (worked out from your time), study, work or both.
    var priority = "auto"
    var voice = "light"             // how Mitthu talks: "light" (simple English, a Hindi word now and then), "english", "hinglish"
    var askedPriority = false
    // Talking
    var talk = true                 // Mitthu says things beside the pet
    var handlesReminders = true     // deadline & revision reminders come from Mitthu, not as banners
    var start = "09:00"             // active hours for Mitthu's own messages
    var end = "23:00"
    var weekdays = [1, 2, 3, 4, 5, 6, 7]   // 1 = Monday
    var gap = 30                    // minutes between Mitthu's own messages
    var limit = 8                   // per day, 0 = no limit
    var snooze = 45
    var idle = true                 // wait while you're away
    var idleMinutes = 5
    var messages: [MitthuMessage] = MitthuSettings.defaultMessages
    // Smart mode
    var smart = false
    var smartProvider = "claude"    // claude (your subscription, via Claude Code) or ai (Settings → AI insights)
    var claudeModel = "haiku"       // haiku, sonnet, opus
    var claudePath = ""             // blank = find it
    var smartEvery = 120            // minutes between smart checks, at most
    // Check-ins: Mitthu asks, you answer, it remembers
    var followUps = true            // "did you do it?" a few days before a deadline, and just after
    var followUpDays = 3
    var followUpsPerDay = 3
    var rewatchNudges = true        // "you missed your 2nd rewatch of …"
    var askCategory = true          // "45 min on “Claude” — what was it?" after N minutes of Other
    var askCategoryMinutes = 30
    var recaps = true               // weekly (Sunday evening) and monthly (last day) achievements
    var announceNew = true          // say it the moment something new lands in Brain
    var meetingLead = 15            // minutes before a meeting to remind (0 = off); no "did you do it?" after
    var eveningRound = true         // at your usual end of day: everything pending, one by one
    var hourlyNotes = true          // the AI reads each hour of your screen into notes (and finds deadlines)
    var aiPerHour = 6               // background AI calls allowed per hour (what you ask always goes)
    var readsPerHour = 1            // how many times an hour the AI reads your screen (1–12)
    var tellInsights = true         // Mitthu says what the reads notice
    var keepReminding = true        // urgent items come back until you act on them
    var nagEvery = 120              // minutes between those
    var casualQs = true             // a curious question now and then, after a read
    var chatsPerDay = 3
    var daySession = true           // Claude / Antigravity: one conversation per day for the reads
    var pulse = true                // a short message every few minutes: today so far, usual now, the week, what's coming
    var pulseEvery = 15             // minutes (5 only while testing)
    var testing = false             // Testing: 👍/👎 on every message, a Testing tab, 5-min updates, no hourly AI cap
    var aiContext = ""              // about you, in your words — every AI request gets it
    var aiWrites = true             // the AI writes Mitthu's questions ahead of time; stored, shown when due
    var askVideos = true            // "was this video study, work or fun?" — one click, for videos it isn't sure of
    var askUnsure = true            // ask only when unsure about something it found (a date, whether it's yours)
    var askQuestions = false        // your own check-in questions below — off unless you want them
    var questionsPerDay = 2
    var questions: [MitthuQuestion] = MitthuSettings.defaultQuestions
    var planNudges = true           // speak up when what you're doing doesn't match your plan
    // The AI reads new captured text for deadlines the rules missed
    var scanText = true
    var scanProvider = "ai"         // ai (your AI insights model — local stays on this Mac) or claude
    var scanEvery = 60              // minutes
    var smartReminders = true       // the model reads each reminder first and decides how to say it
    var smartSkipNoise = true       // …and may hold back ones it thinks are noise (they're kept in the log)

    static let defaultMessages: [MitthuMessage] = [
        MitthuMessage(id: "morning", enabled: true, start: "09:00", end: "11:30", threshold: 0,
                      text: "☀️ Morning, {name}! {plan}. {nextUp}"),
        MitthuMessage(id: "studyCheer", enabled: true, start: "09:00", end: "23:00", threshold: 30,
                      text: "✨ {progress} of {goal} today, {name}. Keep it going!"),
        MitthuMessage(id: "distracted", enabled: true, start: "09:00", end: "23:00", threshold: 25,
                      text: "🌱 {name}, {value} min on {what}. One small {goal} step now?"),
        MitthuMessage(id: "focusWin", enabled: true, start: "09:00", end: "23:00", threshold: 45,
                      text: "🎯 {value} min of focus on “{what}”. Stand up for 5 minutes."),
        MitthuMessage(id: "stretch", enabled: false, start: "09:00", end: "23:00", threshold: 60,
                      text: "💧 {value} min straight at the screen, {name}. Stretch and sip some water."),
        MitthuMessage(id: "evening", enabled: true, start: "21:00", end: "23:00", threshold: 0,
                      text: "🌙 {progress} of {goal} today · best focus {bestFocus}. Tomorrow: {tomorrow}."),
    ]

    static let defaultQuestions: [MitthuQuestion] = [
        MitthuQuestion(id: "exam", enabled: false, text: "When's your next exam — which subject, and what date?",
                       audience: "study", every: 7, from: "09:00", until: "22:00"),
        MitthuQuestion(id: "studyPlan", enabled: false, text: "When will you study today, and what?",
                       audience: "study", every: 1, from: "08:00", until: "16:00"),
        MitthuQuestion(id: "workPlan", enabled: false, text: "When do you work today, and on what?",
                       audience: "work", every: 1, from: "08:00", until: "14:00"),
        MitthuQuestion(id: "task", enabled: false, text: "What's the one task that must get done today?",
                       audience: "work", every: 1, from: "08:00", until: "15:00"),
        MitthuQuestion(id: "care", enabled: false, text: "Anything you want me to take care of — a date, a task, a call?",
                       audience: "any", every: 3, from: "09:00", until: "22:00"),
    ]

    /// Earlier default texts: a message still showing one gets the new default.
    static let oldTexts: Set<String> = [
        "☀️ Morning, {name}! {dueToday} due today, {revisions} to revise. {nextUp}",
        "✨ {study} of study today, {name}. Keep it going!",
        "🌱 {name}, {value} min on {what}. One small study step now?",
        "🌙 {study} studied today · best focus {bestFocus}. Tomorrow: {tomorrow}.",
    ]

    static let messageInfo: [String: (title: String, rule: String)] = [
        "morning": ("Morning plan", "Once a day, in its window: what's due today (and to revise, if study matters to you)."),
        "studyCheer": ("Progress cheer", "Each time today's time on what matters most (study, work or both) passes another N minutes."),
        "distracted": ("Fresh start", "When the last N minutes were mostly entertainment or chat."),
        "focusWin": ("Focus win", "When one block on what matters most reaches N minutes."),
        "stretch": ("Stretch break", "After N minutes at the screen without a 5-minute pause."),
        "evening": ("Evening recap", "Once a day, in its window: study, best focus, and tomorrow."),
    ]

    static let tokens = "name pet goal progress study work chat fun bestFocus switches plan dueToday dueTomorrow overdue revisions nextUp tomorrow what value"



    var width: Double { size == 1 ? 88 : size == 3 ? 192 : 144 }

    /// Saved settings over the defaults, so a new option gets its default
    /// and a new built-in message appears for people who saved before it.
    static func load(_ raw: String?) -> MitthuSettings {
        let base = MitthuSettings()
        guard let raw = raw, let saved = AIStory.parse(raw),
              let defData = try? JSONEncoder().encode(base),
              var merged = (try? JSONSerialization.jsonObject(with: defData)) as? [String: Any] else { return base }
        for (k, v) in saved where k != "messages" && k != "questions" { merged[k] = v }
        var qs = (saved["questions"] as? [[String: Any]]) ?? []
        let haveQ = Set(qs.compactMap { $0["id"] as? String })
        if let defs = (try? JSONSerialization.jsonObject(with: JSONEncoder().encode(base.questions))) as? [[String: Any]] {
            for d in defs where !haveQ.contains(d["id"] as? String ?? "") { qs.append(d) }
        }
        merged["questions"] = qs
        var msgs = (saved["messages"] as? [[String: Any]]) ?? []
        let defaultText = Dictionary(uniqueKeysWithValues: base.messages.map { ($0.id, $0.text) })
        for i in msgs.indices {
            if let t = msgs[i]["text"] as? String, oldTexts.contains(t),
               let id = msgs[i]["id"] as? String, let d = defaultText[id] { msgs[i]["text"] = d }
        }
        let have = Set(msgs.compactMap { $0["id"] as? String })
        if let defs = (try? JSONSerialization.jsonObject(with: JSONEncoder().encode(base.messages))) as? [[String: Any]] {
            for d in defs where !have.contains(d["id"] as? String ?? "") { msgs.append(d) }
        }
        merged["messages"] = msgs
        guard let data = try? JSONSerialization.data(withJSONObject: merged),
              let s = try? JSONDecoder().decode(MitthuSettings.self, from: data) else { return base }
        return s.validated()
    }

    func validated() -> MitthuSettings {
        var s = self
        func hm(_ v: String, _ d: String) -> String {
            v.range(of: #"^([01]\d|2[0-3]):[0-5]\d$"#, options: .regularExpression) != nil ? v : d
        }
        s.petName = String(s.petName.trimmingCharacters(in: .whitespaces).prefix(24)); if s.petName.isEmpty { s.petName = "Mitthu" }
        s.name = String(s.name.trimmingCharacters(in: .whitespaces).prefix(24)); if s.name.lowercased() == "friend" { s.name = "" }
        if !mitthuPets.contains(s.pet) { s.pet = "🦜" }
        if !["bottom-right", "bottom-left", "top-right", "top-left"].contains(s.position) { s.position = "bottom-right" }
        s.size = max(1, min(3, s.size))
        if !["glass", "frost", "solid"].contains(s.surface) { s.surface = "glass" }
        s.seconds = max(5, min(60, s.seconds))
        if !["terminal", "instant"].contains(s.clickStyle) { s.clickStyle = "terminal" }
        if !["fast", "normal", "slow"].contains(s.clickSpeed) { s.clickSpeed = "normal" }
        s.start = hm(s.start, "09:00"); s.end = hm(s.end, "23:00")
        s.weekdays = Array(Set(s.weekdays.filter { (1...7).contains($0) })).sorted()
        if s.weekdays.isEmpty { s.weekdays = [1, 2, 3, 4, 5, 6, 7] }
        s.gap = max(5, min(360, s.gap)); s.limit = max(0, min(30, s.limit))
        s.snooze = max(5, min(240, s.snooze)); s.idleMinutes = max(1, min(120, s.idleMinutes))
        if !["auto", "study", "work", "both"].contains(s.priority) { s.priority = "auto" }
        if !["claude", "ai"].contains(s.smartProvider) { s.smartProvider = "claude" }
        if !["haiku", "sonnet", "opus"].contains(s.claudeModel) { s.claudeModel = "haiku" }
        s.smartEvery = max(30, min(720, s.smartEvery))
        s.scanEvery = max(15, min(720, s.scanEvery))
        if !["claude", "ai"].contains(s.scanProvider) { s.scanProvider = "ai" }
        s.questionsPerDay = max(1, min(6, s.questionsPerDay))
        s.askCategoryMinutes = max(15, min(180, s.askCategoryMinutes))
        s.aiPerHour = max(1, min(30, s.aiPerHour))
        s.readsPerHour = [1, 2, 3, 4, 6, 10, 12].contains(s.readsPerHour) ? s.readsPerHour : 1
        s.nagEvery = [60, 120, 180, 240].contains(s.nagEvery) ? s.nagEvery : 120
        s.chatsPerDay = max(1, min(8, s.chatsPerDay))
        if !["light", "hinglish", "english"].contains(s.voice) { s.voice = "light" }
        s.pulseEvery = ([10, 15, 20, 30, 60] + (s.testing ? [5] : [])).contains(s.pulseEvery) ? s.pulseEvery : 15
        s.aiContext = String(s.aiContext.prefix(800))
        s.followUpDays = max(1, min(14, s.followUpDays)); s.followUpsPerDay = max(1, min(8, s.followUpsPerDay))
        s.questions = s.questions.map { q in
            var q = q
            q.from = hm(q.from, "09:00"); q.until = hm(q.until, "22:00")
            q.every = max(1, min(60, q.every))
            q.text = String(q.text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(160))
            if !["study", "work", "any"].contains(q.audience) { q.audience = "any" }
            return q
        }.filter { !$0.text.isEmpty }
        s.messages = s.messages.map { m in
            var m = m
            m.start = hm(m.start, "09:00"); m.end = hm(m.end, "23:00")
            m.threshold = max(0, min(600, m.threshold))
            m.text = String(m.text.prefix(200))
            return m
        }
        return s
    }
}

// MARK: - What Mitthu says

struct MitthuNote {
    var id: String              // message id, "reminder", "smart", "test"
    var label: String           // small header: MITTHU, DEADLINE, REVISE, NICE WORK…
    var text: String
    var effect: String? = nil   // quest (cheer), xp (spin), comeback (heart) — the pet's reaction
    var factId: Int64? = nil    // a Brain item this is about: enables Done
    var url: String? = nil      // what Open opens
    var app: String? = nil      // fallback: the app it came from
    var urgent = false
    var choices: [String] = []  // buttons instead of Open/Snooze (the priority question)
    var question: String? = nil // a check-in question id: the bubble gets a reply box
}

/// The day as Mitthu sees it, worked out from MitthuAI's own data.
struct MitthuSnapshot {
    var study = 0.0, work = 0.0, progress = 0.0, chat = 0.0, fun = 0.0, active = 0.0
    var kinds: [String: Double] = [:]
    var top: [(label: String, kind: String, secs: Double)] = []    // today's biggest things
    var acts: [(label: String, kind: String, secs: Double)] = []   // everything today
    var doneToday: [String] = []
    var bestFocus = 0.0, bestFocusWhat = ""
    var switches = 0
    var deadlines: [(id: Int64, title: String, due: Double, kind: String, source: String, url: String)] = []
    var revisions: [(id: Int64, title: String, step: Int)] = []
    var recentDistractedMin = 0, recentWhat = ""
    var currentBlockMin = 0, currentBlockKind = "", currentBlockWhat = ""
    var sittingMin = 0
    var recentTop = ""
}

final class MitthuBrain {
    static let shared = MitthuBrain()
    private(set) var store: Store?
    private let lock = NSLock()
    private(set) var settings = MitthuSettings()

    // State, kept across restarts in the settings table.
    private struct State: Codable {
        var day = ""
        var sent: [String: Int] = [:]   // message id → times today
        var said: [String] = []         // one-off keys said today ("studyCheer:2", "focusWin:<start>")
        var last = 0.0                  // last own message
        var count = 0                   // own messages today
        var pause = 0.0
        var smartAt = 0.0
        var smartSum = ""
        var smartPick: [String: String] = [:]   // last smart answer, for the click card
        var noise: [String: Double] = [:]       // fact id → until when the model called it noise
        var held: [String] = []                 // reminders held back today
        var asked: [String: Double] = [:]       // question id → when last asked
        var qToday = 0
        var fToday = 0                          // follow-ups asked today
        var vToday = 0                          // video questions asked today
        var recap: [String: String] = [:]       // the last recap: kind, title, text, at
        var prepAt = 0.0                        // last time the AI wrote lines ahead
        var titlesAt = 0.0                      // last time the AI shortened titles
        var brainSeen: Int64 = 0                // newest Brain item already announced
        var notesUntil = 0.0                    // the AI has read your screen up to here
        var nag: [String: Double] = [:]         // urgent fact id → next time to remind
        var nagN: [String: Int] = [:]           // urgent fact id → times reminded
        var hot: [String: Double] = [:]         // fact ids the AI called important → when
        var session: [String: String] = [:]     // the day's AI thread: key, id, turns
        var nagAt = 0.0                         // last urgent reminder (any item)
        var chatAt = 0.0                        // last casual question
        var chatN = 0                           // casual questions today
        var chatQ = ""                          // the one on screen
        var pulseAt = 0.0                       // last regular update shown
        var pulseN = 0                          // regular updates today (picks the type)
        var pulsePrepAt = 0.0                   // last time the AI wrote them ahead
        var pulseTold: [String: String] = [:]   // update type → the gist of what it last told (today)
        var pulseToldText: [String: String] = [:] // update type → the facts it last told, in words
        var pulseToldAt: [String: Double] = [:] // update type → when
        var scanAfter: Int64 = 0                // last captured-text chunk the AI has read
        var scanAt = 0.0
        var unsure: [String: String] = [:]      // fact id → the question to ask about it
        var tracks: [String: [String: String]] = [:]   // deadline id → AI's on-track status today
        var x: Double? = nil, y: Double? = nil  // where you dragged Mitthu
    }
    private var state = State()

    func attach(_ store: Store) {
        self.store = store
        // Everything Mitthu said, every summary it sent to a model and what came
        // back — the Log on the Mitthu tab.
        store.db.run("""
            CREATE TABLE IF NOT EXISTS mitthu_log (
              id INTEGER PRIMARY KEY AUTOINCREMENT, ts REAL NOT NULL, kind TEXT NOT NULL,
              title TEXT, said TEXT, provider TEXT, input TEXT, output TEXT, decision TEXT,
              error TEXT, ms INTEGER, fact_id INTEGER)
            """)
        store.db.run("CREATE INDEX IF NOT EXISTS mitthu_log_ts ON mitthu_log(ts)")
        // What you told Mitthu: plans (when you'll study or work) and notes.
        // Exams, deadlines and tasks go to Brain like everything else; a row
        // here points at them so "What Mitthu knows" lists it all.
        store.db.run(MitthuBrain.notesSQL)
        store.db.run("""
            CREATE TABLE IF NOT EXISTS mitthu_titles (
              fact_id INTEGER PRIMARY KEY, orig TEXT NOT NULL, short TEXT NOT NULL, ts REAL NOT NULL)
            """)
        store.db.run("""
            CREATE TABLE IF NOT EXISTS mitthu_lines (
              key TEXT PRIMARY KEY, text TEXT NOT NULL, created_ts REAL NOT NULL, facts TEXT)
            """)
        store.db.run("ALTER TABLE mitthu_lines ADD COLUMN show_ts REAL DEFAULT 0")   // when it's due on screen (fails once it exists)
        store.db.run("DELETE FROM mitthu_lines WHERE created_ts < ?", [Date().timeIntervalSince1970 - 4 * 86400])
        store.db.run("""
            CREATE TABLE IF NOT EXISTS mitthu_memory (
              id INTEGER PRIMARY KEY AUTOINCREMENT, ts REAL NOT NULL, question TEXT, answer TEXT,
              kind TEXT NOT NULL, title TEXT, start_ts REAL, end_ts REAL, fact_id INTEGER,
              status TEXT DEFAULT 'active')
            """)
        store.db.run("DELETE FROM mitthu_log WHERE ts < ?", [Date().timeIntervalSince1970 - 90 * 86400])
        // Testing: what you thought of each message (👍/👎, a reason, your words).
        store.db.run("""
            CREATE TABLE IF NOT EXISTS mitthu_feedback (
              id INTEGER PRIMARY KEY AUTOINCREMENT, ts REAL NOT NULL, log_id INTEGER, note_id TEXT, label TEXT,
              said TEXT, vote INTEGER NOT NULL, reason TEXT DEFAULT '', comment TEXT DEFAULT '', setup TEXT,
              status TEXT DEFAULT 'new')
            """)
        settings = MitthuSettings.load(store.setting("mitthu_settings"))
        // Saved state over the defaults: a field added in a newer version
        // must not make the whole saved state unreadable (and reset it).
        if let raw = store.setting("mitthu_state"), let d = raw.data(using: .utf8),
           let saved = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
           let baseData = try? JSONEncoder().encode(State()),
           let base = try? JSONSerialization.jsonObject(with: baseData) as? [String: Any],
           let merged = try? JSONSerialization.data(withJSONObject: base.merging(saved) { _, new in new }),
           let s = try? JSONDecoder().decode(State.self, from: merged) { state = s }
    }

    func save(_ s: MitthuSettings) {
        lock.lock(); settings = s.validated(); lock.unlock()
        if let d = try? JSONEncoder().encode(settings), let str = String(data: d, encoding: .utf8) {
            store?.setSetting("mitthu_settings", str)
        }
    }

    private func persist() {
        if let d = try? JSONEncoder().encode(state), let str = String(data: d, encoding: .utf8) {
            store?.setSetting("mitthu_state", str)
        }
    }

    var savedOrigin: (Double, Double)? {
        lock.lock(); defer { lock.unlock() }
        if let x = state.x, let y = state.y { return (x, y) }
        return nil
    }
    func rememberOrigin(x: Double, y: Double) {
        lock.lock(); state.x = x; state.y = y; lock.unlock(); persist()
    }
    func forgetOrigin() { lock.lock(); state.x = nil; state.y = nil; lock.unlock(); persist() }

    var paused: Bool { state.pause > Date().timeIntervalSince1970 }
    var sentToday: Int { state.count }
    var smartPick: [String: String] { state.smartPick }
    var heldToday: [String] { state.held }

    /// "What matters most", with Auto worked out from the last two weeks.
    var priority: String { settings.priority == "auto" ? autoPriority() : settings.priority }
    var focusKinds: Set<String> {
        priority == "study" ? ["study"] : priority == "work" ? ["work", "build"] : ["study", "work", "build"]
    }
    var goal: String { priority == "study" ? "study" : priority == "work" ? "work" : "study and work" }
    private var autoCache: (day: String, value: String)?
    func autoPriority() -> String {
        let today = Story.isoToday()
        if let c = autoCache, c.day == today { return c.value }
        guard let store = store else { return "both" }
        var study = 0.0, work = 0.0
        for i in 1...14 {
            let d = Story.isoDay(Date().addingTimeInterval(-Double(i) * 86400))
            let k = Story.daySum(store: store, date: d).kinds
            study += k["study"] ?? 0
            work += (k["work"] ?? 0) + (k["build"] ?? 0)
        }
        let v = study + work < 3600 ? "both" : study >= work * 2 ? "study" : work >= study * 2 ? "work" : "both"
        autoCache = (today, v)
        return v
    }

    func setPriority(_ p: String) {
        var s = settings
        s.priority = p
        s.askedPriority = true
        save(s)
    }

    func snooze() { lock.lock(); state.pause = Date().timeIntervalSince1970 + Double(settings.snooze) * 60; lock.unlock(); persist() }
    func muteToday() {
        let tomorrow = Calendar.current.startOfDay(for: Date()).addingTimeInterval(86400)
        lock.lock(); state.pause = tomorrow.timeIntervalSince1970; lock.unlock(); persist()
    }
    func resume() { lock.lock(); state.pause = 0; lock.unlock(); persist() }

    // MARK: Reading the day

    func snapshot(now: Date = Date()) -> MitthuSnapshot {
        var s = MitthuSnapshot()
        guard let store = store else { return s }
        let nowTs = now.timeIntervalSince1970
        let dayStart = Calendar.current.startOfDay(for: now).timeIntervalSince1970
        let sum = Story.daySum(store: store, date: Story.isoDay(now))
        s.study = sum.kinds["study"] ?? 0
        s.chat = sum.kinds["chat"] ?? 0
        s.fun = sum.kinds["fun"] ?? 0
        s.work = (sum.kinds["work"] ?? 0) + (sum.kinds["build"] ?? 0)
        s.progress = focusKinds.reduce(0) { $0 + (sum.kinds[$1] ?? 0) }
        s.kinds = sum.kinds
        let acts: [(label: String, kind: String, secs: Double)] = sum.acts.map { (label: $0.key, kind: $0.value.kind, secs: $0.value.secs) }
        s.acts = acts.sorted { $0.secs > $1.secs }
        s.top = Array(s.acts.prefix(10))
        s.doneToday = store.db.query("SELECT title FROM facts WHERE status = 'done' AND done_ts >= ? ORDER BY done_ts DESC LIMIT 6",
                                     [dayStart]).map { ReminderScheduler.chatListClean($0.str("title")) }
        s.active = sum.active
        s.bestFocus = sum.bestFocus
        s.bestFocusWhat = sum.bestFocusWhat
        s.switches = sum.switches

        for f in store.db.query("""
            SELECT id, kind, title, due_ts, source, url FROM facts
            WHERE status = 'open' AND kind IN ('deadline','bill','meeting','task')
              AND due_ts IS NOT NULL AND due_ts <= ?
            ORDER BY due_ts ASC LIMIT 12
            """, [nowTs + 7 * 86400]) {
            s.deadlines.append((Int64(f.int("id")), shortTitle(Int64(f.int("id")), f.str("title")),
                                f.double("due_ts"), f.str("kind"), f.str("source"), f.str("url")))
        }
        for r in store.db.query("""
            SELECT f.id, f.title, f.source, MIN(r.interval_idx) AS step FROM reminders r JOIN facts f ON f.id = r.fact_id
            WHERE r.status = 'pending' AND r.interval_idx >= 0 AND f.status = 'open' AND r.fire_ts <= ?
            GROUP BY f.id ORDER BY MIN(r.fire_ts) LIMIT 8
            """, [dayStart + 86400]) {
            let title = Extractors.pageTitle(app: r.str("source"), title: r.str("title"), store: store)
            s.revisions.append((Int64(r.int("id")), title, r.int("step") + 1))
        }

        // The last hour, event by event, for "right now" patterns.
        let evs = Story.events(store: store, from: max(dayStart, nowTs - 3 * 3600), to: nowTs)
        // Distraction: share of the last N minutes on entertainment or chat.
        let window = Double(message("distracted")?.threshold ?? 25) * 60
        var distracted = 0.0, tops: [String: Double] = [:]
        for e in evs where e.end > nowTs - window {
            let secs = min(e.end, nowTs) - max(e.start, nowTs - window)
            guard secs > 0 else { continue }
            if e.kind == "fun" || e.kind == "chat" { distracted += secs; tops[e.label, default: 0] += secs }
        }
        if distracted >= window * 0.8 {
            s.recentDistractedMin = Int(window / 60)
            s.recentWhat = tops.max { $0.value < $1.value }?.key ?? "chats and videos"
        }
        var recent: [String: Double] = [:]
        for e in evs where e.end > nowTs - 1800 { recent[e.label, default: 0] += e.secs }
        s.recentTop = recent.max { $0.value < $1.value }?.key ?? ""
        // The block you're in now, if it's still going (ended within 2 min).
        if let b = Story.focusBlocks(evs).last, nowTs - b.end < 120, focusKinds.contains(b.kind) {
            s.currentBlockMin = Int(b.secs / 60)
            s.currentBlockKind = b.kind
            s.currentBlockWhat = b.top.max { $0.value < $1.value }?.key ?? ""
        }
        // Time at the screen since the last pause of 5 minutes or more.
        var runStart = nowTs
        var prevStart = nowTs
        for e in evs.reversed() {
            if prevStart - e.end > 300 { break }
            runStart = e.start
            prevStart = e.start
        }
        if let last = evs.last, nowTs - last.end < 300 { s.sittingMin = Int((nowTs - runStart) / 60) }
        return s
    }

    private func message(_ id: String) -> MitthuMessage? { settings.messages.first { $0.id == id } }

    // MARK: Words

    static func when(_ ts: Double) -> String {
        let cal = Calendar.current, d = Date(timeIntervalSince1970: ts)
        let t = DateFormatter(); t.dateFormat = "h:mm a"
        if ts < Date().timeIntervalSince1970 { return "overdue" }
        if cal.isDateInToday(d) { return "today " + t.string(from: d) }
        if cal.isDateInTomorrow(d) { return "tomorrow " + t.string(from: d) }
        let f = DateFormatter(); f.dateFormat = "EEE d MMM"
        return f.string(from: d)
    }

    func fields(_ s: MitthuSnapshot, value: Int = 0, what: String = "") -> [String: String] {
        let cal = Calendar.current, now = Date()
        let dueToday = s.deadlines.filter { cal.isDateInToday(Date(timeIntervalSince1970: $0.due)) && $0.due >= now.timeIntervalSince1970 }
        let dueTomorrow = s.deadlines.filter { cal.isDateInTomorrow(Date(timeIntervalSince1970: $0.due)) }
        let overdue = s.deadlines.filter { $0.due < now.timeIntervalSince1970 }
        func short(_ t: String) -> String { t.count > 48 ? String(t.prefix(46)) + "…" : t }
        var nextUp = ""
        if let d = overdue.first ?? dueToday.first { nextUp = "First: “\(short(d.title))”." }
        else if let r = s.revisions.first { nextUp = "First: revise “\(short(r.title))”." }
        else if priority == "study" { nextUp = "A clear day — pick one thing to study." }
        else if priority == "work" { nextUp = "A clear day — pick the one task that matters most." }
        else { nextUp = "A clear day — pick one thing to study or finish." }
        var plan = "\(dueToday.count + overdue.count) due today"
        if priority != "work" || !s.revisions.isEmpty { plan += ", \(s.revisions.count) to revise" }
        var tomorrow = "nothing due"
        if let d = dueTomorrow.first { tomorrow = "“\(short(d.title))” is due" + (dueTomorrow.count > 1 ? " (+\(dueTomorrow.count - 1) more)" : "") }
        return [
            "name": hasName ? settings.name : "", "pet": settings.petName,
            "goal": goal, "progress": Story.dur(s.progress), "work": Story.dur(s.work), "plan": plan,
            "study": Story.dur(s.study), "chat": Story.dur(s.chat), "fun": Story.dur(s.fun),
            "bestFocus": s.bestFocus > 0 ? Story.dur(s.bestFocus) : "none yet", "switches": String(s.switches),
            "dueToday": String(dueToday.count), "dueTomorrow": String(dueTomorrow.count), "overdue": String(overdue.count),
            "revisions": String(s.revisions.count), "nextUp": nextUp, "tomorrow": tomorrow,
            "what": short(what), "value": String(value),
        ]
    }

    /// "{name}" filled in — or, with no name yet, taken out cleanly:
    /// "Morning, {name}!" → "Morning!", "Hey {name}, just…" → "Hey, just…".
    static func nameless(_ text: String, name: String) -> String {
        guard text.contains("{name}") else { return text }
        if !name.isEmpty { return text.replacingOccurrences(of: "{name}", with: name) }
        var t = text
        for (pat, with) in [(",\\s*\\{name\\}", ""), ("\\s+\\{name\\}", ""), ("\\{name\\}[,!]?\\s*", "")] {
            t = t.replacingOccurrences(of: pat, with: with, options: .regularExpression)
        }
        return t
    }
    var hasName: Bool { !settings.name.isEmpty && settings.name.lowercased() != "friend" }
    func named(_ t: String) -> String { MitthuBrain.nameless(t, name: hasName ? settings.name : "") }
    /// For prompts: the name to use, or not to make one up.
    var callThem: String { hasName ? "call them \(settings.name)" : "you don't know their name yet: use no name, and never call them \"friend\"" }

    static func fill(_ text: String, _ f: [String: String]) -> String {
        var out = nameless(text, name: f["name"] ?? "")
        for (k, v) in f { out = out.replacingOccurrences(of: "{\(k)}", with: v) }
        return out
    }

    // MARK: Deciding

    private func inWindow(_ start: String, _ end: String, _ now: Date) -> Bool {
        let f = DateFormatter(); f.dateFormat = "HH:mm"
        let hm = f.string(from: now)
        if start == end { return true }
        return start < end ? (hm >= start && hm < end) : (hm >= start || hm < end)
    }

    static func idleSeconds() -> Double {
        [CGEventType.keyDown, .mouseMoved, .leftMouseDown, .scrollWheel].map {
            CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: $0)
        }.min() ?? 0
    }

    /// Why Mitthu can't speak on its own right now, or nil when it can.
    func blocked(now: Date = Date()) -> String? {
        let c = settings, ts = now.timeIntervalSince1970
        if !c.talk { return "Talking is off" }
        if state.pause > ts {
            let f = DateFormatter(); f.dateFormat = "EEE h:mm a"
            return "Paused until " + f.string(from: Date(timeIntervalSince1970: state.pause))
        }
        let wd = (Calendar.current.component(.weekday, from: now) + 5) % 7 + 1   // Monday = 1
        if !c.weekdays.contains(wd) || !inWindow(c.start, c.end, now) { return "Outside active hours" }
        if c.limit > 0 && state.count >= c.limit { return "Daily limit reached" }
        if state.last + Double(c.gap) * 60 > ts {
            let f = DateFormatter(); f.dateFormat = "h:mm a"
            return "Resting until " + f.string(from: Date(timeIntervalSince1970: state.last + Double(c.gap) * 60))
        }
        if c.idle && MitthuBrain.idleSeconds() >= Double(c.idleMinutes) * 60 { return "Waiting — you're away" }
        return nil
    }

    private func rollDay(_ now: Date) {
        let day = Story.isoDay(now)
        if state.day != day {
            let now = Date().timeIntervalSince1970
            state = State(day: day, pause: state.pause, smartAt: state.smartAt, smartSum: state.smartSum,
                          smartPick: state.smartPick, noise: state.noise.filter { $0.value > now },
                          asked: state.asked, recap: state.recap, titlesAt: state.titlesAt, brainSeen: state.brainSeen, notesUntil: state.notesUntil, nag: state.nag, nagN: state.nagN,
                          hot: state.hot.filter { $0.value > now - 14 * 86400 }, session: state.session, nagAt: state.nagAt, chatAt: state.chatAt, scanAfter: state.scanAfter, scanAt: state.scanAt, unsure: state.unsure, x: state.x, y: state.y)
        }
    }

    /// Each message's text right now and why it would or wouldn't be said —
    /// for the settings page.
    func previews(_ s: MitthuSnapshot, now: Date = Date()) -> [String: [String: String]] {
        var out: [String: [String: String]] = [:]
        for m in settings.messages {
            let (ok, value, what, _) = condition(m, s, now: now)
            // Not happening now: show it with example numbers instead of zeros.
            let v = ok || value > 0 ? value : max(m.threshold, 1)
            let w = !what.isEmpty ? what : (s.recentTop.isEmpty ? "YouTube" : s.recentTop)
            let text = MitthuBrain.fill(m.text, fields(s, value: v, what: w))
            let reason: String
            if !m.enabled { reason = "Off" }
            else if !inWindow(m.start, m.end, now) { reason = "Outside its window" }
            else if !ok { reason = "Not now" }
            else { reason = blocked(now: now) ?? "Ready" }
            out[m.id] = ["text": text, "reason": reason]
        }
        return out
    }

    /// Whether a message's condition holds: (holds, {value}, {what}, one-off key).
    private func condition(_ m: MitthuMessage, _ s: MitthuSnapshot, now: Date) -> (Bool, Int, String, String) {
        let n = m.threshold
        switch m.id {
        case "morning", "evening":
            return ((state.sent[m.id] ?? 0) == 0 && s.active > 0, 0, "", m.id)
        case "studyCheer":
            guard n > 0 else { return (false, 0, "", "") }
            let step = Int(s.progress / 60) / n
            return (step >= 1 && !state.said.contains("studyCheer:\(step)"), Int(s.progress / 60), "", "studyCheer:\(step)")
        case "distracted":
            guard s.recentDistractedMin > 0 else { return (false, 0, "", "") }
            // Once per stretch: a new one needs 45 min since the last.
            let key = "distracted:\(Int(now.timeIntervalSince1970 / 2700))"
            return (!state.said.contains(key) && !state.said.contains("distracted:\(Int(now.timeIntervalSince1970 / 2700) - 1)"),
                    s.recentDistractedMin, s.recentWhat, key)
        case "focusWin":
            guard n > 0, s.currentBlockMin >= n else { return (false, s.currentBlockMin, s.currentBlockWhat, "") }
            let key = "focusWin:\(s.currentBlockWhat)"
            return (!state.said.contains(key), s.currentBlockMin, s.currentBlockWhat, key)
        case "stretch":
            guard n > 0, s.sittingMin >= n else { return (false, s.sittingMin, "", "") }
            let key = "stretch:\(Int(now.timeIntervalSince1970 / Double(max(n, 30) * 60)))"
            return (!state.said.contains(key), s.sittingMin, "", key)
        default:
            return (false, 0, "", "")
        }
    }

    private static let effects = ["studyCheer": "xp", "focusWin": "quest", "distracted": "comeback",
                                  "morning": "quest", "evening": "quest"]
    private static let labels = ["morning": "GOOD MORNING", "studyCheer": "NICE WORK", "distracted": "FRESH START",
                                 "focusWin": "FOCUS WIN", "stretch": "BREAK", "evening": "TODAY"]

    /// Called every minute. Returns at most one thing to say.
    func tick(now: Date = Date()) -> MitthuNote? {
        lock.lock(); defer { lock.unlock() }
        rollDay(now)
        guard settings.visible else { return nil }
        // A plan you told Mitthu is a reminder: no gap, limit or active hours.
        if let n = planStart(now) { return n }
        // Follow-ups are about your own deadlines: they skip the gap and the
        // daily limit, but not pause, active hours or you being away.
        if canAsk(now), let n = nameDue(now) ?? followUpDue(now) ?? rewatchDue(now) ?? videoDue(now) ?? categoryDue(now) {
            if n.question?.hasPrefix("video:") == true || n.question?.hasPrefix("tag:") == true { state.vToday += 1 } else { state.fToday += 1 }
            state.last = now.timeIntervalSince1970
            persist()
            log("question", title: n.text, factId: n.factId)
            return n
        }
        guard blocked(now: now) == nil else { return nil }
        let s = snapshot(now: now)
        if let n = planCheck(now) { return n }
        if let n = confirmDue(now) {
            state.qToday += 1
            state.last = now.timeIntervalSince1970
            state.count += 1
            persist()
            log("question", title: n.text, factId: n.factId)
            return n
        }
        if let q = questionDue(now) {
            state.asked[q.id] = now.timeIntervalSince1970
            state.qToday += 1
            state.last = now.timeIntervalSince1970
            state.count += 1
            persist()
            log("question", title: q.text)
            return MitthuNote(id: "question", label: "QUICK QUESTION", text: q.text, effect: "quest", urgent: true, question: q.id)
        }
        for m in settings.messages where m.enabled && inWindow(m.start, m.end, now) {
            let (ok, value, what, key) = condition(m, s, now: now)
            guard ok else { continue }
            let text = MitthuBrain.fill(m.text, fields(s, value: value, what: what))
            state.sent[m.id, default: 0] += 1
            if !key.isEmpty { state.said.append(key) }
            state.last = now.timeIntervalSince1970
            state.count += 1
            persist()
            log("said", title: MitthuSettings.messageInfo[m.id]?.title ?? m.id, said: text)
            return MitthuNote(id: m.id, label: MitthuBrain.labels[m.id] ?? settings.petName.uppercased(),
                              text: text, effect: MitthuBrain.effects[m.id])
        }
        return nil
    }

    /// A one-off message for the settings page's "Try" buttons. Ignores limits.
    func sample(_ id: String?) -> MitthuNote {
        let s = snapshot()
        if let id = id, let m = settings.messages.first(where: { $0.id == id }) {
            let (_, value, what, _) = condition(m, s, now: Date())
            let v = value > 0 ? value : max(m.threshold, 1)
            let w = what.isEmpty ? (s.recentTop.isEmpty ? "YouTube" : s.recentTop) : what
            return MitthuNote(id: "test", label: MitthuBrain.labels[id] ?? "MITTHU",
                              text: MitthuBrain.fill(m.text, fields(s, value: v, what: w)), effect: MitthuBrain.effects[id])
        }
        return MitthuNote(id: "test", label: settings.petName.uppercased(),
                          text: "Hi {name}! I'm \(settings.petName). Click me any time for today.", effect: "quest")
    }

    func markSaid() {
        lock.lock(); state.last = Date().timeIntervalSince1970; state.count += 1; lock.unlock(); persist()
    }

    // MARK: Log

    /// kind: said (Mitthu's own message), smart (a check with the model),
    /// review (the model reading a reminder), reminder (shown as it was),
    /// held (a reminder the model called noise), choice.
    func log(_ kind: String, title: String, said: String = "", provider: String = "", input: String = "",
             output: String = "", decision: [String: Any]? = nil, error: String? = nil, ms: Int = 0, factId: Int64? = nil) {
        var dec: String? = nil
        if let d = decision, let data = try? JSONSerialization.data(withJSONObject: d, options: [.sortedKeys]) {
            dec = String(data: data, encoding: .utf8)
        }
        store?.db.run("""
            INSERT INTO mitthu_log (ts, kind, title, said, provider, input, output, decision, error, ms, fact_id)
            VALUES (?,?,?,?,?,?,?,?,?,?,?)
            """, [Date().timeIntervalSince1970, kind, String(named(title).prefix(200)), named(said), provider,
                  String(input.prefix(8000)), String(output.prefix(8000)), dec, error, ms, factId])
    }

    // MARK: Testing — feedback on what Mitthu says

    static let likeReasons = ["Helpful", "Good words", "Right time", "Funny"]
    static let dislikeReasons = ["Wrong", "Bad time", "Too long", "Hard words", "Not useful", "Repeats"]

    /// The setup a message was said under, saved with the feedback so the
    /// next build can tell what to change.
    private func setupNow() -> String {
        let c = settings
        let d: [String: Any] = ["ai": AIStory.providerName, "voice": c.voice, "goal": goal, "pulseEvery": c.pulseEvery,
                                "readsPerHour": c.readsPerHour, "smart": c.smart, "petName": c.petName]
        return (try? JSONSerialization.data(withJSONObject: d, options: [.sortedKeys])).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }

    /// 👍 (+1) or 👎 (−1) on a message the pet showed. It's tied to the log
    /// row that said it (same words, last 15 min), so "why" is right there.
    @discardableResult
    func vote(said: String, label: String, noteId: String, vote: Int, logId: Int64? = nil) -> Int64 {
        guard let store = store else { return 0 }
        let lid = logId ?? store.db.query("SELECT id FROM mitthu_log WHERE said = ? AND ts > ? ORDER BY ts DESC LIMIT 1",
                                          [said, Date().timeIntervalSince1970 - 900]).first.map { Int64($0.int("id")) }
        // One vote per message: a second tap changes it.
        if let l = lid, let old = store.db.query("SELECT id, vote FROM mitthu_feedback WHERE log_id = ?", [l]).first {
            // A changed vote drops the old reason: "Too long" isn't a reason to like it.
            let v = vote < 0 ? -1 : 1
            store.db.run("UPDATE mitthu_feedback SET vote = ?, ts = ?, reason = CASE WHEN vote = ? THEN reason ELSE '' END, status = 'new' WHERE id = ?",
                         [v, Date().timeIntervalSince1970, v, old.int("id")])
            return Int64(old.int("id"))
        }
        return store.db.run("INSERT INTO mitthu_feedback (ts, log_id, note_id, label, said, vote, setup) VALUES (?,?,?,?,?,?,?)",
                            [Date().timeIntervalSince1970, lid, noteId, label, said, vote < 0 ? -1 : 1, setupNow()])
    }

    func feedbackEdit(_ id: Int64, reason: String? = nil, comment: String? = nil, vote: Int? = nil) {
        guard let store = store else { return }
        if let r = reason { store.db.run("UPDATE mitthu_feedback SET reason = ? WHERE id = ?", [String(r.prefix(200)), id]) }
        if let c = comment { store.db.run("UPDATE mitthu_feedback SET comment = ? WHERE id = ?", [String(c.prefix(1000)), id]) }
        if let v = vote { store.db.run("UPDATE mitthu_feedback SET vote = ? WHERE id = ?", [v < 0 ? -1 : 1, id]) }
    }

    func feedbackDelete(_ id: Int64) { store?.db.run("DELETE FROM mitthu_feedback WHERE id = ?", [id]) }

    /// Everything the pet said in the last `days`, each with its feedback
    /// (if any) and why it said it — the Testing tab's list.
    func testingRows(days: Int) -> [[String: Any]] {
        guard let store = store else { return [] }
        let since = Calendar.current.startOfDay(for: Date()).timeIntervalSince1970 - Double(max(0, days - 1)) * 86400
        let fb = store.db.query("SELECT * FROM mitthu_feedback WHERE ts >= ? ORDER BY ts DESC", [since - 900])
        var byLog: [Int: [String: Any]] = [:]
        var loose: [[String: Any]] = []
        for f in fb { if f.int("log_id") > 0 { byLog[f.int("log_id")] = f } else { loose.append(f) } }
        var out: [[String: Any]] = store.db.query("""
            SELECT id, ts, kind, title, said, provider, input, output, error, ms FROM mitthu_log
            WHERE said != '' AND ts >= ? ORDER BY ts DESC LIMIT 400
            """, [since]).map { r in
            var r = r
            if let f = byLog[r.int("id")] { r["fb"] = f }
            return r
        }
        for f in loose { out.append(["id": 0, "ts": f.double("ts"), "kind": f.str("note_id"), "title": f.str("label"), "said": f.str("said"), "fb": f]) }
        return out.sorted { $0.double("ts") > $1.double("ts") }
    }

    /// The feedback as a Markdown report: what to fix in the next build.
    func testingReport(onlyNew: Bool) -> (text: String, count: Int) {
        guard let store = store else { return ("", 0) }
        let rows = store.db.query("""
            SELECT f.*, l.kind AS lkind, l.title AS ltitle, l.input AS linput, l.output AS loutput, l.provider AS lprov
            FROM mitthu_feedback f LEFT JOIN mitthu_log l ON l.id = f.log_id
            \(onlyNew ? "WHERE f.status = 'new'" : "") ORDER BY f.ts
            """)
        let df = DateFormatter(); df.dateFormat = "EEE d MMM, h:mm a"
        let up = rows.filter { $0.int("vote") > 0 }.count
        var md = "# \(settings.petName) testing feedback\n\nMade \(df.string(from: Date())) · \(rows.count) item\(rows.count == 1 ? "" : "s") · 👍 \(up) · 👎 \(rows.count - up)\n"
        var kinds: [String: (Int, Int)] = [:]
        for r in rows { let k = r.str("lkind").isEmpty ? r.str("note_id") : r.str("lkind"); var v = kinds[k] ?? (0, 0); if r.int("vote") > 0 { v.0 += 1 } else { v.1 += 1 }; kinds[k] = v }
        if !kinds.isEmpty {
            md += "\n## By message type\n\n| Type | 👍 | 👎 |\n|---|---|---|\n" + kinds.sorted { $0.key < $1.key }.map { "| \($0.key) | \($0.value.0) | \($0.value.1) |" }.joined(separator: "\n") + "\n"
        }
        for r in rows {
            md += "\n## \(r.int("vote") > 0 ? "👍" : "👎") \(df.string(from: Date(timeIntervalSince1970: r.double("ts")))) · \(r.str("lkind").isEmpty ? r.str("note_id") : r.str("lkind"))\n\n"
            md += "> \(r.str("said").replacingOccurrences(of: "\n", with: " "))\n\n"
            if !r.str("reason").isEmpty { md += "- Reason: \(r.str("reason"))\n" }
            if !r.str("comment").isEmpty { md += "- Their words: \(r.str("comment"))\n" }
            if !r.str("ltitle").isEmpty { md += "- How it was made: \(r.str("ltitle"))\(r.str("lprov").isEmpty ? "" : " · " + r.str("lprov"))\n" }
            if !r.str("setup").isEmpty { md += "- Setup: `\(r.str("setup"))`\n" }
            if !r.str("linput").isEmpty { md += "\n<details><summary>What it was given</summary>\n\n```\n\(r.str("linput").prefix(3000))\n```\n</details>\n" }
        }
        return (md, rows.count)
    }

    /// "Send to us": the report is saved where the next build session reads
    /// it (and nothing leaves this Mac). The items in it are marked sent.
    func sendTesting() -> (path: String, count: Int) {
        let r = testingReport(onlyNew: true)
        guard r.count > 0 else { return ("", 0) }
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("MitthuAI/testing", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd-HHmm"
        let url = dir.appendingPathComponent("feedback-\(f.string(from: Date())).md")
        try? r.text.write(to: url, atomically: true, encoding: .utf8)
        store?.db.run("UPDATE mitthu_feedback SET status = 'sent' WHERE status = 'new'")
        return (url.path, r.count)
    }

    func testingStats() -> [String: Any] {
        guard let store = store else { return [:] }
        let r = store.db.query("SELECT SUM(vote > 0) AS up, SUM(vote < 0) AS down, SUM(status = 'new') AS fresh FROM mitthu_feedback").first ?? [:]
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("MitthuAI/testing")
        let sent = ((try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []).filter { $0.hasSuffix(".md") }.sorted().reversed()
        return ["up": r.int("up"), "down": r.int("down"), "fresh": r.int("fresh"), "folder": dir.path, "sent": Array(sent.prefix(10)),
                "likeReasons": MitthuBrain.likeReasons, "dislikeReasons": MitthuBrain.dislikeReasons,
                "testing": settings.testing, "petName": settings.petName, "pulseEvery": settings.pulseEvery, "budget": budget, "aiCallsHour": aiCallsLastHour]
    }

    func logRows(kind: String?, limit: Int) -> [[String: Any]] {
        guard let store = store else { return [] }
        let kinds: [String]
        switch kind ?? "" {
        case "ai": kinds = ["smart", "review", "held", "scan", "prep", "recap", "ask", "round"]
        case "reminders": kinds = ["review", "reminder", "held"]
        case "said": kinds = ["said", "choice"]
        default: kinds = []
        }
        let filter = kinds.isEmpty ? "" : "WHERE kind IN (" + kinds.map { _ in "?" }.joined(separator: ",") + ")"
        return store.db.query("SELECT * FROM mitthu_log \(filter) ORDER BY ts DESC LIMIT ?", kinds + [max(1, min(500, limit))])
    }

    func clearLog() { store?.db.run("DELETE FROM mitthu_log") }

    /// "It matters": stop treating a reminder as noise.
    func unNoise(_ factId: Int64) { lock.lock(); state.noise.removeValue(forKey: String(factId)); lock.unlock(); persist() }

    // MARK: Smart mode

    var whoFor: String {
        priority == "study" ? "a student — study comes first"
            : priority == "work" ? "someone working — work comes first"
            : "someone who both studies and works — both matter"
    }

    /// What the model is told. Totals and titles MitthuAI already recorded —
    /// never the text it read off the screen. The Log shows it word for word.
    func digest(_ s: MitthuSnapshot, now: Date = Date()) -> String {
        let f = DateFormatter(); f.dateFormat = "EEE d MMM, h:mm a"
        let names = ["study": "study", "build": "coding", "work": "work", "plan": "planning", "chat": "chat",
                     "fun": "entertainment", "shop": "shopping", "other": "other"]
        var out = ["Now: \(f.string(from: now)). \(hasName ? "Name: \(settings.name)." : "Name: not known yet (use none).") They are \(whoFor)."]
        let kinds = s.kinds.filter { $0.value >= 60 }.sorted { $0.value > $1.value }
            .map { "\(names[$0.key] ?? $0.key) \(Story.dur($0.value))" }.joined(separator: ", ")
        out.append("Today on screen \(Story.dur(s.active)): \(kinds.isEmpty ? "nothing yet" : kinds). Best focus \(s.bestFocus > 0 ? Story.dur(s.bestFocus) + " on " + String(s.bestFocusWhat.prefix(50)) : "none"). App switches \(s.switches).")
        // People's names stay on the Mac: a chat is just "a chat".
        let chatLabels = Set(s.top.filter { $0.kind == "chat" }.map { $0.label })
        func shown(_ label: String, _ kind: String? = nil) -> String {
            (kind == "chat" || chatLabels.contains(label)) ? "a chat" : String(label.prefix(50))
        }
        if !s.top.isEmpty {
            out.append("Biggest things today: " + s.top.prefix(8).map { "\(shown($0.label, $0.kind)) (\(names[$0.kind] ?? $0.kind), \(Story.dur($0.secs)))" }.joined(separator: "; "))
        }
        if !s.recentTop.isEmpty { out.append("Last 30 min mostly: \(shown(s.recentTop))") }
        if s.recentDistractedMin > 0 { out.append("Distracted for the last \(s.recentDistractedMin) min (\(shown(s.recentWhat))).") }
        if s.currentBlockMin > 0 { out.append("In a \(s.currentBlockMin)-min focus block now on \(s.currentBlockWhat.prefix(50)).") }
        if s.deadlines.isEmpty { out.append("Open deadlines in the next 7 days: none.") }
        else {
            out.append("Open deadlines in the next 7 days, found automatically (id · what · due · time left · time on related things today · seen in):")
            for d in s.deadlines.prefix(10) {
                let src = ReminderScheduler.splitSource(d.source)
                out.append("- [\(d.id)] \(d.title.prefix(90)) · \(MitthuBrain.when(d.due)) · \(MitthuBrain.left(d.due)) · \(Story.dur(spentOn(d.title, s))) · \(src.app)\(src.place.isEmpty ? "" : ": " + src.place.prefix(40))")
            }
        }
        if !s.revisions.isEmpty {
            out.append("Revisions due today: " + s.revisions.prefix(5).map { "[\($0.id)] \($0.title.prefix(60)) (step \($0.step))" }.joined(separator: "; "))
        }
        if !s.doneToday.isEmpty { out.append("Already done today: " + s.doneToday.map { String($0.prefix(50)) }.joined(separator: "; ")) }
        let today = store?.db.query("SELECT title, summary FROM mitthu_notes WHERE start_ts >= ? ORDER BY start_ts DESC LIMIT 6",
                                    [Calendar.current.startOfDay(for: now).timeIntervalSince1970]) ?? []
        if !today.isEmpty { out.append("Hourly notes today (newest first): " + today.map { "\($0.str("title")) — \($0.str("summary").prefix(120))" }.joined(separator: "; ")) }
        if !state.held.isEmpty { out.append("Reminders you held back today as noise: " + state.held.prefix(5).joined(separator: "; ")) }
        if priority != "work" {
            let t = weekTopics(["study"], now: now)
            if !t.isEmpty { out.append("Studied this week: " + t.map { "\($0.label.prefix(50)) (\(Story.dur($0.secs)))" }.joined(separator: "; ")) }
        }
        if priority != "study" {
            let t = weekTopics(["work", "build", "plan"], now: now)
            if !t.isEmpty { out.append("Worked on this week: " + t.map { "\($0.label.prefix(50)) (\(Story.dur($0.secs)))" }.joined(separator: "; ")) }
        }
        // What they told Mitthu, and how today's plans are going.
        for p in plansToday(now) {
            let done = planProgress(p, now: now)
            out.append("Plan they told you: \(p.kind == "work_plan" ? "work" : "study") on “\(p.title.prefix(60))” \(MitthuBrain.range(p.start, p.end))" +
                       (p.start <= now.timeIntervalSince1970 ? " — so far \(Story.dur(done.on)) on it, \(Story.dur(done.off)) on distractions." : " — not started yet."))
        }
        if let store = store {
            let notes = store.db.query("SELECT title, ts FROM mitthu_memory WHERE status = 'active' AND kind = 'note' AND ts > ? ORDER BY ts DESC LIMIT 4",
                                       [now.timeIntervalSince1970 - 14 * 86400]).map { "“\($0.str("title").prefix(80))”" }
            if !notes.isEmpty { out.append("They also told you: " + notes.joined(separator: "; ")) }
            let said = store.db.query("SELECT ts, said FROM mitthu_log WHERE said != '' AND kind IN ('said','smart','review','plan') AND ts > ? ORDER BY ts DESC LIMIT 4",
                                      [Calendar.current.startOfDay(for: now).timeIntervalSince1970])
            if !said.isEmpty {
                let t = DateFormatter(); t.dateFormat = "h:mm a"
                out.append("You already said today (don't repeat): " + said.map { "\(t.string(from: Date(timeIntervalSince1970: $0.double("ts")))) “\($0.str("said").prefix(90))”" }.joined(separator: "; "))
            }
        }
        return out.joined(separator: "\n")
    }

    /// What every AI request is told about MitthuAI's data and about you —
    /// shown word for word in Settings → Pet → "What the AI is told".
    static let glossary = """
        How to read this data (from MitthuAI, an app on the user's Mac that notes what's on screen): \
        kinds of time — study (courses, lectures, revision, practice questions), coding (building software), work (job tasks, documents, meetings), \
        planning (notes, calendars, task tools, this app), chat (messaging), entertainment (videos for fun, films, games, social feeds), shopping, other (couldn't tell). \
        A focus block is a stretch on one kind of thing without long breaks; best focus is the longest. \
        Deadlines are found automatically in mail, web pages and documents, or told by the user; "seen in" says where. \
        Revisions are rewatch steps for study videos, spaced 1, 3, 7, 14 and 30 days apart. "Done" means the user marked it done. All times are the user's local time.
        """

    /// Morning, afternoon… with the clock, so the tone and emoji fit the moment.
    static func partOfDay(_ d: Date = Date()) -> String {
        let h = Calendar.current.component(.hour, from: d)
        let f = DateFormatter(); f.dateFormat = "h:mm a"
        let part = h < 5 ? "late night" : h < 12 ? "morning" : h < 17 ? "afternoon" : h < 21 ? "evening" : "night"
        return "\(part) (\(f.string(from: d)))"
    }

    /// How every message to the user should sound: simple everyday words,
    /// straight from their data — Hinglish or English, as set in Pet → Look.
    func voiceRule(at d: Date = Date(), past: Bool = false) -> String {
        let common = "Talk straight from their data, like you're looking at it with them — what you see, what it means, what to do. " +
            "No metaphors, no poetic or fancy words, no lecture. Short, friendly sentences. " +
            (past ? "This is about a day that's over: talk about it in the past, and don't bring up what time it is now. One emoji that fits what happened (a win 🎉, a slow day 🌱, too much scrolling 📱)."
                  : "One emoji that fits the moment and the time of day (morning start 🌿 or ☀️, a break ☕, evening 🌆, night 🌙, a win 🎉, urgent 🔥). It's \(MitthuBrain.partOfDay(d)) now.")
        let easy = "Use only easy, common words — no hard or fancy English (not “cannibalizing”, “fragmenting”, “momentum”, “outlasting”). "
        if settings.voice == "english" {
            return "How to talk: plain, simple English, like a friend texting — e.g. “I see you’re enjoying music this morning, nice! Let’s start one small study block 🌿”. " + easy + common
        }
        if settings.voice == "light" {
            return "How to talk: plain, simple English, like a friend texting — e.g. “I see you’re enjoying music this morning, that’s nice! Let’s start one small study block 🌿”. " + easy +
                "Only now and then — not in every message, and never more than one or two words — use a common Hindi word in Roman letters (acha, chalo, bas, thoda). Most messages have none. " + common
        }
        return "How to talk: simple everyday Hinglish, the way friends in India text — mostly easy English with common Hindi words in Roman letters " +
            "(acha, chalo, yaar, abhi, thoda, bas, kal, ekdum, sahi hai), e.g. “I see subah se music chal raha hai — acha hai! Chalo ab ek chhota study block karte hain 🌿”. " +
            "Never formal or pure Hindi, never Devanagari, not too much Hindi either. " + common
    }

    var aboutForAI: String {
        var out = [MitthuBrain.glossary]
        let me = settings.aiContext.trimmingCharacters(in: .whitespacesAndNewlines)
        if !me.isEmpty { out.append("About the user, in their own words: \(me)") }
        if let rows = store?.db.query("SELECT app, title_pattern, category FROM rules WHERE title_pattern != '' ORDER BY id DESC LIMIT 15"), !rows.isEmpty {
            out.append("Their own tags (title contains → kind): " + rows.map { "“\($0.str("title_pattern").prefix(40))” → \($0.str("category"))" }.joined(separator: "; "))
        }
        return out.joined(separator: "\n")
    }

    var smartSystem: String {
        """
        You are \(settings.petName), a small parrot that lives on the user's Mac desktop and keeps them on track. The user is \(whoFor). \
        You get a summary of their day and their open deadlines. The deadlines were picked up automatically from mail and web pages, so some are noise (newsletters, promos, sales, things that aren't theirs). \
        Decide whether there's ONE thing worth saying right now. Most of the time the right answer is to say nothing. \
        Speak up for: a deadline that is clearly real and important (exams, applications, fees, assignments, bills, work deliverables) and due soon; revisions due today; a long distraction from what matters to them; a good streak worth one line of praise. \
        Never invent facts, never repeat a list, never nag about something already done. \
        Reply with JSON only: {"say": "max 22 words, warm, direct, uses their name, or empty", \
        "about": "deadline|revision|progress|break|none", "fact_id": number or null, "urgency": "none|normal|high", \
        "important": [ids of the deadlines that look real and important], "why": "one short line: your reasoning", \
        "insight": "always fill, max 30 words — \(priority == "work" ? "a practical suggestion from what they worked on this week and their deadlines: what to do next, and what's slipping" : priority == "study" ? "connect the dots between what they studied today and this week: how the topics link, a gap, and what to revise or learn next" : "connect the dots between their study and work this week: how topics link, what's slipping, what to do next")", \
        "tracks": [{"id": deadline id, "status": "on track|behind|at risk", "note": "max 8 words, from time left and time spent on related things"}]}
        Write "say" and "insight" this way — \(voiceRule())
        \(aboutForAI)
        """
    }

    func smartParse(_ text: String) -> [String: Any]? {
        var t = text
        if let r = t.range(of: "</think>") { t = String(t[r.upperBound...]) }
        guard let a = t.firstIndex(of: "{"), let b = t.lastIndex(of: "}"), a < b else { return nil }
        return AIStory.parse(String(t[a...b]))
    }

    /// Time for a smart check? (Settings → smart mode, at most every N
    /// minutes, only when something changed, only when Mitthu may speak.)
    func smartDue(now: Date = Date()) -> (digest: String, sum: String, snapshot: MitthuSnapshot)? {
        lock.lock(); defer { lock.unlock() }
        guard settings.visible, settings.smart, blocked(now: now) == nil, callsInHour() < budget,
              now.timeIntervalSince1970 - state.smartAt >= Double(settings.smartEvery) * 60 else { return nil }
        let s = snapshot(now: now)
        // Half-hour numbers, so a minute more of study doesn't count as news.
        let sum = "\(s.deadlines.map { $0.id })|\(s.revisions.map { $0.id })|\(Int(s.progress / 1800))|\(Int(s.fun / 1800))|\(s.recentDistractedMin > 0)|\(priority)"
        if sum == state.smartSum { state.smartAt = now.timeIntervalSince1970; persist(); return nil }
        return (digest(s, now: now), sum, s)
    }

    struct ModelReply { var answer: [String: Any]?; var error: String?; var raw: String; var ms: Int; var provider: String }

    var providerName: String { AIStory.providerName }
    func providerName(_ p: String) -> String { AIStory.providerName }

    /// Ask a model (the smart-mode one unless told otherwise). Blocking — call off the main thread.
    func askModel(system: String, user: String, maxTokens: Int = 300, provider: String? = nil, session: AISession? = nil) -> ModelReply {
        let t0 = Date()
        var raw = ""
        lock.lock(); aiCalls.append(t0.timeIntervalSince1970); lock.unlock()
        // One AI for everything: whatever Settings → General → AI is set to.
        let providerName = AIStory.providerName
        let capture: (String) -> [String: Any]? = { [weak self] text in raw = text; return self?.smartParse(text) }
        guard AIStory.isReady else {
            return ModelReply(answer: nil, error: "Set up AI in Settings → General → AI first.", raw: "", ms: 0, provider: providerName)
        }
        let r = AIStory.ask(AIStory.settings(), user: user, maxTokens: maxTokens, system: system, parse: capture, session: session)
        return ModelReply(answer: r.answer, error: r.error, raw: raw, ms: Int(Date().timeIntervalSince(t0) * 1000), provider: providerName)
    }

    /// One smart check, start to finish, logged. Returns what to say, if anything.
    func runSmart(digest: String, sum: String, snapshot s: MitthuSnapshot, manual: Bool = false) -> (note: MitthuNote?, reply: ModelReply) {
        let r = askModel(system: smartSystem, user: digest, maxTokens: 600)
        guard let a = r.answer else {
            log("smart", title: manual ? "Ask now — no answer" : "Smart check — no answer", provider: r.provider,
                input: digest, output: r.raw, error: r.error, ms: r.ms)
            // Try again at the next interval, not every minute.
            lock.lock(); state.smartAt = Date().timeIntervalSince1970; lock.unlock(); persist()
            return (nil, r)
        }
        let note = smartNote(a, sum: sum, snapshot: s)
        var dec = a
        dec["priority"] = priority
        log("smart", title: note == nil ? "Smart check — nothing worth saying" : "Smart check — said something",
            said: note?.text ?? "", provider: r.provider, input: digest, output: r.raw, decision: dec, ms: r.ms, factId: note?.factId)
        return (note, r)
    }

    /// Turn a smart answer into something to say, and remember it.
    func smartNote(_ a: [String: Any], sum: String, snapshot s: MitthuSnapshot) -> MitthuNote? {
        lock.lock(); defer { lock.unlock() }
        state.smartAt = Date().timeIntervalSince1970
        state.smartSum = sum
        let say = (a["say"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let about = a["about"] as? String ?? "none"
        let important = MitthuBrain.ids(a["important"])
        let names = s.deadlines.filter { important.contains($0.id) }.map { $0.title }
        for t in (a["tracks"] as? [[String: Any]] ?? []) {
            guard let id = MitthuBrain.ids([t["id"] as Any]).first.map({ String($0) }) else { continue }
            state.tracks[id] = ["status": t["status"] as? String ?? "", "note": t["note"] as? String ?? ""]
        }
        state.smartPick = ["say": say, "about": about, "why": a["why"] as? String ?? "",
                           "insight": String((a["insight"] as? String ?? "").prefix(260)),
                           "important": names.prefix(3).joined(separator: " · "),
                           "importantIds": s.deadlines.filter { important.contains($0.id) }.prefix(3).map { String($0.id) }.joined(separator: ","),
                           "at": String(Int(Date().timeIntervalSince1970))]
        persist()
        guard !say.isEmpty, about != "none", (a["urgency"] as? String ?? "none") != "none" else { return nil }
        let fid = (a["fact_id"] as? Int).map(Int64.init) ?? (a["fact_id"] as? Double).map { Int64($0) }
        let d = s.deadlines.first { $0.id == fid }
        state.last = Date().timeIntervalSince1970
        state.count += 1
        persist()
        return MitthuNote(id: "smart", label: about == "deadline" ? "DEADLINE" : about == "revision" ? "REVISE" : settings.petName.uppercased(),
                          text: String(say.prefix(220)),
                          effect: about == "progress" ? "xp" : about == "break" ? "comeback" : nil,
                          factId: d?.id ?? (about == "revision" ? s.revisions.first { $0.id == fid }?.id : nil),
                          url: d.flatMap { $0.url.isEmpty ? nil : $0.url },
                          app: d.map { ReminderScheduler.splitSource($0.source).app },
                          urgent: (a["urgency"] as? String) == "high")
    }

    // MARK: Plans you told Mitthu

    struct Plan { var id: Int64, kind: String, title: String, start: Double, end: Double }

    static func range(_ a: Double, _ b: Double) -> String {
        let t = DateFormatter(); t.dateFormat = "h:mm a"
        let d = Date(timeIntervalSince1970: a)
        let day = Calendar.current.isDateInToday(d) ? "" : (Calendar.current.isDateInTomorrow(d) ? "tomorrow " : { let f = DateFormatter(); f.dateFormat = "EEE d MMM "; return f.string(from: d) }())
        return day + t.string(from: d) + "–" + t.string(from: Date(timeIntervalSince1970: b))
    }

    func plansToday(_ now: Date) -> [Plan] {
        guard let store = store else { return [] }
        let day = Calendar.current.startOfDay(for: now).timeIntervalSince1970
        return store.db.query("""
            SELECT id, kind, title, start_ts, end_ts FROM mitthu_memory
            WHERE status = 'active' AND kind IN ('study_plan','work_plan') AND end_ts > ? AND start_ts < ?
            ORDER BY start_ts
            """, [day, day + 86400]).map {
            Plan(id: Int64($0.int("id")), kind: $0.str("kind"), title: $0.str("title"), start: $0.double("start_ts"), end: $0.double("end_ts"))
        }
    }

    private func planKinds(_ p: Plan) -> Set<String> { p.kind == "work_plan" ? ["work", "build", "plan"] : ["study"] }

    /// Time on the plan's kind of thing, and on distractions, inside its window so far.
    func planProgress(_ p: Plan, now: Date, from: Double? = nil) -> (on: Double, off: Double, top: String) {
        guard let store = store else { return (0, 0, "") }
        let a = max(from ?? p.start, p.start), b = min(now.timeIntervalSince1970, p.end)
        guard b > a else { return (0, 0, "") }
        var on = 0.0, off = 0.0, tops: [String: Double] = [:]
        let kinds = planKinds(p)
        for e in Story.events(store: store, from: a, to: b) {
            let secs = min(e.end, b) - max(e.start, a)
            guard secs > 0 else { continue }
            if kinds.contains(e.kind) { on += secs }
            else if ["fun", "chat", "shop"].contains(e.kind) { off += secs; tops[e.kind == "chat" ? "chats" : e.label, default: 0] += secs }
        }
        return (on, off, tops.max { $0.value < $1.value }?.key ?? "")
    }

    /// "Your study time starts now" — once per plan, when you're at the Mac.
    private func planStart(_ now: Date) -> MitthuNote? {
        guard settings.planNudges else { return nil }
        let ts = now.timeIntervalSince1970
        for p in plansToday(now) where p.start <= ts && ts < p.end && !state.said.contains("planStart:\(p.id)") {
            guard MitthuBrain.idleSeconds() < 300 else { return nil }
            state.said.append("planStart:\(p.id)")
            persist()
            let what = p.kind == "work_plan" ? "work" : "study"
            let late = ts - p.start > 600
            let text = late ? "⏰ Your \(what) time on “\(p.title)” started at \(MitthuBrain.range(p.start, p.end).components(separatedBy: "–")[0]) — still on?"
                            : "⏰ \(what.capitalized) time: “\(p.title)”, \(MitthuBrain.range(p.start, p.end)). Ready, {name}?"
            log("plan", title: "Plan started: \(p.title)", said: text)
            return MitthuNote(id: "plan", label: what == "work" ? "WORK TIME" : "STUDY TIME", text: text, effect: "quest", urgent: true)
        }
        return nil
    }

    /// During a plan: drifting off it? At the end: how it went.
    private func planCheck(_ now: Date) -> MitthuNote? {
        guard settings.planNudges else { return nil }
        let ts = now.timeIntervalSince1970
        for p in plansToday(now) {
            let what = p.kind == "work_plan" ? "work" : "study"
            if ts >= p.end && ts - p.end < 1800 && !state.said.contains("planEnd:\(p.id)") {
                state.said.append("planEnd:\(p.id)")
                let g = planProgress(p, now: now)
                let share = g.on / max(1, p.end - p.start)
                let text = share >= 0.5 ? "✅ \(what.capitalized) time done — \(Story.dur(g.on)) on “\(p.title)”. Well done, {name}!"
                    : "🌱 \(what.capitalized) time for “\(p.title)” is over — \(Story.dur(g.on)) on it. Want to tell me a new time? Click me."
                state.last = ts; state.count += 1; persist()
                log("plan", title: "Plan ended: \(p.title)", said: text, decision: ["on": Int(g.on), "off": Int(g.off)])
                return MitthuNote(id: "plan", label: share >= 0.5 ? "NICE WORK" : "PLAN", text: text, effect: share >= 0.5 ? "xp" : "comeback")
            }
            guard p.start + 900 <= ts && ts < p.end else { continue }
            let g = planProgress(p, now: now, from: ts - 900)
            let key = "planOff:\(p.id):\(Int(ts / 1800))"
            if g.off >= 600 && !state.said.contains(key) {
                state.said.append(key)
                let text = "📌 It's your \(what) time for “\(p.title)”, but the last \(Int(g.off / 60)) min went to \(g.top.prefix(40)). Back to it?"
                state.last = ts; state.count += 1; persist()
                log("plan", title: "Off plan: \(p.title)", said: text, decision: ["on": Int(g.on), "off": Int(g.off), "top": g.top])
                return MitthuNote(id: "plan", label: "BACK TO IT", text: text, effect: "comeback")
            }
        }
        return nil
    }

    // MARK: Deadlines: time left, time spent, on track?

    static func left(_ due: Double) -> String {
        let secs = due - Date().timeIntervalSince1970
        if secs < 0 { return "overdue" }
        let h = Int(secs / 3600), m = Int(secs.truncatingRemainder(dividingBy: 3600) / 60)
        if h < 1 { return "\(m)m left" }
        if h < 48 { return "\(h)h left" }
        return "\(h / 24)d \(h % 24)h left"
    }

    private static let stop: Set<String> = ["with", "from", "that", "this", "your", "have", "will", "date", "last", "before",
        "submit", "submission", "deadline", "today", "tomorrow", "exam", "please", "due", "the", "and", "for", "apply", "application"]
    static func words(_ t: String) -> Set<String> {
        Set(t.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
            .filter { $0.count >= 4 && !stop.contains($0) })
    }

    /// Time today on things whose titles share words with the deadline's.
    func spentOn(_ title: String, _ s: MitthuSnapshot) -> Double {
        let w = MitthuBrain.words(title)
        guard !w.isEmpty else { return 0 }
        let need = w.count >= 4 ? 2 : 1
        return s.acts.filter { !["fun", "chat", "shop"].contains($0.kind) && MitthuBrain.words($0.label).intersection(w).count >= need }
            .reduce(0) { $0 + $1.secs }
    }

    struct Track { var id: Int64, title: String, due: Double, kind: String, left: String, spent: Double, status: String, note: String }
    func tracks(_ s: MitthuSnapshot) -> [Track] {
        s.deadlines.map { d in
            let ai = state.tracks[String(d.id)]
            return Track(id: d.id, title: d.title, due: d.due, kind: d.kind, left: MitthuBrain.left(d.due), spent: spentOn(d.title, s),
                         status: ai?["status"] ?? "", note: ai?["note"] ?? "")
        }
    }

    /// The week's topics for a set of Story kinds — what the AI connects.
    func weekTopics(_ kinds: Set<String>, now: Date = Date()) -> [(label: String, secs: Double)] {
        guard let store = store else { return [] }
        var all: [String: Double] = [:]
        for i in 0..<7 {
            for (label, a) in Story.daySum(store: store, date: Story.isoDay(now.addingTimeInterval(-Double(i) * 86400))).acts where kinds.contains(a.kind) {
                all[label, default: 0] += a.secs
            }
        }
        return all.filter { $0.value >= 300 }.sorted { $0.value > $1.value }.prefix(10).map { (label: $0.key, secs: $0.value) }
    }

    /// The bars on the click card and in Settings: what you studied or worked on today.
    func bars(_ s: MitthuSnapshot) -> (title: String, rows: [(label: String, kind: String, secs: Double)]) {
        let kinds: Set<String> = priority == "study" ? ["study"] : priority == "work" ? ["work", "build", "plan"] : ["study", "work", "build", "plan"]
        let title = priority == "study" ? "STUDIED TODAY" : priority == "work" ? "WORKED ON TODAY" : "STUDY & WORK TODAY"
        return (title, Array(s.acts.filter { kinds.contains($0.kind) && $0.secs >= 60 }.prefix(5)))
    }

    /// Everything Mitthu sees today, for Settings → Pet.
    func todayView() -> [String: Any] {
        let s = snapshot()
        let b = bars(s)
        lock.lock(); let tr = tracks(s); let pick = state.smartPick; lock.unlock()
        return [
            "priority": priority, "auto": settings.priority == "auto", "goal": goal,
            "progress": Story.dur(s.progress), "barsTitle": b.title,
            "bars": b.rows.map { ["label": $0.label, "kind": $0.kind, "secs": Int($0.secs), "dur": Story.dur($0.secs)] },
            "deadlines": tr.map { t -> [String: Any] in
                let row = store?.db.query("SELECT url, title FROM facts WHERE id = ?", [t.id]).first
                return ["id": t.id, "title": t.title, "due": t.due, "left": t.left, "spent": Story.dur(t.spent),
                        "url": ReminderScheduler.bestLink(row?.str("url") ?? "", title: row?.str("title") ?? t.title, store: store),
                        "kind": t.kind, "spentSecs": Int(t.spent), "status": t.status, "note": t.note] },
            "revisions": s.revisions.map { ["title": $0.title, "step": $0.step] },
            "plans": plansToday(Date()).map { ["title": $0.title, "kind": $0.kind, "range": MitthuBrain.range($0.start, $0.end)] },
            "insight": pick["insight"] ?? "", "insightAt": pick["at"] ?? "",
        ]
    }

    // MARK: Follow-ups

    /// Talk on, not paused or muted, in active hours, you're at the Mac, and
    /// nothing said in the last 10 minutes.
    private func canAsk(_ now: Date) -> Bool {
        let c = settings, ts = now.timeIntervalSince1970
        guard c.talk, state.pause <= ts, ts - state.last >= 600 else { return false }
        let wd = (Calendar.current.component(.weekday, from: now) + 5) % 7 + 1
        guard c.weekdays.contains(wd), inWindow(c.start, c.end, now) else { return false }
        return MitthuBrain.idleSeconds() < Double(c.idleMinutes) * 60
    }

    static func day(_ ts: Double) -> String {
        let f = DateFormatter(); f.dateFormat = "EEE d MMM"; return f.string(from: Date(timeIntervalSince1970: ts))
    }

    /// The follow-up for one Brain item, worded by where it stands.
    func followUpNote(_ r: [String: Any]) -> MitthuNote {
        let id = Int64(r.int("id")), due = r.double("due_ts"), created = r.double("created_ts")
        let title = shortTitle(id, r.str("title"))
        let src = ReminderScheduler.splitSource(r.str("source"))
        let seen = src.app == "Mitthu" ? "You told me on \(MitthuBrain.day(created))."
            : src.app.lowercased() == "dashboard" ? "You added it on \(MitthuBrain.day(created))."
            : "You opened it in \(src.app)\(src.place.isEmpty ? "" : " (\(src.place.prefix(30)))") on \(MitthuBrain.day(created))."
        let now = Date().timeIntervalSince1970
        let text: String
        if due < now {
            text = "Quick follow-up, {name} 👋 “\(title.prefix(70))” was due \(MitthuBrain.when(due) == "overdue" ? MitthuBrain.day(due) : MitthuBrain.when(due)). Did you get it done?"
        } else {
            text = "Hey {name}, just a follow-up 👋 “\(title.prefix(70))” is due \(MitthuBrain.when(due)) — \(MitthuBrain.left(due)). \(seen) Done already?"
        }
        let written = line("follow:\(id):\(due < now ? "after" : "before")")
        return MitthuNote(id: "question", label: due < now ? "DID YOU DO IT?" : "FOLLOW-UP",
                          text: written.map { "\($0) (\(MitthuBrain.left(due)))" } ?? text, effect: "quest", factId: id,
                          url: { let u = ReminderScheduler.bestLink(r.str("url"), title: r.str("title"), store: store); return u.isEmpty ? nil : u }(),
                          app: ["mitthu", "dashboard"].contains(src.app.lowercased()) ? nil : src.app,
                          urgent: true, question: "follow:\(id)")
    }

    private static let followSQL = """
        SELECT id, kind, title, due_ts, created_ts, source, url FROM facts
        WHERE status = 'open' AND kind IN ('deadline','bill','task') AND due_ts IS NOT NULL
        """

    /// A deadline coming up (within N days) or just passed (up to 3 days),
    /// seen at least 6 hours ago: one follow-up a day per item.
    private func followUpDue(_ now: Date) -> MitthuNote? {
        guard settings.followUps, state.fToday < settings.followUpsPerDay, let store = store else { return nil }
        let ts = now.timeIntervalSince1970
        let rows = store.db.query(MitthuBrain.followSQL + " AND due_ts BETWEEN ? AND ? AND created_ts < ? ORDER BY due_ts LIMIT 12",
                                  [ts - 3 * 86400, ts + Double(settings.followUpDays) * 86400, ts - 6 * 3600])
        for r in rows {
            let key = "follow:\(r.int("id"))"
            guard ts - (state.asked[key] ?? 0) >= 20 * 3600 else { continue }
            state.asked[key] = ts
            return followUpNote(r)
        }
        return nil
    }

    /// A follow-up right now (settings page "Try"): a given item, or the nearest open one.
    func followUpNow(_ id: Int64?) -> MitthuNote? {
        guard let store = store else { return nil }
        let rows = id.map { store.db.query(MitthuBrain.followSQL + " AND id = ?", [$0]) }
            ?? store.db.query(MitthuBrain.followSQL + " AND due_ts > ? ORDER BY due_ts LIMIT 1", [Date().timeIntervalSince1970 - 3 * 86400])
        guard let r = rows.first else { return nil }
        lock.lock(); state.asked["follow:\(r.int("id"))"] = Date().timeIntervalSince1970; lock.unlock(); persist()
        let n = followUpNote(r)
        log("question", title: n.text, factId: n.factId)
        return n
    }

    private static let ordinals = ["1st", "2nd", "3rd", "4th", "5th", "6th", "7th", "8th"]

    /// A revision step that was reminded a day or more ago and never done.
    private func rewatchDue(_ now: Date) -> MitthuNote? {
        guard settings.rewatchNudges, state.fToday < settings.followUpsPerDay, let store = store else { return nil }
        let ts = now.timeIntervalSince1970
        let rows = store.db.query("""
            SELECT r.id AS rid, r.interval_idx, r.fire_ts, f.id, f.title, f.source, f.url, f.detail FROM reminders r
            JOIN facts f ON f.id = r.fact_id
            WHERE r.interval_idx >= 0 AND r.status = 'fired' AND f.status = 'open' AND r.fire_ts BETWEEN ? AND ?
            ORDER BY r.fire_ts DESC LIMIT 6
            """, [ts - 7 * 86400, ts - 20 * 3600])
        for r in rows {
            let rid = Int64(r.int("rid")), key = "rewatch:\(rid)"
            guard ts - (state.asked[key] ?? 0) >= 3 * 86400 else { continue }
            state.asked[key] = ts
            let step = r.int("interval_idx")
            let title = Extractors.pageTitle(app: r.str("source"), title: r.str("title"), store: store)
            var url = r.str("url")
            if url.isEmpty && r.str("detail").hasPrefix("http") { url = r.str("detail") }
            let text = line("rewatch:\(rid)") ?? "📚 You missed your \(MitthuBrain.ordinals[min(step, 7)]) rewatch of “\(title.prefix(70))” — it was due \(MitthuBrain.day(r.double("fire_ts"))). A quick rewatch now keeps it fresh?"
            return MitthuNote(id: "question", label: "REWATCH", text: text, effect: "comeback", factId: Int64(r.int("id")),
                              url: url.isEmpty ? nil : url, app: ReminderScheduler.splitSource(r.str("source")).app,
                              urgent: true, question: "rewatch:\(rid)")
        }
        return nil
    }

    /// "New date" chips: same time of day, N days from today. Reminders follow.
    func moveDue(_ id: Int64, days: Int) -> String {
        guard let store = store, let row = store.db.query("SELECT title, due_ts FROM facts WHERE id = ?", [id]).first else { return "" }
        let cal = Calendar.current
        let old = row.double("due_ts")
        let time = old > 0 ? cal.dateComponents([.hour, .minute], from: Date(timeIntervalSince1970: old)) : DateComponents(hour: 9, minute: 0)
        var day = cal.date(byAdding: .day, value: days, to: cal.startOfDay(for: Date()))!
        day = cal.date(bySettingHour: time.hour ?? 9, minute: time.minute ?? 0, second: 0, of: day) ?? day
        store.setFactDue(id: id, dueTs: day.timeIntervalSince1970)
        let title = ReminderScheduler.chatListClean(row.str("title"))
        log("answer", title: "New date: \(MitthuBrain.day(day.timeIntervalSince1970)) — \(title.prefix(60))", said: "Moved", factId: id)
        return "📅 Moved “\(title.prefix(50))” to \(MitthuBrain.when(day.timeIntervalSince1970)). I'll remind you then."
    }
    func notYet(_ id: Int64) { log("answer", title: "Not yet", said: "Not yet", factId: id) }

    func followDone(_ id: Int64) {
        store?.setFactStatus(id: id, status: "done")
        log("answer", title: "Done — marked done in Brain", said: "Done ✓", factId: id)
    }
    func rewatchDone(_ rid: Int64, factId: Int64?) {
        store?.markReminderDone(id: rid)
        log("answer", title: "Rewatch done", said: "Done ✓", factId: factId)
    }
    func rewatchSkip(_ rid: Int64, factId: Int64?) {
        store?.db.run("UPDATE reminders SET status = 'cancelled' WHERE id = ?", [rid])
        log("answer", title: "Rewatch skipped", said: "Skip", factId: factId)
    }

    /// A typed reply to a follow-up: done, not mine, or a new date.
    private func followReply(_ id: Int64, _ text: String) -> String {
        let low = text.lowercased()
        let doneWords = ["done", "yes", "yep", "did it", "submitted", "applied", "paid", "finished", "completed", "ho gaya", "haan", "ha", "ok done"]
        let noWords = ["not interested", "not mine", "no thanks", "not for me", "remove", "cancel", "ignore", "skip it", "nahi chahiye"]
        if doneWords.contains(where: { low == $0 || low.hasPrefix($0 + " ") || low.hasPrefix($0 + ",") }) {
            followDone(id); return "🎉 Nice! Marked done in Brain."
        }
        if noWords.contains(where: { low.contains($0) }) {
            store?.dropWithMail(id: id)
            log("answer", title: "Not for me — removed from Brain", said: text, factId: id)
            return "Okay — removed it from Brain."
        }
        if low == "no" || low == "not yet" || low == "nope" || low.hasPrefix("not yet") {
            log("answer", title: "Not yet", said: text, factId: id)
            return "No worries — I'll check again tomorrow. You've got this!"
        }
        return correct(id, text)   // a new date, or a note
    }

    // MARK: Videos: study, work or fun?

    /// A video watched in the last 18 hours for 5+ minutes that no rule or
    /// hand tag has settled: one click decides whether it gets revisions.
    private func videoDue(_ now: Date) -> MitthuNote? {
        guard settings.askVideos, state.vToday < 3, let store = store else { return nil }
        let ts = now.timeIntervalSince1970
        let rows = store.db.query("""
            SELECT id, title, source, detail, url, watch_secs, created_ts FROM facts
            WHERE kind = 'watched' AND status = 'open' AND created_ts > ? AND watch_secs >= 300
            ORDER BY watch_secs DESC LIMIT 8
            """, [ts - 18 * 3600])
        for r in rows {
            let id = Int64(r.int("id")), key = "video:\(id)"
            guard state.asked[key] == nil else { continue }
            let app = r.str("source"), title = r.str("title")
            if store.ruleCategory(app: app, title: title) != nil { continue }   // you already said
            state.asked[key] = ts
            let url = r.str("url").isEmpty ? r.str("detail") : r.str("url")
            let laddered = store.hasRevisionLadder(factId: id)
            let guess = laddered ? "study, with revision reminders" : {
                switch Story.classify(app: app, title: title, url: url.isEmpty ? nil : url, store: store) {
                case "study": return "study"
                case "work", "build", "plan": return "work"
                default: return "entertainment — no revisions"
                }
            }()
            let text = line("video:\(id)") ?? "🎬 You watched “\(title.prefix(70))” for \(Story.dur(r.double("watch_secs"))) today. I counted it as \(guess). Was it study, work or fun?"
            return MitthuNote(id: "question", label: "ONE CLICK", text: text, effect: "quest", factId: id,
                              url: url.hasPrefix("http") ? url : nil, app: app, urgent: true, question: key)
        }
        return nil
    }

    /// Your answer: re-tag its time on the Story page (and remember the title),
    /// keep or cancel its revision reminders.
    func videoAnswer(_ id: Int64, _ choice: String) -> String {
        guard let store = store, let f = store.db.query("SELECT title, source, created_ts FROM facts WHERE id = ?", [id]).first else { return "" }
        let app = f.str("source"), title = f.str("title"), created = f.double("created_ts")
        let category = choice == "study" ? "Study" : choice == "work" ? "Work" : "Entertainment"
        let now = Date().timeIntervalSince1970
        let like = "%" + String(title.prefix(40)) + "%"
        let titles = store.db.query("SELECT DISTINCT title FROM events WHERE app = ? AND title LIKE ? AND ts_start >= ?",
                                    [app, like, created - 3600]).map { $0.str("title") }
        for t in titles where !t.isEmpty {
            store.categorizeSession(app: app, title: t, category: category, from: created - 3600, to: now)
        }
        let reply: String
        if choice == "study" {
            if !store.hasRevisionLadder(factId: id) { store.addRevisionLadder(factId: id, baseTs: created) }
            reply = "📚 Study it is — I'll remind you to rewatch it (tomorrow first)."
        } else {
            store.db.run("UPDATE reminders SET status = 'cancelled' WHERE fact_id = ? AND interval_idx >= 0 AND status = 'pending'", [id])
            if choice == "fun" { store.setFactStatus(id: id, status: "dismissed") }
            reply = choice == "work" ? "💼 Counted as work — no rewatch reminders." : "🎬 Just for fun — no rewatch reminders. Enjoy!"
        }
        log("answer", title: "Video: \(category) — \(title.prefix(60))", said: reply, factId: id)
        return reply
    }

    // MARK: Your name

    /// No name yet: ask once (again in 2 days if you say Later).
    private func nameDue(_ now: Date) -> MitthuNote? {
        guard !hasName, now.timeIntervalSince1970 - (state.asked["name"] ?? 0) >= 2 * 86400 else { return nil }
        state.asked["name"] = now.timeIntervalSince1970
        return MitthuNote(id: "question", label: "HI, I'M \(settings.petName.uppercased())", text: "🦜 What should I call you?",
                          effect: "quest", urgent: true, question: "name")
    }

    func setName(_ raw: String) -> String {
        var n = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        for p in ["call me ", "my name is ", "i'm ", "i am ", "it's ", "its "] where n.lowercased().hasPrefix(p) { n = String(n.dropFirst(p.count)) }
        n = String(n.trimmingCharacters(in: CharacterSet(charactersIn: " .!,\"'")).prefix(24))
        guard !n.isEmpty, n.lowercased() != "friend" else { return "" }
        n = n.prefix(1).uppercased() + n.dropFirst()
        var s = settings; s.name = n; save(s)
        log("answer", title: "Your name: \(n)", said: n)
        return "Nice to meet you, \(n)! 🦜 I'll call you that. You can change it in Settings → Pet."
    }

    // MARK: What was this? (long stretches of Other)

    /// N+ minutes today on something MitthuAI is unsure of (Other), or on
    /// something new — not seen in the last 30 days — even if it guessed.
    /// No rule covers it yet. One click, remembered as a rule.
    private func categoryDue(_ now: Date) -> MitthuNote? {
        guard settings.askCategory, state.vToday < 3, let store = store else { return nil }
        let s = snapshot(now: now)
        let day = Story.isoDay(now)
        let dayStart = Calendar.current.startOfDay(for: now).timeIntervalSince1970
        let todayEvents = Story.events(store: store, from: dayStart, to: now.timeIntervalSince1970)
        let names = ["study": "Study", "work": "Work", "build": "Work (coding)", "plan": "Planning", "fun": "Entertainment", "shop": "Shopping"]
        for a in s.acts where a.secs >= Double(settings.askCategoryMinutes) * 60 && !a.label.isEmpty && a.kind != "chat" {
            let key = "tag:\(day):\(a.label)"
            guard state.asked[key] == nil else { continue }
            let app = todayEvents.first { $0.label == a.label }?.app ?? ""
            if store.ruleCategory(app: app, title: a.label) != nil { continue }   // you already said
            let unsure = a.kind == "other"
            let new = store.db.query("""
                SELECT 1 FROM events WHERE app = ? AND title LIKE ? AND ts_start BETWEEN ? AND ? LIMIT 1
                """, [app, "%" + String(a.label.prefix(50)) + "%", dayStart - 30 * 86400, dayStart]).isEmpty
            guard unsure || new else { continue }
            state.asked[key] = now.timeIntervalSince1970
            let text = unsure
                ? "🤔 You spent \(Story.dur(a.secs)) on “\(a.label.prefix(60))” today. What was it? I'll remember for next time."
                : "✨ Something new: \(Story.dur(a.secs)) on “\(a.label.prefix(60))” today. I put it under \(names[a.kind] ?? a.kind) — right?"
            return MitthuNote(id: "question", label: unsure ? "ONE CLICK" : "SOMETHING NEW", text: text, effect: "quest", urgent: true, question: "tag:" + a.label)
        }
        return nil
    }

    /// Your answer: today's time on it re-tagged, and a rule so it's known next time.
    func tagAnswer(_ label: String, _ choice: String) -> String {
        guard let store = store, choice != "other" else {
            log("answer", title: "Left as it is: \(label.prefix(60))", said: "Leave it")
            return "Okay — leaving it as it is."
        }
        let category = choice == "study" ? "Study" : choice == "work" ? "Work" : "Entertainment"
        let now = Date()
        let evs = Story.events(store: store, from: Calendar.current.startOfDay(for: now).timeIntervalSince1970, to: now.timeIntervalSince1970)
            .filter { $0.label == label }
        for e in evs { store.categorizeSession(app: e.app, title: label, category: category, from: e.start, to: e.end) }
        let secs = evs.reduce(0) { $0 + $1.secs }
        log("answer", title: "Tagged “\(label.prefix(50))” as \(category)", said: category, decision: ["secs": Int(secs), "apps": Array(Set(evs.map { $0.app }))])
        return "Got it — \(Story.dur(secs)) of “\(label.prefix(40))” is \(category.lowercased()) now, and next time too."
    }

    // MARK: Weekly and monthly recaps

    /// Sunday from 6 PM (or Monday morning, if missed): the week. The last day
    /// of the month from 6 PM (or the 1st–2nd): the month.
    func recapDue(now: Date = Date()) -> (kind: String, date: String)? {
        lock.lock(); defer { lock.unlock() }
        guard settings.visible, settings.recaps, blocked(now: now) == nil else { return nil }
        let cal = Calendar.current
        let hour = cal.component(.hour, from: now), wd = cal.component(.weekday, from: now)   // 1 = Sunday
        var want: (String, Date)? = nil
        let dom = cal.component(.day, from: now)
        let lastDay = cal.range(of: .day, in: .month, for: now)?.count ?? 30
        if dom == lastDay && hour >= 18 { want = ("month", now) }
        else if dom <= 2 && hour >= 9 { want = ("month", cal.date(byAdding: .day, value: -dom, to: now)!) }
        if want == nil {
            if wd == 1 && hour >= 18 { want = ("week", now) }
            else if wd == 2 && hour >= 9 && hour < 13 { want = ("week", cal.date(byAdding: .day, value: -1, to: now)!) }
        }
        guard let (kind, d) = want else { return nil }
        let key = "recap:\(kind):\(kind == "month" ? String(Story.isoDay(d).prefix(7)) : Story.isoDay(d))"
        let weekKey = kind == "week" ? "recap:week:\(Story.isoDay(cal.date(byAdding: .day, value: wd == 2 ? 0 : 0, to: d)!))" : key
        guard state.asked[key] == nil, state.asked[weekKey] == nil else { return nil }
        // A week asked on Sunday mustn't be asked again on Monday morning.
        let sunday = Story.isoDay(wd == 2 ? cal.date(byAdding: .day, value: -1, to: now)! : now)
        if kind == "week" && state.asked["recap:week:\(sunday)"] != nil { return nil }
        state.asked[kind == "week" ? "recap:week:\(sunday)" : key] = now.timeIntervalSince1970
        persist()
        return (kind, Story.isoDay(d))
    }

    /// The recap itself: numbers MitthuAI already has, plus a line from the AI
    /// when it's on. Blocking. Logged, and kept for Settings → Pet.
    func recap(kind: String, date: String) -> MitthuNote? {
        guard let store = store else { return nil }
        let p = Story.period(store: store, date: date, kind: kind)
        let start = p["start"] as? String ?? date, end = p["end"] as? String ?? date
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
        guard let a = f.date(from: start), let b0 = f.date(from: end) else { return nil }
        let from = a.timeIntervalSince1970, to = b0.addingTimeInterval(86400).timeIntervalSince1970
        let len = to - from
        // Time on what matters, this period and the one before.
        let kinds = focusKinds
        func progress(_ p: [String: Any]) -> Double {
            (p["kinds"] as? [[String: Any]] ?? []).filter { kinds.contains($0["id"] as? String ?? "") }.reduce(0) { $0 + ($1["secs"] as? Double ?? 0) }
        }
        let now = progress(p)
        let prevDate = Story.isoDay(a.addingTimeInterval(-86400))
        let before = progress(Story.period(store: store, date: prevDate, kind: kind))
        let delta = before > 60 ? Int(((now - before) / before * 100).rounded()) : nil
        let done = store.db.query("SELECT COUNT(*) AS n FROM facts WHERE status = 'done' AND done_ts BETWEEN ? AND ? AND kind IN ('deadline','bill','task','meeting')", [from, to]).first?.int("n") ?? 0
        let rewatched = store.db.query("SELECT COUNT(*) AS n FROM reminders WHERE status = 'done' AND interval_idx >= 0 AND done_ts BETWEEN ? AND ?", [from, to]).first?.int("n") ?? 0
        let missed = store.db.query("SELECT COUNT(*) AS n FROM reminders r JOIN facts f ON f.id = r.fact_id WHERE r.status = 'fired' AND r.interval_idx >= 0 AND f.status = 'open' AND r.fire_ts BETWEEN ? AND ?", [from, to]).first?.int("n") ?? 0
        let facts = (p["facts"] as? [[String: Any]] ?? []).filter { ($0["icon"] as? String) != "💬" }.compactMap { $0["text"] as? String }
        let title = p["title"] as? String ?? (kind == "week" ? "This week" : "This month")
        var parts = ["\(Story.dur(now)) of \(goal)" + (delta.map { " (\($0 >= 0 ? "+" : "")\($0)% vs the \(kind) before)" } ?? "")]
        if done > 0 { parts.append("\(done) deadline\(done == 1 ? "" : "s") done") }
        if rewatched > 0 { parts.append("\(rewatched) rewatch\(rewatched == 1 ? "" : "es") done") }
        var text = "🏆 \(title): " + parts.joined(separator: " · ") + "."
        if let best = facts.first { text += " " + best + "." }
        var reply: ModelReply? = nil
        if settings.smart && usesAI(settings.smartProvider) {
            let digest = ["\(title) (\(start) to \(end)). The user is \(whoFor).",
                          "Time on what matters (\(goal)): \(Story.dur(now)); the \(kind) before: \(Story.dur(before)).",
                          "Deadlines done: \(done). Rewatches done: \(rewatched); missed: \(missed).",
                          "Active days: \(p["active_days"] as? Int ?? 0).",
                          "What stood out: " + facts.prefix(6).joined(separator: "; "),
                          "Top things: " + (p["top"] as? [[String: Any]] ?? []).filter { ($0["kind"] as? String) != "chat" }.prefix(8)
                            .map { "\(($0["label"] as? String ?? "").prefix(50)) (\($0["kind"] as? String ?? ""), \(Story.dur($0["secs"] as? Double ?? 0)))" }.joined(separator: "; ")
                         ].joined(separator: "\n")
            let system = """
                You are \(settings.petName), a parrot on the user's Mac desktop. Write their \(kind == "week" ? "weekly" : "monthly") recap: what they achieved, honestly and warmly. \
                Reply with JSON only: {"achieved": "max 25 words, the real wins with numbers", "next": "max 18 words, one thing to do next \(kind)"}. Never invent numbers.
                \(voiceRule())
                \(aboutForAI)
                """
            reply = askModel(system: system, user: digest, maxTokens: 300)
            if let r = reply?.answer, let ach = r["achieved"] as? String, !ach.isEmpty {
                text = "🏆 \(title): \(ach)" + ((r["next"] as? String).map { " Next: \($0)" } ?? "")
            }
            log("recap", title: "\(kind == "week" ? "Weekly" : "Monthly") recap — \(title)", said: text, provider: reply?.provider ?? "",
                input: digest, output: reply?.raw ?? "", decision: reply?.answer, error: reply?.error, ms: reply?.ms ?? 0)
        } else {
            log("recap", title: "\(kind == "week" ? "Weekly" : "Monthly") recap — \(title)", said: text)
        }
        lock.lock()
        state.recap = ["kind": kind, "title": title, "text": text, "at": String(Int(Date().timeIntervalSince1970))]
        state.last = Date().timeIntervalSince1970; state.count += 1
        lock.unlock(); persist()
        _ = len
        return MitthuNote(id: "recap", label: kind == "week" ? "YOUR WEEK" : "YOUR MONTH", text: String(text.prefix(300)), effect: "quest")
    }

    var lastRecap: [String: String] { state.recap }

    /// Mitthu's steps for the History tab: questions, answers, plans, recaps, finds.
    func historySteps(from: Double, to: Double) -> [[String: Any]] {
        store?.db.query("""
            SELECT l.ts, l.kind, l.title, l.said, l.fact_id, f.title AS item, f.url AS url, f.source AS source
            FROM mitthu_log l LEFT JOIN facts f ON f.id = l.fact_id
            WHERE l.ts BETWEEN ? AND ? AND (l.kind IN ('question','answer','choice','plan','recap','held','ask','new','round')
                  OR (l.kind = 'scan' AND l.said != '') OR (l.kind IN ('smart','review') AND l.said != ''))
            ORDER BY l.ts
            """, [from, to]) ?? []
    }

    // MARK: Insights (Settings → ✨ Insights)

    /// Everything the AI worked out over the last N days, from the log:
    /// daily lines, what mattered, deadlines behind, finds, held-back
    /// reminders, recaps. Newest first.
    func insights(days: Int) -> [[String: Any]] {
        guard let store = store else { return [] }
        let from = Date().timeIntervalSince1970 - Double(max(1, min(365, days))) * 86400
        var out: [[String: Any]] = []
        var lastInsight = ""
        func fact(_ id: Int64) -> [String: Any]? {
            guard let f = store.db.query("SELECT id, title, url, status, due_ts FROM facts WHERE id = ?", [id]).first else { return nil }
            return ["id": id, "title": ReminderScheduler.chatListClean(f.str("title")), "status": f.str("status"), "due": f.double("due_ts"),
                    "url": ReminderScheduler.bestLink(f.str("url"), title: f.str("title"), store: store)]
        }
        let rows = store.db.query("""
            SELECT ts, kind, title, said, decision, fact_id FROM mitthu_log
            WHERE ts > ? AND kind IN ('smart','recap','scan','held','review') ORDER BY ts DESC LIMIT 600
            """, [from])
        for r in rows {
            let ts = r.double("ts"), kind = r.str("kind")
            let dec = AIStory.parse(r.str("decision")) ?? [:]
            switch kind {
            case "smart":
                let area = dec["priority"] as? String ?? "both"
                if let ins = (dec["insight"] as? String)?.trimmingCharacters(in: .whitespaces), !ins.isEmpty, ins != lastInsight {
                    lastInsight = ins
                    out.append(["ts": ts, "type": "insight", "area": area, "text": ins, "why": dec["why"] as? String ?? ""])
                }
                let ids = MitthuBrain.ids(dec["important"])
                let items = ids.compactMap(fact)
                if !items.isEmpty { out.append(["ts": ts, "type": "important", "area": "deadlines", "items": items]) }
                for t in dec["tracks"] as? [[String: Any]] ?? [] {
                    let st = t["status"] as? String ?? ""
                    guard st == "behind" || st == "at risk",
                          let id = MitthuBrain.ids([t["id"] as Any]).first, let f = fact(id) else { continue }
                    out.append(["ts": ts, "type": "track", "area": "deadlines", "status": st, "text": t["note"] as? String ?? "", "items": [f]])
                }
                if !r.str("said").isEmpty { out.append(["ts": ts, "type": "said", "area": area, "text": r.str("said")]) }
            case "recap":
                out.append(["ts": ts, "type": "recap", "area": "recaps", "title": r.str("title"), "text": r.str("said")])
            case "scan":
                let added = dec["added"] as? [String] ?? []
                guard !added.isEmpty else { continue }
                out.append(["ts": ts, "type": "found", "area": "deadlines", "list": added,
                            "items": [Int64(r.int("fact_id"))].filter { $0 > 0 }.compactMap(fact)])
            case "held":
                out.append(["ts": ts, "type": "held", "area": "deadlines", "text": r.str("title"),
                            "why": dec["why"] as? String ?? "", "items": [Int64(r.int("fact_id"))].filter { $0 > 0 }.compactMap(fact)])
            case "review":
                guard (dec["verdict"] as? String) == "important" else { continue }
                out.append(["ts": ts, "type": "important", "area": "deadlines", "text": r.str("said"), "why": dec["why"] as? String ?? "",
                            "items": [Int64(r.int("fact_id"))].filter { $0 > 0 }.compactMap(fact)])
            default: break
            }
        }
        return out
    }

    /// A title as read: list noise and Markdown marks (**bold**, `code`) off.
    static func plain(_ t: String) -> String {
        ReminderScheduler.chatListClean(t).replacingOccurrences(of: "**", with: "").replacingOccurrences(of: "__", with: "")
            .replacingOccurrences(of: "`", with: "").replacingOccurrences(of: "↗", with: "").trimmingCharacters(in: .whitespaces)
    }

    /// Brain ids from a model's JSON: numbers, or numbers as text ("1116").
    static func ids(_ any: Any?) -> [Int64] {
        (any as? [Any] ?? []).compactMap { v in
            if let i = v as? Int { return Int64(i) }
            if let d = v as? Double { return Int64(d) }
            if let t = v as? String { return Int64(t.trimmingCharacters(in: CharacterSet(charactersIn: " []#"))) }
            return nil
        }
    }

    // MARK: Ask Mitthu (double-click the pet)

    /// Ready-made questions for the ask panel: one click, no typing.
    /// Short chip label → the question it asks.
    var askSuggestions: [(label: String, question: String)] {
        let work = priority == "work"
        return [("⏭ What next?", "What should I do next?"), ("🎯 On track?", "Am I on track for my deadlines?"),
                (work ? "💼 My week" : "📚 My week", work ? "What did I work on this week?" : "What did I study this week?"),
                ("📅 Coming up", "What's coming up this month?")]
    }

    /// Your question plus what MitthuAI knows (today, this week, deadlines for
    /// the next 30 days, your notes) to the model; the answer comes back with
    /// the Brain items it used, each with its link. Blocking. Logged.
    /// For the Story page's read: what they're working towards, what's coming
    /// up, what they told you, and what the screen notes say they did.
    func storyContext(period: String) -> String {
        guard let store = store else { return "" }
        let now = Date().timeIntervalSince1970
        var out = ["What they're working towards: \(goal)" + (priority == "study" ? " (exam preparation)" : "") + "."]
        let me = settings.aiContext.trimmingCharacters(in: .whitespacesAndNewlines)
        if !me.isEmpty { out.append("About them, in their words: \(me.prefix(400))") }
        let due = store.db.query("""
            SELECT id, kind, title, due_ts FROM facts WHERE status = 'open' AND kind IN ('deadline','bill','task','meeting','exam','note')
            AND due_ts > ? AND due_ts < ? AND needs_review = 0 ORDER BY due_ts LIMIT 8
            """, [now - 86400, now + 45 * 86400])
        if !due.isEmpty {
            out.append("Coming up (what · when · days left):\n" + due.map {
                let d = $0.double("due_ts")
                return "- \(shortTitle(Int64($0.int("id")), $0.str("title")).prefix(80)) · \(MitthuBrain.when(d)) · \(max(0, Int((d - now) / 86400))) days"
            }.joined(separator: "\n"))
        }
        let told = memoryRows().prefix(6).compactMap { r -> String? in
            let a = r["answer"] as? String ?? ""; return a.isEmpty ? nil : String(a.prefix(100))
        }
        if !told.isEmpty { out.append("What they told you: " + told.joined(separator: "; ")) }
        let since = period == "day" ? Calendar.current.startOfDay(for: Date()).timeIntervalSince1970
                  : period == "week" ? weekStart().timeIntervalSince1970
                  : (Calendar.current.dateInterval(of: .month, for: Date())?.start.timeIntervalSince1970 ?? now - 30 * 86400)
        let notes = store.db.query("SELECT title, summary FROM mitthu_notes WHERE start_ts >= ? ORDER BY secs DESC LIMIT 8", [since])
        if !notes.isEmpty {
            out.append("What their screen notes say they did (most time first):\n" + notes.map { "- \($0.str("title")): \($0.str("summary").prefix(150))" }.joined(separator: "\n"))
        }
        return out.joined(separator: "\n")
    }

    /// This week and month next to the last ones — totals by kind, active
    /// days, top things, deadlines done — so Ask can compare periods.
    func periodLines(_ store: Store, now: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
        let shown = DateFormatter(); shown.dateFormat = "EEE d MMM"
        func line(_ name: String, _ date: String, kind: String) -> String {
            let p = Story.period(store: store, date: date, kind: kind)
            let start = p["start"] as? String ?? date, end = p["end"] as? String ?? date
            guard let a = f.date(from: start), let b = f.date(from: end) else { return "" }
            let from = a.timeIntervalSince1970, to = min(b.addingTimeInterval(86400).timeIntervalSince1970, now.timeIntervalSince1970)
            let kinds = (p["kinds"] as? [[String: Any]] ?? []).filter { ($0["secs"] as? Double ?? 0) >= 300 }
                .map { "\($0["label"] as? String ?? "") \(Story.dur($0["secs"] as? Double ?? 0))" }.joined(separator: ", ")
            let top = (p["top"] as? [[String: Any]] ?? []).filter { ($0["kind"] as? String) != "chat" }.prefix(5)
                .map { "\(($0["label"] as? String ?? "").prefix(40)) \(Story.dur($0["secs"] as? Double ?? 0))" }.joined(separator: "; ")
            let done = store.db.query("SELECT COUNT(*) AS n FROM facts WHERE status = 'done' AND done_ts BETWEEN ? AND ? AND kind != 'watched'", [from, to]).first?.int("n") ?? 0
            let days = p["active_days"] as? Int ?? 0
            guard !kinds.isEmpty || done > 0 else { return "- \(name) (\(shown.string(from: a))–\(shown.string(from: b))): no tracked time." }
            return "- \(name) (\(shown.string(from: a))–\(shown.string(from: b)), \(days) active day\(days == 1 ? "" : "s")): \(kinds.isEmpty ? "—" : kinds). Items done: \(done)." + (top.isEmpty ? "" : " Top: \(top).")
        }
        let today = Story.isoDay(now)
        let lastWeek = Story.isoDay(now.addingTimeInterval(-7 * 86400))
        let lastMonth = Story.isoDay(Calendar.current.date(byAdding: .month, value: -1, to: now) ?? now)
        var out = "Periods (time by kind):\n" + [line("This week so far", today, kind: "week"), line("Last week", lastWeek, kind: "week"),
                                                  line("This month so far", today, kind: "month"), line("Last month", lastMonth, kind: "month")]
            .filter { !$0.isEmpty }.joined(separator: "\n")
        lock.lock(); let rc = state.recap; lock.unlock()
        if let t = rc["text"], !t.isEmpty { out += "\nLast recap (\(rc["title"] ?? "")): \(t.prefix(300))" }
        return out
    }

    func askAnything(_ question: String) -> (answer: String, greeting: String, items: [(id: Int64, title: String, url: String)], error: String?) {
        let q = String(question.trimmingCharacters(in: .whitespacesAndNewlines).prefix(400))
        guard !q.isEmpty, let store = store else { return ("", "", [], nil) }
        let now = Date()
        let s = snapshot(now: now)
        var data = digest(s, now: now)
        let ts = now.timeIntervalSince1970
        let later = store.db.query("""
            SELECT id, kind, title, due_ts, source FROM facts
            WHERE status = 'open' AND kind IN ('deadline','bill','meeting','task','exam') AND due_ts > ? AND due_ts <= ?
            ORDER BY due_ts LIMIT 15
            """, [ts + 7 * 86400, ts + 30 * 86400])
        if !later.isEmpty {
            data += "\nAlso in Brain, due in 8–30 days (id · what · due · seen in):\n" + later.map {
                "- [\($0.int("id"))] \(shortTitle(Int64($0.int("id")), $0.str("title")).prefix(90)) · \(MitthuBrain.when($0.double("due_ts"))) · \(ReminderScheduler.splitSource($0.str("source")).app)"
            }.joined(separator: "\n")
        }
        data += "\n" + periodLines(store, now: now)
        let notes = memoryRows().prefix(8).compactMap { r -> String? in
            let a = r["answer"] as? String ?? ""; return a.isEmpty ? nil : String(a.prefix(120))
        }
        if !notes.isEmpty { data += "\nWhat they told you: " + notes.joined(separator: "; ") }
        let past = relevantNotes(q)
        if !past.isEmpty {
            let pf = DateFormatter(); pf.dateFormat = "EEE d MMM, h a"
            data += "\nHourly notes from their screen, closest to the question (when · title · summary):\n" + past.map {
                "- \(pf.string(from: Date(timeIntervalSince1970: $0["start_ts"] as? Double ?? 0))) · \($0["title"] as? String ?? "") · \(($0["summary"] as? String ?? "").prefix(200))"
            }.joined(separator: "\n")
        }
        let system = """
            You are \(settings.petName), a friendly parrot on the user's Mac desktop; \(callThem). \
            They double-clicked you and asked a question. Answer it from their data below: specific, with real names, days and numbers from it, \
            never invented. If the data doesn't say, tell them so plainly. For comparisons, use the Periods lines (this week vs last week, this month vs last month): name the change in hours and what grew or dropped; the current period is still in progress, so say so. \
            Start with a short warm greeting (max 7 words\(hasName ? ", using their name" : "")), then answer in 2–5 short points, \
            most useful first, each max 16 words, each starting with one fitting emoji. No sign-off, no parrot emoji, never the [id] tags. \
            Reply with JSON only: {"greeting": "Hey there! Here's your day", "points": ["📚 point", "⏰ point"], "ids": [ids of the Brain items you mention, from the [id] tags]}.
            Write what they read this way — \(voiceRule())
            \(aboutForAI)
            """
        let user = "Their data:\n\(data)\n\nTheir question: \(q)"
        let r = askModel(system: system, user: user, maxTokens: 700)
        // Points, one per line. The [id] tags are for linking, not for reading;
        // greetings and the parrot sign-off are dropped.
        func clean(_ t: String) -> String {
            var t = t.replacingOccurrences(of: "\\s*\\[\\d+\\]", with: "", options: .regularExpression)
                .replacingOccurrences(of: "🦜", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if t.hasPrefix("- ") || t.hasPrefix("• ") { t = String(t.dropFirst(2)) }
            return t
        }
        var points = (r.answer?["points"] as? [Any] ?? []).compactMap { $0 as? String }.map(clean).filter { !$0.isEmpty }
        if points.isEmpty, let one = r.answer?["answer"] as? String {
            points = one.components(separatedBy: CharacterSet(charactersIn: "\n")).map(clean).filter { !$0.isEmpty }
        }
        let answer = points.joined(separator: "\n")
        let greeting = clean(r.answer?["greeting"] as? String ?? "")
        var ids = MitthuBrain.ids(r.answer?["ids"])
        // The AI named an item but gave no id ("Register by Tue 12 Jan; Harvard"):
        // find it among the items it was shown, by the words of its title.
        let candidates: [(id: Int64, title: String)] = s.deadlines.map { ($0.id, $0.title) } +
            later.map { (Int64($0.int("id")), shortTitle(Int64($0.int("id")), $0.str("title"))) }
        let said = (greeting + " " + answer).lowercased()
        let common: Set<String> = ["deadline", "register", "registration", "application", "apply", "submit", "submission", "form", "meeting",
                                   "seminar", "due", "today", "tomorrow", "week", "plan", "with", "from", "your", "the", "and", "for", "day"]
        for c in candidates where !ids.contains(c.id) {
            let words = Set(c.title.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
                .filter { $0.count >= 3 && !common.contains($0) })
            let hits = words.filter { said.contains($0) }.count
            if hits >= 2 || (hits >= 1 && words.count <= 2) { ids.append(c.id) }
        }
        let f2 = DateFormatter(); f2.dateFormat = "EEE d MMM, h:mm a"
        var links: [[String: Any]] = []
        let items: [(id: Int64, title: String, url: String)] = ids.prefix(6).compactMap { id in
            guard let f = store.db.query("SELECT title, url, source, due_ts, kind FROM facts WHERE id = ?", [id]).first else { return nil }
            let url = ReminderScheduler.bestLink(f.str("url"), title: f.str("title"), store: store)
            let title = shortTitle(id, f.str("title"))
            let src = ReminderScheduler.splitSource(f.str("source"))
            links.append(["id": id, "title": title, "full": MitthuBrain.plain(f.str("title")), "url": url, "kind": f.str("kind"),
                          "due": f.double("due_ts") > 0 ? f2.string(from: Date(timeIntervalSince1970: f.double("due_ts"))) : "",
                          "from": src.app + (src.place.isEmpty ? "" : " · " + String(src.place.prefix(60)))])
            return (id, title, url)
        }
        // Kept for the dashboard (Settings → 💬 Asked): the points and, for each
        // item the answer is about, where it came from.
        var dec: [String: Any] = r.answer ?? [:]
        dec["links"] = links; dec["points"] = answer.components(separatedBy: "\n"); dec["greeting"] = greeting
        log("ask", title: "You asked: \(q.prefix(80))", said: (greeting.isEmpty ? "" : greeting + "\n") + answer, provider: r.provider, input: user, output: r.raw,
            decision: dec, error: answer.isEmpty ? (r.error ?? "No answer") : nil, ms: r.ms, factId: items.first?.id)
        return (answer, greeting, items, answer.isEmpty ? (r.error ?? "The model didn't answer — try again.") : nil)
    }

    // MARK: New in Brain — said the moment it arrives

    /// Anything new in Brain since the last look (found in mail, pages,
    /// chats, or by the AI), as one note each — or one list if many came at
    /// once. Not held by the gap, daily limit or active hours; only by
    /// pause and talking being off. Things you added yourself are skipped.
    func newInBrain(now: Date = Date()) -> [MitthuNote] {
        guard let store = store else { return [] }
        let ts = now.timeIntervalSince1970
        let maxId = Int64(store.db.query("SELECT COALESCE(MAX(id), 0) AS m FROM facts").first?.int("m") ?? 0)
        lock.lock()
        let seen = state.brainSeen
        let quiet = !settings.visible || !settings.announceNew || !settings.talk || state.pause > ts
        if seen == 0 || quiet || maxId <= seen { if maxId > seen { state.brainSeen = maxId }; lock.unlock(); if seen == 0 || maxId > seen { persist() }; return [] }
        state.brainSeen = maxId
        lock.unlock(); persist()
        let rows = store.db.query("""
            SELECT id, kind, title, due_ts, source, url, needs_review FROM facts
            WHERE id > ? AND id <= ? AND status = 'open' AND kind IN ('deadline','bill','meeting','task','exam')
              AND source NOT LIKE 'Mitthu:%' AND LOWER(source) NOT LIKE 'dashboard%'
            ORDER BY CASE WHEN due_ts IS NULL OR due_ts = 0 THEN 1 ELSE 0 END, due_ts LIMIT 12
            """, [seen, maxId])
        guard !rows.isEmpty else { return [] }
        // Short titles first, so the note reads at a glance.
        if usesAI(settings.smartProvider) { shortenTitles() }
        func line(_ r: [String: Any]) -> (text: String, id: Int64, url: String?, app: String) {
            let id = Int64(r.int("id")), due = r.double("due_ts")
            let src = ReminderScheduler.splitSource(r.str("source"))
            let url = ReminderScheduler.bestLink(r.str("url"), title: r.str("title"), store: store)
            let host = URL(string: url)?.host?.replacingOccurrences(of: "www.", with: "")
            let place = host == "mail.google.com" ? "Gmail" : (host ?? src.app)
            let when = due > 0 ? " — due \(MitthuBrain.day(due)) (\(MitthuBrain.left(due)))" : ""
            return ("“\(shortTitle(id, r.str("title")))”\(when) · from \(place)", id, url.isEmpty ? nil : url, src.app)
        }
        let lines = rows.map(line)
        log("new", title: "New in Brain: \(rows.count)", said: lines.map { $0.text }.joined(separator: "\n"), factId: lines.first?.id)
        if lines.count > 3 {
            let list = lines.prefix(5).map { "• " + $0.text }.joined(separator: "\n")
            return [MitthuNote(id: "new", label: "NEW IN BRAIN · \(lines.count)", text: "📥 \(lines.count) new things in Brain:\n\(list)" + (lines.count > 5 ? "\n…and \(lines.count - 5) more." : ""),
                               effect: "quest", urgent: true)]
        }
        return zip(rows, lines).map { r, l in
            MitthuNote(id: "new", label: "NEW IN BRAIN", text: "📥 New: \(l.text)" + (r.int("needs_review") == 1 ? " I'm not sure about this one — I'll check with you." : ""),
                       effect: "quest", factId: l.id, url: l.url, app: l.app.isEmpty ? nil : l.app, urgent: true)
        }
    }

    // MARK: Meetings — a reminder just before, nothing after

    /// A meeting starting within the lead time: said now (only pause and
    /// talking off hold it). Meetings simply happen, so there's no "did you
    /// do it?": three hours after the start, it's closed in Brain.
    func meetingSoon(now: Date = Date()) -> MitthuNote? {
        guard let store = store else { return nil }
        let ts = now.timeIntervalSince1970
        for r in store.db.query("SELECT id, title FROM facts WHERE status = 'open' AND kind = 'meeting' AND due_ts > 0 AND due_ts < ?", [ts - 3 * 3600]) {
            store.setFactStatus(id: Int64(r.int("id")), status: "done")
            log("choice", title: "Meeting time passed — closed: \(r.str("title").prefix(60))", factId: Int64(r.int("id")))
        }
        lock.lock(); defer { lock.unlock() }
        guard settings.visible, settings.talk, settings.meetingLead > 0, state.pause <= ts else { return nil }
        for r in store.db.query("""
            SELECT id, title, due_ts, source, url FROM facts
            WHERE status = 'open' AND kind = 'meeting' AND due_ts BETWEEN ? AND ? ORDER BY due_ts LIMIT 3
            """, [ts, ts + Double(settings.meetingLead) * 60]) {
            let id = Int64(r.int("id")), key = "meet:\(id)"
            guard state.asked[key] == nil else { continue }
            state.asked[key] = ts
            let due = r.double("due_ts")
            let mins = max(1, Int(((due - ts) / 60).rounded()))
            let f = DateFormatter(); f.dateFormat = "h:mm a"
            let url = ReminderScheduler.bestLink(r.str("url"), title: r.str("title"), store: store)
            let src = ReminderScheduler.splitSource(r.str("source"))
            let text = "📅 In \(mins) min: “\(shortTitle(id, r.str("title")))” at \(f.string(from: Date(timeIntervalSince1970: due)))."
            log("reminder", title: "Meeting soon: \(r.str("title").prefix(60))", said: text, factId: id)
            return MitthuNote(id: "meeting", label: "MEETING SOON", text: text, effect: "quest", factId: id,
                              url: url.isEmpty ? nil : url, app: src.app.isEmpty ? nil : src.app, urgent: true)
        }
        return nil
    }

    // MARK: End of the day — everything pending, one by one

    /// When your day usually ends: the median time of your last activity
    /// over the last 14 days (days with an hour or more on screen; after
    /// midnight counts as the same evening). Your active hours' end until
    /// there are 4 such days.
    func usualDayEnd(now: Date = Date()) -> (minutes: Int, learned: Bool) {
        let fallback: Int = {
            let p = settings.end.split(separator: ":").compactMap { Int($0) }
            return (p.first ?? 23) * 60 + (p.count > 1 ? p[1] : 0)
        }()
        guard let store = store else { return (fallback, false) }
        let today = Story.isoDay(now.addingTimeInterval(-4 * 3600))
        let rows = store.db.query("""
            SELECT date(ts_start - 14400, 'unixepoch', 'localtime') AS d, MAX(ts_end) AS e, SUM(ts_end - ts_start) AS s
            FROM events WHERE ts_start > ? AND is_idle = 0 GROUP BY d
            """, [now.timeIntervalSince1970 - 15 * 86400])
        let cal = Calendar.current
        var ends: [Int] = []
        for r in rows where r.str("d") != today && r.double("s") >= 3600 {
            let e = Date(timeIntervalSince1970: r.double("e"))
            var m = cal.component(.hour, from: e) * 60 + cal.component(.minute, from: e)
            if m < 4 * 60 { m += 24 * 60 }
            ends.append(m)
        }
        guard ends.count >= 4 else { return (fallback, false) }
        ends.sort()
        return (ends[ends.count / 2], true)
    }

    static func clock(_ minutes: Int) -> String {
        let m = minutes % (24 * 60), h = m / 60
        return "\(h % 12 == 0 ? 12 : h % 12):\(String(format: "%02d", m % 60)) \(h < 12 ? "AM" : "PM")"
    }

    /// Half an hour before your day usually ends (up to three hours after),
    /// once a day, while you're at the Mac.
    func roundDue(now: Date = Date()) -> Bool {
        let end = usualDayEnd(now: now).minutes
        lock.lock(); defer { lock.unlock() }
        let ts = now.timeIntervalSince1970
        guard settings.visible, settings.eveningRound, settings.talk, state.pause <= ts,
              MitthuBrain.idleSeconds() < 600 else { return false }
        let key = "round:" + Story.isoDay(now.addingTimeInterval(-4 * 3600))
        guard state.asked[key] == nil else { return false }
        let cal = Calendar.current
        var m = cal.component(.hour, from: now) * 60 + cal.component(.minute, from: now)
        if m < 4 * 60 { m += 24 * 60 }
        guard m >= end - 30 && m <= end + 180 else { return false }
        state.asked[key] = ts
        persist()
        return true
    }

    /// Everything still on Mitthu's mind tonight — overdue, due this week,
    /// rewatches due, items it's unsure of — ordered and worded by the AI
    /// (by due date without it). One note per item, to show one by one.
    func eveningRound(now: Date = Date()) -> [MitthuNote] {
        guard let store = store else { return [] }
        let ts = now.timeIntervalSince1970
        let s = snapshot(now: now)
        struct Item { var id: Int64; var title: String; var facts: String; var url: String?; var app: String; var due: Double }
        var items: [Item] = []
        var seen = Set<Int64>()
        for r in store.db.query("""
            SELECT id, kind, title, due_ts, source, url, needs_review FROM facts
            WHERE status = 'open' AND kind IN ('deadline','bill','meeting','task','exam')
              AND ((due_ts BETWEEN ? AND ?) OR needs_review = 1) AND NOT (kind = 'meeting' AND due_ts < ?)
            ORDER BY due_ts LIMIT 10
            """, [ts - 3 * 86400, ts + 7 * 86400, ts]) {
            let id = Int64(r.int("id")); guard seen.insert(id).inserted else { continue }
            let due = r.double("due_ts"), src = ReminderScheduler.splitSource(r.str("source"))
            let url = ReminderScheduler.bestLink(r.str("url"), title: r.str("title"), store: store)
            let t = shortTitle(id, r.str("title"))
            items.append(Item(id: id, title: t, facts: "\(r.str("kind")) “\(t)” · due \(due > 0 ? MitthuBrain.when(due) + " (" + MitthuBrain.left(due) + ")" : "no date") · from \(src.app)" +
                              (r.int("needs_review") == 1 ? " · not sure it's theirs or the date is right" : "") + " · \(Story.dur(spentOn(t, s))) on related things today",
                              url: url.isEmpty ? nil : url, app: src.app, due: due))
        }
        for rv in s.revisions.prefix(4) where seen.insert(rv.id).inserted {
            let url = store.db.query("SELECT url FROM facts WHERE id = ?", [rv.id]).first?.str("url") ?? ""
            items.append(Item(id: rv.id, title: rv.title, facts: "rewatch step \(rv.step) of 5 due today: “\(rv.title)”", url: url.isEmpty ? nil : url, app: "", due: ts))
        }
        guard !items.isEmpty else {
            log("round", title: "Evening round — nothing pending", said: "All clear")
            return [MitthuNote(id: "round", label: "TONIGHT", text: "🌙 All clear tonight, {name} — nothing pending in Brain. Rest well!", effect: "xp")]
        }
        var order = Array(items.indices)
        var says: [Int: String] = [:]
        var intro = "🌙 Before you wrap up, {name} — \(items.count) thing\(items.count == 1 ? "" : "s") on my mind."
        if usesAI(settings.smartProvider) {
            let user = digest(s, now: now) + "\n\nStill pending (numbered):\n" + items.enumerated().map { "[\($0.offset + 1)] \($0.element.facts)" }.joined(separator: "\n")
            let system = """
                You are \(settings.petName), a parrot on the user's Mac desktop; \(callThem). Their day is ending. \
                Look at how today went and what's still pending, then go through the pending items one by one, most important tonight first. \
                For each, one line: what it is, when it's due, and one small next step (or ask if it's done). \
                A meeting just happens at its time: say when it is and that you'll remind them before it starts — don't ask if it's done. Max 28 words each, at most one emoji, warm and plain. \
                Reply with JSON only: {"intro": "max 18 words on how today went", "items": [{"n": item number, "say": "the line"}]} — every item once.
                Write what they read this way — \(voiceRule())
                \(aboutForAI)
                """
            let r = askModel(system: system, user: user, maxTokens: 1000)
            if let a = r.answer {
                if let i = (a["intro"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), !i.isEmpty { intro = "🌙 " + i }
                var picked: [Int] = []
                for it in a["items"] as? [[String: Any]] ?? [] {
                    guard let n = MitthuBrain.ids([it["n"] as Any]).first.map({ Int($0) - 1 }), items.indices.contains(n), !picked.contains(n) else { continue }
                    picked.append(n)
                    if let t = (it["say"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty { says[n] = t }
                }
                order = picked + items.indices.filter { !picked.contains($0) }
            }
            log("round", title: "Evening round — \(items.count) to go through", said: intro, provider: r.provider, input: user, output: r.raw,
                decision: r.answer, error: r.error, ms: r.ms)
        } else {
            log("round", title: "Evening round — \(items.count) to go through", said: intro)
        }
        return order.enumerated().map { k, i in
            let it = items[i]
            let meeting = it.facts.hasPrefix("meeting ")
            let text = says[i] ?? (meeting
                ? "📅 “\(it.title)” — \(MitthuBrain.when(it.due)). I'll remind you before it starts."
                : "⏰ “\(it.title)”" + (it.due > 0 ? " — due \(MitthuBrain.when(it.due)) (\(MitthuBrain.left(it.due)))." : ".") + " Done already?")
            return MitthuNote(id: "round", label: "TONIGHT · \(k + 1)/\(order.count)", text: (k == 0 ? intro + "\n\n" : "") + text,
                              effect: k == 0 ? "quest" : nil, factId: it.id, url: it.url, app: it.app.isEmpty ? nil : it.app,
                              urgent: true, question: "round:\(it.id)")
        }
    }

    // MARK: AI budget — background work stays within N calls an hour

    private var aiCalls: [Double] = []          // when each AI request went out
    private var notesRunning = false            // one hourly read at a time
    /// Calls in the last hour. Call with the lock held (or from inside it).
    private func callsInHour() -> Int {
        let cut = Date().timeIntervalSince1970 - 3600
        aiCalls.removeAll { $0 < cut }
        return aiCalls.count
    }
    var aiCallsLastHour: Int { lock.lock(); defer { lock.unlock() }; return callsInHour() }
    /// Background jobs (hourly notes, checks, titles, lines ahead) run only
    /// while under the hourly budget. What you ask yourself always goes.
    var hasBudget: Bool { lock.lock(); defer { lock.unlock() }; return callsInHour() < budget }
    /// The hourly cap, never below what the screen reads need (+2 for the rest).
    var budget: Int { max(settings.testing ? 30 : 0, settings.aiPerHour, settings.hourlyNotes ? settings.readsPerHour + 2 : 0) }

    // MARK: Hourly notes — the AI reads each hour of your screen

    /// How far the AI has read your screen. Each run takes the next full hour
    /// after this; if the Mac was off, it catches up on at most the last 6 h.
    var notesUntil: Double { lock.lock(); defer { lock.unlock() }; return state.notesUntil }

    /// Start of the local clock hour (time zones can be half an hour off UTC).
    static func hourStart(_ ts: Double) -> Double {
        Calendar.current.dateInterval(of: .hour, for: Date(timeIntervalSince1970: ts))?.start.timeIntervalSince1970 ?? ts
    }

    /// End of the read slice that `ts` falls in: the hour cut into equal parts.
    func sliceEnd(_ ts: Double) -> Double {
        let h = MitthuBrain.hourStart(ts), w = 3600.0 / Double(max(1, settings.readsPerHour))
        return h + ((ts - h) / w + 0.0001).rounded(.down) * w + w
    }

    func notesDue(now: Date = Date()) -> Bool {
        let ts = now.timeIntervalSince1970
        lock.lock(); defer { lock.unlock() }
        guard settings.visible, settings.smart, settings.hourlyNotes, usesAI(settings.smartProvider),
              callsInHour() < budget else { return false }
        if state.notesUntil == 0 { state.notesUntil = MitthuBrain.hourStart(ts) - 3600; persist() }
        if ts - state.notesUntil > 6 * 3600 { state.notesUntil = MitthuBrain.hourStart(ts) - 6 * 3600; persist() }
        // Due once the slice it has read into is over.
        return !notesRunning && sliceEnd(state.notesUntil) <= ts - 30
    }

    private static let notesSQL = """
        CREATE TABLE IF NOT EXISTS mitthu_notes (
          id INTEGER PRIMARY KEY AUTOINCREMENT, start_ts REAL, end_ts REAL, title TEXT, summary TEXT, kind TEXT,
          tags TEXT, secs REAL, apps TEXT, url TEXT, vec BLOB, provider TEXT, created_ts REAL)
        """

    /// One hour of screen text → readable notes (and any deadlines, filed in
    /// Brain like the deadline reader does). Blocking. Returns a note to say
    /// when something was found for Brain.
    @discardableResult
    func runNotes(manual: Bool = false) -> (note: MitthuNote?, cards: Int, error: String?) {
        guard let store = store else { return (nil, 0, nil) }
        let now = Date().timeIntervalSince1970
        lock.lock()
        if notesRunning { lock.unlock(); return (nil, 0, "Already reading — one moment.") }
        if state.notesUntil == 0 { state.notesUntil = MitthuBrain.hourStart(now) - 3600 }
        let from = state.notesUntil
        // Up to the end of that clock hour — or, asked by hand, up to now.
        let to = manual ? now - 30 : min(sliceEnd(from), now - 30)
        guard to > from + 120 else { lock.unlock(); return (nil, 0, nil) }
        notesRunning = true
        lock.unlock()
        defer { lock.lock(); notesRunning = false; lock.unlock() }
        func advance() { lock.lock(); state.notesUntil = to; lock.unlock(); persist() }

        // Sessions: same app and page within the hour. Chats stay on the Mac.
        let rows = store.db.query("SELECT id, ts, app, title, url, text FROM chunks WHERE ts >= ? AND ts < ? ORDER BY ts LIMIT 3000", [from, to])
        var secsBy: [String: Double] = [:]
        for e in store.db.query("SELECT app, title, SUM(ts_end - ts_start) AS s FROM events WHERE ts_start >= ? AND ts_start < ? AND is_idle = 0 GROUP BY app, title", [from, to]) {
            secsBy[e.str("app") + "|" + e.str("title")] = e.double("s")
        }
        struct Session { var app: String; var title: String; var url: String; var lines: [String]; var secs: Double; var kind: String }
        var order: [String] = [], sessions: [String: Session] = [:], seen = Set<String>()
        for r in rows {
            let app = r.str("app"), title = r.str("title"), url = r.str("url")
            let host = URL(string: url)?.host ?? ""
            if host == "localhost" || host == "127.0.0.1" || MitthuBrain.isMarketingPage(url) { continue }
            let kind = Story.classify(app: app, title: title, url: url.isEmpty ? nil : url, store: store)
            if kind == "chat" { continue }
            let key = app + "|" + title
            if sessions[key] == nil {
                order.append(key)
                sessions[key] = Session(app: app, title: title, url: url, lines: [], secs: secsBy[key] ?? 0, kind: kind)
            }
            for l in r.str("text").components(separatedBy: "\n").map({ $0.trimmingCharacters(in: .whitespaces) })
                where l.count >= 16 && l.count <= 280 && seen.insert(l).inserted {
                sessions[key]?.lines.append(l)
            }
        }
        // The lines that matter: dated ones first, then the longest; a few per page.
        func score(_ l: String) -> Int {
            let ns = l as NSString
            let dated = MitthuBrain.dateDetector?.firstMatch(in: l, options: [], range: NSRange(location: 0, length: ns.length)) != nil
            return (dated || DateParse.candidateReason(in: l) != nil ? 1000 : 0) + min(l.count, 200)
        }
        let picked = order.compactMap { sessions[$0] }.filter { !$0.lines.isEmpty }
            .sorted { $0.secs > $1.secs }.prefix(25)
        guard !picked.isEmpty else { advance(); return (nil, 0, nil) }
        var lineRefs: [(line: String, s: Session)] = []
        var text: [String] = [], chars = 0
        for (i, se) in picked.enumerated() {
            let host = URL(string: se.url)?.host.map { " (\($0))" } ?? ""
            var block = "[S\(i + 1)] \(se.app) — \(se.title.prefix(80))\(host) · \(Story.dur(se.secs)) · \(se.kind)"
            for l in se.lines.sorted(by: { score($0) > score($1) }).prefix(6) {
                lineRefs.append((l, se))
                block += "\n  [L\(lineRefs.count)] \(l.prefix(220))"
            }
            chars += block.count
            text.append(block)
            if chars > 9000 { break }
        }
        let f = DateFormatter(); f.dateFormat = "EEE d MMM, h:mm a"
        let t = DateFormatter(); t.dateFormat = "h:mm a"
        let ctx = writeContext()
        let sess = readSession()
        lock.lock()
        let allowChat = settings.casualQs && state.chatN < settings.chatsPerDay && now - state.chatAt > 90 * 60
        lock.unlock()
        let user = ((sess?.turns ?? 0) > 0 ? "(Same day, same thread — the context file again, updated:)\n" : "What you already know (context file):\n") + ctx.text +
            "\n\n---\nNew on screen between \(f.string(from: Date(timeIntervalSince1970: from))) and \(t.string(from: Date(timeIntervalSince1970: to))), grouped by page (S = page, L = line):\n" + text.joined(separator: "\n")
        let system = """
            You keep running notes of what is on the user's screen through the day, spot their deadlines, and notice what's worth telling them. The user is \(whoFor). \
            You get a context file (today's notes so far with [N…] ids, what's coming up, what you already told them) and the new screen text since the last read. \
            Notes: one card per topic (merge pages about the same thing); skip noise like ads, menus, feeds and idle tabs. \
            If a topic continues a note from today, give its id in "same" and write the updated title and summary covering both. \
            Each card: a clear 2–6 word title, and a summary of max 30 words with the key facts (what they studied, worked on or read; names, numbers, decisions). \
            Deadlines: same rules as always — only real, personal items with a date in the future (exams, work deadlines, applications, fees, bills, interviews), \
            not promotions, other people's events or demo pages. \
            Tell: one short thing worth saying to them now, max 25 words, warm and direct — a link between what they're doing and something coming up, \
            a pattern across today, or a useful nudge. Not a repeat of what you already told them, not a plain summary. Usually empty: only when it really helps. \
            Reply with JSON only: {"cards": [{"s": [page numbers], "same": note id or null, "title": "…", "summary": "…", "kind": "study|work|fun|other", "tags": ["2–3 words"]}], \
            \(allowChat ? "Ask: sometimes (not every read), one casual, curious question about what they're doing right now — tied to the newest screen text — with 2–4 very short answer choices (max 3 words each). Something you'd like to know to help them better: what it's for, how it's going, study or work. Never something they already told you. " : "")\
            "tell": "… or empty", \(allowChat ? "\"ask\": {\"q\": \"…\", \"choices\": [\"…\"]} or null, " : "")\
            "items": [{"n": line number, "title": "short — what to do", "kind": "deadline|bill|meeting|task", "due": "YYYY-MM-DDTHH:MM", "sure": true or false, "ask": "if not sure, one short question"}]}. \
            No time given → 09:00. Empty lists if nothing qualifies.
            Write "tell" and "ask" this way (notes stay plain, clear English) — \(voiceRule())
            \(aboutForAI)
            """
        let r = askModel(system: system, user: user, maxTokens: 1400, session: sess)
        if let s = sess { saveSession(s) }
        guard let a = r.answer else {
            log("notes", title: "Hourly notes — no answer", provider: r.provider, input: user, output: r.raw, error: r.error, ms: r.ms)
            if !manual { advance() }       // don't retry the same hour forever
            return (nil, 0, r.error)
        }
        // Cards
        var saved = 0
        for c in (a["cards"] as? [[String: Any]] ?? []).prefix(12) {
            let title = String((c["title"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))
            let summary = String((c["summary"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines).prefix(400))
            guard !title.isEmpty else { continue }
            let idx = MitthuBrain.ids(c["s"]).map { Int($0) - 1 }.filter { picked.indices.contains($0) }
            let ses = idx.map { picked[$0] }
            let secs = ses.reduce(0) { $0 + $1.secs }
            let url = ses.first.map { ReminderScheduler.bestLink($0.url, title: $0.title, store: store) } ?? ""
            let apps = Array(Set(ses.map { $0.app })).joined(separator: ", ")
            var kind = (c["kind"] as? String ?? "other").lowercased()
            if !["study", "work", "fun", "other"].contains(kind) { kind = "other" }
            let tags = (c["tags"] as? [Any] ?? []).compactMap { $0 as? String }.prefix(4).joined(separator: ", ")
            let vec = Embeddings.shared.embed(title + ". " + summary).map { Embeddings.data(from: $0) }
            // Same topic: the AI's "same" id, or a note today with the same title.
            let sameId = MitthuBrain.ids([c["same"] as Any]).first.flatMap { ctx.ids.contains($0) ? $0 : nil }
                ?? store.db.query("SELECT id FROM mitthu_notes WHERE end_ts >= ? AND lower(title) = lower(?) ORDER BY id DESC LIMIT 1",
                                  [Calendar.current.startOfDay(for: Date()).timeIntervalSince1970, title]).first.map { Int64($0.int("id")) }
            if let same = sameId {
                store.db.run("UPDATE mitthu_notes SET end_ts = ?, title = ?, summary = ?, kind = ?, tags = ?, secs = secs + ?, url = CASE WHEN url = '' THEN ? ELSE url END, vec = ?, provider = ? WHERE id = ?",
                             [to, title, summary, kind, tags, secs, url, vec, r.provider, same])
                saved += 1; continue
            }
            store.db.run("INSERT INTO mitthu_notes (start_ts, end_ts, title, summary, kind, tags, secs, apps, url, vec, provider, created_ts) VALUES (?,?,?,?,?,?,?,?,?,?,?,?)",
                         [from, to, title, summary, kind, tags, secs, apps, url, vec, r.provider, now])
            saved += 1
        }
        // Deadlines, filed in Brain
        var added: [String] = [], firstId: Int64? = nil
        for it in (a["items"] as? [[String: Any]] ?? []).prefix(8) {
            guard let n = MitthuBrain.ids([it["n"] as Any]).first.map({ Int($0) - 1 }), lineRefs.indices.contains(n) else { continue }
            let ref = lineRefs[n]
            if let res = fileFind(it, line: ref.line, app: ref.s.app, title: ref.s.title, url: ref.s.url) {
                added.append(res.text); if firstId == nil { firstId = res.id }
            }
        }
        advance()
        _ = writeContext()
        writeRollups()
        let tell = (a["tell"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        var dec = a; dec["added"] = added
        if settings.tellInsights, tell.count >= 8 {
            log("insight", title: "Noticed while reading", said: String(tell.prefix(240)), provider: r.provider)
        }
        log("notes", title: "Screen read \(t.string(from: Date(timeIntervalSince1970: from)))–\(t.string(from: Date(timeIntervalSince1970: to))): \(saved) note\(saved == 1 ? "" : "s")" + (added.isEmpty ? "" : ", \(added.count) for Brain"),
            said: added.joined(separator: " · "), provider: r.provider, input: user, output: r.raw, decision: dec, ms: r.ms, factId: firstId)
        if added.isEmpty, allowChat, let ask = a["ask"] as? [String: Any],
           let q = (ask["q"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), q.count >= 8 {
            let choices = (ask["choices"] as? [Any] ?? []).compactMap { ($0 as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }.map { String($0.prefix(24)) }.prefix(4)
            if choices.count >= 2 {
                lock.lock(); state.chatAt = now; state.chatN += 1; state.chatQ = String(q.prefix(200)); lock.unlock(); persist()
                log("chat", title: "Asked: \(q.prefix(120))", said: q, provider: r.provider, decision: ["choices": Array(choices)])
                let lead = settings.tellInsights && tell.count >= 8 ? String(tell.prefix(200)) + "\n\n" : ""
                return (MitthuNote(id: "chat", label: "QUICK QUESTION", text: lead + q, effect: nil, choices: Array(choices) + ["Skip"]), saved, nil)
            }
        }
        if added.isEmpty, settings.tellInsights, tell.count >= 8 {
            return (MitthuNote(id: "insight", label: "NOTICED", text: String(tell.prefix(240)), effect: "xp"), saved, nil)
        }
        guard !added.isEmpty else { return (nil, saved, nil) }
        return (MitthuNote(id: "scan", label: "FOUND FOR YOU",
                           text: "🔎 Spotted in what you read: \(added.prefix(2).joined(separator: "; "))\(added.count > 2 ? " +\(added.count - 2) more" : ""). Saved to Brain.",
                           effect: "xp", factId: added.count == 1 ? firstId : nil), saved, nil)
    }

    // MARK: Regular updates — a short message every 15 minutes

    /// Seconds by kind (study, build, fun…) between two times, idle left out.
    func kindSecs(_ a: Double, _ b: Double) -> [String: Double] {
        guard let store = store, b > a else { return [:] }
        var cache: [String: String] = [:], out: [String: Double] = [:]
        for e in store.db.query("""
            SELECT app, title, MAX(url) AS url, SUM(MIN(ts_end, ?) - MAX(ts_start, ?)) AS s FROM events
            WHERE ts_end > ? AND ts_start < ? AND is_idle = 0 GROUP BY app, title
            """, [b, a, a, b]) {
            let key = e.str("app") + "|" + e.str("title")
            let k = cache[key] ?? Story.classify(app: e.str("app"), title: e.str("title"), url: e.str("url").isEmpty ? nil : e.str("url"), store: store)
            cache[key] = k
            out[k, default: 0] += max(0, e.double("s"))
        }
        // The window in front now isn't saved yet: count it too.
        if let l = Tracker.live, !l.idle, !["", "Idle", "Paused", "loginwindow"].contains(l.app) {
            let s = min(b, Date().timeIntervalSince1970) - max(a, l.start)
            if s > 0 { out[cache[l.app + "|" + l.title] ?? Story.classify(app: l.app, title: l.title, url: l.url, store: store), default: 0] += s }
        }
        return out
    }

    /// What they're on right now: the last 15 minutes, the open window included.
    struct NowOn { var kind = "", what = "", secs = 0.0, goalSecs = 0.0, onGoal = false }
    func nowOn(_ ts: Double) -> NowOn {
        guard let store = store else { return NowOn() }
        var n = NowOn()
        let a = ts - 900, focus = focusKinds
        var rows: [String: (label: String, kind: String, secs: Double)] = [:]
        func add(_ app: String, _ title: String, _ url: String?, _ s: Double) {
            guard s > 0 else { return }
            let key = app + "|" + title
            if rows[key] == nil {
                let k = Story.classify(app: app, title: title, url: url, store: store)
                rows[key] = (MitthuBrain.safeLabel(app: app, title: title, url: url, kind: k, store: store), k, 0)
            }
            rows[key]?.secs += s
        }
        for e in store.db.query("""
            SELECT app, title, MAX(url) AS url, SUM(MIN(ts_end, ?) - MAX(ts_start, ?)) AS s FROM events
            WHERE ts_end > ? AND ts_start < ? AND is_idle = 0 AND app NOT IN ('Idle','Paused','loginwindow') GROUP BY app, title
            """, [ts, a, a, ts]) { add(e.str("app"), e.str("title"), e.str("url").isEmpty ? nil : e.str("url"), e.double("s")) }
        if let l = Tracker.live, !l.idle, !["", "Idle", "Paused", "loginwindow"].contains(l.app) {
            add(l.app, l.title, l.url, min(ts, Date().timeIntervalSince1970) - max(a, l.start))
        }
        var kinds: [String: Double] = [:]
        for r in rows.values { kinds[r.kind, default: 0] += r.secs }
        n.goalSecs = kinds.filter { focus.contains($0.key) }.values.reduce(0, +)
        n.onGoal = n.goalSecs >= 420                    // about half of the last 15 minutes
        let pick = n.onGoal ? kinds.filter { focus.contains($0.key) } : kinds.filter { $0.key != "other" }
        if let k = pick.max(by: { $0.value < $1.value }), k.value >= 240 { n.kind = k.key; n.secs = k.value }
        n.what = rows.values.filter { $0.kind == n.kind }.max { $0.secs < $1.secs }?.label ?? ""
        return n
    }

    private func nowLine(_ n: NowOn) -> String {
        guard !n.kind.isEmpty else { return "Right now (last 15 min): nothing much, or away." }
        return "Right now (last 15 min): \(kindName(n.kind)) \(Story.dur(n.secs))" + (n.what.isEmpty ? "" : " — “\(n.what)”") +
            ". On the goal right now: \(n.onGoal ? "yes" : "no")."
    }

    /// A line written ahead was right when it was written. Before it goes out,
    /// check (on the Mac, no AI) that it still fits: they may have started on
    /// the goal since (no "study now?" then), the numbers may have moved, or
    /// the item it counts down to may be gone. Returns why it no longer fits.
    func pulseStale(kind: String, written: Double, factsThen: String, factsNow: [String: String], now ts: Double, on: NowOn) -> String? {
        let then = nowOn(written), focus = focusKinds
        if then.onGoal != on.onGoal { return on.onGoal ? "they're on \(goal) now" : "they've left \(goal) since" }
        let day0 = Calendar.current.startOfDay(for: Date(timeIntervalSince1970: ts)).timeIntervalSince1970
        let early = kindSecs(day0, written), late = kindSecs(day0, ts)
        let gThen = early.filter { focus.contains($0.key) }.values.reduce(0, +)
        let gNow = late.filter { focus.contains($0.key) }.values.reduce(0, +)
        if gNow - gThen >= 600 { return "\(Story.dur(gNow - gThen)) more \(goal) since it was written" }
        switch kind {
        case "habit", "now": if then.kind != on.kind || (kind == "now" && then.what != on.what) { return "they're on something else now" }
        case "glimpse":
            if late.values.reduce(0, +) - early.values.reduce(0, +) >= 1200 { return "today's numbers moved on" }
        case "countdown":
            let q: (String) -> String = { s in s.components(separatedBy: "“").dropFirst().first?.components(separatedBy: "”").first ?? "" }
            if factsNow["countdown"] == nil || q(factsNow["countdown"] ?? "") != q(factsThen) { return "what's coming up changed" }
        default: break
        }
        return nil
    }

    private func kindName(_ id: String) -> String {
        let k = Story.kind(id)
        return "\(k.emoji) \(id == "build" ? "coding" : id == "plan" ? "planning" : id == "fun" ? "entertainment" : id == "work" ? "work" : k.label.lowercased())"
    }

    /// Plain facts for the updates, worked out on the Mac (no AI): today so
    /// far, what you usually do at this hour, this week against last week by
    /// the same point, and what's coming up.
    func pulseFacts(now: Date = Date()) -> [String: String] {
        guard let store = store else { return [:] }
        let ts = now.timeIntervalSince1970, cal = Calendar.current
        let day0 = cal.startOfDay(for: now).timeIntervalSince1970
        let focus = focusKinds
        var out: [String: String] = [:]
        // Today so far
        let today = kindSecs(day0, ts)
        let top = today.filter { $0.value >= 300 && $0.key != "other" }.sorted { $0.value > $1.value }.prefix(3)
        let focusToday = today.filter { focus.contains($0.key) }.values.reduce(0, +)
        if !top.isEmpty {
            out["glimpse"] = "Today so far: " + top.map { "\(kindName($0.key)) \(Story.dur($0.value))" }.joined(separator: ", ") +
                ". On the goal (\(goal)): \(Story.dur(focusToday))."
            // The gist: what would make this worth saying again — the goal
            // time moving by a quarter hour, or a different top two.
            out["#glimpse"] = "\(Int(focusToday / 900))|" + top.prefix(2).map { $0.key }.joined(separator: ",")
        }
        // Right now, named
        let on = nowOn(ts)
        if !on.kind.isEmpty {
            out["now"] = "Right now (last 15 min): \(kindName(on.kind)) \(Story.dur(on.secs))" + (on.what.isEmpty ? "" : " on “\(on.what)”") + "."
            out["#now"] = on.kind + "|" + on.what
        }
        // The longest stretch on the goal today, and how long since the last one
        let st = focusStretches(day0, ts)
        if let best = st.max(by: { ($0.1 - $0.0) < ($1.1 - $1.0) }), best.1 - best.0 >= 1200 {
            let hf = DateFormatter(); hf.dateFormat = "h:mm a"
            out["stretch"] = "Longest \(goal) stretch today: \(Story.dur(best.1 - best.0)) (\(hf.string(from: Date(timeIntervalSince1970: best.0)))–\(hf.string(from: Date(timeIntervalSince1970: best.1))))" +
                (best.2.isEmpty ? "" : " on “\(best.2)”") + "."
            out["#stretch"] = "\(Int((best.1 - best.0) / 600))"
        }
        if !on.onGoal, let last = st.last, ts - last.1 >= 1200 {
            let hf = DateFormatter(); hf.dateFormat = "h:mm a"
            out["break"] = "Last on \(goal) at \(hf.string(from: Date(timeIntervalSince1970: last.1)))" + (last.2.isEmpty ? "" : " (“\(last.2)”)") +
                " — about \(Story.dur(ts - last.1)) ago."
            // Once per break — and once more if it runs past an hour and a half.
            out["#break"] = "\(Int(last.1))|\(ts - last.1 >= 5400)"
        }
        // Usually at this hour (last 14 days) vs right now (last 30 min)
        let h = cal.component(.hour, from: now)
        var counts: [String: Int] = [:]
        for d in 1...14 {
            guard let day = cal.date(byAdding: .day, value: -d, to: cal.startOfDay(for: now)),
                  let a = cal.date(bySettingHour: h, minute: 0, second: 0, of: day) else { continue }
            let k = kindSecs(a.timeIntervalSince1970, a.timeIntervalSince1970 + 3600).filter { $0.key != "other" }.max { $0.value < $1.value }
            if let k = k, k.value >= 600 { counts[k.key, default: 0] += 1 }
        }
        let nowKind = kindSecs(ts - 1800, ts).filter { $0.key != "other" }.max { $0.value < $1.value }
        if let usual = counts.max(by: { $0.value < $1.value }), usual.value >= 3 {
            let hf = DateFormatter(); hf.dateFormat = "h a"
            out["habit"] = "Usually around \(hf.string(from: now)) you're on \(kindName(usual.key)) (\(usual.value) of the last 14 days)." +
                (nowKind.map { $0.value >= 300 ? " Right now (last 30 min): \(kindName($0.key)) \(Story.dur($0.value))." : "" } ?? "")
            out["#habit"] = usual.key + "|" + (nowKind.map { $0.value >= 300 ? $0.key : "" } ?? "")
        }
        // This week vs last week, same point
        let wk = weekStart(now).timeIntervalSince1970
        let thisWeek = kindSecs(wk, ts), lastWeek = kindSecs(wk - 7 * 86400, ts - 7 * 86400)
        let fThis = thisWeek.filter { focus.contains($0.key) }.values.reduce(0, +)
        let fLast = lastWeek.filter { focus.contains($0.key) }.values.reduce(0, +)
        if fThis + fLast >= 600 {
            let diff = fThis - fLast
            var line = "This week so far, \(goal): \(Story.dur(fThis)) vs \(Story.dur(fLast)) by this time last week (\(diff >= 0 ? "+" : "−")\(Story.dur(abs(diff))))."
            let changes = Set(thisWeek.keys).union(lastWeek.keys).filter { $0 != "other" }
                .map { ($0, (thisWeek[$0] ?? 0) - (lastWeek[$0] ?? 0)) }.filter { abs($0.1) >= 1800 }.sorted { abs($0.1) > abs($1.1) }.prefix(2)
            if !changes.isEmpty { line += " Biggest changes: " + changes.map { "\(kindName($0.0)) \($0.1 >= 0 ? "+" : "−")\(Story.dur(abs($0.1)))" }.joined(separator: ", ") + "." }
            out["week"] = line
            out["#week"] = "\(Int(fThis / 1800))|\(diff >= 0)"
        }
        // Coming up: a meeting in the next 3 h, else the nearest real deadline
        if let m = store.db.query("SELECT id, title, due_ts FROM facts WHERE status = 'open' AND kind = 'meeting' AND due_ts > ? AND due_ts < ? ORDER BY due_ts LIMIT 1", [ts, ts + 3 * 3600]).first {
            let tf = DateFormatter(); tf.dateFormat = "h:mm a"
            out["countdown"] = "Meeting “\(shortTitle(Int64(m.int("id")), m.str("title")))” at \(tf.string(from: Date(timeIntervalSince1970: m.double("due_ts")))) — in \(Story.dur(m.double("due_ts") - ts))."
            out["#countdown"] = "m\(m.int("id"))|\(Int((m.double("due_ts") - ts) / 3600))"
        } else if let d = store.db.query("""
            SELECT id, title, due_ts FROM facts WHERE status = 'open' AND kind IN ('deadline','bill','exam') AND needs_review = 0
            AND due_ts > ? AND due_ts < ? ORDER BY due_ts LIMIT 1
            """, [ts, ts + 21 * 86400]).first {
            let days = Int((d.double("due_ts") - ts) / 86400)
            out["countdown"] = "Next: “\(shortTitle(Int64(d.int("id")), d.str("title")))” — \(days == 0 ? "today" : days == 1 ? "tomorrow" : "in \(days) days") (\(MitthuBrain.when(d.double("due_ts"))))."
            out["#countdown"] = "d\(d.int("id"))|\(days)"
        }
        return out
    }

    /// How long each type waits before it may come back, in minutes — the
    /// week barely moves in an evening, what you're on right now does.
    static let pulseCooldown: [String: Double] = ["glimpse": 30, "now": 30, "habit": 60, "week": 120,
                                                  "countdown": 90, "stretch": 60, "break": 30]

    /// Which kind of update fits this slot, or nil when nothing has something
    /// new to say. A type comes up only when its gist has changed since it
    /// last spoke and its wait is over; a meeting soon comes first; the
    /// evening leans on the week; otherwise they take turns.
    func pulseKind(_ n: Int, at d: Date, facts: [String: String],
                   told: [String: String] = [:], toldAt: [String: Double] = [:]) -> String? {
        let t = d.timeIntervalSince1970
        func fresh(_ k: String) -> Bool {
            guard facts[k] != nil else { return false }
            if let g = told[k], g == facts["#" + k] { return false }
            return t - (toldAt[k] ?? 0) >= (MitthuBrain.pulseCooldown[k] ?? 30) * 60 - 30
        }
        if let c = facts["countdown"], c.hasPrefix("Meeting"), fresh("countdown") { return "countdown" }
        let h = Calendar.current.component(.hour, from: d)
        let order = h >= 18 ? ["week", "glimpse", "now", "countdown", "stretch", "break", "habit"]
                            : ["glimpse", "now", "habit", "countdown", "stretch", "break", "week"]
        for i in 0..<order.count { let k = order[(n + i) % order.count]; if fresh(k) { return k } }
        return nil
    }

    /// A window's name, safe to hand the AI: a chat is just "a chat" —
    /// people's names stay on the Mac.
    static func safeLabel(app: String, title: String, url: String?, kind: String, store: Store) -> String {
        if kind == "chat" || Extractors.sourceClass(app: app, title: title, url: url) == .chat { return "a chat" }
        return Story.label(app: app, title: title, url: url, store: store)
    }

    /// Stretches on the goal today: (start, end, what), oldest first. Short
    /// hops away (a reply, a song change) don't break one; three minutes do.
    func focusStretches(_ a: Double, _ b: Double) -> [(Double, Double, String)] {
        guard let store = store else { return [] }
        let focus = focusKinds
        var cache: [String: (String, String)] = [:]
        var rows: [(s: Double, e: Double, focus: Bool, what: String)] = []
        for e in store.db.query("""
            SELECT ts_start, ts_end, app, title, url FROM events
            WHERE ts_end > ? AND ts_start < ? AND is_idle = 0 AND app NOT IN ('Idle','Paused','loginwindow') ORDER BY ts_start
            """, [a, b]) {
            let key = e.str("app") + "|" + e.str("title"), u = e.str("url").isEmpty ? nil : e.str("url")
            let k0 = cache[key]?.0 ?? Story.classify(app: e.str("app"), title: e.str("title"), url: u, store: store)
            let c = cache[key] ?? (k0, MitthuBrain.safeLabel(app: e.str("app"), title: e.str("title"), url: u, kind: k0, store: store))
            cache[key] = c
            rows.append((max(a, e.double("ts_start")), min(b, e.double("ts_end")), focus.contains(c.0), c.1))
        }
        if let l = Tracker.live, !l.idle, !["", "Idle", "Paused", "loginwindow"].contains(l.app) {
            let k = Story.classify(app: l.app, title: l.title, url: l.url, store: store)
            rows.append((max(a, l.start), b, focus.contains(k), MitthuBrain.safeLabel(app: l.app, title: l.title, url: l.url, kind: k, store: store)))
        }
        var out: [(Double, Double, String)] = []
        var cur: (s: Double, e: Double, best: [String: Double])? = nil
        func close() {
            if let c = cur { out.append((c.s, c.e, c.best.max { $0.value < $1.value }?.key ?? "")) }
            cur = nil
        }
        for r in rows {
            if r.focus {
                if let c = cur, r.s - c.e <= 180 {
                    cur!.e = max(c.e, r.e); cur!.best[r.what, default: 0] += r.e - r.s
                } else { close(); cur = (r.s, r.e, [r.what: r.e - r.s]) }
            } else if let c = cur, r.e - r.s > 180 || r.s - c.e > 180 { close() }
        }
        close()
        return out
    }

    private static let pulseLabels = ["glimpse": "TODAY SO FAR", "habit": "USUALLY NOW", "week": "THIS WEEK", "countdown": "COMING UP",
                                      "now": "RIGHT NOW", "stretch": "BEST STRETCH", "break": "BREAK"]

    /// The built-in wording, when there's no AI line ready. It knows what
    /// they're on now: no push to start when they're already on the goal.
    private func pulseDefault(_ kind: String, _ facts: [String: String], _ on: NowOn) -> String {
        let f = facts[kind] ?? ""
        let cheer = on.onGoal ? " You're on \(on.what.isEmpty ? goal : "“\(on.what)”") now — nice, keep going 💪" : ""
        switch kind {
        case "glimpse": return "📊 " + f + cheer
        case "habit": return "🕒 " + f
        case "week": return "📈 " + f + cheer
        case "now": return "👀 " + f + cheer
        case "stretch": return "🏆 " + f
        case "break": return "☕ " + f
        default: return (f.hasPrefix("Meeting") ? "📅 " : "⏳ ") + f
        }
    }

    /// How the updates are written, ahead or just now.
    private func pulseSystem(many: Bool) -> String {
        let nameRule = hasName
            ? "Their name is \(settings.name): use it only where it says \"name: yes\"; otherwise no name at all, and don't open with \"Hey\" either."
            : callThem
        return """
        You are \(settings.petName), a small parrot on the user's Mac. \(nameRule) Every \(settings.pulseEvery) minutes you may show one short update. \
        \(many ? "Write one for each numbered slot, of the type given, from that slot's facts" : "Write the one update asked for, of the type given, from its facts"): \
        glimpse = how today is going so far; now = what they're on right now, by name; habit = what they usually do at this time against now; \
        week = this week against last week by the same point; countdown = the meeting or deadline coming up; \
        stretch = their longest unbroken stretch on the goal today (praise it); break = how long since they were last on the goal. \
        Their goal: \(goal). Keep it in mind, but not every update has to be about it. \
        If they're on the goal right now, never tell them to start or "study now" — cheer them on. \
        Ask a question or push them to do something ONLY where it says "nudge: yes"; everywhere else just say the fact, warmly, or cheer — no question mark. \
        Each fact is told once: never repeat a number, comparison or phrase from "Already told today" — say something new, or, \
        if there is truly nothing new, give "" as the text. Start differently from the earlier updates. \
        Use only the facts given, rounded ("about 2 hours"); never invent. \
        \(many ? "It may show up to half an hour later, so say \"so far\", not exact minutes ago. " : "")\
        Max 22 words\(many ? " each" : ""), at most one emoji.
        \(voiceRule())
        Reply with JSON only: \(many ? "{\"lines\": [{\"n\": slot number, \"text\": \"…\"}]}" : "{\"text\": \"…\"}").
        """
    }

    /// Everything the updates said today (newest first), for "don't repeat"
    /// and for the too-close check — not just the last few.
    private func saidToday(_ now: Date, limit: Int = 12) -> [String] {
        store?.db.query("SELECT said FROM mitthu_log WHERE kind = 'pulse' AND said <> '' AND ts >= ? ORDER BY ts DESC LIMIT ?",
                        [Calendar.current.startOfDay(for: now).timeIntervalSince1970, limit]).map { $0.str("said") } ?? []
    }

    /// What the updates already told today, for the AI: the facts behind each
    /// type, then the words it used.
    private func toldBlock(_ now: Date) -> String {
        lock.lock(); let told = state.pulseToldText; lock.unlock()
        let facts = told.sorted { $0.key < $1.key }.map { "- \($0.key): \($0.value)" }
        let said = saidToday(now).map { "- " + $0.prefix(110) }
        guard !facts.isEmpty || !said.isEmpty else { return "" }
        return "\n\nAlready told today (don't repeat any of it):\n" + (facts + said).joined(separator: "\n")
    }

    private func factLines(_ facts: [String: String]) -> String {
        facts.filter { !$0.key.hasPrefix("#") }.map { "- \($0.key): \($0.value)" }.sorted().joined(separator: "\n")
    }

    /// Words that carry no news in an update — the same in every one.
    private static let pulseFiller: Set<String> = [
        "boss", "so", "far", "today", "about", "nearly", "over", "almost", "around", "min", "mins", "minutes",
        "hour", "hours", "want", "ready", "more", "add", "next", "chalo", "thoda", "let", "lets", "quick",
        "small", "one", "block", "now", "nice", "great", "keep", "going", "time", "back", "try", "some", "bit",
        "you", "your", "you're", "youre", "on", "and", "with", "for", "the", "a", "an", "of", "to", "is", "are", "after"]

    /// The earlier update this one is too close to, if any: most of its
    /// words that carry news are already in one said today.
    func pulseTooClose(_ text: String, now: Date) -> String? {
        saidToday(now, limit: 40).first { MitthuBrain.pulseOverlap(text, $0, name: settings.name) }
    }

    static func pulseOverlap(_ text: String, _ old: String, name: String) -> Bool {
        let name = name.lowercased()
        func words(_ s: String) -> Set<String> {
            Set(s.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
                .filter { !$0.isEmpty && !pulseFiller.contains($0) && $0 != name })
        }
        let w = words(text), o = words(old)
        guard w.count >= 2, !o.isEmpty else { return false }
        let both = Double(w.intersection(o).count)
        return both / Double(w.union(o).count) >= 0.5 || both / Double(w.count) >= 0.75
    }

    /// Whether this update may ask or push (about one in three, and never
    /// while they're on the goal), and whether it may use their name.
    private func pulseFlags(_ n: Int, onGoal: Bool) -> (nudge: Bool, name: Bool) {
        (!onGoal && n % 3 == 0, hasName && n % 4 == 1)
    }

    /// Asks the AI for this update now, from this minute's facts.
    private func pulseNow(_ kind: String, _ facts: [String: String], _ on: NowOn, old: String?, why: String?, now: Date,
                          flags: (nudge: Bool, name: Bool)) -> (text: String?, provider: String, raw: String, error: String?, ms: Int, input: String) {
        let user = "Facts for this \(kind) update (worked out from their screen time, this minute):\n- \(facts[kind] ?? "")" +
            "\n\n" + nowLine(on) +
            (old.map { "\n\nDon't reuse this (\(why ?? "things changed")): \($0)" } ?? "") +
            toldBlock(now) +
            "\n\nWrite the \(kind) update · nudge: \(flags.nudge ? "yes" : "no") · name: \(flags.name ? "yes" : "no")."
        let r = askModel(system: pulseSystem(many: false), user: user, maxTokens: 160)
        let t = (r.answer?["text"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (t.flatMap { $0.count >= 8 ? String($0.prefix(200)) : nil }, r.provider, r.raw, r.error, r.ms, user)
    }

    func pulseDue(now: Date = Date(), force: Bool = false) -> MitthuNote? {
        let ts = now.timeIntervalSince1970
        let wd = (Calendar.current.component(.weekday, from: now) + 5) % 7 + 1
        lock.lock()
        let ok = settings.visible && settings.talk && settings.pulse && state.pause <= ts
            && settings.weekdays.contains(wd) && inWindow(settings.start, settings.end, now)
            && ts - state.pulseAt >= Double(settings.pulseEvery) * 60 - 30 && ts - state.last >= 5 * 60
        let n = state.pulseN
        let canAsk = settings.smart && usesAI(settings.smartProvider) && callsInHour() < budget
        lock.unlock()
        guard force || (ok && MitthuBrain.idleSeconds() < 300), let store = store else { return nil }
        let facts = pulseFacts(now: now)
        lock.lock(); let told = state.pulseTold, toldAt = state.pulseToldAt; lock.unlock()
        // Only speak when something is new. Nothing changed since each type
        // last spoke (or its wait isn't over): stay quiet this slot.
        guard let kind = pulseKind(n, at: now, facts: facts, told: force ? [:] : told, toldAt: force ? [:] : toldAt) else {
            lock.lock(); state.pulseAt = ts; lock.unlock(); persist()
            log("pulse", title: "Update skipped — nothing new since the last ones", input: factLines(facts))
            return nil
        }
        let on = nowOn(ts)
        let flags = pulseFlags(n, onGoal: on.onGoal)
        // A line the AI wrote for this slot (±half a slot), if there is one.
        let half = Double(settings.pulseEvery) * 30
        let ai = store.db.query("SELECT key, text, created_ts, facts FROM mitthu_lines WHERE key LIKE 'pulse:%' AND show_ts BETWEEN ? AND ? AND created_ts > ? ORDER BY ABS(show_ts - ?) LIMIT 1",
                                [ts - half, ts + half, ts - 2 * 3600, ts]).first
        if let k = ai?.str("key") { store.db.run("DELETE FROM mitthu_lines WHERE key = ?", [k]) }
        // Check it still fits right now — and was written for this type of
        // update; if not, write it fresh (or say it plainly).
        let aiKind = ai.map { $0.str("key").components(separatedBy: ":").dropFirst(2).first ?? "" }
        var why = ai.flatMap { a in aiKind != kind ? "a different update fits now" :
            pulseStale(kind: kind, written: a.double("created_ts"), factsThen: a.str("facts"), factsNow: facts, now: ts, on: on) }
        var text = "", how = "", extra: (provider: String, raw: String, error: String?, ms: Int)? = nil
        var input = (facts[kind] ?? "") + "\n" + nowLine(on)
        var avoid: String? = ai?.str("text")
        if let a = ai, why == nil, a.str("text").isEmpty {
            lock.lock(); state.pulseAt = ts; lock.unlock(); persist()
            log("pulse", title: "Update (\(kind)) skipped — the AI had nothing new", input: input)
            return nil
        }
        if let a = ai, why == nil {
            // Last check on the Mac: too close to something said today?
            if let close = pulseTooClose(a.str("text"), now: now) {
                why = "too close to “\(close.prefix(50))”"; avoid = a.str("text")
            } else { text = a.str("text"); how = "written ahead, still fits" }
        }
        var declined = false
        if text.isEmpty && canAsk {
            let r = pulseNow(kind, facts, on, old: avoid, why: why, now: now, flags: flags)
            extra = (r.provider, r.raw, r.error, r.ms); input = r.input
            if let t = r.text {
                if let close = pulseTooClose(t, now: now) { why = "too close to “\(close.prefix(50))”"; declined = true }
                else { text = t; how = "written just now" + (why.map { " (\($0))" } ?? "") }
            } else if r.error == nil { declined = true; why = "the AI had nothing new" }
        }
        if text.isEmpty && !declined {
            let d = pulseDefault(kind, facts, on)
            if force || pulseTooClose(d, now: now) == nil { text = d; how = "built-in" + (why.map { " (\($0))" } ?? "") }
            else { why = "built-in wording too close to an earlier one" }
        }
        lock.lock()
        state.pulseAt = ts
        if !text.isEmpty {
            state.pulseN += 1
            state.pulseTold[kind] = facts["#" + kind] ?? ""; state.pulseToldText[kind] = facts[kind] ?? ""; state.pulseToldAt[kind] = ts
        }
        lock.unlock(); persist()
        if text.isEmpty {
            log("pulse", title: "Update (\(kind)) skipped — \(why ?? "nothing new")", provider: extra?.provider ?? "",
                input: input, output: extra?.raw ?? "", error: extra?.error, ms: extra?.ms ?? 0)
            return nil
        }
        log("pulse", title: "Update (\(kind)) — \(how)", said: named(text), provider: extra?.provider ?? "",
            input: input, output: extra?.raw ?? "", error: extra?.error, ms: extra?.ms ?? 0)
        return MitthuNote(id: "pulse", label: MitthuBrain.pulseLabels[kind] ?? "UPDATE", text: text, effect: nil)
    }

    func pulsePrepDue(now: Date = Date()) -> Bool {
        lock.lock(); defer { lock.unlock() }
        return settings.visible && settings.pulse && settings.smart && usesAI(settings.smartProvider)
            && callsInHour() < budget && now.timeIntervalSince1970 - state.pulsePrepAt >= Double(min(30, 4 * settings.pulseEvery)) * 60
    }

    /// Every half hour: the AI writes the next half hour's updates ahead,
    /// each for its time, from the same facts. Shown when their time comes.
    @discardableResult
    func preparePulse() -> Int {
        guard let store = store else { return 0 }
        let now = Date(), ts = now.timeIntervalSince1970
        lock.lock(); state.pulsePrepAt = ts; let n0 = state.pulseN; let last = state.pulseAt
        var told = state.pulseTold, toldAt = state.pulseToldAt
        lock.unlock(); persist()
        let every = Double(settings.pulseEvery) * 60
        var slot = max(ts, last + every)
        var slots: [(at: Double, kind: String, n: Int)] = []
        let facts = pulseFacts(now: now)
        let on = nowOn(ts)
        var i = 0, shown = 0
        // The facts are as of now, so each type can fill one slot at most:
        // later slots get a different type or nothing — never a rewording.
        while slot <= ts + 35 * 60 && slots.count < 4 {
            if let k = pulseKind(n0 + i, at: Date(timeIntervalSince1970: slot), facts: facts, told: told, toldAt: toldAt) {
                slots.append((slot, k, n0 + shown)); shown += 1
                told[k] = facts["#" + k] ?? ""; toldAt[k] = slot
            }
            slot += every; i += 1
        }
        guard !slots.isEmpty else { return 0 }
        let tf = DateFormatter(); tf.dateFormat = "h:mm a"
        let user = nowLine(on) + toldBlock(now) +
            "\n\nWrite these updates:\n" + slots.enumerated().map { s in
                let f = pulseFlags(s.element.n, onGoal: on.onGoal)
                return "[\(s.offset + 1)] \(tf.string(from: Date(timeIntervalSince1970: s.element.at))) · \(s.element.kind) · nudge: \(f.nudge ? "yes" : "no") · name: \(f.name ? "yes" : "no")\n    Facts: \(facts[s.element.kind] ?? "")"
            }.joined(separator: "\n")
        let system = pulseSystem(many: true)
        let r = askModel(system: system, user: user, maxTokens: 500)
        var saved = 0, quiet = 0
        for l in r.answer?["lines"] as? [[String: Any]] ?? [] {
            guard let n = MitthuBrain.ids([l["n"] as Any]).first.map({ Int($0) - 1 }), slots.indices.contains(n),
                  let t = (l["text"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), t.count >= 8 || t.isEmpty else { continue }
            // "" is the AI saying there's nothing new for that slot: kept, so
            // the slot stays quiet instead of asking again when it comes.
            store.db.run("INSERT OR REPLACE INTO mitthu_lines (key, text, created_ts, facts, show_ts) VALUES (?,?,?,?,?)",
                         ["pulse:\(Int(slots[n].at)):\(slots[n].kind)", String(t.prefix(200)), ts, facts[slots[n].kind] ?? "", slots[n].at])
            if t.isEmpty { quiet += 1 } else { saved += 1 }
        }
        log("prep", title: "Wrote \(saved) of \(slots.count) updates ahead" + (quiet > 0 ? " (\(quiet) with nothing new)" : ""), provider: r.provider, input: user, output: r.raw, error: r.error, ms: r.ms)
        return saved
    }

    // MARK: The day's AI thread

    private let daySess = AISession()
    /// Claude Code and Antigravity can keep a conversation: the day's screen
    /// reads share one (a fresh one each day, or after 12 reads — the whole
    /// thread is resent each time, so it mustn't grow without end).
    func readSession() -> AISession? {
        guard settings.daySession, AIStory.usesClaude || AIStory.usesGemini else { return nil }
        let key = Story.isoDay(Date()) + "|" + AIStory.providerName
        lock.lock(); defer { lock.unlock() }
        if state.session["key"] != key || (Int(state.session["turns"] ?? "") ?? 0) >= 12 {
            state.session = ["key": key, "id": "", "turns": "0"]
        }
        daySess.id = state.session["id"] ?? ""
        daySess.turns = daySess.id.isEmpty ? 0 : Int(state.session["turns"] ?? "") ?? 0
        return daySess
    }
    func saveSession(_ s: AISession) {
        lock.lock(); state.session["id"] = s.id; state.session["turns"] = String(s.turns); lock.unlock(); persist()
    }
    var sessionTurns: Int { lock.lock(); defer { lock.unlock() }; return Int(state.session["turns"] ?? "") ?? 0 }

    // MARK: Week and month files

    static var dataDir: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!.appendingPathComponent("MitthuAI")
    }
    /// Monday 00:00 of this week — the same week as Story, Trends and recaps.
    func weekStart(_ d: Date = Date()) -> Date {
        let cal = Calendar.current
        let wd = (cal.component(.weekday, from: d) + 5) % 7      // Monday = 0
        return cal.date(byAdding: .day, value: -wd, to: cal.startOfDay(for: d)) ?? d
    }
    static var weekURL: URL { dataDir.appendingPathComponent("mitthu-week.md") }
    static var monthURL: URL { dataDir.appendingPathComponent("mitthu-month.md") }

    /// The week and the month so far, day by day, from the notes — plus what
    /// got done and what's still open. Plain files you (and the AI) can read.
    func writeRollups() {
        guard let store = store else { return }
        let cal = Calendar.current, now = Date().timeIntervalSince1970
        let wk = weekStart()
        let mo = cal.dateInterval(of: .month, for: Date())?.start ?? Date()
        let icon = ["study": "📚", "work": "💼", "fun": "🎬", "other": "📌"]
        let dayF = DateFormatter(); dayF.dateFormat = "EEEE d MMM"
        let hourF = DateFormatter(); hourF.dateFormat = "h a"
        func dur(_ s: Double) -> String { s >= 60 ? Story.dur(s) : "" }
        func days(from: Date, perDay: Int, sumLen: Int) -> String {
            let rows = store.db.query("SELECT start_ts, title, summary, kind, secs FROM mitthu_notes WHERE start_ts >= ? ORDER BY start_ts", [from.timeIntervalSince1970])
            var order: [String] = [], by: [String: [[String: Any]]] = [:]
            for r in rows {
                let d = Story.isoDay(Date(timeIntervalSince1970: r.double("start_ts")))
                if by[d] == nil { order.append(d) }
                by[d, default: []].append(r)
            }
            var out = ""
            for d in order.reversed() {
                let list = by[d] ?? []
                var kinds: [String: Double] = [:]
                for r in list { kinds[r.str("kind"), default: 0] += r.double("secs") }
                let total = kinds.values.reduce(0, +)
                let split = kinds.filter { $0.value >= 60 }.sorted { $0.value > $1.value }.map { "\(icon[$0.key] ?? "📌") \(Story.dur($0.value))" }.joined(separator: " · ")
                let title = dayF.string(from: Date(timeIntervalSince1970: list.first?.double("start_ts") ?? now))
                out += "\n## \(title)" + (total >= 60 ? " — \(Story.dur(total))" + (split.isEmpty ? "" : " (\(split))") : "") + "\n"
                for r in list.sorted(by: { $0.double("secs") > $1.double("secs") }).prefix(perDay).sorted(by: { $0.double("start_ts") < $1.double("start_ts") }) {
                    let sum = sumLen > 0 && !r.str("summary").isEmpty ? " — " + String(r.str("summary").prefix(sumLen)) : ""
                    out += "- \(hourF.string(from: Date(timeIntervalSince1970: r.double("start_ts")))) · \(icon[r.str("kind")] ?? "📌") **\(r.str("title"))**\(sum)\n"
                }
            }
            return out.isEmpty ? "\n(no notes yet)\n" : out
        }
        func done(from: Date) -> String {
            let rows = store.db.query("SELECT id, title, done_ts FROM facts WHERE status = 'done' AND kind != 'watched' AND done_ts >= ? ORDER BY done_ts", [from.timeIntervalSince1970])
            return rows.isEmpty ? "- (nothing marked done yet)\n" : rows.map { "- \(dayF.string(from: Date(timeIntervalSince1970: $0.double("done_ts")))) · \(shortTitle(Int64($0.int("id")), $0.str("title")))\n" }.joined()
        }
        let open = store.db.query("SELECT id, kind, title, due_ts FROM facts WHERE status = 'open' AND kind != 'watched' AND due_ts > ? AND due_ts < ? ORDER BY due_ts LIMIT 20", [now - 3 * 86400, now + 31 * 86400])
        let openMd = open.isEmpty ? "- (nothing due)\n" : open.map { "- \(MitthuBrain.when($0.double("due_ts"))) · \($0.str("kind")) · \(shortTitle(Int64($0.int("id")), $0.str("title")))\n" }.joined()
        let wf = DateFormatter(); wf.dateFormat = "EEE d MMM yyyy"
        let mf = DateFormatter(); mf.dateFormat = "MMMM yyyy"
        let week = "# Week of \(wf.string(from: wk))\n\n## ✅ Done this week\n" + done(from: wk) + "\n## ⏳ Still open\n" + openMd + days(from: wk, perDay: 12, sumLen: 160)
        let month = "# \(mf.string(from: mo))\n\n## ✅ Done this month\n" + done(from: mo) + "\n## ⏳ Still open\n" + openMd + days(from: mo, perDay: 5, sumLen: 0)
        try? week.write(to: MitthuBrain.weekURL, atomically: true, encoding: .utf8)
        try? month.write(to: MitthuBrain.monthURL, atomically: true, encoding: .utf8)
    }

    // MARK: Keep reminding — urgent items until you act

    /// Deadlines and bills due within 3 days (or up to 2 days late), and
    /// anything the AI called important, come back every few hours with
    /// buttons until you pick one. Respects active hours, pause and away.
    func nagDue(now: Date = Date(), force: Bool = false) -> MitthuNote? {
        guard settings.visible, force || settings.keepReminding, force || settings.talk, let store = store else { return nil }
        let ts = now.timeIntervalSince1970
        let wd = (Calendar.current.component(.weekday, from: now) + 5) % 7 + 1
        lock.lock()
        let free = state.pause <= ts && settings.weekdays.contains(wd) && inWindow(settings.start, settings.end, now)
            && ts - state.nagAt >= 20 * 60
        let nag = state.nag, nagN = state.nagN
        let hot = state.hot.keys.compactMap { Int64($0) }
        lock.unlock()
        guard force || (free && MitthuBrain.idleSeconds() < 300) else { return nil }
        let hotSQL = hot.isEmpty ? "" : " OR id IN (" + hot.map(String.init).joined(separator: ",") + ")"
        let rows = store.db.query("""
            SELECT id, kind, title, due_ts, url, source FROM facts
            WHERE status = 'open' AND kind != 'watched' AND needs_review = 0 AND due_ts > ? AND due_ts < ?
              AND created_ts < ?
              AND (kind IN ('deadline', 'bill') OR source = 'dashboard'\(hotSQL)) ORDER BY due_ts LIMIT 20
            """, [ts - 2 * 86400, ts + 3 * 86400, ts - 30 * 60])
        // (An item that just arrived was just announced — "📥 New: …" — and
        // is on your screen; the first "don't lose this one" waits half an hour.)
        guard let r = rows.first(where: { force || (nag[String($0.int("id"))] ?? 0) <= ts }) else { return nil }
        let id = Int64(r.int("id")), key = String(id), n = (nagN[key] ?? 0) + 1
        let due = r.double("due_ts")
        lock.lock()
        state.nag[key] = ts + Double(settings.nagEvery) * 60; state.nagN[key] = n; state.nagAt = ts
        lock.unlock(); persist()
        let hi = settings.voice == "hinglish", t0 = shortTitle(id, r.str("title")), w = MitthuBrain.when(due)
        // Look at what you did first. If you opened the email since it was
        // last brought up, you've seen it: ask once what to do with it rather
        // than telling you about it again.
        let lastNag = store.db.query("SELECT MAX(ts) AS t FROM mitthu_log WHERE kind = 'nag' AND fact_id = ?", [id]).first?.double("t") ?? 0
        let created = store.db.query("SELECT created_ts FROM facts WHERE id = ?", [id]).first?.double("created_ts") ?? 0
        if !force, let seen = openedMail(factId: id, since: max(lastNag, created + 60)) {
            let tf = DateFormatter(); tf.dateFormat = "h:mm a"
            let text = hi
                ? "👀 {name}, aapne \(tf.string(from: Date(timeIntervalSince1970: seen))) pe “\(t0)” khola tha — due \(w). Ho gaya, rakhein, ya hata dein?"
                : "👀 You opened “\(t0)” at \(tf.string(from: Date(timeIntervalSince1970: seen))), {name} — due \(w). Done, keep it, or drop it?"
            log("nag", title: "Urgent, seen — you opened it: \(r.str("title").prefix(70))", said: named(text), decision: ["openedAt": seen, "since": max(lastNag, created + 60)], factId: id)
            return MitthuNote(id: "nag:\(id)", label: "YOU OPENED THIS", text: text, effect: nil, factId: id,
                              url: nil, urgent: true, choices: ["✅ Done", "📌 Keep", "🙅 Drop"])
        }
        let text: String
        if hi {
            let lead = n == 1 ? "🔥 {name}, ye miss mat karna" : n == 2 ? "🔥 {name}, ye abhi bhi pending hai" : "🔥 {name}, reminder \(n)"
            text = "\(lead): \(t0) — \(due < ts ? "due tha" : "due hai") \(w). Kya karein?"
        } else {
            let lead = n == 1 ? "🔥 Don’t lose this one" : n == 2 ? "🔥 Still open" : "🔥 Reminder \(n)"
            text = "\(lead), {name}: \(t0) — \(due < ts ? "was due" : "due") \(w). What should we do?"
        }
        log("nag", title: "Urgent, reminder \(n): \(r.str("title").prefix(80))", said: named(text), factId: id)
        let url = ReminderScheduler.bestLink(r.str("url"), title: r.str("title"), store: store)
        return MitthuNote(id: "nag:\(id)", label: "HIGH PRIORITY", text: text, effect: nil, factId: id,
                          url: url.isEmpty ? nil : url, urgent: true,
                          choices: ["✅ Done", "⏰ 1 h", "🌙 Tonight", "🗓 Tomorrow", "🙅 Drop"])
    }

    /// When you opened the email an item came from, after `since` — the
    /// latest time, or nil if you haven't. Matched on the open email's subject
    /// (or the item's own Gmail link), never on the inbox list.
    func openedMail(factId: Int64, since: Double) -> Double? {
        guard let store = store,
              let f = store.db.query("SELECT title, source, url FROM facts WHERE id = ?", [factId]).first else { return nil }
        let keys = Extractors.mailKeys(title: f.str("title"), source: f.str("source"))
        let link = f.str("url")
        let messageLink = ReminderScheduler.gmailMessageLink(link)
        guard !keys.isEmpty || messageLink else { return nil }
        func hit(_ app: String, _ title: String, _ url: String?) -> Bool {
            if messageLink, url == link { return true }
            guard Extractors.sourceClass(app: app, title: title, url: url) == .mail,
                  let subject = Extractors.mailSubject(window: title) else { return false }
            return keys.contains { Extractors.sameMail($0, subject) }
        }
        if let l = Tracker.live, l.start > since, hit(l.app, l.title, l.url) { return l.start }
        let rows = store.db.query("""
            SELECT ts_start, app, title, url FROM events WHERE ts_start > ? AND duration >= 3
            ORDER BY ts_start DESC LIMIT 500
            """, [since])
        return rows.first { hit($0.str("app"), $0.str("title"), $0.str("url")) }?.double("ts_start")
    }

    /// Why a message waiting its turn shouldn't show any more, if so: its
    /// item was marked done or removed meanwhile, or put off just now.
    func noLongerNeeded(_ n: MitthuNote) -> String? {
        guard let store = store, let id = n.factId else { return nil }
        if let st = store.db.query("SELECT status FROM facts WHERE id = ?", [id]).first?.str("status"), st != "open" {
            return st == "done" ? "you'd already marked it done" : "you'd already removed it from Brain"
        }
        // You answered a bubble about this same item a moment ago (put it
        // off, kept it, said not mine…): that answer stands.
        if let c = store.db.query("SELECT title FROM mitthu_log WHERE fact_id = ? AND kind IN ('choice', 'answer') AND ts > ? ORDER BY ts DESC LIMIT 1",
                                  [id, Date().timeIntervalSince1970 - 600]).first {
            return "you'd just answered it (\(c.str("title").prefix(40)))"
        }
        return nil
    }

    /// What you picked on an urgent reminder. Returns what Mitthu says back.
    func nagChoice(_ id: Int64, _ choice: String) -> String {
        let now = Date(), ts = now.timeIntervalSince1970, key = String(id)
        let tf = DateFormatter(); tf.dateFormat = "h:mm a"
        var reply = "", next: Double? = nil
        if choice.contains("Done") {
            store?.setFactStatus(id: id, status: "done"); reply = "🎉 Done — off the list."
        } else if choice.contains("Drop") {
            let more = store?.dropWithMail(id: id) ?? 0
            reply = "Okay — removed it from Brain" + (more > 0 ? " (and \(more) more from the same email)." : ".")
        } else if choice.contains("Keep") {
            // You opened it and want it kept: no more "keep reminding" until
            // the morning of the day it's due (or a few hours, if that's sooner).
            let due = store?.db.query("SELECT due_ts FROM facts WHERE id = ?", [id]).first?.double("due_ts") ?? 0
            let morning = Calendar.current.startOfDay(for: Date(timeIntervalSince1970: due)).timeIntervalSince1970 + 9 * 3600
            next = morning > ts + 3 * 3600 ? morning : ts + 4 * 3600
            reply = "📌 Kept — I'll bring it up again \(MitthuBrain.when(next!))."
        } else if choice.contains("1 h") {
            next = ts + 3600; reply = "Okay — again in an hour."
        } else if choice.contains("Tonight") {
            let end = usualDayEnd(now: now).minutes
            var t = Calendar.current.startOfDay(for: now).timeIntervalSince1970 + Double(end - 60) * 60
            if t < ts + 1800 { t = ts + 3 * 3600 }
            next = t; reply = "Okay — tonight at \(tf.string(from: Date(timeIntervalSince1970: t)))."
        } else {
            let t = Calendar.current.startOfDay(for: now).timeIntervalSince1970 + 86400 + 10 * 3600
            next = t; reply = "Okay — tomorrow at 10 AM."
        }
        lock.lock()
        if let n = next { state.nag[key] = n } else { state.nag[key] = nil; state.nagN[key] = nil; state.hot[key] = nil }
        lock.unlock(); persist()
        log("choice", title: "Urgent item: \(choice)", said: reply, factId: id)
        return reply
    }

    /// Your answer to a casual question: remembered, and in the next read's context.
    func chatAnswer(_ choice: String) -> String {
        lock.lock(); let q = state.chatQ; state.chatQ = ""; lock.unlock(); persist()
        guard !q.isEmpty else { return "" }
        if choice == "Skip" { log("answer", title: q, said: "(skipped)", input: choice); return "" }
        remember(kind: "chat", title: String(q.prefix(120)), question: q, answer: choice)
        let reply = "Got it 👍 I’ll keep that in mind."
        log("answer", title: q, said: reply, input: choice)
        return reply
    }

    /// The context file the AI reads before each screen read — and you can
    /// read too: today's notes, what's coming up, what Mitthu already said.
    /// Kept at ~/Library/Application Support/MitthuAI/mitthu-context.md.
    static var contextURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent("MitthuAI/mitthu-context.md")
    }

    @discardableResult
    func writeContext() -> (text: String, ids: Set<Int64>) {
        guard let store = store else { return ("", []) }
        let now = Date().timeIntervalSince1970
        let day0 = Calendar.current.startOfDay(for: Date()).timeIntervalSince1970
        let tf = DateFormatter(); tf.dateFormat = "h:mm a"
        let df = DateFormatter(); df.dateFormat = "EEEE d MMMM yyyy"
        var ids = Set<Int64>()
        var md = "# \(settings.petName)’s context — \(df.string(from: Date()))\n\n## Today so far\n"
        let notes = store.db.query("SELECT id, start_ts, end_ts, title, summary, kind, secs FROM mitthu_notes WHERE end_ts >= ? ORDER BY start_ts LIMIT 40", [day0])
        if notes.isEmpty { md += "- (nothing yet)\n" }
        for n in notes {
            ids.insert(Int64(n.int("id")))
            md += "- [N\(n.int("id"))] \(tf.string(from: Date(timeIntervalSince1970: n.double("start_ts"))))–\(tf.string(from: Date(timeIntervalSince1970: n.double("end_ts")))) · \(n.str("kind")) · **\(n.str("title"))** — \(n.str("summary").prefix(200))\n"
        }
        md += "\n## Coming up (next 14 days)\n"
        let due = store.db.query("SELECT id, kind, title, due_ts FROM facts WHERE status = 'open' AND kind != 'watched' AND due_ts > ? AND due_ts < ? ORDER BY due_ts LIMIT 15", [now - 86400, now + 14 * 86400])
        if due.isEmpty { md += "- (nothing due)\n" }
        for d in due { md += "- \(MitthuBrain.when(d.double("due_ts"))) · \(d.str("kind")) · \(shortTitle(Int64(d.int("id")), d.str("title")).prefix(90))\n" }
        // Earlier this week, one line a day — so nothing from the week gets lost.
        let wk = weekStart().timeIntervalSince1970
        if wk < day0 {
            let earlier = store.db.query("SELECT start_ts, title FROM mitthu_notes WHERE start_ts >= ? AND start_ts < ? ORDER BY secs DESC", [wk, day0])
            var byDay: [String: [String]] = [:]
            let ef = DateFormatter(); ef.dateFormat = "EEE d MMM"
            for e in earlier { byDay[ef.string(from: Date(timeIntervalSince1970: e.double("start_ts"))), default: []].append(e.str("title")) }
            if !byDay.isEmpty {
                md += "\n## Earlier this week\n"
                for (d, ts) in byDay.sorted(by: { (ef.date(from: $0.key) ?? Date()) > (ef.date(from: $1.key) ?? Date()) }) {
                    md += "- \(d): " + ts.prefix(4).joined(separator: " · ") + "\n"
                }
            }
        }
        let toldMe = store.db.query("SELECT question, answer FROM mitthu_memory WHERE ts >= ? ORDER BY ts LIMIT 10", [day0])
        if !toldMe.isEmpty {
            md += "\n## They told you today\n"
            for m in toldMe { md += "- \(m.str("question").prefix(100)) → \(m.str("answer").prefix(80))\n" }
        }
        md += "\n## Already told them today\n"
        let told = store.db.query("SELECT ts, said FROM mitthu_log WHERE kind IN ('insight', 'chat') AND ts >= ? ORDER BY ts LIMIT 12", [day0])
        if told.isEmpty { md += "- (nothing yet)\n" }
        for x in told { md += "- \(tf.string(from: Date(timeIntervalSince1970: x.double("ts")))) · \(x.str("said").prefix(160))\n" }
        let about = settings.aiContext.trimmingCharacters(in: .whitespacesAndNewlines)
        if !about.isEmpty { md += "\n## About them\n\(about.prefix(400))\n" }
        try? md.write(to: MitthuBrain.contextURL, atomically: true, encoding: .utf8)
        // What goes to the AI: the same, trimmed to keep each read light.
        return (String(md.prefix(4500)), ids)
    }

    /// One deadline the AI found in a line: checked, de-duplicated, filed.
    func fileFind(_ it: [String: Any], line: String, app: String, title pageTitle: String, url: String) -> (text: String, id: Int64)? {
        guard let store = store else { return nil }
        let title = String((it["title"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines).prefix(120))
        var kind = (it["kind"] as? String ?? "deadline").lowercased()
        if !["deadline", "bill", "meeting", "task"].contains(kind) { kind = "deadline" }
        guard !title.isEmpty, let due = MitthuBrain.isoTs(it["due"]), DateParse.plausible(due), due > Date().timeIntervalSince1970,
              store.similarOpenFact(kind: kind, title: title, dueTs: due) == nil,
              store.mailSkipReason(title: title, source: "\(app): \(pageTitle)") == nil,
              let id = store.addFact(kind: kind, title: title, detail: line, dueTs: due, source: "\(app): \(pageTitle)", url: url.isEmpty ? nil : url)
        else { return nil }
        if (it["sure"] as? Bool) == false {
            store.setNeedsReview(id: id, true)
            lock.lock(); state.unsure[String(id)] = String((it["ask"] as? String ?? "").prefix(200)); lock.unlock()
        }
        return ("\(title) (\(MitthuBrain.when(due)))", id)
    }

    /// Notes for a day (Brain → 📅 Days), newest hour first.
    func notesFor(day: String) -> [[String: Any]] {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
        guard let d = f.date(from: day), let store = store else { return [] }
        let a = d.timeIntervalSince1970, b = a + 86400
        return store.db.query("SELECT id, start_ts, end_ts, title, summary, kind, tags, secs, apps, url, provider FROM mitthu_notes WHERE start_ts >= ? AND start_ts < ? ORDER BY start_ts DESC, id", [a, b])
    }

    /// The notes closest in meaning to a question (on-device fingerprints),
    /// plus the last few hours' — what Ask sends instead of raw screen text.
    func relevantNotes(_ question: String, limit: Int = 8) -> [[String: Any]] {
        guard let store = store else { return [] }
        let now = Date().timeIntervalSince1970
        let rows = store.db.query("SELECT id, start_ts, title, summary, kind, vec FROM mitthu_notes WHERE start_ts > ? ORDER BY start_ts DESC LIMIT 2000", [now - 90 * 86400])
        guard !rows.isEmpty else { return [] }
        var picked: [Int] = Array(rows.indices.filter { rows[$0].double("start_ts") > now - 6 * 3600 }.prefix(4))
        if let q = Embeddings.shared.embed(question) {
            let scored = rows.indices.compactMap { i -> (Int, Float)? in
                guard let blob = rows[i]["vec"] as? Data, !blob.isEmpty else { return nil }
                let v = Embeddings.floats(from: blob)
                return v.count == q.count ? (i, Embeddings.cosine(q, v)) : nil
            }.sorted { $0.1 > $1.1 }
            for (i, sc) in scored where sc > 0.35 && !picked.contains(i) && picked.count < limit { picked.append(i) }
        }
        return picked.map { var r = rows[$0]; r.removeValue(forKey: "vec"); return r }
    }

    // MARK: Short titles

    /// The AI's short title for a Brain item, if it has written one for this
    /// title; else the title with list noise and Markdown taken off.
    func shortTitle(_ id: Int64, _ title: String) -> String {
        let plainTitle = MitthuBrain.plain(title)
        guard let row = store?.db.query("SELECT orig, short FROM mitthu_titles WHERE fact_id = ?", [id]).first,
              row.str("orig") == title, !row.str("short").isEmpty else { return plainTitle }
        return row.str("short")
    }

    private static let titlesSQL = """
        SELECT f.id, f.kind, f.title, f.detail, f.source FROM facts f LEFT JOIN mitthu_titles t ON t.fact_id = f.id
        WHERE f.status = 'open' AND (t.fact_id IS NULL OR t.orig != f.title)
          AND ((f.due_ts BETWEEN ? AND ?) OR (f.kind = 'watched' AND f.created_ts > ?) OR f.needs_review = 1)
        ORDER BY f.due_ts LIMIT 25
        """

    /// Due when an item that may be shown soon has no short title yet.
    func titlesDue(now: Date = Date()) -> Bool {
        let ts = now.timeIntervalSince1970
        guard settings.visible, usesAI(settings.smartProvider), ts - state.titlesAt >= 300, hasBudget, let store = store else { return false }
        return !store.db.query(MitthuBrain.titlesSQL, [ts - 3 * 86400, ts + 30 * 86400, ts - 2 * 86400]).isEmpty
    }

    /// Before anything is shown: the AI rewrites each upcoming item's title as
    /// the shortest one you'd understand at a glance. Stored, one batch.
    @discardableResult
    func shortenTitles() -> Int {
        guard let store = store else { return 0 }
        let ts = Date().timeIntervalSince1970
        lock.lock(); state.titlesAt = ts; lock.unlock(); persist()
        let rows = store.db.query(MitthuBrain.titlesSQL, [ts - 3 * 86400, ts + 30 * 86400, ts - 2 * 86400])
        guard !rows.isEmpty else { return 0 }
        let user = rows.enumerated().map { i, r -> String in
            let src = ReminderScheduler.splitSource(r.str("source"))
            return "[\(i + 1)] \(r.str("kind")) · title: “\(r.str("title").prefix(160))” · line: “\(r.str("detail").prefix(140))” · seen in \(src.app)\(src.place.isEmpty ? "" : ": " + src.place.prefix(50))"
        }.joined(separator: "\n")
        let system = """
            Rewrite each item's title as the shortest clear title the user will understand at a glance: 2–6 words. \
            Keep what it is and whose it is (the course, exam, organisation or project) and what to do; \
            drop dates, times, sender names and addresses, Markdown, "Re:"/"Fwd:", ticket numbers and emojis. \
            Examples: "**Application deadline:** 28 December 2026" seen in an ACM India mail → "ACM-ARM application"; \
            "DROP COURSE WINDOW - Sep 2026 TERM - Deadline is Today" → "Drop course window (Sep term)". \
            Reply with JSON only: {"titles": [{"n": item number, "title": "short title"}]}.
            \(aboutForAI)
            """
        let r = askModel(system: system, user: user, maxTokens: 900)
        var saved = 0
        for t in r.answer?["titles"] as? [[String: Any]] ?? [] {
            let n = MitthuBrain.ids([t["n"] as Any]).first.map { Int($0) } ?? 0
            guard n >= 1, n <= rows.count, let short = (t["title"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
                  short.count >= 2, short.count <= 60 else { continue }
            let row = rows[n - 1]
            store.db.run("INSERT OR REPLACE INTO mitthu_titles (fact_id, orig, short, ts) VALUES (?,?,?,?)",
                         [row.int("id"), row.str("title"), short, ts])
            saved += 1
        }
        log("prep", title: "Shortened \(saved) of \(rows.count) titles", provider: r.provider, input: user, output: r.raw, error: r.error, ms: r.ms)
        return saved
    }

    // MARK: Lines the AI writes ahead

    /// A line the AI wrote earlier for this moment, if it's still fresh.
    func line(_ key: String) -> String? {
        guard settings.aiWrites, settings.smart else { return nil }
        // Written (or rewritten) for this moment within the last 8 hours.
        let t = store?.db.query("SELECT text FROM mitthu_lines WHERE key = ? AND created_ts > ?", [key, Date().timeIntervalSince1970 - 8 * 3600]).first?.str("text") ?? ""
        return t.isEmpty ? nil : t
    }

    func preparedLines() -> [[String: Any]] {
        store?.db.query("SELECT key, text, created_ts, show_ts FROM mitthu_lines ORDER BY CASE WHEN show_ts > 0 THEN show_ts ELSE created_ts END DESC LIMIT 60") ?? []
    }

    func prepDue(now: Date = Date()) -> Bool {
        lock.lock(); defer { lock.unlock() }
        return settings.visible && settings.aiWrites && settings.smart && usesAI(settings.smartProvider)
            && callsInHour() < budget && now.timeIntervalSince1970 - state.prepAt >= 3600
    }

    /// About once an hour: find what Mitthu may ask soon (follow-ups, missed
    /// rewatches, videos, items it's unsure of), have the AI write each line in
    /// one batch, and store them. When the moment comes the line is ready.
    func prepareLines() -> Int {
        guard let store = store else { return 0 }
        let now = Date().timeIntervalSince1970
        lock.lock(); state.prepAt = now; lock.unlock(); persist()
        // Each line gets the time it's due on screen. Only lines due in the next
        // 3 hours are written; one older than 6 hours is written again with
        // fresh data before it's shown.
        var items: [(key: String, facts: String)] = []
        var showAt: [String: Double] = [:]
        func have(_ k: String) -> Bool { !store.db.query("SELECT 1 FROM mitthu_lines WHERE key = ? AND created_ts > ?", [k, now - 6 * 3600]).isEmpty }
        func soon(_ k: String, _ t: Double) -> Bool { showAt[k] = max(now, t); return max(now, t) <= now + 3 * 3600 }
        // Follow-ups
        for r in store.db.query(MitthuBrain.followSQL + " AND due_ts BETWEEN ? AND ? ORDER BY due_ts LIMIT 8",
                                [now - 3 * 86400, now + Double(settings.followUpDays + 1) * 86400]) {
            let id = r.int("id"), due = r.double("due_ts")
            let key = "follow:\(id):\(due < now ? "after" : "before")"
            guard soon(key, due < now ? due + 3600 : due - Double(settings.followUpDays) * 86400), !have(key) else { continue }
            let src = ReminderScheduler.splitSource(r.str("source"))
            let detail = store.db.query("SELECT detail, note FROM facts WHERE id = ?", [id]).first
            items.append((key, "Follow-up on a \(r.str("kind")) \(due < now ? "that was due" : "due") \(MitthuBrain.day(due)): “\(ReminderScheduler.chatListClean(r.str("title")).prefix(100))”. " +
                "Seen in \(src.app)\(src.place.isEmpty ? "" : " — " + src.place.prefix(40)) on \(MitthuBrain.day(r.double("created_ts"))). " +
                "Original line: “\((detail?.str("detail") ?? "").prefix(160))”. Ask, kindly, whether they've done it."))
        }
        // Missed rewatches
        for r in store.db.query("""
            SELECT r.id AS rid, r.interval_idx, r.fire_ts, f.title, f.source FROM reminders r JOIN facts f ON f.id = r.fact_id
            WHERE r.interval_idx >= 0 AND r.status = 'fired' AND f.status = 'open' AND r.fire_ts BETWEEN ? AND ? LIMIT 5
            """, [now - 7 * 86400, now - 12 * 3600]) {
            let key = "rewatch:\(r.int("rid"))"
            guard soon(key, now), !have(key) else { continue }
            items.append((key, "They missed rewatch step \(r.int("interval_idx") + 1) of 5 of a study video, due \(MitthuBrain.day(r.double("fire_ts"))): “\(r.str("title").prefix(100))”. Nudge them to rewatch it."))
        }
        // Videos to ask about
        for r in store.db.query("""
            SELECT id, title, source, watch_secs FROM facts WHERE kind = 'watched' AND status = 'open' AND created_ts > ? AND watch_secs >= 240 LIMIT 5
            """, [now - 18 * 3600]) {
            let key = "video:\(r.int("id"))"
            guard soon(key, now), !have(key), state.asked[key] == nil else { continue }
            items.append((key, "They watched “\(r.str("title").prefix(100))” for \(Story.dur(r.double("watch_secs"))) today. Ask whether it was study, work or just for fun (buttons follow)."))
        }
        // Items it's unsure of
        for r in store.db.query("""
            SELECT id, title, due_ts, source FROM facts WHERE needs_review = 1 AND status = 'open' AND created_ts > ? LIMIT 5
            """, [now - 4 * 86400]) {
            let key = "confirm:\(r.int("id"))"
            guard soon(key, now), !have(key) else { continue }
            let src = ReminderScheduler.splitSource(r.str("source"))
            items.append((key, "Unsure about an item found in \(src.app): “\(r.str("title").prefix(100))”, read as due \(r.double("due_ts") > 0 ? MitthuBrain.day(r.double("due_ts")) : "no date"). Ask if the date is right and if it's theirs."))
        }
        guard !items.isEmpty else { return 0 }
        let system = """
            You are \(settings.petName), a small parrot on the user's Mac desktop. The user is \(whoFor); \(callThem). \
            Write one line for each item below — what you'll say when its moment comes. Each line must make the user read it and know at once what it's about: \
            name the thing, where it came from, and the day; then the question. Warm, simple, max 30 words, at most one emoji. \
            Don't state hours or minutes left (that changes); say the day. Buttons follow, so don't list options. \
            Reply with JSON only: {"lines": [{"n": the item's number, "text": "the line"}]} — one per item, using the numbers given.
            Write what they read this way — \(voiceRule())
            \(aboutForAI)
            """
        let sf = DateFormatter(); sf.dateFormat = "EEE h a"
        let user = items.enumerated().map { "[\($0.offset + 1)] (shown \(MitthuBrain.partOfDay(Date(timeIntervalSince1970: showAt[$0.element.key] ?? now)))) \($0.element.facts)" }.joined(separator: "\n")
        _ = sf
        let r = askModel(system: system, user: user, maxTokens: 900)
        var saved = 0
        for l in (r.answer?["lines"] as? [[String: Any]] ?? []) {
            let n = (l["n"] as? Int) ?? Int(l["n"] as? Double ?? 0)
            guard n >= 1 && n <= items.count,
                  let t = (l["text"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), t.count >= 10 else { continue }
            let k = items[n - 1].key
            store.db.run("INSERT OR REPLACE INTO mitthu_lines (key, text, created_ts, facts, show_ts) VALUES (?,?,?,?,?)",
                         [k, String(t.prefix(260)), now, items.first { $0.key == k }?.facts ?? "", showAt[k] ?? now])
            saved += 1
        }
        log("prep", title: "Wrote \(saved) of \(items.count) lines ahead", provider: r.provider, input: user, output: r.raw,
            decision: ["keys": items.map { $0.key }], error: r.error, ms: r.ms)
        return saved
    }

    // MARK: Asking when unsure

    /// A Brain item found on screen that Mitthu isn't sure of — a date that
    /// could be read two ways, or one the AI flagged — gets one question.
    private func confirmDue(_ now: Date) -> MitthuNote? {
        guard settings.askUnsure, state.qToday < settings.questionsPerDay, let store = store else { return nil }
        let ts = now.timeIntervalSince1970
        let rows = store.db.query("""
            SELECT id, title, due_ts, source, url FROM facts
            WHERE needs_review = 1 AND status = 'open' AND created_ts > ? AND (due_ts IS NULL OR due_ts > ?)
            ORDER BY created_ts DESC LIMIT 10
            """, [ts - 4 * 86400, ts])
        for r in rows {
            let id = Int64(r.int("id")), key = "confirm:\(id)"
            guard ts - (state.asked[key] ?? 0) >= 30 * 86400 else { continue }
            state.asked[key] = ts
            let src = ReminderScheduler.splitSource(r.str("source"))
            let due = r.double("due_ts")
            let title = shortTitle(id, r.str("title"))
            let text = line("confirm:\(id)") ?? state.unsure[String(id)].flatMap { $0.isEmpty ? nil : $0 }
                ?? "I saw “\(title.prefix(70))” in \(src.app)\(due > 0 ? " — due \(MitthuBrain.when(due))" : ""). Is that right, and is it yours?"
            return MitthuNote(id: "question", label: "QUICK CHECK", text: text, effect: "quest", factId: id,
                              url: r.str("url").isEmpty ? nil : r.str("url"), app: src.app, urgent: true, question: key)
        }
        return nil
    }

    func confirm(_ id: Int64) {
        store?.setNeedsReview(id: id, false)
        log("answer", title: "Confirmed", said: "Yes, that's right", factId: id)
    }
    func notMine(_ id: Int64) {
        store?.dropWithMail(id: id)
        log("answer", title: "Not mine — removed from Brain", said: "Not mine", factId: id)
    }

    /// A typed correction to an unsure item: find the date in it (with AI when on).
    private func correct(_ id: Int64, _ text: String) -> String {
        guard let store = store, let row = store.db.query("SELECT title FROM facts WHERE id = ?", [id]).first else { return "" }
        let title = row.str("title")
        var due: Double? = nil
        var r: ModelReply? = nil
        let prompt = "Item: \(title)\nThey said: \(text)"
        if usesAI(settings.smartProvider) {
            r = askModel(system: answerSystem, user: prompt, maxTokens: 250)
            due = (r?.answer?["items"] as? [[String: Any]] ?? []).compactMap { MitthuBrain.isoTs($0["due"]) ?? MitthuBrain.isoTs($0["start"]) }.first
        }
        if due == nil {
            let ns = text as NSString
            due = MitthuBrain.dateDetector?.firstMatch(in: text, options: [], range: NSRange(location: 0, length: ns.length))?.date?.timeIntervalSince1970
        }
        let reply: String
        if let d = due {
            store.setFactDue(id: id, dueTs: d)
            reply = "Fixed — “\(title.prefix(60))” is due \(MitthuBrain.when(d)). I'll remind you."
        } else if ["yes", "yep", "right", "correct", "ok", "yes it is", "haan", "ha"].contains(text.lowercased()) {
            store.setNeedsReview(id: id, false); reply = "👍 Keeping it as it is."
        } else if ["no", "not mine", "nope", "nahi"].contains(text.lowercased()) {
            store.dropWithMail(id: id); reply = "Removed it from Brain."
        } else {
            store.db.run("UPDATE facts SET note = ? WHERE id = ?", [String(text.prefix(140)), id])
            reply = "Noted on “\(title.prefix(50))”."
        }
        log("answer", title: "Correction: \(title)", said: reply, provider: r?.provider ?? "", input: r == nil ? text : prompt,
            output: r?.raw ?? "", error: r?.error, ms: r?.ms ?? 0, factId: id)
        return reply
    }

    // MARK: Questions and answers

    private func questionDue(_ now: Date) -> MitthuQuestion? {
        guard settings.askQuestions, state.qToday < settings.questionsPerDay else { return nil }

        let ts = now.timeIntervalSince1970
        let plans = plansToday(now)
        for q in settings.questions where q.enabled && inWindow(q.from, q.until, now) {
            guard q.audience == "any" || priority == "both" || q.audience == priority else { continue }
            // A day's question waits about a day; a little slack so it comes at a similar hour.
            guard ts - (state.asked[q.id] ?? 0) >= Double(q.every) * 86400 - 2 * 3600 else { continue }
            if q.id == "studyPlan" && plans.contains(where: { $0.kind == "study_plan" }) { continue }
            if q.id == "workPlan" && plans.contains(where: { $0.kind == "work_plan" }) { continue }
            return q
        }
        return nil
    }

    /// Ask a question now (settings page "Ask one now"): the next due one, or the first that fits.
    func nextQuestion(_ id: String? = nil) -> MitthuNote? {
        lock.lock(); defer { lock.unlock() }
        let q = id.flatMap { i in settings.questions.first { $0.id == i } } ?? questionDue(Date())
            ?? settings.questions.first { $0.enabled && ($0.audience == "any" || priority == "both" || $0.audience == priority) }
        guard let q = q else { return nil }
        state.asked[q.id] = Date().timeIntervalSince1970
        persist()
        log("question", title: q.text)
        return MitthuNote(id: "question", label: "QUICK QUESTION", text: q.text, effect: "quest", urgent: true, question: q.id)
    }

    /// "Later": ask again in about three hours. "Don't ask": switch it off.
    func later(_ qid: String) {
        lock.lock()
        if qid == "name" { state.asked["name"] = Date().timeIntervalSince1970 }
        if qid.hasPrefix("video:") { state.asked.removeValue(forKey: qid) }
        else if qid.hasPrefix("tag:") { state.asked = state.asked.filter { !$0.key.hasSuffix(":" + qid.dropFirst(4)) || !$0.key.hasPrefix("tag:") } }
        else if qid.hasPrefix("confirm:") { state.asked[qid] = Date().timeIntervalSince1970 - 30 * 86400 + 3 * 3600 }
        else if qid.hasPrefix("follow:") { state.asked[qid] = Date().timeIntervalSince1970 - 20 * 3600 + 3 * 3600 }
        else if qid.hasPrefix("rewatch:") { state.asked[qid] = Date().timeIntervalSince1970 - 3 * 86400 + 3 * 3600 }
        else if let q = settings.questions.first(where: { $0.id == qid }) {
            state.asked[qid] = Date().timeIntervalSince1970 - Double(q.every) * 86400 + 3 * 3600
        }
        lock.unlock(); persist()
    }
    func stopAsking(_ qid: String) {
        if qid == "name" { lock.lock(); state.asked["name"] = Date().timeIntervalSince1970 + 3650 * 86400; lock.unlock(); persist(); return }
        var s = settings
        if let i = s.questions.firstIndex(where: { $0.id == qid }) { s.questions[i].enabled = false }
        save(s)
        log("choice", title: "Stopped asking: \(settings.questions.first { $0.id == qid }?.text ?? qid)")
    }

    var answerSystem: String {
        let f = DateFormatter(); f.dateFormat = "EEEE d MMMM yyyy, HH:mm"
        return """
        You are \(settings.petName), a parrot on the user's Mac desktop who keeps track of their plans. The user is \(whoFor). \
        Turn their answer into things to remember. Now is \(f.string(from: Date())), their local time. \
        Reply with JSON only: {"reply": "max 20 words, warm, says what you'll do", "items": [{"type": "exam|deadline|task|bill|meeting|study_plan|work_plan|note", \
        "title": "short, e.g. Physics exam", "due": "YYYY-MM-DDTHH:MM or null", "start": "YYYY-MM-DDTHH:MM or null", "end": "YYYY-MM-DDTHH:MM or null"}]}. \
        Rules: exams, deadlines, bills, meetings and dated tasks need "due" (no time given → 09:00). study_plan and work_plan are times they intend to study or work today or later: they need start and end (no end given → 2 hours after start). \
        A task with no date has due null. Anything else worth remembering is a note. Resolve words like tomorrow or Friday from now. Never invent a date they didn't give. If they say no or nothing, items is [].
        Write "reply" this way — \(voiceRule())
        \(aboutForAI)
        """
    }

    func usesAI(_ provider: String) -> Bool {
        guard settings.smart else { return false }
        return AIStory.isReady
    }

    static func isoTs(_ v: Any?) -> Double? {
        if let d = v as? Double { return d }
        guard let str = v as? String, !str.isEmpty, str.lowercased() != "null" else { return nil }
        for fmt in ["yyyy-MM-dd'T'HH:mm", "yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd HH:mm", "yyyy-MM-dd"] {
            let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = fmt
            if let d = f.date(from: String(str.prefix(fmt.count + 2)).trimmingCharacters(in: .whitespaces)) ?? f.date(from: str) {
                return fmt == "yyyy-MM-dd" ? d.addingTimeInterval(9 * 3600).timeIntervalSince1970 : d.timeIntervalSince1970
            }
        }
        return nil
    }

    private static let dateDetector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue)

    /// Without a model: find a date with the system's date reader and file it by question.
    private func fallbackItems(_ qid: String, _ text: String) -> [[String: Any]] {
        let ns = text as NSString
        let date = MitthuBrain.dateDetector?.firstMatch(in: text, options: [], range: NSRange(location: 0, length: ns.length))?.date
        let ts = date?.timeIntervalSince1970
        let title = String(text.prefix(80))
        switch qid {
        case "exam": return ts.map { [["type": "exam", "title": title, "due": $0]] } ?? [["type": "note", "title": title]]
        case "studyPlan", "workPlan":
            guard let t = ts else { return [["type": "note", "title": title]] }
            return [["type": qid == "studyPlan" ? "study_plan" : "work_plan", "title": title, "start": t, "end": t + 7200]]
        case "task": return [["type": "task", "title": title, "due": ts as Any]]
        default: return [["type": ts == nil ? "task" : "deadline", "title": title, "due": ts as Any]]
        }
    }

    private func remember(kind: String, title: String, question: String, answer: String,
                          start: Double? = nil, end: Double? = nil, factId: Int64? = nil) {
        store?.db.run("""
            INSERT INTO mitthu_memory (ts, question, answer, kind, title, start_ts, end_ts, fact_id)
            VALUES (?,?,?,?,?,?,?,?)
            """, [Date().timeIntervalSince1970, question, answer, kind, title, start, end, factId])
    }

    /// Save what came out of an answer. Returns short descriptions of what was saved.
    private func saveItems(_ items: [[String: Any]], question: String, answer: String) -> [String] {
        guard let store = store else { return [] }
        let now = Date().timeIntervalSince1970
        var out: [String] = []
        for it in items.prefix(6) {
            let type = (it["type"] as? String ?? "note").lowercased()
            var title = String((it["title"] as? String ?? answer).trimmingCharacters(in: .whitespacesAndNewlines).prefix(120))
            if title.isEmpty { title = String(answer.prefix(80)) }
            let due = MitthuBrain.isoTs(it["due"]), start = MitthuBrain.isoTs(it["start"]), end = MitthuBrain.isoTs(it["end"])
            switch type {
            case "study_plan", "work_plan":
                guard let st = start ?? due else {
                    remember(kind: "note", title: title, question: question, answer: answer)
                    out.append("a note"); continue
                }
                let en = max(end ?? st + 7200, st + 900)
                guard en > now else { continue }
                remember(kind: type, title: title, question: question, answer: answer, start: st, end: en)
                out.append("\(type == "work_plan" ? "work" : "study") time \(MitthuBrain.range(st, en))")
            case "exam", "deadline", "bill", "meeting", "task":
                if let d = due, d < now - 3600 { continue }
                let kind = type == "exam" ? "deadline" : type
                if type == "exam" && !title.lowercased().contains("exam") { title = "Exam: " + title }
                var id = store.addFact(kind: kind, title: title, detail: answer, dueTs: due, source: "Mitthu: you told me")
                if id == nil, let row = store.db.query("SELECT id FROM facts WHERE kind = ? AND title = ?", [kind, title]).first {
                    id = Int64(row.int("id"))
                    store.db.run("UPDATE facts SET status = 'open' WHERE id = ?", [id])
                }
                // Your own word: full reminders, even when it's soon.
                if let i = id, let d = due { store.setFactDue(id: i, dueTs: d) }
                remember(kind: type, title: title, question: question, answer: answer, start: due, factId: id)
                out.append("“\(title)”" + (due.map { " (\(MitthuBrain.when($0)))" } ?? ""))
            default:
                remember(kind: "note", title: title, question: question, answer: answer)
                out.append("a note")
            }
        }
        return out
    }

    /// Your reply to a question. Blocking (may ask a model). Returns what Mitthu says back.
    func answer(questionId: String, text raw: String) -> String {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return "" }
        if questionId == "name" { return setName(text) }
        if questionId.hasPrefix("confirm:"), let id = Int64(questionId.dropFirst(8)) { return correct(id, text) }
        if questionId.hasPrefix("follow:"), let id = Int64(questionId.dropFirst(7)) { return followReply(id, text) }
        let qText = settings.questions.first { $0.id == questionId }?.text ?? "Anything you want me to take care of?"
        if ["no", "nothing", "nope", "none", "not now", "na", "n/a", "no thanks", "nah"].contains(text.lowercased()) {
            log("answer", title: qText, said: "Okay — I'll ask another time.", input: text)
            return "Okay — I'll ask another time."
        }
        var items: [[String: Any]] = []
        var reply = ""
        var r: ModelReply? = nil
        let prompt = "Question: \(qText)\nAnswer: \(text)"
        if usesAI(settings.smartProvider) {
            r = askModel(system: answerSystem, user: prompt, maxTokens: 400)
            if let a = r?.answer {
                items = a["items"] as? [[String: Any]] ?? []
                reply = (a["reply"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        if r?.answer == nil { items = fallbackItems(questionId, text) }
        let saved = saveItems(items, question: qText, answer: text)
        if reply.isEmpty || saved.isEmpty {
            reply = saved.isEmpty ? "Noted, {name} — I'll remember that." : "Got it — saved " + saved.joined(separator: ", ") + "."
        }
        log("answer", title: qText, said: reply, provider: r?.provider ?? "", input: r == nil ? text : prompt,
            output: r?.raw ?? "", decision: ["items": items, "saved": saved], error: r?.error, ms: r?.ms ?? 0)
        return reply
    }

    /// Everything you told Mitthu, newest first (for Settings → Pet).
    func memoryRows() -> [[String: Any]] {
        store?.db.query("""
            SELECT m.id, m.ts, m.question, m.answer, m.kind, m.title, m.start_ts, m.end_ts, m.fact_id,
                   f.status AS fact_status, f.due_ts AS due_ts
            FROM mitthu_memory m LEFT JOIN facts f ON f.id = m.fact_id
            WHERE m.status = 'active' ORDER BY m.ts DESC LIMIT 100
            """) ?? []
    }
    func forget(_ id: Int64) { store?.db.run("UPDATE mitthu_memory SET status = 'deleted' WHERE id = ?", [id]) }

    // MARK: The AI reads new captured text

    var scanSystem: String {
        let f = DateFormatter(); f.dateFormat = "EEEE d MMMM yyyy, HH:mm"
        return """
        You read short lines that appeared on the user's screen (mail, web pages, documents) and find things they must do by a date. The user is \(whoFor). Now is \(f.string(from: Date())), their local time. \
        Most important: exam dates, and work deadlines. Also: assignments, applications, fees and bills, interviews, appointments, renewals. Keep only real, personal items. \
        Skip promotions, sales, newsletters, generic site text, other people's events, and anything already past. \
        Skip example and demo text on product, marketing or landing pages (a product showing a sample inbox or a sample day is not the user's day). \
        Keep only things addressed to this user: their mail, their course, exam, college or job portals, their bills and bookings. When unsure whether it's theirs, skip it — or set sure false if it looks important. \
        Reply with JSON only: {"items": [{"n": line number, "title": "short — what to do", "kind": "deadline|bill|meeting|task", "due": "YYYY-MM-DDTHH:MM", "why": "a few words", "sure": true or false, "ask": "if not sure — one short question for the user, e.g. whether it's theirs or which date"}]}. No time given → 09:00. Empty list if nothing qualifies.
        \(aboutForAI)
        """
    }

    /// Product and landing pages show sample inboxes and sample days — not
    /// the user's. Their addresses give them away: marketing tags, /product…
    static func isMarketingPage(_ url: String) -> Bool {
        let u = url.lowercased()
        guard !u.isEmpty, let c = URLComponents(string: u) else { return false }
        if (c.queryItems ?? []).contains(where: { $0.name.hasPrefix("utm_") }) { return true }
        let path = c.path
        return ["/product", "/products", "/pricing", "/features", "/solutions", "/customers", "/landing", "/download"].contains { path.hasPrefix($0) }
    }

    func scanDue(now: Date = Date()) -> Bool {
        lock.lock(); defer { lock.unlock() }
        return settings.smart && settings.scanText && !settings.hourlyNotes && callsInHour() < budget
            && now.timeIntervalSince1970 - state.scanAt >= Double(settings.scanEvery) * 60 && usesAI(settings.scanProvider)
    }

    /// Read lines captured since the last read (only from sources allowed in
    /// Deadlines & reminders, only lines that look like they carry a date),
    /// let the model pick the real deadlines, and file them in Brain.
    func runScan() -> (note: MitthuNote?, added: [String], sent: Int, error: String?) {
        guard let store = store else { return (nil, [], 0, nil) }
        let now = Date().timeIntervalSince1970
        lock.lock()
        var after = state.scanAfter
        state.scanAt = now
        lock.unlock()
        if after == 0 {
            // First read: the last 6 hours, not all history.
            after = Int64(store.db.query("SELECT COALESCE(MAX(id), 0) AS m FROM chunks WHERE ts < ?", [now - 6 * 3600]).first?.int("m") ?? 0)
        }
        let rows = store.db.query("SELECT id, ts, app, title, url, text FROM chunks WHERE id > ? ORDER BY id LIMIT 800", [after])
        let maxId = rows.last.map { Int64($0.int("id")) } ?? after
        let known = Set(store.db.query("SELECT detail FROM facts WHERE created_ts > ?", [now - 30 * 86400]).map { $0.str("detail") })
        struct Snip { let chunk: Int64, app: String, title: String, url: String, line: String, ts: Double }
        var snips: [Snip] = [], seen = Set<String>(), chars = 0
        outer: for r in rows {
            let app = r.str("app"), title = r.str("title"), url = r.str("url")
            if Extractors.deadlineSourceBlocked(app: app, title: title, url: url.isEmpty ? nil : url) != nil { continue }
            if MitthuBrain.isMarketingPage(url) { continue }
            let lines = r.str("text").components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
            for (i, l) in lines.enumerated() where l.count >= 12 && l.count <= 300 {
                guard !seen.contains(l), !known.contains(l) else { continue }
                let words = l.split(separator: " ").count
                let ns = l as NSString
                let hasDate = MitthuBrain.dateDetector?.firstMatch(in: l, options: [], range: NSRange(location: 0, length: ns.length)) != nil
                guard DateParse.candidateReason(in: l) != nil || (hasDate && words <= 40) else { continue }
                if DateParse.rejectionReason(in: l) != nil { continue }
                seen.insert(l)
                var ctx = l
                if i + 1 < lines.count, lines[i + 1].count <= 60, !lines[i + 1].isEmpty { ctx += " / " + lines[i + 1] }
                snips.append(Snip(chunk: Int64(r.int("id")), app: app, title: title, url: url, line: l, ts: r.double("ts")))
                chars += ctx.count
                if snips.count >= 40 || chars > 7000 { break outer }
                _ = ctx
            }
        }
        guard !snips.isEmpty else {
            lock.lock(); state.scanAfter = maxId; lock.unlock(); persist()
            return (nil, [], 0, nil)
        }
        let f = DateFormatter(); f.dateFormat = "d MMM HH:mm"
        let prompt = snips.enumerated().map { i, sn in
            let src = ReminderScheduler.splitSource("\(sn.app): \(sn.title)")
            let host = URL(string: sn.url)?.host.map { " (\($0))" } ?? ""
            return "[\(i + 1)] \(src.app)\(src.place.isEmpty ? "" : " — " + src.place.prefix(50))\(host) · seen \(f.string(from: Date(timeIntervalSince1970: sn.ts))): \(sn.line.prefix(260))"
        }.joined(separator: "\n")
        let r = askModel(system: scanSystem, user: prompt, maxTokens: 900, provider: settings.scanProvider)
        guard let a = r.answer else {
            log("scan", title: "Read \(snips.count) new lines — no answer", provider: r.provider, input: prompt, output: r.raw, error: r.error, ms: r.ms)
            return (nil, [], snips.count, r.error)
        }
        var added: [String] = [], skipped: [String] = [], firstId: Int64? = nil, firstURL: String? = nil, firstApp: String? = nil
        for it in (a["items"] as? [[String: Any]] ?? []).prefix(10) {
            let n = (it["n"] as? Int) ?? Int(it["n"] as? Double ?? 0)
            guard n >= 1 && n <= snips.count else { continue }
            let sn = snips[n - 1]
            let title = String((it["title"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines).prefix(120))
            var kind = (it["kind"] as? String ?? "deadline").lowercased()
            if !["deadline", "bill", "meeting", "task"].contains(kind) { kind = "deadline" }
            guard !title.isEmpty, let due = MitthuBrain.isoTs(it["due"]), DateParse.plausible(due), due > Date().timeIntervalSince1970 else {
                skipped.append("\(title) — no usable date"); continue
            }
            if let dup = store.similarOpenFact(kind: kind, title: title, dueTs: due) { skipped.append("\(title) — already in Brain as “\(dup.prefix(40))”"); continue }
            if let why = store.mailSkipReason(title: title, source: "\(sn.app): \(sn.title)") { skipped.append("\(title) — \(why)"); continue }
            guard let id = store.addFact(kind: kind, title: title, detail: sn.line, dueTs: due, source: "\(sn.app): \(sn.title)",
                                         url: sn.url.isEmpty ? nil : sn.url) else { skipped.append("\(title) — had it before"); continue }
            if firstId == nil { firstId = id; firstURL = sn.url.isEmpty ? nil : sn.url; firstApp = sn.app }
            if (it["sure"] as? Bool) == false {
                // Unsure: in Brain, marked "check date", and Mitthu asks about it.
                store.setNeedsReview(id: id, true)
                lock.lock(); state.unsure[String(id)] = String((it["ask"] as? String ?? "").prefix(200)); lock.unlock()
            }
            added.append("\(title) (\(MitthuBrain.when(due)))")
        }
        lock.lock(); state.scanAfter = maxId; lock.unlock(); persist()
        var dec = a; dec["added"] = added; dec["skipped"] = skipped
        log("scan", title: "Read \(snips.count) new lines — found \(added.count) for Brain", said: added.joined(separator: " · "),
            provider: r.provider, input: prompt, output: r.raw, decision: dec, ms: r.ms, factId: firstId)
        guard !added.isEmpty else { return (nil, added, snips.count, nil) }
        let note = MitthuNote(id: "scan", label: "FOUND FOR YOU",
                              text: "🔎 Spotted in what you read: \(added.prefix(2).joined(separator: "; "))\(added.count > 2 ? " +\(added.count - 2) more" : ""). Saved to Brain.",
                              effect: "xp", factId: added.count == 1 ? firstId : nil,
                              url: added.count == 1 ? firstURL : nil, app: added.count == 1 ? firstApp : nil)
        return (note, added, snips.count, nil)
    }

    var canSpeak: Bool { lock.lock(); defer { lock.unlock() }; return blocked() == nil }
    func countSaid() { lock.lock(); state.last = Date().timeIntervalSince1970; state.count += 1; lock.unlock(); persist() }

    // MARK: Reminders, read by the model first

    var reviewSystem: String {
        """
        You are \(settings.petName), a parrot on the user's Mac desktop. The user is \(whoFor). \
        A reminder is due. It was found automatically in their mail, web pages or study videos, so it may be noise (a promo, a newsletter, a sale ending, someone else's event). \
        Judge it, and if it's worth showing, say it in your own words. \
        Reply with JSON only: {"verdict": "important|normal|noise", "say": "max 25 words, warm and direct, uses their name, what to do next; empty if noise", \
        "why": "one short line: your reasoning"}. \
        important = a real exam, application, fee, assignment, bill, interview or work deliverable. Revision reminders for videos they watched are normal unless clearly off-topic. When unsure, choose normal, not noise.
        Write what they read this way — \(voiceRule())
            \(aboutForAI)
        """
    }

    func reviewPrompt(_ n: ReminderScheduler.Nudge, kind: String, factId: Int64) -> String {
        var due = ""
        if let row = store?.db.query("SELECT due_ts, source, detail FROM facts WHERE id = ?", [factId]).first {
            let ts = row.double("due_ts")
            if ts > 0 { due = MitthuBrain.when(ts) }
        }
        var out = ["Reminder (\(kind == "watched" ? "revision of a video they watched" : kind)):",
                   "Header: \(n.header)", "Text: \(n.body.prefix(300))"]
        if !n.subtitle.isEmpty { out.append("Where: \(n.subtitle.prefix(120))") }
        if !due.isEmpty { out.append("Due: \(due)") }
        let s = snapshot()
        out.append("Their day so far: \(goal) \(Story.dur(s.progress)), entertainment \(Story.dur(s.fun)), on screen \(Story.dur(s.active)).")
        out.append(hasName ? "Name: \(settings.name)." : "Name: not known yet — use none, never \"friend\".")
        return out.joined(separator: "\n")
    }

    var reviewsReminders: Bool { settings.smart && settings.smartReminders }

    func isNoise(_ factId: Int64) -> Bool {
        lock.lock(); defer { lock.unlock() }
        return (state.noise[String(factId)] ?? 0) > Date().timeIntervalSince1970
    }

    /// Read a due reminder with the model. Returns the note to show, or nil
    /// when the model called it noise and holding back is on. Blocking.
    func review(_ n: ReminderScheduler.Nudge, plain: MitthuNote, kind: String, factId: Int64) -> MitthuNote? {
        let title = n.body.components(separatedBy: "\n").first ?? n.header
        if settings.smartSkipNoise && isNoise(factId) {
            lock.lock(); state.held.append(String(title.prefix(60))); lock.unlock(); persist()
            log("held", title: "Held back again (noise earlier): \(title)", factId: factId)
            return nil
        }
        let prompt = reviewPrompt(n, kind: kind, factId: factId)
        let r = askModel(system: reviewSystem, user: prompt, maxTokens: 250)
        guard let a = r.answer else {
            log("review", title: "Reminder shown as it was — model didn't answer: \(title)", said: plain.text,
                provider: r.provider, input: prompt, output: r.raw, error: r.error, ms: r.ms, factId: factId)
            return plain
        }
        let verdict = a["verdict"] as? String ?? "normal"
        let say = (a["say"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if verdict == "noise" && settings.smartSkipNoise {
            lock.lock()
            state.noise[String(factId)] = Date().timeIntervalSince1970 + 7 * 86400
            state.held.append(String(title.prefix(60)))
            lock.unlock(); persist()
            log("held", title: "Held back as noise: \(title)", provider: r.provider, input: prompt, output: r.raw,
                decision: a, ms: r.ms, factId: factId)
            return nil
        }
        var note = plain
        if !say.isEmpty { note.text = String(say.prefix(240)) }
        note.urgent = verdict == "important"
        if verdict == "important" && kind != "watched" { lock.lock(); state.hot[String(factId)] = Date().timeIntervalSince1970; lock.unlock(); persist() }
        if verdict == "important" && kind != "watched" { note.label = "IMPORTANT" }
        log("review", title: "\(verdict.capitalized): \(title)", said: note.text, provider: r.provider, input: prompt,
            output: r.raw, decision: a, ms: r.ms, factId: factId)
        return note
    }
}

// MARK: - Claude Code (your Claude subscription)

/// Runs the Claude Code command-line tool headless (`claude -p`), which uses
/// the Claude account you signed in with — no API key. Tools, MCP servers and
/// session history are off: it only reads the digest and answers.
enum ClaudeCode {
    static func find(_ configured: String) -> String? {
        let fm = FileManager.default, home = fm.homeDirectoryForCurrentUser.path
        let candidates = [configured, home + "/.local/bin/claude", "/opt/homebrew/bin/claude",
                          "/usr/local/bin/claude", home + "/.claude/local/claude"].filter { !$0.isEmpty }
        return candidates.first { fm.isExecutableFile(atPath: $0) }
    }

    private static func run(_ path: String, _ args: [String], timeout: Double = 90) -> (out: String, code: Int32)? {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: path)
        p.arguments = args
        // A neutral folder, so no project's CLAUDE.md or settings join in.
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("mitthu-claude", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        p.currentDirectoryURL = dir
        var env = ProcessInfo.processInfo.environment
        env["PATH"] = (env["PATH"] ?? "/usr/bin:/bin") + ":" + (path as NSString).deletingLastPathComponent
        p.environment = env
        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = FileHandle.nullDevice
        p.standardInput = FileHandle.nullDevice
        do { try p.run() } catch { return nil }
        let deadline = Date().addingTimeInterval(timeout)
        var data = Data()
        let reader = DispatchQueue(label: "mitthu.claude.read")
        let group = DispatchGroup()
        group.enter()
        reader.async { data = pipe.fileHandleForReading.readDataToEndOfFile(); group.leave() }
        while p.isRunning && Date() < deadline { Thread.sleep(forTimeInterval: 0.1) }
        if p.isRunning { p.terminate() }
        _ = group.wait(timeout: .now() + 2)
        return (String(data: data, encoding: .utf8) ?? "", p.terminationStatus)
    }

    /// Installed? Signed in?
    static func status(path configured: String) -> [String: Any] {
        guard let path = find(configured) else {
            return ["found": false, "loggedIn": false,
                    "hint": "Claude Code isn't installed. Install it from claude.com/claude-code, then sign in."]
        }
        guard let r = run(path, ["auth", "status"], timeout: 20),
              let obj = AIStory.parse(String(r.out[(r.out.firstIndex(of: "{") ?? r.out.startIndex)...])) else {
            return ["found": true, "path": path, "loggedIn": false, "hint": "Couldn't read Claude Code's sign-in status."]
        }
        let ok = obj["loggedIn"] as? Bool ?? false
        return ["found": true, "path": path, "loggedIn": ok,
                "method": obj["authMethod"] as? String ?? "",
                "hint": ok ? "Signed in — Mitthu uses your Claude subscription."
                           : "Not signed in. Open Terminal, run claude, and type /login once."]
    }

    static func ask(system: String, prompt: String, model: String, path configured: String,
                    parse: (String) -> [String: Any]?, session: AISession? = nil) -> (answer: [String: Any]?, error: String?, raw: String) {
        guard let path = find(configured) else { return (nil, "Claude Code isn't installed.", "") }
        var args = ["-p", "--model", model, "--tools", "", "--strict-mcp-config",
                    "--output-format", "json", "--system-prompt", system]
        if let s = session {
            // The day's thread: start it with our own id, then keep resuming it.
            if s.id.isEmpty { s.id = UUID().uuidString.lowercased(); s.turns = 0; args += ["--session-id", s.id] }
            else { args += ["--resume", s.id] }
        } else { args.append("--no-session-persistence") }
        args.append(prompt)
        guard let r = run(path, args) else { session?.id = ""; return (nil, "Couldn't start Claude Code.", "") }
        guard let start = r.out.firstIndex(of: "{"), let obj = AIStory.parse(String(r.out[start...])) else {
            session?.id = ""
            return (nil, "Claude Code gave no answer (exit \(r.code)).", r.out)
        }
        if let s = session {
            if let sid = obj["session_id"] as? String, !sid.isEmpty { s.id = sid }
            s.turns += 1
        }
        let result = obj["result"] as? String ?? ""
        if obj["is_error"] as? Bool == true {
            session?.id = ""
            return (nil, result.lowercased().contains("login") ? "Claude Code isn't signed in. Run claude in Terminal and type /login." : "Claude Code: \(result.prefix(160))", result)
        }
        guard let a = parse(result) else { return (nil, "Claude's reply wasn't in the expected format.", result) }
        return (a, nil, result)
    }
}

/// Google's Gemini through Antigravity CLI (`agy`), signed in with your
/// Google account (and your subscription's limits). Run headless like Claude
/// Code — one prompt in, text out — in an empty folder, sandboxed, so it has
/// nothing to touch. (Gemini CLI is discontinued; Antigravity replaces it.)
enum GeminiCLI {
    static var antigravityPath: String? {
        let fm = FileManager.default, home = fm.homeDirectoryForCurrentUser.path
        return [home + "/.local/bin/agy", "/opt/homebrew/bin/agy", "/usr/local/bin/agy"].first { fm.isExecutableFile(atPath: $0) }
    }
    static func find() -> String? { antigravityPath }

    /// The models Antigravity offers (id, name), asked once and kept.
    private static var modelCache: [[String: String]]? = nil
    static func models() -> [[String: String]] {
        if let m = modelCache { return m }
        guard let path = antigravityPath, let r = run(path, ["models"], timeout: 30) else { return [] }
        let list = r.out.split(separator: "\n").compactMap { line -> [String: String]? in
            let parts = line.split(separator: "\t", maxSplits: 1).map { String($0).trimmingCharacters(in: .whitespaces) }
            guard parts.count == 2, !parts[0].contains(" ") else { return nil }
            return ["id": parts[0], "name": parts[1]]
        }
        if !list.isEmpty { modelCache = list }
        return list
    }

    private static func run(_ path: String, _ args: [String], timeout: Double = 120) -> (out: String, err: String, code: Int32)? {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: path)
        p.arguments = args
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("mitthu-gemini", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        p.currentDirectoryURL = dir
        var env = ProcessInfo.processInfo.environment
        // It's a Node script: make sure node is found next to it or in Homebrew.
        env["PATH"] = [(path as NSString).deletingLastPathComponent, "/opt/homebrew/bin", "/usr/local/bin", env["PATH"] ?? "/usr/bin:/bin"].joined(separator: ":")
        p.environment = env
        let out = Pipe(), err = Pipe()
        p.standardOutput = out; p.standardError = err; p.standardInput = FileHandle.nullDevice
        do { try p.run() } catch { return nil }
        var o = Data(), e = Data()
        let group = DispatchGroup()
        group.enter(); DispatchQueue.global().async { o = out.fileHandleForReading.readDataToEndOfFile(); group.leave() }
        group.enter(); DispatchQueue.global().async { e = err.fileHandleForReading.readDataToEndOfFile(); group.leave() }
        let deadline = Date().addingTimeInterval(timeout)
        while p.isRunning && Date() < deadline { Thread.sleep(forTimeInterval: 0.1) }
        if p.isRunning { p.terminate() }
        _ = group.wait(timeout: .now() + 2)
        return (String(data: o, encoding: .utf8) ?? "", String(data: e, encoding: .utf8) ?? "", p.terminationStatus)
    }

    /// Installed? Signed in (Google account sign-in, or an API key)?
    static func status() -> [String: Any] {
        guard let path = find() else {
            return ["found": false, "loggedIn": false,
                    "hint": "Antigravity CLI isn't installed. Install Antigravity from antigravity.google, then run agy login in Terminal."]
        }
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let signedIn = FileManager.default.fileExists(atPath: home + "/.gemini/antigravity-cli/antigravity-oauth-token")
        return ["found": true, "path": path, "loggedIn": signedIn, "cli": "antigravity", "models": signedIn ? models() : [],
                "hint": signedIn ? "Antigravity CLI · signed in — Mitthu uses your Google account’s Gemini."
                                 : "Antigravity CLI found, not signed in. In Terminal, run agy login once."]
    }

    static func ask(system: String, prompt: String, model: String,
                    parse: (String) -> [String: Any]?, session: AISession? = nil) -> (answer: [String: Any]?, error: String?, raw: String) {
        guard let path = find() else { return (nil, "Antigravity CLI isn't installed.", "") }
        // Its own system prompt is for coding; ours goes first in the prompt.
        let full = "Follow these instructions exactly. Don't use any tools — just reply.\n\n\(system)\n\n---\n\n\(prompt)"
        do {
            var args = ["-p", full, "--output-format", "json", "--print-timeout", "110s", "--disable-slash-commands", "--sandbox"]
            if !model.isEmpty && models().contains(where: { $0["id"] == model }) { args += ["--model", model] }
            if let s = session, !s.id.isEmpty { args += ["--conversation", s.id] }
            guard let res = run(path, args, timeout: 120) else { session?.id = ""; return (nil, "Couldn't start Antigravity CLI.", "") }
            guard let start = res.out.firstIndex(of: "{"), let obj = AIStory.parse(String(res.out[start...])) else {
                session?.id = ""
                let e = (res.err + res.out).lowercased()
                return (nil, e.contains("login") || e.contains("sign in") || e.contains("auth")
                        ? "Antigravity CLI isn't signed in. Run agy login in Terminal." : "Antigravity CLI gave no answer (exit \(res.code)).", res.err + res.out)
            }
            let text = obj["response"] as? String ?? ""
            if let s = session {
                if let cid = obj["conversation_id"] as? String, !cid.isEmpty { if s.id != cid { s.turns = 0 }; s.id = cid }
                s.turns += 1
            }
            if (obj["status"] as? String ?? "SUCCESS") != "SUCCESS" || text.isEmpty {
                session?.id = ""
                return (nil, "Antigravity: \((obj["error"] as? String ?? obj["status"] as? String ?? "no answer").prefix(160))", res.out)
            }
            guard let a = parse(text) else { return (nil, "Gemini's reply wasn't in the expected format.", text) }
            return (a, nil, text)
        }
    }
}
