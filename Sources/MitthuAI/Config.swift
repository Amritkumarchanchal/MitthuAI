import Foundation

/// In-memory runtime settings, mirrored to the settings table so they
/// survive restarts. Reads/writes are cheap value types; benign races are ok.
final class Config {
    static let shared = Config()

    var paused = false
    var captureText = true
    var captureURLs = true
    var autoRevise = true
    var turboEmbeddings = false   // BYO OpenAI key path (opt-in)
    var relayEnabled = false      // Claude.ai web access via mitthuai relay
    var relayURL = "wss://relay.mitthuai.com/agent"
    var pairingURL = "https://mitthuai.com"
    var port: UInt16 = 4789
    var launchAtLogin = true      // start with macOS (on by default; see LoginItem)
    /// Whether `launch_at_login` has ever been written. Lets LoginItem tell a
    /// fresh install (opt in) from a user who deliberately switched it off.
    var launchAtLoginStored = false
    var excludedApps: Set<String> = [
        "1Password", "1Password 7", "Keychain Access", "Passwords", "Bitwarden", "KeePassXC"
    ]
    /// Extra sites/keywords that always count as video, on top of what the
    /// detector works out on its own. One per line in Settings.
    var videoSources: [String] = []
    /// How to read "12/09/2026" — follow the Mac's region, or pin an order.
    var dateOrder: DateParse.Order = .auto
    /// Let Apple's on-device model have a go at deadline lines the parser
    /// can't resolve. Opt-in: it needs macOS 26 with Apple Intelligence.
    var modelAssist = false
    // AI insights on the Story page, through any OpenAI-compatible server.
    // Off by default; the key (if any) lives in the Keychain.
    var aiEnabled = false
    // One AI for everything (Story, Mitthu, deadline reading): an
    // OpenAI-compatible server ("api") or Claude through Claude Code ("claude").
    var aiProvider = "api"
    var aiClaudeModel = "haiku"
    var aiGeminiModel = ""             // "" = Antigravity's default model
    // Deadlines & reminders — see docs/REMINDERS.md. Defaults come from what
    // was actually kept vs dismissed: mail and web pages gave the real
    // deadlines; chats (194 dismissed, 0 kept) and other apps were noise.
    var dlEnabled = true
    var dlMail = true
    var dlWeb = true
    var dlChats = false
    var dlOtherApps = false
    var dlSpoken = true            // "tomorrow" / "next Friday" + something to do
    var dlHourlyCap = 6
    var dlIgnore: [String] = Config.defaultIgnore
    static let defaultIgnore = ["github.com", "gitlab.com", "stackoverflow.com",
                                "chatgpt.com", "claude.ai", "gemini.google.com", "perplexity.ai"]
    var remindDayBefore = true
    var remindOnDay = "at"         // "at" | "1h" | "3h" | "off"
    var minLeadHours = 2.0
    var quietHours = true
    var quietStart = 22            // hour, local
    var quietEnd = 8
    var revisionEnabled = true
    var revisionDays: [Double] = [1, 3, 7, 14, 30]
    var aiBaseURL = "http://localhost:11434/v1"   // Ollama's default
    var aiModel = ""

    private weak var store: Store?

    func load(from store: Store) {
        self.store = store
        paused = store.setting("paused") == "1"
        captureText = store.setting("capture_text") != "0"
        captureURLs = store.setting("capture_urls") != "0"
        autoRevise = store.setting("auto_revise") != "0"
        turboEmbeddings = store.setting("turbo_embeddings") == "1"
        relayEnabled = store.setting("relay_enabled") == "1"
        if let u = store.setting("relay_url"), !u.isEmpty { relayURL = u }
        if let u = store.setting("pairing_url"), !u.isEmpty { pairingURL = u }
        if let p = UInt16(store.setting("port") ?? ""), p > 1024 { port = p }
        if let v = store.setting("launch_at_login") {
            launchAtLogin = v == "1"
            launchAtLoginStored = true
        }
        if let v = store.setting("date_order"), let o = DateParse.Order(rawValue: v) { dateOrder = o }
        modelAssist = store.setting("model_assist") == "1"
        aiEnabled = store.setting("ai_enabled") == "1"
        func flag(_ k: String, _ def: Bool) -> Bool { store.setting(k).map { $0 == "1" } ?? def }
        dlEnabled = flag("dl_enabled", true)
        dlMail = flag("dl_mail", true)
        dlWeb = flag("dl_web", true)
        dlChats = flag("dl_chats", false)
        dlOtherApps = flag("dl_other", false)
        dlSpoken = flag("dl_spoken", true)
        if let v = Int(store.setting("dl_hourly_cap") ?? ""), v >= 0 { dlHourlyCap = v }
        if let raw = store.setting("dl_ignore") { dlIgnore = raw.split(separator: "\n").map(String.init).filter { !$0.isEmpty } }
        remindDayBefore = flag("remind_day_before", true)
        if let v = store.setting("remind_on_day"), ["at", "1h", "3h", "off"].contains(v) { remindOnDay = v }
        if let v = Double(store.setting("min_lead_hours") ?? ""), v >= 0 { minLeadHours = v }
        quietHours = flag("quiet_hours", true)
        if let v = Int(store.setting("quiet_start") ?? ""), (0...23).contains(v) { quietStart = v }
        if let v = Int(store.setting("quiet_end") ?? ""), (0...23).contains(v) { quietEnd = v }
        revisionEnabled = flag("revision_enabled", true)
        if let raw = store.setting("revision_days") {
            let d = Config.parseDays(raw); if !d.isEmpty { revisionDays = d }
        }
        if let v = store.setting("ai_base_url"), !v.isEmpty { aiBaseURL = v }
        aiModel = store.setting("ai_model") ?? ""
        if let v = store.setting("ai_provider"), ["api", "claude", "gemini"].contains(v) { aiProvider = v }
        // Models from the old Gemini CLI list aren't Antigravity's: use its default.
        if let v = store.setting("ai_gemini_model"), !v.isEmpty, !v.hasPrefix("gemini-2.") { aiGeminiModel = v }
        if let v = store.setting("ai_claude_model"), ["haiku", "sonnet", "opus"].contains(v) { aiClaudeModel = v }
        if let raw = store.setting("video_sources"), !raw.isEmpty {
            videoSources = raw.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        }
        if let raw = store.setting("excluded_apps"), !raw.isEmpty {
            excludedApps = Set(raw.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty })
        }
    }

    func save() {
        guard let store = store else { return }
        store.setSetting("paused", paused ? "1" : "0")
        store.setSetting("capture_text", captureText ? "1" : "0")
        store.setSetting("capture_urls", captureURLs ? "1" : "0")
        store.setSetting("auto_revise", autoRevise ? "1" : "0")
        store.setSetting("turbo_embeddings", turboEmbeddings ? "1" : "0")
        store.setSetting("relay_enabled", relayEnabled ? "1" : "0")
        store.setSetting("relay_url", relayURL)
        store.setSetting("pairing_url", pairingURL)
        store.setSetting("port", String(port))
        store.setSetting("launch_at_login", launchAtLogin ? "1" : "0")
        store.setSetting("excluded_apps", excludedApps.sorted().joined(separator: "\n"))
        store.setSetting("video_sources", videoSources.joined(separator: "\n"))
        store.setSetting("date_order", dateOrder.rawValue)
        store.setSetting("model_assist", modelAssist ? "1" : "0")
        store.setSetting("ai_enabled", aiEnabled ? "1" : "0")
        store.setSetting("dl_enabled", dlEnabled ? "1" : "0")
        store.setSetting("dl_mail", dlMail ? "1" : "0")
        store.setSetting("dl_web", dlWeb ? "1" : "0")
        store.setSetting("dl_chats", dlChats ? "1" : "0")
        store.setSetting("dl_other", dlOtherApps ? "1" : "0")
        store.setSetting("dl_spoken", dlSpoken ? "1" : "0")
        store.setSetting("dl_hourly_cap", String(dlHourlyCap))
        store.setSetting("dl_ignore", dlIgnore.joined(separator: "\n"))
        store.setSetting("remind_day_before", remindDayBefore ? "1" : "0")
        store.setSetting("remind_on_day", remindOnDay)
        store.setSetting("min_lead_hours", String(minLeadHours))
        store.setSetting("quiet_hours", quietHours ? "1" : "0")
        store.setSetting("quiet_start", String(quietStart))
        store.setSetting("quiet_end", String(quietEnd))
        store.setSetting("revision_enabled", revisionEnabled ? "1" : "0")
        store.setSetting("revision_days", revisionDays.map { $0 == $0.rounded() ? String(Int($0)) : String($0) }.joined(separator: ", "))
        store.setSetting("ai_base_url", aiBaseURL)
        store.setSetting("ai_model", aiModel)
        store.setSetting("ai_provider", aiProvider)
        store.setSetting("ai_claude_model", aiClaudeModel)
        store.setSetting("ai_gemini_model", aiGeminiModel)
    }

    /// "1, 3, 7, 14, 30" → [1, 3, 7, 14, 30]: positive, sorted, de-duplicated, at most 10.
    static func parseDays(_ raw: String) -> [Double] {
        let v = raw.split(whereSeparator: { ",; ".contains($0) }).compactMap { Double($0) }.filter { $0 > 0 && $0 <= 365 }
        return Array(Set(v)).sorted().prefix(10).map { $0 }
    }

    /// Is `hour:minute` of this date inside quiet hours (which may wrap midnight)?
    func isQuiet(_ d: Date = Date()) -> Bool {
        guard quietHours, quietStart != quietEnd else { return false }
        let h = Calendar.current.component(.hour, from: d)
        return quietStart < quietEnd ? (h >= quietStart && h < quietEnd) : (h >= quietStart || h < quietEnd)
    }

    func isExcluded(app: String) -> Bool {
        return excludedApps.contains(app)
    }
}
