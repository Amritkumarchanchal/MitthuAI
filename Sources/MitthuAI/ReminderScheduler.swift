import Cocoa
import Foundation
import UserNotifications

/// Fires due reminders as macOS notifications (spaced-repetition revisions,
/// bill/deadline nudges). Checks the queue once a minute.
///
/// A nudge has to make sense days after you saw the thing, so it carries its
/// context: where it was seen (the app and chat/mail/page), who it was from,
/// the original line, and when — and clicking it takes you back there: the
/// page's link when we have one, else the meeting link, else the app it came
/// from, else the item in Brain.
final class ReminderScheduler: NSObject, UNUserNotificationCenterDelegate {
    private let store: Store
    private var timer: Timer?
    private var notificationsAllowed = false

    init(store: Store) {
        self.store = store
    }

    func start() {
        if Bundle.main.bundleIdentifier != nil {
            let center = UNUserNotificationCenter.current()
            center.delegate = self
            center.requestAuthorization(options: [.alert, .badge, .sound]) { [weak self] granted, _ in
                self?.notificationsAllowed = granted
            }
        }
        timer = Timer.scheduledTimer(withTimeInterval: 60.0, repeats: true) { [weak self] _ in
            self?.check()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
            self?.check()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func check() {
        // Quiet hours: nothing pops up overnight. What came due waits and is
        // shown when they end (Settings → Reminders).
        if Config.shared.isQuiet() { return }
        let now = Date().timeIntervalSince1970
        for r in store.pendingReminders(before: now) {
            let reminderId = Int64(r.int("reminder_id"))
            let n = ReminderScheduler.compose(r, dashboardURL: AppState.shared.dashboardURL, store: store)
            // With Mitthu on the desktop, Mitthu says it instead of a banner.
            if Mitthu.shared.takeReminder(n, factId: Int64(r.int("fact_id")), kind: r.str("kind")) {
                store.markReminderFired(id: reminderId)
                continue
            }
            deliver(n, id: "mitthuai-reminder-\(reminderId)")
            store.markReminderFired(id: reminderId)
        }
    }

    struct Nudge {
        var header: String
        var subtitle: String
        var body: String
        var openURL: String     // what a click opens
        var openApp: String     // fallback: the app it was seen in
    }

    /// Builds the notification for one reminder row (see `pendingReminders`).
    static func compose(_ r: [String: Any], dashboardURL: String?, store: Store? = nil) -> Nudge {
        let kind = r.str("kind")
        let (app, place) = splitSource(r.str("source"))
        // The name you'd recognise: no "- Google Chrome - <profile>", no
        // Safari profile prefix, no Telegram chat-list furniture.
        let title = kind == "watched"
            ? Extractors.pageTitle(app: r.str("source"), title: r.str("title"), store: store)
            : chatListClean(r.str("title"))
        let detail = r.str("detail")
        let note = r.str("note")
        let idx = r.int("interval_idx")
        let due = r.double("due_ts")

        let header: String
        switch kind {
        case "watched":
            header = "Time to revise" + (idx >= 0 ? " (revision \(idx + 1) of \(max(idx + 1, Config.shared.revisionDays.count)))" : "")
        case "bill":
            header = "Bill due " + whenPhrase(due)
        case "deadline":
            header = "Deadline " + whenPhrase(due)
        default:
            header = "Reminder"
        }

        // "Telegram Lite: ‎⁨Siddharth sir PW⁩ @ ‎⁨Nobody⁩ (314)" → "Telegram Lite · Siddharth sir PW"
        var whereParts: [String] = []
        if kind == "watched" {
            if let host = URL(string: detail)?.host { whereParts.append(host.replacingOccurrences(of: "www.", with: "")) }
            else if !app.isEmpty { whereParts.append(app) }
        } else {
            if !app.isEmpty { whereParts.append(app) }
            if !place.isEmpty && !place.hasPrefix("http") && place.lowercased() != title.lowercased() {
                whereParts.append(String(place.prefix(50)))
            }
        }
        // The note holds the sender and meeting link for mail, or your own words.
        // A meeting link is only *this* item's when the item is a meeting;
        // otherwise it belongs to something else that was on the same screen.
        let isMeeting = ["meet", "call", "zoom", "teams", "session", "webinar", "interview", "class", "live"]
            .contains { DateParse.containsStem($0, in: (title + " " + detail).lowercased()) }
        let meetLink = isMeeting ? firstLink(in: note) : nil
        let noteText = note.replacingOccurrences(of: firstLink(in: note) ?? "\u{0}", with: "")
            .trimmingCharacters(in: CharacterSet(charactersIn: " ·"))
        if !noteText.isEmpty { whereParts.append(noteText) }

        var bodyLines = [title]
        let line = chatListClean(detail.trimmingCharacters(in: .whitespacesAndNewlines))
        // The quote adds something only when it says more than the title.
        let saysMore = !line.lowercased().hasPrefix(String(title.lowercased().prefix(40)))
            || line.count > title.count + 20
        if kind != "watched", !line.isEmpty, saysMore, !line.hasPrefix("http") {
            bodyLines.append("“" + String(line.prefix(160)) + (line.count > 160 ? "…”" : "”"))
        }
        let created = r.double("created_ts")
        if created > 0 {
            bodyLines.append((kind == "watched" ? "Watched " : "Seen ") + seenPhrase(created))
        }

        // Click target, most specific first.
        var open = ReminderScheduler.bestLink(r.str("url"), title: r.str("title"), store: store)
        if open.isEmpty && place.hasPrefix("http") { open = place }   // a web app whose title is its address
        if open.isEmpty && kind == "watched" && detail.hasPrefix("http") { open = detail }
        if open.isEmpty, let m = meetLink { open = m.hasPrefix("http") ? m : "https://" + m }
        let openApp = open.isEmpty ? app : ""
        if open.isEmpty && openApp.isEmpty, let d = dashboardURL { open = d + "#brain" }

        return Nudge(header: header, subtitle: whereParts.joined(separator: " · "),
                     body: bodyLines.joined(separator: "\n"), openURL: open, openApp: openApp)
    }

    /// The most useful link for an item. MitthuAI's own dashboard is never the
    /// source (it was read off itself once): use the same item seen elsewhere.
    /// A Gmail list view (#inbox) only opens the inbox: search for the item
    /// instead, which opens the mail itself.
    static func bestLink(_ url: String, title: String, store: Store?) -> String {
        var u = url.trimmingCharacters(in: .whitespaces)
        let host = URL(string: u)?.host ?? ""
        if host == "localhost" || host == "127.0.0.1" {
            // Titles copied off the dashboard carry its "↗"; match on the start.
            let clean = title.replacingOccurrences(of: "↗", with: "").trimmingCharacters(in: .whitespaces)
            u = store?.db.query("""
                SELECT url FROM facts WHERE title LIKE ? AND url != '' AND url NOT LIKE '%localhost%' AND url NOT LIKE '%127.0.0.1%'
                ORDER BY LENGTH(title) LIMIT 1
                """, [String(clean.prefix(45)) + "%"]).first?.str("url") ?? ""
        }
        if URL(string: u)?.host == "mail.google.com" {
            // A list — the inbox, a search you ran, a label — opens every
            // email on it, not this one: search for the item's own words.
            // A search you ran is the worst of these: it finds a different
            // email, the one you were looking for when this one showed up.
            if !gmailMessageLink(u) {
                let words = chatListClean(title.replacingOccurrences(of: "↗", with: "")).split(whereSeparator: { !$0.isLetter && !$0.isNumber }).prefix(7).joined(separator: " ")
                if !words.isEmpty, let q = words.addingPercentEncoding(withAllowedCharacters: .alphanumerics) {
                    let base = u.components(separatedBy: "#").first ?? "https://mail.google.com/mail/u/0/"
                    u = base + "#search/" + q
                }
            }
        }
        return u
    }

    /// Whether a Gmail address opens one email ("#inbox/FMfcg…",
    /// "#search/query/FMfcg…") rather than a list ("#inbox", "#inbox/p2",
    /// "#search/query", "#label/Work", "#category/promotions").
    static func gmailMessageLink(_ url: String) -> Bool {
        guard let c = URL(string: url), c.host == "mail.google.com" else { return false }
        let parts = (c.fragment ?? "").split(separator: "/").map(String.init)
        guard let first = parts.first?.lowercased() else { return false }
        let id: String?
        switch first {
        case "search", "label", "category", "advanced-search": id = parts.count >= 3 ? parts.last : nil
        default: id = parts.count >= 2 ? parts.last : nil
        }
        guard let m = id else { return false }
        return m.range(of: #"^p\d+$"#, options: .regularExpression) == nil && m.count >= 10
    }

    static func splitSource(_ source: String) -> (app: String, place: String) {
        let invisible = CharacterSet(charactersIn: "\u{200E}\u{200F}\u{2066}\u{2067}\u{2068}\u{2069}")
        let clean = source.unicodeScalars.filter { !invisible.contains($0) }.map(String.init).joined()
        guard let colon = clean.range(of: ": ") else { return (clean, "") }
        let app = String(clean[..<colon.lowerBound])
        var place = String(clean[colon.upperBound...])
        // Telegram's " @ <account>" and unread counts like "(314) " say nothing.
        if let at = place.range(of: " @ ") { place = String(place[..<at.lowerBound]) }
        place = place.replacingOccurrences(of: #"^\(\d[\d,]*\)\s*|\s*\(\d[\d,]*\)$"#, with: "", options: .regularExpression)
        place = Extractors.cleanTitle(place, app: app)
        if place.lowercased().hasPrefix("inbox") || place.lowercased().hasPrefix("search results") {
            place = ""   // the list view, not a place you'd recognise
        }
        return (app, place.trimmingCharacters(in: .whitespaces))
    }

    /// Telegram's chat list reads a row as "Channel, 💼 Jobs Update 💼, Muted,
    /// 215 new messages, <the message>" — keep the message.
    static func chatListClean(_ s: String) -> String {
        var t = s
        if t.hasPrefix("Channel, ") || t.hasPrefix("Group, ") {
            if let r = t.range(of: #"\d+ new messages?, "#, options: .regularExpression) {
                t = String(t[r.upperBound...])
            }
        }
        t = t.replacingOccurrences(of: ", Muted, ", with: ", ")
        return t.trimmingCharacters(in: .whitespaces)
    }

    private static func firstLink(in s: String) -> String? {
        guard let r = s.range(of: #"(https?://)?(meet\.google\.com|zoom\.us|teams\.microsoft\.com)/\S+"#,
                              options: .regularExpression) else { return nil }
        return String(s[r])
    }

    /// "today 6:00 PM", "tomorrow", "on Sat 20 Dec".
    static func whenPhrase(_ ts: Double) -> String {
        guard ts > 0 else { return "approaching" }
        let d = Date(timeIntervalSince1970: ts)
        let cal = Calendar.current
        let time = DateFormatter(); time.dateFormat = "h:mm a"
        let hasTime = !(cal.component(.hour, from: d) == 9 && cal.component(.minute, from: d) == 0)
        if cal.isDateInToday(d) { return "today" + (hasTime ? " " + time.string(from: d) : "") }
        if cal.isDateInTomorrow(d) { return "tomorrow" + (hasTime ? " " + time.string(from: d) : "") }
        let day = DateFormatter(); day.dateFormat = "EEE d MMM"
        return "on " + day.string(from: d)
    }

    /// "Mon 15 Dec, 8:14 PM (2 days ago)".
    static func seenPhrase(_ ts: Double) -> String {
        let d = Date(timeIntervalSince1970: ts)
        let f = DateFormatter(); f.dateFormat = "EEE d MMM, h:mm a"
        let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: d),
                                                   to: Calendar.current.startOfDay(for: Date())).day ?? 0
        let ago = days == 0 ? "today" : days == 1 ? "yesterday" : "\(days) days ago"
        return f.string(from: d) + " (\(ago))"
    }

    private func deliver(_ n: Nudge, id: String) {
        guard notificationsAllowed, Bundle.main.bundleIdentifier != nil else {
            print("MitthuAI Reminder (notifications off): \(n.header) — \(n.subtitle) — \(n.body.replacingOccurrences(of: "\n", with: " | ")) → \(n.openURL.isEmpty ? n.openApp : n.openURL)")
            return
        }
        let content = UNMutableNotificationContent()
        content.title = n.header
        if !n.subtitle.isEmpty { content.subtitle = n.subtitle }
        content.body = n.body
        content.sound = .default
        content.userInfo = ["url": n.openURL, "app": n.openApp]
        let request = UNNotificationRequest(identifier: id, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request) { error in
            if let e = error { print("MitthuAI Reminder delivery error: \(e)") }
        }
    }

    // MARK: - UNUserNotificationCenterDelegate

    /// Show the banner even while MitthuAI's own popover is in front.
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }

    /// A click takes you back to where the item was seen.
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let info = response.notification.request.content.userInfo
        let url = info["url"] as? String ?? ""
        let app = info["app"] as? String ?? ""
        DispatchQueue.main.async {
            if let u = URL(string: url), !url.isEmpty {
                NSWorkspace.shared.open(u)
            } else if !app.isEmpty, let appURL = ReminderScheduler.applicationURL(named: app) {
                NSWorkspace.shared.openApplication(at: appURL, configuration: NSWorkspace.OpenConfiguration())
            }
        }
        completionHandler()
    }

    static func applicationURL(named name: String) -> URL? {
        let fm = FileManager.default
        for dir in ["/Applications", "/System/Applications", NSHomeDirectory() + "/Applications"] {
            let u = URL(fileURLWithPath: dir).appendingPathComponent(name + ".app")
            if fm.fileExists(atPath: u.path) { return u }
        }
        return nil
    }
}
