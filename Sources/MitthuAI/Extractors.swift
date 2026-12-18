import Foundation

/// Rule-based intelligence: categorize activity, spot deadlines/bills in
/// captured text ("goes into brain"), and detect watched videos.
enum Extractors {

    // MARK: - Categorization (fallback heuristic; user rules take priority)

    /// Buckets an app/title into Study / Entertainment / Work / Other when no
    /// user rule matches. Users override any of this from the dashboard.
    static func heuristicCategory(app: String, title: String, url: String? = nil) -> String {
        let a = app.lowercased()
        let t = (title + " " + (url ?? "")).lowercased()

        // Study: dev tools + learning material.
        if ["xcode", "visual studio code", "code", "terminal", "iterm2", "intellij idea", "pycharm", "anki"].contains(where: { a.contains($0) }) {
            return "Study"
        }
        // A college portal, LMS or MOOC host is study material whatever the
        // page is called.
        if let u = url?.lowercased(), studyHosts.contains(where: { u.contains($0) }) {
            return "Study"
        }
        if t.contains("udemy") || t.contains("coursera") || t.contains("khan academy") || t.contains("nptel")
            || t.contains("lecture") || t.contains("tutorial") || t.contains("course")
            || (a.contains("preview") && t.contains(".pdf")) {
            return "Study"
        }

        // Entertainment: media + social.
        if t.contains("youtube") || t.contains("netflix") || t.contains("prime video") || t.contains("hotstar")
            || a.contains("spotify") || a.contains("music") || a.contains("tv") || a.contains("vlc")
            || a.contains("messages") || a.contains("whatsapp") || a.contains("telegram") || a.contains("discord") {
            return "Entertainment"
        }

        // Work: comms + meetings + mail.
        if a.contains("slack") || a.contains("teams") || a.contains("zoom") || a.contains("meet")
            || a.contains("mail") || a.contains("outlook") || t.contains("inbox") {
            return "Work"
        }

        return "Other"
    }

    // MARK: - Deadline / bill extraction from captured text

    /// Amounts written either way round — "₹2,400", "Rs 2,400", "2400 INR".
    private static let moneyRegex = try! NSRegularExpression(
        pattern: #"[$₹€£]\s?\d[\d,]*(\.\d+)?|\b(Rs\.?|INR|USD|EUR)\s?\d[\d,]*(\.\d+)?|\b\d[\d,]*(\.\d+)?\s?(USD|INR|EUR|Rs\.?)\b"#,
        options: [.caseInsensitive])

    /// Words too common to tell two items apart — including the date words,
    /// since every candidate line has one by definition.
    private static let stopWords: Set<String> = [
        "the", "and", "for", "you", "your", "our", "with", "from", "this", "that",
        "have", "has", "will", "are", "was", "not", "but", "can", "all", "any",
        "out", "get", "now", "new", "let", "lets", "over", "about", "here", "there",
        // times and prepositions — "tomorrow at 4 pm" says nothing about *what*
        "today", "tomorrow", "tonight", "week", "weekend", "next", "monday",
        "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday",
        "at", "am", "pm", "on", "in", "to", "of", "is", "it", "by", "be", "do",
        "up", "we", "us", "me", "my",
        // mail furniture
        "re", "fwd", "inbox", "mail", "gmail", "hi", "hii", "hey", "hello",
        "dear", "thanks", "regards", "please", "via", "sent", "subject"
    ]

    static func contentWords(_ s: String) -> Set<String> {
        return Set(s.lowercased()
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .map(String.init)
            .filter { $0.count > 1 && !stopWords.contains($0) })
    }

    /// Whether two lines describe the same thing. One mail states its business
    /// in several wordings, so containment of the distinctive words counts
    /// outright, and so does a shared run of words long enough to be a quoted
    /// phrase rather than a coincidence — "lets meet tomorrow over meet" turning
    /// up in both the subject and the body. Comparing word *sets* alone is not
    /// enough: a subject and its own restatement can share as little as one
    /// distinctive word, while "physics exam" and "chemistry exam" share one too.
    static func sameThing(_ a: String, _ b: String, threshold: Double) -> Bool {
        let x = contentWords(a), y = contentWords(b)
        guard !x.isEmpty, !y.isEmpty else { return false }
        if x == y || x.isSubset(of: y) || y.isSubset(of: x) { return true }
        if Double(x.intersection(y).count) / Double(x.union(y).count) >= threshold { return true }
        return sharesPhrase(a, b)
    }

    /// A run of four consecutive words in common, carrying at least one word
    /// that isn't filler — "tomorrow at 4 pm" proves nothing, "lets meet
    /// tomorrow over" does.
    private static func sharesPhrase(_ a: String, _ b: String, minWords: Int = 4) -> Bool {
        func grams(_ s: String) -> Set<String> {
            let words = s.lowercased()
                .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
                .map(String.init)
            guard words.count >= minWords else { return [] }
            var out = Set<String>()
            for i in 0...(words.count - minWords) {
                let run = Array(words[i..<(i + minWords)])
                guard run.contains(where: { !stopWords.contains($0) && $0.count > 1 }) else { continue }
                out.insert(run.joined(separator: " "))
            }
            return out
        }
        let ga = grams(a)
        return !ga.isEmpty && !ga.isDisjoint(with: grams(b))
    }

    /// A promo-heavy inbox can otherwise turn one screen into a dozen tasks.
    private static var extractedHourStart = Date().timeIntervalSince1970
    private static var extractedThisHour = 0
    private static var hourlyFactCap: Int { Config.shared.dlHourlyCap }

    private static func withinRateCap() -> Bool {
        let now = Date().timeIntervalSince1970
        if now - extractedHourStart > 3600 { extractedHourStart = now; extractedThisHour = 0 }
        guard extractedThisHour < hourlyFactCap else { return false }
        extractedThisHour += 1
        return true
    }

    /// Chat and file-list furniture that carries a time but no task:
    /// "…, Received, at 8:14 PM", "Received, yesterday at 11:26 PM",
    /// a Finder row's "Today at 11:14 PM". Stripped before the line is read
    /// for a date, so the message text is judged on its own words.
    private static let chatStampRegex = try! NSRegularExpression(
        pattern: #"(,\s*)?\b(received|sent|delivered|edited|seen|read)\b,?\s*((today|yesterday)\s+)?at\s+\d{1,2}:\d{2}\s*(am|pm)?|(,\s*)?\b(today|yesterday)\s+at\s+\d{1,2}:\d{2}\s*(am|pm)?\s*$|,\s*at\s+\d{1,2}:\d{2}\s*(am|pm)\s*$"#,
        options: [.caseInsensitive])

    static func stripChatStamps(_ line: String) -> String {
        let ns = line as NSString
        return chatStampRegex.stringByReplacingMatches(
            in: line, options: [], range: NSRange(location: 0, length: ns.length), withTemplate: "")
            .trimmingCharacters(in: CharacterSet(charactersIn: " ,").union(.whitespaces))
    }

    /// Apps whose screens list things with dates but never hold a task:
    /// Finder's "Date Modified" column is every file's "Today at …".
    static let noFactApps: Set<String> = ["finder", "app store", "system settings", "activity monitor"]

    // MARK: - Where deadlines may come from

    enum SourceClass: String { case mitthuai, mail, chat, web, other }

    private static let mailApps: Set<String> = ["mail", "outlook", "microsoft outlook", "spark", "spark desktop",
                                                "airmail", "mimestream", "thunderbird", "proton mail", "canary mail"]
    private static let mailHosts = ["mail.google.com", "outlook.live.com", "outlook.office.com",
                                    "outlook.office365.com", "mail.yahoo.com", "mail.proton.me"]
    private static let chatApps: Set<String> = ["messages", "whatsapp", "telegram", "telegram lite", "slack",
                                                "discord", "signal", "microsoft teams", "teams", "messenger",
                                                "skype", "element", "wechat", "line"]
    private static let chatHosts = ["web.whatsapp.com", "web.telegram.org", "discord.com", "app.slack.com",
                                    "messenger.com", "teams.microsoft.com", "teams.live.com"]
    private static let browsers: Set<String> = ["safari", "google chrome", "chrome", "arc", "firefox",
                                                "microsoft edge", "brave browser", "opera", "orion", "vivaldi",
                                                "chromium", "zen", "dia"]

    /// What kind of place a screen is, for the Settings switches.
    static func sourceClass(app: String, title: String, url: String?) -> SourceClass {
        // App names can carry invisible direction marks ("‎WhatsApp").
        let a = app.lowercased().filter { $0.isLetter || $0.isNumber || $0 == " " }.trimmingCharacters(in: .whitespaces)
        let host = url.flatMap { URL(string: $0)?.host?.lowercased() } ?? ""
        let port = url.flatMap { URL(string: $0)?.port }
        // Our own dashboard: reading it turned Brain's own list (and the
        // detection log) back into new "deadlines", round and round.
        if a == "mitthuai" || title.hasPrefix("MitthuAI —") || title.contains("— MitthuAI")
            || ((host == "localhost" || host == "127.0.0.1") && port == Int(Config.shared.port)) {
            return .mitthuai
        }
        if mailApps.contains(a) || mailHosts.contains(where: { host == $0 || host.hasSuffix("." + $0) })
            || (browsers.contains(a) && (title.contains(" - Gmail") || title.contains("Inbox (") || title.contains("Outlook"))) {
            return .mail
        }
        if chatApps.contains(a) || chatHosts.contains(where: { host == $0 || host.hasSuffix("." + $0) }) { return .chat }
        if browsers.contains(a) { return .web }
        return .other
    }

    /// The site or app on the "never look here" list that this screen
    /// matches, if any. Entries are domains ("github.com" also covers
    /// "gist.github.com") or app names ("Journal").
    static func ignoredBy(app: String, url: String?) -> String? {
        let host = url.flatMap { URL(string: $0)?.host?.lowercased() } ?? ""
        let a = app.lowercased().filter { $0.isLetter || $0.isNumber || $0 == " " }.trimmingCharacters(in: .whitespaces)
        for raw in Config.shared.dlIgnore {
            let e = raw.lowercased().trimmingCharacters(in: .whitespaces)
                .replacingOccurrences(of: "https://", with: "").replacingOccurrences(of: "http://", with: "")
                .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            if e.isEmpty { continue }
            if !host.isEmpty, host == e || host.hasSuffix("." + e) { return raw }
            if let u = url?.lowercased(), e.contains("/"), u.contains(e) { return raw }
            if a == e { return raw }
        }
        return nil
    }

    /// Whether deadlines may be read from this screen at all, and if not why.
    static func deadlineSourceBlocked(app: String, title: String, url: String?) -> String? {
        let c = Config.shared
        guard c.dlEnabled else { return "deadline finding is off" }
        if Extractors.noFactApps.contains(app.lowercased()) { return "\(app) never has deadlines" }
        switch sourceClass(app: app, title: title, url: url) {
        case .mitthuai: return "MitthuAI's own dashboard"
        case .mail: if !c.dlMail { return "mail is switched off" }
        case .chat: if !c.dlChats { return "chats are switched off" }
        case .web: if !c.dlWeb { return "web pages are switched off" }
        case .other: if !c.dlOtherApps { return "other apps are switched off" }
        }
        if let hit = ignoredBy(app: app, url: url) { return "on your ignore list (\(hit))" }
        return nil
    }

    // MARK: - Which email an item came from

    /// Mail views that list many emails rather than showing one.
    private static let mailListNames: Set<String> = [
        "inbox", "search results", "sent", "sent mail", "starred", "drafts", "spam", "trash",
        "bin", "all mail", "snoozed", "important", "scheduled", "gmail", "outbox", "archive",
        "junk", "primary", "promotions", "social", "updates", "forums", "chats", "mail"
    ]

    /// The subject of the one email open in a window, read from its title:
    /// "Subject - you@gmail.com - Gmail" → "Subject". Nil for a list (inbox,
    /// search results) or any title that doesn't name an account.
    static func mailSubject(window title: String) -> String? {
        let parts = title.components(separatedBy: " - ")
        guard let at = parts.firstIndex(where: { p in
            let t = p.trimmingCharacters(in: .whitespaces)
            return !t.contains(" ") && firstEmail(in: t) != nil
        }), at > 0 else { return nil }
        let subject = parts[..<at].joined(separator: " - ").trimmingCharacters(in: .whitespaces)
        let bare = subject.lowercased()
            .replacingOccurrences(of: #"\s*\(\d[\d,]*\)$"#, with: "", options: .regularExpression)
        guard !subject.isEmpty, !mailListNames.contains(bare) else { return nil }
        return subject
    }

    /// What ties a Brain item to its email: the subject of the window it was
    /// read from, or — when it was read off an inbox row — its own title.
    /// Empty for anything that didn't come from mail.
    static func mailKeys(title: String, source: String) -> [String] {
        guard let colon = source.range(of: ": ") else { return [] }
        let app = String(source[..<colon.lowerBound]), window = String(source[colon.upperBound...])
        guard sourceClass(app: app, title: window, url: nil) == .mail else { return [] }
        if let s = mailSubject(window: window) { return [s] }
        return [title]
    }

    /// Two subjects (or a subject and an inbox row) naming the same email.
    /// Short ones must match outright: "Meeting" is a subset of half the inbox.
    static func sameMail(_ a: String, _ b: String) -> Bool {
        let x = contentWords(a), y = contentWords(b)
        guard !x.isEmpty, !y.isEmpty else { return false }
        if min(x.count, y.count) < 3 { return x == y }
        return sameThing(a, b, threshold: 0.6)
    }

    static func extractFacts(from text: String, source: String, store: Store,
                             windowTitle: String = "", url: String? = nil) {
        var lines = text.split(separator: "\n").map { stripChatStamps($0.trimmingCharacters(in: .whitespaces)) }
        // For a mail client the window title *is* the subject — the highest
        // signal line on screen, and it used to be skipped entirely.
        let titleLine = stripChatStamps(windowTitle.trimmingCharacters(in: .whitespaces))
        if !titleLine.isEmpty { lines.insert(titleLine, at: 0) }
        let mail = mailContext(lines: lines, windowTitle: titleLine)

        // One email, one Brain item. Opening an email you were just reminded
        // about (or dropped) used to turn its body into fresh "new" items —
        // "This Sunday we start a live program…" right after you'd seen its
        // subject. So an open email already tied to an item adds nothing more.
        let app = source.range(of: ": ").map { String(source[..<$0.lowerBound]) } ?? ""
        let cls = sourceClass(app: app, title: titleLine, url: url)
        let isMail = cls == .mail
        let path = url.flatMap { URL(string: $0)?.path } ?? "-"
        let frontPage = cls == .web && (path.isEmpty || path == "/" || path.lowercased() == "/index.html")
        let openSubject = isMail ? mailSubject(window: titleLine) : nil
        if let subject = openSubject {
            let known = store.factsFromMail(subject: subject)
            if let m = known.first(where: { $0.status == "dismissed" }) ?? known.first {
                logOnce("mail:\(m.id)", m.status == "dismissed"
                        ? "from an email you dropped (\"\(m.title.prefix(50))\") — nothing added"
                        : "same email as \"\(m.title.prefix(50))\", already in Brain — nothing added")
                return
            }
        }

        // One open mail states its business several times over — as the tab
        // title, as a heading, and again in the body — and the wordings differ
        // too much for text similarity alone to tie them together. So the
        // screen is read first, and only the best line for each thing on it is
        // kept: one item per kind per due day, the earliest line winning, which
        // is the subject once the window title leads the list.
        var chosen: [(line: String, kind: String, title: String,
                      resolved: DateParse.Found, reason: String)] = []

        for (i, line) in lines.enumerated() {
            guard line.count > 8 && line.count < 400 else { continue }
            // Either a deadline word, or a spoken date next to something you
            // have to do — "Join us tomorrow" counts, and used to be dropped.
            guard let reason = DateParse.candidateReason(in: line) else { continue }
            // Marketing urgency and clipped fragments are not tasks.
            if let why = DateParse.rejectionReason(in: line) {
                logDecision("skipped \(why) — \(line.prefix(60))")
                continue
            }

            // A site's front page talks to everyone: "The questions you missed
            // tell you what to study tomorrow" is GradStack's tagline, not a
            // task. There, "tomorrow" alone isn't enough — it needs a
            // deadline word ("due", "last date").
            if frontPage, DateParse.keywordRange(in: line) == nil {
                logDecision("a site's front page, no deadline word — \(line.prefix(60))")
                continue
            }
            let kind = has(moneyRegex, line) ? "bill" : "deadline"
            let title = String(cleanTitle(line).prefix(120))
            // Mail and tables split "Last date to apply:" from the date, so a
            // short date-only next line counts as part of the same statement.
            let next = i + 1 < lines.count ? lines[i + 1] : nil

            guard let found = DateParse.dueDate(in: line, nextLine: next) else {
                // No date we can stand behind. When the user has switched the
                // on-device model on, it gets this one line — small enough to
                // be cheap, and its answer is checked against the text.
                ModelAssist.judge(line: line) { verdict in
                    guard withinRateCap(),
                          let id = store.addFact(kind: kind, title: verdict.title, detail: line,
                                                 dueTs: verdict.ts, source: source,
                                                 note: mail.note, url: url) else { return }
                    store.setNeedsReview(id: id, true)
                    logDecision("kept by on-device model: \(DateParse.isoDay(Date(timeIntervalSince1970: verdict.ts))) — \(verdict.title.prefix(60))")
                }
                continue
            }

            let resolved = DateParse.applyOrder(found, order: Config.shared.dateOrder)
            let day = DateParse.isoDay(Date(timeIntervalSince1970: resolved.ts))
            // Being on one screen, of one kind and due the same day is strong
            // evidence already, so a lighter word test settles it than the one
            // used against items stored earlier.
            if let dup = chosen.first(where: {
                $0.kind == kind
                    && DateParse.isoDay(Date(timeIntervalSince1970: $0.resolved.ts)) == day
                    && sameThing($0.title, title, threshold: 0.35)
            }) {
                logDecision("same thing again on this screen as \"\(dup.title.prefix(40))\" — \(title.prefix(50))")
                continue
            }
            chosen.append((line, kind, title, resolved, reason))
        }

        for c in chosen {
            // An inbox row for an email already in Brain — found inside it, or
            // dropped — is that same email, whatever its due day reads as.
            if isMail, openSubject == nil,
               let m = store.factsFromMail(subject: c.line).first(where: { $0.status == "dismissed" })
                    ?? store.factsFromMail(subject: c.line).first {
                logOnce("mail:\(m.id)", m.status == "dismissed"
                        ? "from an email you dropped (\"\(m.title.prefix(50))\") — \(c.title.prefix(50))"
                        : "same email as \"\(m.title.prefix(50))\" — \(c.title.prefix(50))")
                continue
            }
            // And once more against what is already in Brain, so re-opening the
            // mail tomorrow doesn't add it twice.
            if let existing = store.similarOpenFact(kind: c.kind, title: c.title, dueTs: c.resolved.ts) {
                logDecision("already have this one as \"\(existing.prefix(50))\" — \(c.title.prefix(50))")
                continue
            }
            guard withinRateCap() else {
                logDecision("hourly limit reached, skipped — \(c.line.prefix(60))")
                continue
            }
            // The note is written once, when the item is created, so a later
            // capture of the same mail never overwrites what the user typed.
            guard let id = store.addFact(kind: c.kind, title: c.title, detail: c.line,
                                         dueTs: c.resolved.ts, source: source,
                                         note: mail.note, url: url) else { continue }
            if c.resolved.ambiguous { store.setNeedsReview(id: id, true) }
            logDecision("date \(DateParse.isoDay(Date(timeIntervalSince1970: c.resolved.ts))) "
                        + "from \"\(c.resolved.matched)\" (\(c.reason), \(c.resolved.via)"
                        + (c.resolved.ambiguous ? ", ambiguous — check it" : "") + ") — \(c.title.prefix(60))")

            // With the model on, let it tidy the title and sanity-check the
            // date it just accepted — one short line, cheap.
            ModelAssist.refine(factId: id, line: c.line, store: store)
        }
    }

    private static func has(_ re: NSRegularExpression, _ s: String) -> Bool {
        return re.firstMatch(in: s, options: [],
                             range: NSRange(location: 0, length: (s as NSString).length)) != nil
    }

    /// Window chrome trailing a title: "… - you@gmail.com - Gmail",
    /// "… - YouTube", "… | Notion". Dropping it leaves the part a person would
    /// recognise, and makes one mail — seen once as a tab title and once as a
    /// subject line — look like the single thing it is.
    private static let chromeWords: Set<String> = [
        "gmail", "inbox", "mail", "outlook", "google mail", "proton mail",
        "youtube", "notion", "slack", "google docs", "google drive", "docs",
        "sheets", "calendar", "google calendar", "safari", "google chrome",
        "chrome", "firefox", "linkedin", "twitter", "whatsapp"
    ]

    private static let emailRegex = try! NSRegularExpression(
        pattern: #"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}"#)
    private static let meetingLinkRegex = try! NSRegularExpression(
        pattern: #"(meet\.google\.com/[a-z0-9-]+|zoom\.us/j/[0-9]+|teams\.microsoft\.com/l/meetup-join/\S+)"#,
        options: [.caseInsensitive])

    /// Who sent it and where the meeting is — the context that makes an item
    /// recognisable weeks later, pulled from the same text we already captured.
    struct MailContext {
        var sender = ""     // "Name <address>", or just the address
        var link = ""       // meet.google.com/… and friends

        var note: String {
            var parts: [String] = []
            if !sender.isEmpty { parts.append("from \(sender)") }
            if !link.isEmpty { parts.append(link) }
            return parts.joined(separator: " · ")
        }
    }

    static func mailContext(lines: [String], windowTitle: String) -> MailContext {
        var ctx = MailContext()
        // The address in the window title is the reader's own account
        // ("… - you@gmail.com - Gmail"), so it is not the sender.
        let account = firstEmail(in: windowTitle)?.lowercased() ?? ""

        for (i, line) in lines.enumerated() {
            if ctx.link.isEmpty, let l = firstMatch(meetingLinkRegex, in: line) { ctx.link = l }
            guard ctx.sender.isEmpty, let email = firstEmail(in: line),
                  email.lowercased() != account else { continue }
            ctx.sender = email
            // A display name usually sits right beside the address —
            // "Amrit Kumar <amrit@…>", "From: Amrit Kumar", or the line above.
            let ns = line as NSString
            let before = ns.substring(to: ns.range(of: email).location)
                .trimmingCharacters(in: CharacterSet(charactersIn: " <(\"'\t"))
                .replacingOccurrences(of: "From:", with: "", options: .caseInsensitive)
                .trimmingCharacters(in: .whitespaces)
            if let name = plausibleName(before) {
                ctx.sender = "\(name) <\(email)>"
            } else if i > 0, let name = plausibleName(lines[i - 1]) {
                ctx.sender = "\(name) <\(email)>"
            }
        }
        return ctx
    }

    /// A person's name, not a sentence or a stray label.
    private static func plausibleName(_ s: String) -> String? {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: ":-–—"))
            .trimmingCharacters(in: .whitespaces)
        let words = t.split(separator: " ")
        guard !t.isEmpty, t.count <= 60, words.count <= 5, !t.contains("@"),
              t.rangeOfCharacter(from: CharacterSet(charactersIn: "0123456789")) == nil,
              t.first?.isLetter == true else { return nil }
        return t
    }

    private static func firstEmail(in s: String) -> String? {
        return firstMatch(emailRegex, in: s)
    }

    private static func firstMatch(_ re: NSRegularExpression, in s: String) -> String? {
        let ns = s as NSString
        guard let m = re.firstMatch(in: s, options: [],
                                    range: NSRange(location: 0, length: ns.length)) else { return nil }
        return ns.substring(with: m.range)
    }

    static func cleanTitle(_ raw: String, app: String = "") -> String {
        var title = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let separators = [" - ", " – ", " — ", " | ", " · "]
        var stripped = true
        while stripped {
            stripped = false
            for sep in separators {
                guard let r = title.range(of: sep, options: .backwards),
                      r.lowerBound > title.startIndex else { continue }
                let tail = String(title[r.upperBound...]).trimmingCharacters(in: .whitespaces)
                let key = tail.lowercased()
                let isChrome = tail.contains("@") || chromeWords.contains(key)
                    || (!app.isEmpty && key == app.lowercased())
                guard isChrome, !tail.isEmpty else { continue }
                title = String(title[..<r.lowerBound]).trimmingCharacters(in: .whitespaces)
                stripped = true
                break
            }
        }
        return title.isEmpty ? raw : title
    }

    private static func firstMatch(_ pattern: String, _ text: String) -> [String]? {
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        guard let m = re.firstMatch(in: text, options: [], range: range) else { return nil }
        var groups: [String] = []
        for i in 0..<m.numberOfRanges {
            if let r = Range(m.range(at: i), in: text) {
                groups.append(String(text[r]))
            } else {
                groups.append("")
            }
        }
        return groups
    }


    // MARK: - Watched-video detection

    /// Evidence that a video was actually *playing*, gathered from signals the
    /// app already collects: the accessibility text (ContentCapture) and the
    /// display-sleep power assertion (Tracker).
    struct PlayerSignals: Equatable {
        var timecode = false        // "12:34 / 45:07" — a player's position/duration
        var controls = false        // play/pause alongside fullscreen, mute, speed
        var mediaAssertion = false  // something is holding display sleep off
        var audio = false           // sound is actually coming out of the Mac

        static let none = PlayerSignals()

        /// Union, for accumulating evidence across one window session.
        func merging(_ other: PlayerSignals) -> PlayerSignals {
            return PlayerSignals(timecode: timecode || other.timecode,
                                 controls: controls || other.controls,
                                 mediaAssertion: mediaAssertion || other.mediaAssertion,
                                 audio: audio || other.audio)
        }
    }

    /// "12:34 / 45:07" (a player's time display) or "0:14 of 12:45" (how a
    /// seek slider reads its value out). Every real player has one of the two,
    /// and a wall of video thumbnails has neither — those show bare durations —
    /// which is what keeps this off a YouTube grid.
    private static let timecodeRegex = try! NSRegularExpression(
        pattern: #"\d{1,2}:\d{2}(:\d{2})?\s*(/|of)\s*\d{1,2}:\d{2}"#, options: [.caseInsensitive])

    private static let controlWords = [
        "fullscreen", "full screen", "mute", "unmute", "playback speed",
        "captions", "subtitles", "picture-in-picture", "1.25x", "1.5x"
    ]

    /// Play/Pause as whole words — a plain `contains("play")` would fire on
    /// "display" and "playlist".
    private static let transportRegex = try! NSRegularExpression(
        pattern: #"\b(play(ing)?|pause[d]?)\b"#, options: [.caseInsensitive])

    /// Reads captured on-screen text for the hallmarks of a video player. This
    /// is the platform-independent signal — it recognises a lecture on a college
    /// portal that no brand list will ever name.
    static func playerSignals(in text: String) -> PlayerSignals {
        guard !text.isEmpty else { return .none }
        var signals = PlayerSignals()
        let range = NSRange(text.startIndex..., in: text)
        signals.timecode = timecodeRegex.firstMatch(in: text, options: [], range: range) != nil
        let lower = text.lowercased()
        let hasTransport = transportRegex.firstMatch(in: lower, options: [], range: NSRange(lower.startIndex..., in: lower)) != nil
        signals.controls = hasTransport && controlWords.contains(where: { lower.contains($0) })
        return signals
    }

    /// Sites that are video by name — one signal among several, not the whole
    /// test any more. Users add their own under Settings → Video sources.
    private static let videoMarkers = [
        "youtube", "netflix", "prime video", "hotstar", "jiocinema", "disney+",
        "udemy", "coursera", "nptel", "swayam", "edx.org", "khan academy", "khanacademy",
        "unacademy", "vedantu", "byju", "physics wallah", "pw live",
        "skillshare", "pluralsight", "linkedin learning",
        "vimeo", "twitch", "dailymotion", "loom.com", "wistia",
        "panopto", "kaltura", "echo360", "brightcove", "bilibili"
    ]

    /// Native players — the app name alone settles it.
    private static let videoApps = ["vlc", "iina", "quicktime player", "mpv", "infuse", "movist", "elmedia"]

    /// URL shapes that mean "a video page", whatever the host is.
    private static let videoURLMarkers = [
        "/watch", "watch?v=", "/embed/", "/video/", "/videos/", "/lecture",
        "/lesson", "/player", "/stream", ".m3u8", ".mp4"
    ]

    /// Analytics and referral crumbs — they say where you came from, never what
    /// you are looking at. Safe to drop on any host, because no site identifies
    /// a page by them. Anything more aggressive is kept to hosts we know (see
    /// `playerNoiseParams`): stripping a parameter that *does* identify a page
    /// would merge two different lectures into one entry, which is worse than
    /// the duplicate it was meant to prevent.
    private static let noiseParams: Set<String> = [
        "fbclid", "gclid", "igshid", "mc_cid", "mc_eid", "ref_src", "spm",
        "si", "yclid", "msclkid"
    ]

    /// Player bookkeeping, dropped only on YouTube-shaped addresses: how far in
    /// you were and which page embedded the player.
    private static let playerNoiseParams: Set<String> = [
        "t", "start", "time_continue", "themerefresh", "feature", "pp",
        "ab_channel", "source_ve_path", "embeds_referring_euri",
        "embeds_referring_origin", "embeds_euri", "embeds_origin",
        "widget_referrer", "app", "rel", "autoplay", "iv_load_policy"
    ]

    /// The identity of a video address. The portal hands the player a link
    /// carrying where it was embedded from and how far in you were —
    /// `…&time_continue=0&embeds_referring_euri=…&themeRefresh=1` — so the same
    /// lecture came back with a different URL each visit, and its watch time
    /// was split across entries that each looked like a new video. A YouTube
    /// address collapses to its video id; anything else keeps its path and
    /// fragment (SPA portals route on `#/lesson/12`) and drops only the
    /// parameters known to carry no meaning.
    static func canonicalURL(_ raw: String?) -> String? {
        guard let raw = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else { return nil }
        guard var comps = URLComponents(string: raw) else { return raw }

        let host = (comps.host ?? "").lowercased()
        if let id = youtubeVideoId(host: host, path: comps.path, query: comps.queryItems) {
            return "https://www.youtube.com/watch?v=" + id
        }

        let isPlayerHost = host.contains("youtube") || host.contains("youtu.be")
        if let items = comps.queryItems {
            let kept = items.filter { item -> Bool in
                let n = item.name.lowercased()
                if noiseParams.contains(n) || n.hasPrefix("utm_") { return false }
                return !(isPlayerHost && playerNoiseParams.contains(n))
            }.sorted { $0.name < $1.name }
            if kept.isEmpty {
                comps.queryItems = nil
            } else {
                comps.queryItems = kept
            }
        }
        // "/lesson/12" and "/lesson/12/" are one page.
        if comps.path.count > 1 && comps.path.hasSuffix("/") { comps.path = String(comps.path.dropLast()) }
        return comps.string ?? raw
    }

    /// The video id inside any shape of YouTube link — watch, embed (what a
    /// college portal puts in its iframe), youtu.be, shorts, live.
    private static func youtubeVideoId(host: String, path: String, query: [URLQueryItem]?) -> String? {
        var h = host.lowercased()
        if h.hasPrefix("www.") { h = String(h.dropFirst(4)) }
        if h == "youtu.be" {
            let id = path.split(separator: "/").first.map { String($0) } ?? ""
            return id.isEmpty ? nil : id
        }
        guard ["youtube.com", "m.youtube.com", "music.youtube.com", "youtube-nocookie.com"].contains(h) else {
            return nil
        }
        for prefix in ["/embed/", "/shorts/", "/live/", "/v/"] where path.hasPrefix(prefix) {
            let id = String(path.dropFirst(prefix.count)).split(separator: "/").first.map { String($0) } ?? ""
            return id.isEmpty ? nil : id
        }
        if path == "/watch", let v = query?.first(where: { $0.name == "v" })?.value, !v.isEmpty { return v }
        return nil
    }

    /// Hosts that make something study material regardless of its title.
    private static let studyHosts = [
        ".edu", ".ac.in", ".ac.uk", ".edu.au", "moodle", "canvas", "blackboard",
        "classroom.google", "coursera", "udemy", "nptel", "swayam", "edx.org",
        "khanacademy", "unacademy", "vedantu", "byju", "physics wallah", "pw.live",
        "panopto", "echo360"
    ]

    private static let studyPhrases = [
        "lecture", "tutorial", "course", "chapter", "lesson", "module",
        "semester", "syllabus", "practical", "revision", "assignment",
        "problem set", "walkthrough", "iitm", "online degree"
    ]
    /// Matched on word boundaries so "class" misses "classical" and "unit"
    /// misses "united".
    private static let studyWords = ["class", "unit", "week", "lab", "exam", "notes"]

    /// Watching for fun, by its address or its title. These win over the
    /// study words — "Full Movie in Hindi" stays a film even on a profile
    /// named after your course.
    private static let funURLs = ["/shorts/", "/reel", "/watch/movie", "/movie/", "/tv/",
                                  "netflix.com", "primevideo", "hotstar", "jiocinema",
                                  "twitch.tv", "instagram.com", "imdb.com/video"]
    private static let funPhrases = ["#shorts", "#short", "#reels", "#funny", "#comedy", "#meme",
                                     "#trending", "#fyp", "full movie", "official trailer", "trailer",
                                     "official video", "music video", "lyrics", "lyrical", "song",
                                     "meme", "reacts", "vlog", "prank", "web series",
                                     "podcast clip", "match highlights"]

    /// Watching or browsing for fun, by address or title — shorts, films,
    /// trailers, memes. Shared with the day story.
    static func looksLikeEntertainment(title: String, url: String?) -> Bool {
        let u = (url ?? "").lowercased(), t = title.lowercased()
        return funURLs.contains(where: { u.contains($0) }) || funPhrases.contains(where: { t.contains($0) })
    }

    /// Coursework names that carry no "lecture" word: "W2_L4: …", "Lec 12",
    /// "Week 3 …", and the subjects themselves.
    private static let courseCodeRegex = try! NSRegularExpression(
        pattern: #"\b(w\d{1,2}\s*[_\-. ]\s*l\d{1,2}|lec(ture)?\s*-?\s*\d{1,3}|week\s*-?\s*\d{1,2}|l\d{1,2}\s*[:.-])"#,
        options: [.caseInsensitive])
    private static let subjectPhrases = [
        "random variable", "probability", "statistics", "calculus", "linear algebra",
        "matrix", "matrices", "differential equation", "integration", "derivative",
        "algorithm", "data structure", "machine learning", "deep learning", "neural network",
        "python", "java ", "programming", "dbms", "database", "operating system",
        "computer network", "thermodynamics", "electrostatics", "kinematics",
        "organic chemistry", "physics", "chemistry", "biology", "mathematics", "maths",
        "theorem", "derivation", "gate ", "jee", "neet", "upsc", "one shot"
    ]

    /// A page title with the browser's furniture taken off: Chrome's
    /// " - Audio playing - Google Chrome - <profile>", a leading "(233) "
    /// unread count, and — once it is known to be one — Safari's profile
    /// prefix ("IITM 2027 — …").
    static func pageTitle(app: String, title: String, store: Store?) -> String {
        var t = title
        for marker in [" - Audio playing", " - High memory usage", " - Google Chrome", " - Microsoft Edge", " - Brave"] {
            if let r = t.range(of: marker) { t = String(t[..<r.lowerBound]) }
        }
        if let r = t.range(of: #"^\(\d+\)\s*"#, options: .regularExpression) { t.removeSubrange(r) }
        if let store = store, let r = t.range(of: " — ") {
            let prefix = String(t[..<r.lowerBound])
            if prefix.split(separator: " ").count <= 4,
               store.isTitlePrefixProfile(app: app, prefix: prefix) {
                t = String(t[r.upperBound...])
            }
        }
        return t.trimmingCharacters(in: .whitespaces)
    }

    /// Whether a watched video is study material, and why. Your own rule
    /// decides first (a rule filing it under anything else means "not
    /// study"), then entertainment markers, then learning hosts and course
    /// words. Only study gets the revision ladder.
    static func studyVerdict(app: String, title: String, url: String?,
                             store: Store?) -> (study: Bool, reason: String) {
        if let cat = store?.ruleCategory(app: app, title: title) {
            return (cat == "Study", "your rule: \(cat)")
        }
        let page = pageTitle(app: app, title: title, store: store).lowercased()
        let u = (url ?? "").lowercased()
        if let m = funURLs.first(where: { u.contains($0) }) { return (false, "entertainment (\(m))") }
        if let m = funPhrases.first(where: { page.contains($0) }) { return (false, "entertainment (\"\(m)\")") }
        if !u.isEmpty, let h = studyHosts.first(where: { u.contains($0) }) { return (true, "learning site \(h)") }
        let hay = page + " " + u
        if let p = studyPhrases.first(where: { hay.contains($0) }) { return (true, "\"\(p)\"") }
        if let w = studyWords.first(where: { containsWord($0, in: page) }) { return (true, "\"\(w)\"") }
        if courseCodeRegex.firstMatch(in: page, options: [], range: NSRange(page.startIndex..., in: page)) != nil {
            return (true, "course code")
        }
        if let s = subjectPhrases.first(where: { page.contains($0) }) { return (true, "subject \"\(s.trimmingCharacters(in: .whitespaces))\"") }
        return (false, "no study signs")
    }

    /// A named video site or app: the built-in list plus the user's own.
    static func knownVideoSource(_ haystack: String) -> Bool {
        if videoMarkers.contains(where: { haystack.contains($0) }) { return true }
        return Config.shared.videoSources.contains {
            let s = $0.lowercased()
            return !s.isEmpty && haystack.contains(s)
        }
    }

    /// Study material: a learning host (college portal, LMS, MOOC) or a title
    /// that reads like coursework.
    static func isStudyMaterial(_ haystack: String) -> Bool {
        if studyHosts.contains(where: { haystack.contains($0) }) { return true }
        if studyPhrases.contains(where: { haystack.contains($0) }) { return true }
        return studyWords.contains(where: { containsWord($0, in: haystack) })
    }

    /// How strongly this activity looks like a video that was actually playing.
    /// Additive and rule-based so it stays debuggable — `detectWatched` logs the
    /// score together with the reasons behind it.
    ///
    /// `direct` marks evidence tied to the front window itself. The awake signal
    /// is system-wide (a Zoom call in another window holds it too) and a brand
    /// name in a *title* is just browsing, so those two alone never suffice —
    /// but a brand-named *app* (the Prime Video app, say) is the window itself.
    /// Apps and pages that are never "a video you watched", whatever plays in
    /// them: a voice note's "0:14 / 1:02" in a chat, an App Store preview,
    /// your own local dashboards and dev servers, a mail inbox, a search page.
    private static let neverVideoApps = ["telegram", "whatsapp", "messages", "app store",
                                         "finder", "mail", "system settings", "slack"]
    private static let neverVideoURLs = ["127.0.0.1", "localhost", "mail.google.com",
                                         "google.com/search", "studio.youtube.com"]

    static func neverVideo(app: String, url: String?) -> Bool {
        let a = app.lowercased(), u = (url ?? "").lowercased()
        if neverVideoApps.contains(where: { a.contains($0) }) { return true }
        // A media file opened from a local server is still a video.
        if u.hasSuffix(".mp4") || u.contains(".m3u8") { return false }
        return !u.isEmpty && neverVideoURLs.contains(where: { u.contains($0) })
    }

    /// `score` is the window's own evidence plus the system-wide signals;
    /// `windowScore` is the window's alone. Audio and "display kept awake"
    /// belong to the whole Mac — music in another app, a call — so they used
    /// to lift any page with a Mute button (an Amazon product page, a quest
    /// timer) over the line. They now only make a real video count sooner.
    static func videoScore(app: String, title: String, url: String?,
                           signals: PlayerSignals) -> (score: Int, direct: Bool, reasons: [String]) {
        let r = videoEvidence(app: app, title: title, url: url, signals: signals)
        return (r.score, r.windowScore >= 3, r.reasons)
    }

    static func videoEvidence(app: String, title: String, url: String?,
                              signals: PlayerSignals) -> (score: Int, windowScore: Int, reasons: [String]) {
        let a = app.lowercased()
        let u = (url ?? "").lowercased()
        let haystack = (title + " " + app + " " + (url ?? "")).lowercased()

        var score = 0, windowScore = 0
        var reasons: [String] = []
        func add(_ points: Int, _ why: String, window: Bool = true) {
            score += points
            if window { windowScore += points }
            reasons.append(why)
        }

        if videoApps.contains(where: { a.contains($0) }) { add(3, "player app") }
        if signals.timecode { add(3, "timecode") }
        if signals.controls { add(2, "player controls") }
        if signals.audio { add(2, "audio playing", window: false) }
        if signals.mediaAssertion { add(2, "display kept awake", window: false) }
        if !u.isEmpty && videoURLMarkers.contains(where: { u.contains($0) }) { add(2, "video url") }
        // A brand in the *app* name is the window itself; in a title it is
        // browsing until the page shows a player too.
        if knownVideoSource(a) { add(2, "known source") }
        else if knownVideoSource(haystack) { add(signals.timecode || signals.controls || !u.isEmpty ? 2 : 1, "known source") }
        // A learning host (college portal, LMS) tips the scale — a lecture
        // playing there shouldn't need a brand name to be believed.
        if !u.isEmpty && studyHosts.contains(where: { u.contains($0) }) { add(1, "learning site") }
        return (score, windowScore, reasons)
    }

    /// Last ~20 detection decisions, so "why didn't my lecture appear?" can be
    /// answered from Settings instead of a terminal. Written on the main
    /// thread, read from HTTP server threads — hence the lock.
    private static var _detectionLog: [String] = []
    private static let logLock = NSLock()

    static var detectionLog: [String] {
        logLock.lock(); defer { logLock.unlock() }
        return _detectionLog
    }

    private static func logDecision(_ line: String) {
        print("MitthuAI: \(line)")
        let stamp = McpServer.fmtTime(Date().timeIntervalSince1970)
        logLock.lock(); defer { logLock.unlock() }
        _detectionLog.append("[\(stamp)] \(line)")
        if _detectionLog.count > 20 { _detectionLog.removeFirst(_detectionLog.count - 20) }
    }

    /// The same skip seen on every capture of an open email would flood the
    /// 20-line log; say it once per item per ten minutes.
    private static var loggedOnce: [String: Double] = [:]
    private static func logOnce(_ key: String, _ line: String) {
        let now = Date().timeIntervalSince1970
        logLock.lock()
        let last = loggedOnce[key] ?? 0
        if now - last >= 600 { loggedOnce[key] = now }
        if loggedOnce.count > 200 { loggedOnce = loggedOnce.filter { now - $0.value < 600 } }
        logLock.unlock()
        if now - last >= 600 { logDecision(line) }
    }

    /// Called when a window session ends. `duration` is the cumulative watch
    /// time for this video (judged against the thresholds); `newSecs` is the
    /// not-yet-recorded slice of it, added to the Brain entry's total. Returns
    /// whether a watch was recorded, so the caller can mark those seconds
    /// credited.
    @discardableResult
    static func detectWatched(app: String, title: String, url: String?, ts: Double,
                              duration: Double, newSecs: Double, signals: PlayerSignals,
                              store: Store) -> Bool {
        // A window playing video fullscreen reports no title at all, which used
        // to end the story right here — the lecture you actually sat through was
        // the one thing that never reached Brain. A URL names it just as well.
        let canonical = canonicalURL(url)
        guard !title.isEmpty || !(canonical ?? "").isEmpty else { return false }
        let haystack = (title + " " + app + " " + (url ?? "")).lowercased()

        // With both text and URL capture switched off there is no evidence to
        // weigh, so fall back to the old name-only rule rather than see nothing.
        let blind = !Config.shared.captureText && !Config.shared.captureURLs
        let label = title.isEmpty ? (canonical ?? "") : title
        if neverVideo(app: app, url: url) { return false }
        let (score, windowScore, reasons) = videoEvidence(app: app, title: title, url: url, signals: signals)
        let why = reasons.joined(separator: ", ")
        guard blind ? knownVideoSource(haystack) : windowScore >= 3 else {
            if score > 0 { logDecision("not a video (window \(windowScore), total \(score): \(why)) — \(label.prefix(60))") }
            return false
        }

        // Strong evidence is trusted sooner; a weak match still has to hold the
        // screen for the old five minutes before it counts as watched.
        guard duration >= (score >= 5 ? 60 : 300) else {
            logDecision("video seen but only \(Int(duration))s (score \(score): \(why)) — \(label.prefix(60))")
            return false
        }

        let cleanTitle = String(title
            .replacingOccurrences(of: " - YouTube", with: "")
            .replacingOccurrences(of: " – YouTube", with: "")
            .prefix(140))
        guard let (factId, isNew) = store.recordWatch(title: cleanTitle, url: canonical, source: app,
                                                      secs: newSecs, ts: ts) else { return false }
        let logged = cleanTitle.isEmpty ? label : cleanTitle
        // Only study material goes on the 1/3/7/14/30 revision ladder; a
        // film or a short is logged as watched and left alone. Judged again
        // on every continuation, because the first minute's title may not be
        // the one that settles — but a ladder is never reset once it exists.
        let verdict = studyVerdict(app: app, title: title, url: url, store: store)
        if isNew {
            logDecision("watched, \(verdict.study ? "study" : "not study") (\(verdict.reason); score \(score): \(why)) — \(logged.prefix(60))")
        } else if newSecs >= 30 {
            logDecision("watch time +\(Int(newSecs / 60))m \(Int(newSecs) % 60)s — \(logged.prefix(60))")
        }
        if Config.shared.autoRevise && verdict.study && !store.hasRevisionLadder(factId: factId) {
            store.addRevisionLadder(factId: factId, baseTs: ts)
            if !isNew { logDecision("now study (\(verdict.reason)), revision ladder added — \(logged.prefix(60))") }
        }
        return true
    }

    /// Word-boundary match, for markers too short to use as substrings.
    private static func containsWord(_ word: String, in text: String) -> Bool {
        return firstMatch(#"\b"# + NSRegularExpression.escapedPattern(for: word) + #"\b"#, text) != nil
    }
}
