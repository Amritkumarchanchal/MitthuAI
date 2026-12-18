import Foundation

/// Optional AI read of a day, week or month, through any OpenAI-compatible
/// server: OpenAI itself, OpenRouter, Groq, or a local one (Ollama, LM Studio,
/// llama.cpp) that costs nothing.
///
/// Built to spend as little as possible:
///   • Only when you press the button — never in the background.
///   • The model never sees raw capture: only a short digest the Story page
///     already computed (totals, the top activities, the facts). About 400
///     tokens in, at most ~250 out.
///   • Answers are kept in the database. A finished day or past week/month is
///     asked once, ever. Today (or this week/month) is asked again only after
///     the numbers have really moved, and not more than every 30 minutes.
enum AIStory {

    struct Settings {
        var enabled: Bool, baseURL: String, model: String, key: String?
    }

    static func settings() -> Settings {
        let c = Config.shared
        return Settings(enabled: c.aiEnabled, baseURL: c.aiBaseURL, model: c.aiModel,
                        key: Keychain.get("ai_api_key"))
    }

    static var usesClaude: Bool { Config.shared.aiProvider == "claude" }
    static var usesGemini: Bool { Config.shared.aiProvider == "gemini" }

    static var isReady: Bool {
        let s = settings()
        if usesClaude { return s.enabled && ClaudeCode.find("") != nil }
        if usesGemini { return s.enabled && GeminiCLI.find() != nil }
        return s.enabled && !s.baseURL.isEmpty && !s.model.isEmpty
    }

    /// The one AI everything uses, by name (Settings → General → AI).
    static var providerName: String {
        usesClaude ? "Claude \(Config.shared.aiClaudeModel) · your subscription"
            : usesGemini ? "\(Config.shared.aiGeminiModel.isEmpty ? "Gemini" : Config.shared.aiGeminiModel) · your Google account"
            : "\(Config.shared.aiModel) · \(URL(string: Config.shared.aiBaseURL)?.host ?? "AI")"
    }

    // MARK: - The digest

    /// Everything the model is told, as compact plain text.
    static func digest(_ data: [String: Any], period: String) -> String {
        func mins(_ v: Any?) -> Int { Int(((v as? Double) ?? 0) / 60) }
        func clip(_ s: String, _ n: Int = 60) -> String { s.count > n ? String(s.prefix(n)) + "…" : s }
        var out: [String] = []
        let kinds = (data["kinds"] as? [[String: Any]] ?? []).filter { mins($0["secs"]) > 0 }
        let kindLine = kinds.map { "\($0["label"] as? String ?? "?") \(mins($0["secs"]))m" }.joined(separator: ", ")
        if period == "day" {
            out.append("Day: \(data["date"] as? String ?? "")")
            out.append("Summary: \(data["summary"] as? String ?? "")")
            out.append("Time by kind: \(kindLine)")
            out.append("Top activities (what · kind · minutes · visits):")
            for a in (data["activities"] as? [[String: Any]] ?? []).prefix(12) where mins(a["secs"]) >= 2 {
                out.append("- \(clip(a["label"] as? String ?? "")) · \(a["kind"] as? String ?? "") · \(mins(a["secs"])) · \(a["visits"] as? Int ?? 1)")
            }
            let ins = (data["insights"] as? [[String: Any]] ?? []).compactMap { $0["text"] as? String }
            if !ins.isEmpty { out.append("Facts already shown: " + ins.prefix(5).joined(separator: " | ")) }
        } else {
            out.append("\(period.capitalized): \(data["title"] as? String ?? ""), \(data["active_days"] as? Int ?? 0) active days")
            out.append("Time by kind: \(kindLine)")
            let cards = (data["cards"] as? [[String: Any]] ?? []).map { c -> String in
                var s = "\(c["label"] as? String ?? "") \(c["value"] as? String ?? "")"
                if let d = c["delta"] as? Double { s += " (\(d >= 0 ? "+" : "")\(Int(d * 100))% vs previous)" }
                return s
            }
            out.append("Numbers: " + cards.joined(separator: "; "))
            out.append("Top activities (what · kind · minutes · days):")
            for t in (data["top"] as? [[String: Any]] ?? []).prefix(8) {
                out.append("- \(clip(t["label"] as? String ?? "")) · \(t["kind"] as? String ?? "") · \(mins(t["secs"])) · \(t["days"] as? Int ?? 0)")
            }
            let days = (data["days"] as? [[String: Any]] ?? []).filter { ($0["future"] as? Bool) != true }
            out.append("Per day, study/total minutes: " + days.map {
                let k = $0["kinds"] as? [String: Double] ?? [:]
                return "\(String(($0["date"] as? String ?? "").suffix(2))):\(Int((k["study"] ?? 0) / 60))/\(mins($0["active"]))"
            }.joined(separator: " "))
            let facts = (data["facts"] as? [[String: Any]] ?? []).compactMap { $0["text"] as? String }
            if !facts.isEmpty { out.append("Facts already shown: " + facts.joined(separator: " | ")) }
        }
        return out.joined(separator: "\n")
    }

    static let system = """
    You read a student's computer-activity summary and give sharp, honest insights. \
    The data comes from window titles, so be careful: say what the numbers show, \
    never invent activities. Don't repeat the facts already shown — add what they miss: \
    patterns, causes, trade-offs, one concrete next step. \
    Reply with JSON only: {"headline": "max 10 words", \
    "insights": [{"icon": "one emoji", "text": "max 18 words"}], "next": "one concrete step, max 16 words"}. \
    2 to 4 insights. Plain words, no fluff, no praise padding.
    """

    /// The Story page's read: written like a friend who looked at your day,
    /// shaped by what you're working towards (an exam, a deadline, work).
    static func storySystem(period: String, past: Bool = false) -> String {
        let b = MitthuBrain.shared
        let span = period == "day" ? "day" : period == "week" ? "week" : "month"
        let aim = b.priority == "study"
            ? "They're preparing for exams and studying: judge the \(span) by how it moved their preparation — enough focused study, the right topics for what's coming, revision, and what pulled them away."
            : b.priority == "work"
            ? "They're focused on work: judge the \(span) by progress on their deliverables and deadlines — deep work done, what's slipping, and what pulled them away."
            : "They balance study and work: judge the \(span) by progress on both — what moved forward, what's slipping, and what pulled them away."
        return """
        You are \(b.settings.petName), their friend on their Mac, looking at how they spent their \(span) and telling them what you see — like a friend reading their data out to them. Talk to them as "you"\(b.hasName ? " (their name is \(b.settings.name); use it once at most)" : "").
        \(b.voiceRule(past: past))
        \(aim)
        Use what they're working towards (below: their goal, exams and deadlines coming up, what they told you) to say what this \(span) means for it — e.g. how many days are left and whether this pace is enough.
        Write insights, not statistics: what it means and why it matters. Use a number only when it makes the point (one per point at most, rounded: "about 2 hours", "under 10 minutes").
        Simple everyday words. No jargon or app terms (never "visits", "hops", "runs", "inside Other", "kind", "tracked", "segments"). Name things the way a person would ("your StudyWell script", "music videos").
        Never invent: only what the data shows. Don't repeat the facts already shown.
        Length follows what's worth saying: a quiet or short \(span) → 1–2 short points; a full one → 3–5. Each point one or two clear sentences, max 30 words.
        Be kind and honest: name a real win if there is one, and the main thing to fix, without scolding.
        Reply with JSON only: {"headline": "max 9 words — a casual line as you'd say it to them (e.g. “Subah ka music mode on 🎧”), not a title or a metaphor", \
        "insights": [{"icon": "one emoji", "text": "…"}], "next": "one small, doable step for the next few hours or the next \(span), max 18 words"}.
        """
    }

    // MARK: - Asking, with a cache

    /// Returns the cached answer when it still fits, otherwise asks once.
    /// `force` re-asks even if cached (the "↻" button).
    static func explain(store: Store, data: [String: Any], period: String, date: String,
                        force: Bool) -> [String: Any] {
        guard isReady else { return ["error": "AI is off. Turn it on in Settings → AI insights."] }
        let s = settings()
        let text = digest(data, period: period) + "\n\n" + MitthuBrain.shared.storyContext(period: period)
        let key = "ai_story:\(period):\(periodKey(data, period: period, date: date))"
        let sum = checksum(text)
        let now = Date().timeIntervalSince1970
        let live = isLive(data, period: period, date: date)

        if !force, let raw = store.setting(key), let c = parse(raw) {
            let sameData = (c["sum"] as? String) == sum
            let age = now - ((c["at"] as? Double) ?? 0)
            // Finished spans never change; live ones are reused while the
            // numbers are the same or the answer is under 30 minutes old.
            if !live || sameData || age < 30 * 60 {
                var r = c; r["cached"] = true; return r
            }
        }

        let result = ask(s, user: text, maxTokens: 700, system: storySystem(period: period, past: !live))
        guard var answer = result.answer else { return ["error": result.error ?? "No answer."] }
        answer["at"] = now
        answer["sum"] = sum
        answer["model"] = s.model
        if let u = result.usage { answer["tokens"] = u }
        if let json = try? JSONSerialization.data(withJSONObject: answer),
           let str = String(data: json, encoding: .utf8) {
            store.setSetting(key, str)
        }
        answer["cached"] = false
        return answer
    }

    /// What's already saved for this span, so the page can show it without
    /// asking. Week and month answers are keyed by the span's first day.
    static func cached(store: Store, period: String, date: String) -> [String: Any] {
        var start = date
        if period != "day" {
            let cal = Calendar.current, d = Story.dateFrom(date)
            if period == "month" {
                start = Story.isoDay(cal.date(from: cal.dateComponents([.year, .month], from: d))!)
            } else {
                var c = Calendar(identifier: .gregorian); c.firstWeekday = 2
                start = Story.isoDay(c.dateInterval(of: .weekOfYear, for: d)!.start)
            }
        }
        let st = settings()
        var r: [String: Any] = ["ready": isReady,
                                "configured": !st.baseURL.isEmpty && !st.model.isEmpty,
                                "model": st.model]
        if let raw = store.setting("ai_story:\(period):\(start)"), let c = parse(raw) {
            r["answer"] = c
        }
        return r
    }

    private static func periodKey(_ data: [String: Any], period: String, date: String) -> String {
        period == "day" ? date : (data["start"] as? String ?? date)
    }

    private static func isLive(_ data: [String: Any], period: String, date: String) -> Bool {
        let today = Story.isoToday()
        if period == "day" { return date >= today }
        return (data["end"] as? String ?? today) >= today
    }

    private static func checksum(_ s: String) -> String {
        var h: UInt64 = 1469598103934665603          // FNV-1a
        for b in s.utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }
        return String(h, radix: 36)
    }

    static func parse(_ raw: String) -> [String: Any]? {
        guard let d = raw.data(using: .utf8) else { return nil }
        return (try? JSONSerialization.jsonObject(with: d)) as? [String: Any]
    }

    /// Servers (base URL + model) that refused `reasoning_effort`, so we stop
    /// sending it to them. Kept for this run of the app.
    private static var noReasoningParam = Set<String>()
    private static let paramLock = NSLock()

    /// One answer, through any server that speaks the OpenAI API at
    /// `<base>/chat/completions`.
    ///
    /// "Thinking" models (Gemma 4, Qwen 3, DeepSeek R1, o-series…) spend
    /// tokens reasoning before they answer, and with a small cap they run out
    /// before writing anything. So we ask them not to think
    /// (`reasoning_effort: none` — LM Studio and others honour it), and:
    ///   • a server that rejects the parameter is asked again without it;
    ///   • a model that thinks anyway and gets cut off gets one retry with
    ///     room to finish (the only case that costs more).
    static func ask(_ s: Settings, user: String, maxTokens: Int = 300,
                    system: String = AIStory.system,
                    parse: @escaping (String) -> [String: Any]? = AIStory.extractJSON,
                    session: AISession? = nil)
        -> (answer: [String: Any]?, usage: Int?, error: String?) {
        if usesClaude {
            let r = ClaudeCode.ask(system: system, prompt: user, model: Config.shared.aiClaudeModel, path: "", parse: parse, session: session)
            return (r.answer, nil, r.error)
        }
        if usesGemini {
            let r = GeminiCLI.ask(system: system, prompt: user, model: Config.shared.aiGeminiModel, parse: parse, session: session)
            return (r.answer, nil, r.error)
        }
        var base = s.baseURL.trimmingCharacters(in: .whitespaces)
        while base.hasSuffix("/") { base.removeLast() }
        if base.hasSuffix("/chat/completions") { base = String(base.dropLast("/chat/completions".count)) }
        guard let url = URL(string: base + "/chat/completions") else { return (nil, nil, "That base URL isn't valid.") }
        let serverKey = base + "|" + s.model

        paramLock.lock(); var sendEffort = !noReasoningParam.contains(serverKey); paramLock.unlock()
        var budget = maxTokens
        var used = 0
        var last = Reply()
        for _ in 0..<3 {
            last = once(url: url, s: s, user: user, maxTokens: budget, noThinking: sendEffort,
                        system: system, parse: parse)
            used += last.usage ?? 0
            if let a = last.answer { return (a, used > 0 ? used : nil, nil) }
            if last.rejectedEffort && sendEffort {
                sendEffort = false
                paramLock.lock(); noReasoningParam.insert(serverKey); paramLock.unlock()
                continue
            }
            if last.cutOffWhileThinking && budget < 1500 {
                budget = 1500
                continue
            }
            break
        }
        if last.error == nil {
            last.error = last.cutOffWhileThinking
                ? "The model used all its room thinking and never answered. Pick a model without “thinking”, or turn thinking off for it in LM Studio."
                : "The model didn't reply in the expected format. Try a larger model."
        }
        return (nil, used > 0 ? used : nil, last.error)
    }

    private struct Reply {
        var answer: [String: Any]? = nil
        var usage: Int? = nil
        var error: String? = nil
        var rejectedEffort = false
        var cutOffWhileThinking = false
    }

    private static func once(url: URL, s: Settings, user: String, maxTokens: Int, noThinking: Bool,
                             system: String, parse: @escaping (String) -> [String: Any]?) -> Reply {
        var req = URLRequest(url: url, timeoutInterval: 120)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let k = s.key, !k.isEmpty { req.setValue("Bearer \(k)", forHTTPHeaderField: "Authorization") }
        var body: [String: Any] = [
            "model": s.model,
            "temperature": 0.3,
            "max_tokens": maxTokens,
            "messages": [["role": "system", "content": system], ["role": "user", "content": user]]
        ]
        if noThinking { body["reasoning_effort"] = "none" }
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)

        let sem = DispatchSemaphore(value: 0)
        var out = Reply()
        URLSession.shared.dataTask(with: req) { data, resp, err in
            defer { sem.signal() }
            if let err = err { out.error = "Couldn't reach \(url.host ?? "the server"): \(err.localizedDescription)"; return }
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            guard let data = data,
                  let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
                out.error = "The server answered \(code) with something that isn't JSON."; return
            }
            if code >= 400 {
                let msg = ((obj["error"] as? [String: Any])?["message"] as? String) ?? (obj["error"] as? String) ?? "HTTP \(code)"
                out.error = "The server said: \(msg)"
                // e.g. "Unrecognized request argument: reasoning_effort",
                // "reasoning_effort is not supported with this model".
                if noThinking, code == 400 || code == 422, msg.lowercased().contains("reasoning") { out.rejectedEffort = true }
                return
            }
            let usage = obj["usage"] as? [String: Any]
            out.usage = usage?["total_tokens"] as? Int
            let choice = (obj["choices"] as? [[String: Any]])?.first
            let msg = choice?["message"] as? [String: Any]
            let content = msg?["content"] as? String ?? ""
            if let parsed = parse(content) { out.answer = parsed; return }
            let thought = ((usage?["completion_tokens_details"] as? [String: Any])?["reasoning_tokens"] as? Int ?? 0) > 0
                || !((msg?["reasoning_content"] as? String ?? msg?["reasoning"] as? String ?? "").isEmpty)
                || content.contains("<think>")
            out.cutOffWhileThinking = (choice?["finish_reason"] as? String) == "length" && thought
        }.resume()
        sem.wait()
        return out
    }

    /// Models wrap JSON in prose or ```json fences, and reasoning models put
    /// <think>…</think> first; take the outermost {...}.
    static func extractJSON(_ s: String) -> [String: Any]? {
        var t = s
        if let r = t.range(of: "</think>") { t = String(t[r.upperBound...]) }
        guard let a = t.firstIndex(of: "{"), let b = t.lastIndex(of: "}"), a < b else { return nil }
        guard let obj = parse(String(t[a...b])) else { return nil }
        var clean: [String: Any] = [:]
        if let h = obj["headline"] as? String { clean["headline"] = String(h.prefix(120)) }
        if let n = obj["next"] as? String { clean["next"] = String(n.prefix(200)) }
        let ins = (obj["insights"] as? [Any] ?? []).compactMap { i -> [String: String]? in
            if let d = i as? [String: Any], let text = d["text"] as? String {
                return ["icon": String((d["icon"] as? String ?? "•").prefix(4)), "text": String(text.prefix(240))]
            }
            if let text = i as? String { return ["icon": "•", "text": String(text.prefix(240))] }
            return nil
        }
        clean["insights"] = Array(ins.prefix(5))
        return clean["headline"] == nil && ins.isEmpty ? nil : clean
    }

    /// Settings → "Test": the smallest possible request.
    static func test() -> [String: Any] {
        let s = settings()
        guard !s.baseURL.isEmpty, !s.model.isEmpty else { return ["ok": false, "error": "Fill in the base URL and model first."] }
        let r = ask(s, user: "Day: test\nTime by kind: Studying 60m\nReply with the JSON.")
        if r.answer != nil { return ["ok": true, "tokens": r.usage ?? 0] }
        return ["ok": false, "error": r.error ?? "No answer."]
    }
}

/// One conversation the AI keeps going (Claude Code, Antigravity), so a
/// day's screen reads build on each other — like one coding session — instead
/// of starting cold each time. Empty id = start a new one.
final class AISession { var id = ""; var turns = 0 }
