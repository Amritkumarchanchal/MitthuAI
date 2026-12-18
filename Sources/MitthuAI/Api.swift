import Foundation
import AppKit

/// JSON REST API behind the dashboard.
final class Api {
    private let store: Store

    init(store: Store) {
        self.store = store
    }

    static func json(_ obj: Any) -> Data {
        return (try? JSONSerialization.data(withJSONObject: obj, options: [])) ?? Data("{}".utf8)
    }

    private func parseBody(_ req: HttpRequest) -> [String: Any] {
        return (try? JSONSerialization.jsonObject(with: req.body, options: [])) as? [String: Any] ?? [:]
    }

    private func today() -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        return fmt.string(from: Date())
    }

    func handle(_ req: HttpRequest) -> (String, String, Data, [String: String]) {
        let ct = "application/json; charset=utf-8"

        switch (req.method, req.path) {

        case ("GET", "/api/status"):
            let counts = store.counts()
            let obj: [String: Any] = [
                "paused": Config.shared.paused,
                "capture_text": Config.shared.captureText,
                "capture_urls": Config.shared.captureURLs,
                "auto_revise": Config.shared.autoRevise,
                "embeddings": Embeddings.shared.available,
                "embeddings_model": Embeddings.shared.describe,
                "turbo_embeddings": Config.shared.turboEmbeddings,
                "openai_key_set": (Keychain.get("openai_api_key")?.isEmpty == false),
                "excluded_apps": Config.shared.excludedApps.sorted(),
                "video_sources": Config.shared.videoSources,
                "detection_log": Extractors.detectionLog,
                "date_order": Config.shared.dateOrder.rawValue,
                "model_assist": Config.shared.modelAssist,
                "model_status": ModelAssist.status,
                "ai_enabled": Config.shared.aiEnabled,
                "dl_enabled": Config.shared.dlEnabled,
                "dl_mail": Config.shared.dlMail,
                "dl_web": Config.shared.dlWeb,
                "dl_chats": Config.shared.dlChats,
                "dl_other": Config.shared.dlOtherApps,
                "dl_spoken": Config.shared.dlSpoken,
                "dl_hourly_cap": Config.shared.dlHourlyCap,
                "dl_ignore": Config.shared.dlIgnore,
                "remind_day_before": Config.shared.remindDayBefore,
                "remind_on_day": Config.shared.remindOnDay,
                "min_lead_hours": Config.shared.minLeadHours,
                "quiet_hours": Config.shared.quietHours,
                "quiet_start": Config.shared.quietStart,
                "quiet_end": Config.shared.quietEnd,
                "revision_enabled": Config.shared.revisionEnabled,
                "revision_days": Config.shared.revisionDays.map { $0 == $0.rounded() ? String(Int($0)) : String($0) }.joined(separator: ", "),
                "ai_base_url": Config.shared.aiBaseURL,
                "ai_model": Config.shared.aiModel,
                "ai_provider": Config.shared.aiProvider,
                "ai_claude_model": Config.shared.aiClaudeModel,
                "ai_gemini_model": Config.shared.aiGeminiModel,
                "ai_name": AIStory.providerName,
                "ai_key_set": (Keychain.get("ai_api_key")?.isEmpty == false),
                "account_paired": AccountPairing.shared.isPaired,
                "relay_enabled": Config.shared.relayEnabled,
                "launch_at_login": LoginItem.isEnabled,
                "port": Int(Config.shared.port),
                "token": store.apiToken,
                "counts": counts,
                "version": "1.0"
            ]
            return ("200 OK", ct, Api.json(obj), [:])

        case ("POST", "/api/story/ai"):
            // Only on request, and cached — see AIStory.
            let body = parseBody(req)
            let date = body["date"] as? String ?? today()
            let period = body["period"] as? String ?? "day"
            let data = period == "day" ? Story.build(store: store, date: date)
                                       : Story.period(store: store, date: date, kind: period)
            let r = AIStory.explain(store: store, data: data, period: period, date: date,
                                    force: body["force"] as? Bool ?? false)
            return ("200 OK", ct, Api.json(r), [:])

        case ("GET", "/api/story/ai"):
            // Cached answer only — never calls the model.
            let date = req.query["date"] ?? today()
            let period = req.query["period"] ?? "day"
            return ("200 OK", ct, Api.json(AIStory.cached(store: store, period: period, date: date)), [:])

        case ("GET", "/api/mitthu"):
            let b = MitthuBrain.shared
            let snap = b.snapshot()
            func dict<T: Encodable>(_ v: T) -> Any {
                (try? JSONSerialization.jsonObject(with: JSONEncoder().encode(v))) ?? [:]
            }
            let info = MitthuSettings.messageInfo.mapValues { ["title": $0.title, "rule": $0.rule] }
            return ("200 OK", ct, Api.json([
                "settings": dict(b.settings), "defaults": dict(MitthuSettings()),
                "pets": mitthuPets, "info": info, "tokens": MitthuSettings.tokens,
                "previews": b.previews(snap),
                "status": ["onDesktop": Mitthu.shared.isOnDesktop, "blocked": b.blocked() ?? "Ready",
                           "paused": b.paused, "sentToday": b.sentToday,
                           "deadlines": snap.deadlines.count, "revisions": snap.revisions.count],
                "smartPick": b.smartPick, "held": b.heldToday, "provider": b.providerName,
                "scanProvider": b.providerName(b.settings.scanProvider), "memory": b.memoryRows(), "today": b.todayView(), "dayEnd": { let e = b.usualDayEnd(); return MitthuBrain.clock(e.minutes) + (e.learned ? " (learned from your last 2 weeks)" : " (your active hours’ end, until it learns)") }(), "aiTold": b.aboutForAI, "notesUntil": b.notesUntil, "aiCallsHour": b.aiCallsLastHour, "aiBudget": b.budget, "sessionTurns": b.sessionTurns, "aiName": AIStory.providerName, "lastRecap": b.lastRecap, "lines": b.preparedLines(),
                "aiReady": AIStory.isReady, "aiModel": Config.shared.aiModel,
            ]), [:])

        case ("GET", "/api/mitthu/log"):
            let rows = MitthuBrain.shared.logRows(kind: req.query["kind"], limit: Int(req.query["limit"] ?? "") ?? 150)
            return ("200 OK", ct, Api.json(["rows": rows, "provider": MitthuBrain.shared.providerName]), [:])

        case ("GET", "/api/mitthu/testing"):
            // Testing: everything the pet said, with 👍/👎 and why it said it.
            let days = max(1, min(30, Int(req.query["days"] ?? "") ?? 1))
            return ("200 OK", ct, Api.json(["stats": MitthuBrain.shared.testingStats(), "rows": MitthuBrain.shared.testingRows(days: days)]), [:])

        case ("POST", "/api/mitthu/testing"):
            let body = parseBody(req), b = MitthuBrain.shared
            let id = (body["id"] as? Int).map(Int64.init) ?? (body["id"] as? Double).map { Int64($0) } ?? 0
            switch body["action"] as? String ?? "" {
            case "enable":
                var s = b.settings
                s.testing = body["on"] as? Bool ?? s.testing
                if let e = body["pulseEvery"] as? Int { s.pulseEvery = e }
                b.save(s)
                return ("200 OK", ct, Api.json(["ok": true, "stats": b.testingStats()]), [:])
            case "vote":
                let logId = (body["logId"] as? Int).map(Int64.init)
                let row = logId.flatMap { store.db.query("SELECT kind, title, said FROM mitthu_log WHERE id = ?", [$0]).first }
                let fid = b.vote(said: row?.str("said") ?? "", label: row?.str("kind") ?? "", noteId: row?.str("kind") ?? "",
                                 vote: (body["vote"] as? Int) ?? 1, logId: logId)
                return ("200 OK", ct, Api.json(["ok": true, "id": fid]), [:])
            case "edit":
                b.feedbackEdit(id, reason: body["reason"] as? String, comment: body["comment"] as? String, vote: body["vote"] as? Int)
            case "delete":
                b.feedbackDelete(id)
            case "report":
                let r = b.testingReport(onlyNew: (body["onlyNew"] as? Bool) ?? false)
                return ("200 OK", ct, Api.json(["ok": true, "text": r.text, "count": r.count]), [:])
            case "send":
                let r = b.sendTesting()
                return ("200 OK", ct, Api.json(["ok": r.count > 0, "path": r.path, "count": r.count,
                                                "error": r.count > 0 ? "" : "No new feedback to send."]), [:])
            case "reveal":
                let dir = b.testingStats()["folder"] as? String ?? ""
                try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
                DispatchQueue.main.async { NSWorkspace.shared.open(URL(fileURLWithPath: dir)) }
            default:
                return ("400 Bad Request", ct, Api.json(["error": "unknown action"]), [:])
            }
            return ("200 OK", ct, Api.json(["ok": true]), [:])

        case ("GET", "/api/mitthu/insights"):
            let days = Int(req.query["days"] ?? "") ?? 30
            let today = MitthuBrain.shared.todayView()
            return ("200 OK", ct, Api.json(["rows": MitthuBrain.shared.insights(days: days),
                                            "due": today["deadlines"] ?? [], "revisions": today["revisions"] ?? [],
                                            "priority": MitthuBrain.shared.priority, "smart": MitthuBrain.shared.settings.smart]), [:])

        case ("GET", "/api/storage"):
            return ("200 OK", ct, Api.json(store.storageInfo()), [:])

        case ("POST", "/api/storage"):
            let body = parseBody(req)
            let before = store.dbSizeBytes()
            let days = (body["days"] as? Int) ?? 30
            var removed = 0
            switch body["what"] as? String ?? "" {
            case "text": removed = store.cleanCapturedText(olderThanDays: days)
            case "log": removed = store.cleanMitthuLog(olderThanDays: days)
            default: return ("400 Bad Request", ct, Api.json(["error": "what?"]), [:])
            }
            store.compact()
            return ("200 OK", ct, Api.json(["ok": true, "removed": removed, "before": before, "after": store.dbSizeBytes()]), [:])

        case ("POST", "/api/quit"):
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { NSApp.terminate(nil) }
            return ("200 OK", ct, Api.json(["ok": true]), [:])

        case ("GET", "/api/mitthu/notes"):
            // What Mitthu actually showed you: messages, reminders, finds, rounds, recaps.
            let rows = store.db.query("""
                SELECT ts, kind, title, said, fact_id FROM mitthu_log
                WHERE said != '' AND kind IN ('said','reminder','smart','review','new','round','recap','question')
                ORDER BY ts DESC LIMIT 40
                """)
            return ("200 OK", ct, Api.json(["rows": rows]), [:])

        case ("GET", "/api/mitthu/asks"):
            let limit = min(500, Int(req.query["limit"] ?? "") ?? 20)
            let rows = store.db.query("SELECT ts, title, said, error, ms, provider, decision, fact_id FROM mitthu_log WHERE kind = 'ask' ORDER BY ts DESC LIMIT ?", [limit])
                .map { r -> [String: Any] in
                    var r = r
                    let d = AIStory.parse(r["decision"] as? String ?? "") ?? [:]
                    var links = d["links"] as? [[String: Any]] ?? []
                    // Older questions saved only an id: look it up now.
                    if links.isEmpty, let fid = r["fact_id"] as? Int, fid > 0,
                       let f = store.db.query("SELECT title, url, source FROM facts WHERE id = ?", [fid]).first {
                        links = [["id": fid, "title": MitthuBrain.shared.shortTitle(Int64(fid), f.str("title")),
                                  "url": ReminderScheduler.bestLink(f.str("url"), title: f.str("title"), store: store),
                                  "from": ReminderScheduler.splitSource(f.str("source")).app]]
                    }
                    r["links"] = links
                    r.removeValue(forKey: "decision")
                    return r
                }
            return ("200 OK", ct, Api.json(["rows": rows]), [:])

        case ("GET", "/api/mitthu/days"):
            // Hourly notes for one day (default today), plus which days have any.
            let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
            let day = req.query["day"].flatMap { f.date(from: $0) != nil ? $0 : nil } ?? f.string(from: Date())
            let days = store.db.query("SELECT date(start_ts,'unixepoch','localtime') AS d, COUNT(*) AS n FROM mitthu_notes GROUP BY d ORDER BY d DESC LIMIT 60")
            let context = (try? String(contentsOf: MitthuBrain.contextURL, encoding: .utf8)) ?? ""
            MitthuBrain.shared.writeRollups()
            let week = (try? String(contentsOf: MitthuBrain.weekURL, encoding: .utf8)) ?? ""
            let month = (try? String(contentsOf: MitthuBrain.monthURL, encoding: .utf8)) ?? ""
            return ("200 OK", ct, Api.json(["day": day, "notes": MitthuBrain.shared.notesFor(day: day), "days": days,
                                            "until": MitthuBrain.shared.notesUntil, "context": context, "week": week, "month": month,
                                            "weekPath": MitthuBrain.weekURL.path, "monthPath": MitthuBrain.monthURL.path,
                                            "contextPath": MitthuBrain.contextURL.path]), [:])

        case ("GET", "/api/mitthu/gemini"):
            return ("200 OK", ct, Api.json(GeminiCLI.status()), [:])

        case ("GET", "/api/mitthu/claude"):
            return ("200 OK", ct, Api.json(ClaudeCode.status(path: MitthuBrain.shared.settings.claudePath)), [:])

        case ("POST", "/api/mitthu"):
            let body = parseBody(req)
            let b = MitthuBrain.shared
            switch body["action"] as? String ?? "" {
            case "save":
                guard let raw = body["settings"],
                      let data = try? JSONSerialization.data(withJSONObject: raw),
                      let str = String(data: data, encoding: .utf8) else {
                    return ("400 Bad Request", ct, Api.json(["error": "settings missing"]), [:])
                }
                let before = b.settings
                b.save(MitthuSettings.load(str))
                let moved = before.position != b.settings.position
                DispatchQueue.main.async { if moved { Mitthu.shared.resetPlace() } else { Mitthu.shared.apply() } }
                return ("200 OK", ct, Api.json(["ok": true]), [:])
            case "test":
                let note = b.sample(body["id"] as? String)
                DispatchQueue.main.async { Mitthu.shared.say(note) }
                return ("200 OK", ct, Api.json(["ok": true, "text": note.text, "onDesktop": Mitthu.shared.isOnDesktop]), [:])
            case "snooze": b.snooze()
            case "mute": b.muteToday()
            case "resume": b.resume()
            case "clear_log": b.clearLog()
            case "unnoise":
                if let id = (body["fact_id"] as? Int).map(Int64.init) ?? (body["fact_id"] as? Double).map({ Int64($0) }) { b.unNoise(id) }
            case "ask_priority":
                var c = b.settings; c.askedPriority = false; b.save(c)
                DispatchQueue.main.async { Mitthu.shared.askPriorityIfNeeded() }
            case "titles":
                let n = b.shortenTitles()
                let rows = MitthuBrain.shared.store?.db.query("SELECT t.fact_id, f.title AS orig, t.short FROM mitthu_titles t JOIN facts f ON f.id = t.fact_id ORDER BY t.ts DESC LIMIT 30") ?? []
                return ("200 OK", ct, Api.json(["ok": true, "saved": n, "titles": rows]), [:])
            case "ask":
                let r = b.askAnything(body["question"] as? String ?? "")
                return ("200 OK", ct, Api.json(["ok": r.error == nil, "greeting": r.greeting, "answer": r.answer, "error": r.error ?? "",
                                                "items": r.items.map { ["id": $0.id, "title": $0.title, "url": $0.url] }]), [:])
            case "prepare":
                let n = b.prepareLines()
                return ("200 OK", ct, Api.json(["ok": true, "saved": n]), [:])
            case "round":
                DispatchQueue.main.async { Mitthu.shared.startRound() }
                return ("200 OK", ct, Api.json(["ok": true]), [:])
            case "newcheck":
                let notes = b.newInBrain()
                DispatchQueue.main.async { notes.forEach { Mitthu.shared.say($0) } }
                return ("200 OK", ct, Api.json(["ok": true, "said": notes.map { $0.text }]), [:])
            case "recap":
                let kind = (body["kind"] as? String) == "month" ? "month" : "week"
                let note = b.recap(kind: kind, date: Story.isoToday())
                if let n = note { DispatchQueue.main.async { Mitthu.shared.say(n) } }
                return ("200 OK", ct, Api.json(["ok": note != nil, "text": note?.text ?? ""]), [:])
            case "followup":
                let id = (body["id"] as? Int).map(Int64.init)
                var ok = false
                DispatchQueue.main.sync { ok = Mitthu.shared.followUp(id) }
                return ("200 OK", ct, Api.json(["ok": ok, "error": ok ? "" : "No open deadline to follow up on."]), [:])
            case "question":
                let id = body["id"] as? String
                DispatchQueue.main.async { Mitthu.shared.ask(id) }
            case "forget":
                if let id = (body["id"] as? Int).map(Int64.init) ?? (body["id"] as? Double).map({ Int64($0) }) { b.forget(id) }
            case "pulse":
                guard let n = b.pulseDue(force: true) else {
                    return ("200 OK", ct, Api.json(["ok": false, "error": "Not enough tracked today yet for an update."]), [:])
                }
                DispatchQueue.main.async { Mitthu.shared.say(n) }
                return ("200 OK", ct, Api.json(["ok": true, "said": b.named(n.text)]), [:])
            case "pulseprep":
                let n = b.preparePulse()
                return ("200 OK", ct, Api.json(["ok": true, "saved": n]), [:])
            case "nag":
                guard let n = b.nagDue(force: true) else {
                    return ("200 OK", ct, Api.json(["ok": false, "error": "Nothing urgent right now — no deadline or bill due in the next 3 days."]), [:])
                }
                DispatchQueue.main.async { Mitthu.shared.say(n) }
                return ("200 OK", ct, Api.json(["ok": true, "said": b.named(n.text)]), [:])
            case "notes":
                let r = b.runNotes(manual: true)
                if let n = r.note { DispatchQueue.main.async { Mitthu.shared.say(n) } }
                return ("200 OK", ct, Api.json(["ok": r.error == nil, "error": r.error ?? "", "cards": r.cards, "until": b.notesUntil,
                                                    "told": r.note?.id == "insight" ? r.note!.text : ""]), [:])
            case "scan":
                let r = b.runScan()
                if let n = r.note { DispatchQueue.main.async { Mitthu.shared.say(n) } }
                return ("200 OK", ct, Api.json(["ok": r.error == nil, "error": r.error ?? "", "sent": r.sent, "added": r.added]), [:])
            case "home":
                DispatchQueue.main.async { Mitthu.shared.resetPlace() }
            case "smart":
                // "Ask now": one smart check regardless of schedule.
                let snap = b.snapshot()
                let digest = b.digest(snap)
                let (note, r) = b.runSmart(digest: digest, sum: "manual-\(Date().timeIntervalSince1970)", snapshot: snap, manual: true)
                guard r.answer != nil else { return ("200 OK", ct, Api.json(["ok": false, "error": r.error ?? "No answer."]), [:]) }
                if let n = note { DispatchQueue.main.async { Mitthu.shared.say(n) } }
                return ("200 OK", ct, Api.json(["ok": true, "said": note?.text ?? "",
                                                "quiet": note == nil, "pick": b.smartPick, "digest": digest]), [:])
            default:
                return ("400 Bad Request", ct, Api.json(["error": "unknown action"]), [:])
            }
            return ("200 OK", ct, Api.json(["ok": true]), [:])

        case ("POST", "/api/ai/test"):
            return ("200 OK", ct, Api.json(AIStory.test()), [:])

        case ("GET", "/api/story"):
            // The day told as activities, focus blocks and plain conclusions.
            let date = req.query["date"] ?? today()
            let period = req.query["period"] ?? "day"
            if period == "week" || period == "month" {
                return ("200 OK", ct, Api.json(Story.period(store: store, date: date, kind: period)), [:])
            }
            return ("200 OK", ct, Api.json(Story.build(store: store, date: date)), [:])

        case ("GET", "/api/overview"):
            let date = req.query["date"] ?? today()
            let stats = store.statsForDate(date)
            let focus = store.focusStatsForDate(date)
            let obj: [String: Any] = [
                "date": date,
                "active_secs": stats.active,
                "idle_secs": stats.idle,
                "focus_secs": focus.focus,
                "multitask_secs": focus.multitask,
                "event_count": store.eventCountForDate(date),
                "sessions": store.sessionsForDate(date),
                "top_apps": store.appStatsForDate(date),
                "categories": store.categoryStatsForDate(date)
            ]
            return ("200 OK", ct, Api.json(obj), [:])

        case ("GET", "/api/rules"):
            return ("200 OK", ct, Api.json(["rules": store.allRules(),
                                            "categories": Store.categories]), [:])

        case ("POST", "/api/rules"):
            let body = parseBody(req)
            let category = (body["category"] as? String ?? "").trimmingCharacters(in: .whitespaces)
            let app = (body["app"] as? String ?? "").trimmingCharacters(in: .whitespaces)
            let pattern = (body["title_pattern"] as? String ?? "").trimmingCharacters(in: .whitespaces)
            guard !category.isEmpty, !(app.isEmpty && pattern.isEmpty) else {
                return ("400 Bad Request", ct, Api.json(["error": "need category and app or title_pattern"]), [:])
            }
            // Forward-only unless the user ticked "also apply to past activity";
            // `retagged` is how many recorded events that opt-in actually moved.
            let backfill = body["backfill"] as? Bool ?? false
            let retagged = store.addRule(app: app, titlePattern: pattern,
                                         category: category, backfill: backfill)
            return ("200 OK", ct, Api.json(["ok": true, "retagged": retagged,
                                            "rules": store.allRules()]), [:])

        case ("POST", "/api/rules/delete"):
            let body = parseBody(req)
            guard let id = body["id"] as? Int else {
                return ("400 Bad Request", ct, Api.json(["error": "missing id"]), [:])
            }
            store.deleteRule(id: id)
            return ("200 OK", ct, Api.json(["ok": true, "rules": store.allRules()]), [:])

        case ("POST", "/api/categorize"):
            let body = parseBody(req)
            let title = (body["title"] as? String ?? "").trimmingCharacters(in: .whitespaces)
            let category = (body["category"] as? String ?? "").trimmingCharacters(in: .whitespaces)
            let app = (body["app"] as? String ?? "").trimmingCharacters(in: .whitespaces)
            guard !title.isEmpty, !category.isEmpty else {
                return ("400 Bad Request", ct, Api.json(["error": "need title and category"]), [:])
            }
            // The dashboard sends the row's own span along with the title. A
            // timeline row is a merged session — every tab visited in that app,
            // plus the stretches macOS reports with no title at all — and
            // tapping its chip is a statement about all of it, not just about
            // whichever tab happened to hold the screen longest.
            // The dashboard always sends the span; without one there is nothing
            // on screen being pointed at, so the tap only teaches the title
            // going forward and no recorded minutes move.
            let from = (body["from"] as? Double) ?? (body["from"] as? Int).map { Double($0) }
            let to = (body["to"] as? Double) ?? (body["to"] as? Int).map { Double($0) }
            if let f = from, let t = to, t > f {
                store.categorizeSession(app: app, title: title, category: category, from: f, to: t)
            } else {
                store.categorizeTitle(app: app, title: title, category: category)
            }
            return ("200 OK", ct, Api.json(["ok": true]), [:])

        case ("GET", "/api/report"):
            let days = min(max(req.query["days"].flatMap(Int.init) ?? 7, 1), 366)
            return ("200 OK", ct, Api.json(store.report(days: days)), [:])

        case ("GET", "/api/search"):
            let q = req.query["q"] ?? ""
            guard !q.isEmpty else {
                return ("400 Bad Request", ct, Api.json(["error": "missing q"]), [:])
            }
            let from = req.query["from"].flatMap(Double.init)
            let to = req.query["to"].flatMap(Double.init)
            let limit = req.query["limit"].flatMap(Int.init) ?? 20
            let results = store.search(query: q, from: from, to: to, limit: min(limit, 50))
            return ("200 OK", ct, Api.json(["query": q, "results": results]), [:])

        case ("GET", "/api/history"):
            // Calendar/history feed: watch events, revision outcomes, deadlines.
            let now = Date().timeIntervalSince1970
            let from = req.query["from"].flatMap(Double.init) ?? (now - 90 * 86400)
            let to = req.query["to"].flatMap(Double.init) ?? (now + 60 * 86400)
            guard to > from, to - from <= 400 * 86400 else {
                return ("400 Bad Request", ct, Api.json(["error": "bad range"]), [:])
            }
            // Every item links to where it came from (not back to this dashboard),
            // and Mitthu's steps ride along, each linked to its item.
            let items = store.history(from: from, to: to).map { it -> [String: Any] in
                var it = it
                var url = it["url"] as? String ?? ""
                if url.isEmpty, let fid = it["fact_id"] as? Int {
                    url = store.db.query("SELECT url FROM facts WHERE id = ?", [fid]).first?.str("url") ?? ""
                }
                it["url"] = ReminderScheduler.bestLink(url, title: it["title"] as? String ?? "", store: store)
                if let n = it["note"] as? String { it["note"] = n.replacingOccurrences(of: "from from ", with: "from ") }
                return it
            }
            let steps = MitthuBrain.shared.historySteps(from: from, to: to).map { st -> [String: Any] in
                var st = st
                st["url"] = ReminderScheduler.bestLink(st["url"] as? String ?? "", title: st["item"] as? String ?? "", store: store)
                return st
            }
            return ("200 OK", ct, Api.json(["from": from, "to": to, "items": items, "mitthu": steps]), [:])

        case ("GET", "/api/calendar.ics"):
            // iCalendar feed of the upcoming schedule, for Google/Apple/Outlook.
            let ics = CalendarExport.ics(store: store)
            return ("200 OK", "text/calendar; charset=utf-8", Data(ics.utf8),
                    ["Content-Disposition": "attachment; filename=\"mitthuai-revisions.ics\""])

        case ("GET", "/api/brain"):
            let obj: [String: Any] = [
                // The link that opens the item itself: one read off a Gmail
                // list (the inbox, a search you ran) becomes a search for it.
                "facts": store.openFacts().map { f -> [String: Any] in
                    var f = f
                    if let u = f["url"] as? String, u.contains("mail.google.com") {
                        f["url"] = ReminderScheduler.bestLink(u, title: f["title"] as? String ?? "", store: store)
                    }
                    return f
                },
                "reminders": store.upcomingReminders(),
                "important": store.importantToday()
            ]
            return ("200 OK", ct, Api.json(obj), [:])

        case ("GET", "/api/digest"):
            let date = req.query["date"] ?? today()
            return ("200 OK", ct, Api.json(["date": date, "text": Digest.forDate(date, store: store)]), [:])

        case ("POST", "/api/fact"):
            let body = parseBody(req)
            let action = body["action"] as? String ?? ""
            switch action {
            case "create":
                let title = body["title"] as? String ?? ""
                guard !title.isEmpty else {
                    return ("400 Bad Request", ct, Api.json(["error": "missing title"]), [:])
                }
                let due = (body["due_ts"] as? Double) ?? (body["due_ts"] as? Int).map { Double($0) }
                let kind = body["kind"] as? String ?? "note"
                let id = store.addFact(kind: kind, title: title,
                                       detail: body["detail"] as? String ?? "",
                                       dueTs: due, source: "dashboard",
                                       note: body["note"] as? String ?? "")
                return ("200 OK", ct, Api.json(["ok": true, "id": id ?? -1]), [:])
            case "complete", "dismiss":
                guard let id = body["id"] as? Int else {
                    return ("400 Bad Request", ct, Api.json(["error": "missing id"]), [:])
                }
                if action == "complete" {
                    store.setFactStatus(id: Int64(id), status: "done")
                    return ("200 OK", ct, Api.json(["ok": true]), [:])
                }
                let more = store.dropWithMail(id: Int64(id))
                return ("200 OK", ct, Api.json(["ok": true, "sameMail": more]), [:])
            case "dismiss_many":
                // Brain → Remove: the top 10 / 20 / all items shown.
                let ids = (body["ids"] as? [Any] ?? []).compactMap { ($0 as? Int) ?? ($0 as? Double).map { Int($0) } }
                for id in ids.prefix(2000) { store.setFactStatus(id: Int64(id), status: "dismissed") }
                return ("200 OK", ct, Api.json(["ok": true, "removed": ids.count]), [:])
            case "revise":
                guard let id = body["id"] as? Int else {
                    return ("400 Bad Request", ct, Api.json(["error": "missing id"]), [:])
                }
                store.addRevisionLadder(factId: Int64(id))
                return ("200 OK", ct, Api.json(["ok": true]), [:])
            case "model_fix":
                // Hand this one item to the on-device model to re-read.
                guard let id = body["id"] as? Int else {
                    return ("400 Bad Request", ct, Api.json(["error": "missing id"]), [:])
                }
                guard Config.shared.modelAssist, ModelAssist.isAvailable else {
                    return ("200 OK", ct, Api.json(["ok": false, "error": "on-device model is off or unavailable: \(ModelAssist.status)"]), [:])
                }
                guard let line = store.factDetail(id: Int64(id)), !line.isEmpty else {
                    return ("200 OK", ct, Api.json(["ok": false, "error": "no source text stored for this item"]), [:])
                }
                ModelAssist.refine(factId: Int64(id), line: line, store: store)
                return ("200 OK", ct, Api.json(["ok": true, "queued": true]), [:])
            case "due":
                // Correcting a date the extractor got wrong; null clears it.
                guard let id = body["id"] as? Int else {
                    return ("400 Bad Request", ct, Api.json(["error": "missing id"]), [:])
                }
                let due = (body["due_ts"] as? Double) ?? (body["due_ts"] as? Int).map { Double($0) }
                store.setFactDue(id: Int64(id), dueTs: due)
                return ("200 OK", ct, Api.json(["ok": true]), [:])
            case "note":
                // Your own subtitle for the item — "" clears it.
                guard let id = body["id"] as? Int else {
                    return ("400 Bad Request", ct, Api.json(["error": "missing id"]), [:])
                }
                store.setFactNote(id: Int64(id), note: body["note"] as? String ?? "")
                return ("200 OK", ct, Api.json(["ok": true]), [:])
            case "reminder_done":
                // Mark one revision step as actually completed (History tab).
                guard let id = body["id"] as? Int else {
                    return ("400 Bad Request", ct, Api.json(["error": "missing id"]), [:])
                }
                store.markReminderDone(id: Int64(id))
                return ("200 OK", ct, Api.json(["ok": true]), [:])
            default:
                return ("400 Bad Request", ct, Api.json(["error": "unknown action"]), [:])
            }

        case ("POST", "/api/settings"):
            let body = parseBody(req)
            if let v = body["paused"] as? Bool { Config.shared.paused = v }
            if let v = body["capture_text"] as? Bool { Config.shared.captureText = v }
            if let v = body["capture_urls"] as? Bool { Config.shared.captureURLs = v }
            if let v = body["auto_revise"] as? Bool { Config.shared.autoRevise = v }
            if let v = body["turbo_embeddings"] as? Bool { Config.shared.turboEmbeddings = v }
            // Registration can be refused, so store what macOS actually did.
            if let v = body["launch_at_login"] as? Bool {
                Config.shared.launchAtLogin = LoginItem.setEnabled(v)
            }
            if let v = body["excluded_apps"] as? [String] {
                Config.shared.excludedApps = Set(v.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty })
            }
            if let v = body["video_sources"] as? [String] {
                Config.shared.videoSources = v.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            }
            if let v = body["date_order"] as? String, let o = DateParse.Order(rawValue: v) {
                Config.shared.dateOrder = o
            }
            if let v = body["model_assist"] as? Bool { Config.shared.modelAssist = v }
            if let v = body["ai_enabled"] as? Bool { Config.shared.aiEnabled = v }
            let c = Config.shared
            if let v = body["dl_enabled"] as? Bool { c.dlEnabled = v }
            if let v = body["dl_mail"] as? Bool { c.dlMail = v }
            if let v = body["dl_web"] as? Bool { c.dlWeb = v }
            if let v = body["dl_chats"] as? Bool { c.dlChats = v }
            if let v = body["dl_other"] as? Bool { c.dlOtherApps = v }
            if let v = body["dl_spoken"] as? Bool { c.dlSpoken = v }
            if let v = body["dl_hourly_cap"] as? Int { c.dlHourlyCap = max(0, min(v, 100)) }
            if let v = body["dl_ignore"] as? [String] { c.dlIgnore = v.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty } }
            var timingChanged = false
            if let v = body["remind_day_before"] as? Bool, v != c.remindDayBefore { c.remindDayBefore = v; timingChanged = true }
            if let v = body["remind_on_day"] as? String, ["at", "1h", "3h", "off"].contains(v), v != c.remindOnDay { c.remindOnDay = v; timingChanged = true }
            if let v = body["min_lead_hours"] as? Double { c.minLeadHours = max(0, min(v, 48)) }
            if let v = body["quiet_hours"] as? Bool { c.quietHours = v }
            if let v = body["quiet_start"] as? Int, (0...23).contains(v) { c.quietStart = v }
            if let v = body["quiet_end"] as? Int, (0...23).contains(v) { c.quietEnd = v }
            if let v = body["revision_enabled"] as? Bool { c.revisionEnabled = v }
            if let v = body["revision_days"] as? String { let d = Config.parseDays(v); if !d.isEmpty { c.revisionDays = d } }
            if timingChanged { store.rescheduleDeadlineNudges() }
            if let v = body["ai_base_url"] as? String { Config.shared.aiBaseURL = v.trimmingCharacters(in: .whitespaces) }
            if let v = body["ai_model"] as? String { Config.shared.aiModel = v.trimmingCharacters(in: .whitespaces) }
            if let v = body["ai_provider"] as? String, ["api", "claude", "gemini"].contains(v) { Config.shared.aiProvider = v }
            if let v = body["ai_gemini_model"] as? String { Config.shared.aiGeminiModel = String(v.prefix(60)) }
            if let v = body["ai_claude_model"] as? String, ["haiku", "sonnet", "opus"].contains(v) { Config.shared.aiClaudeModel = v }
            if let k = body["ai_api_key"] as? String {
                Keychain.set("ai_api_key", k.trimmingCharacters(in: .whitespaces))
            }
            // OpenAI key is sensitive → Keychain, never the DB. "" clears it.
            if let k = body["openai_api_key"] as? String {
                Keychain.set("openai_api_key", k.trimmingCharacters(in: .whitespaces))
            }
            Config.shared.save()
            return ("200 OK", ct, Api.json(["ok": true]), [:])

        case ("POST", "/api/account/connect"):
            // Opens the browser to mitthuai.com sign-in and polls for the token.
            AccountPairing.shared.begin()
            return ("200 OK", ct, Api.json(["ok": true, "pairing_url": Config.shared.pairingURL]), [:])

        case ("POST", "/api/account/disconnect"):
            AccountPairing.shared.signOut()
            return ("200 OK", ct, Api.json(["ok": true]), [:])

        case ("POST", "/api/purge"):
            let body = parseBody(req)
            guard let from = body["from"] as? Double, let to = body["to"] as? Double else {
                return ("400 Bad Request", ct, Api.json(["error": "need from/to unix seconds"]), [:])
            }
            let n = store.purge(from: from, to: to)
            return ("200 OK", ct, Api.json(["ok": true, "chunks_deleted": n]), [:])

        default:
            return ("404 Not Found", ct, Api.json(["error": "not found"]), [:])
        }
    }
}
