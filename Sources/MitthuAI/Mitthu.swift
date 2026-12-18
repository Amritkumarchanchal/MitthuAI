import AppKit
import SwiftUI
import Combine
import Metal

// Mitthu on the desktop: the pet window, the message bubble beside it, and
// the card you get by clicking it. Ported from the StudyWell desktop buddy
// (Buddy.swift) — same glass panels, same click-to-open summary with its
// typing reveal — but it reads MitthuAI directly instead of polling a local
// web server, and it talks about your deadlines, revisions and study time.

private let mint = Color(red: 0.49, green: 1, blue: 0.79)

// MARK: - Testing: 👍/👎 and why

/// Where a message's feedback is at: no vote yet, voted (pick a reason or
/// write one), or saved.
struct FeedbackState { var vote = 0; var reason = ""; var saved = false; var id: Int64 = 0 }
final class FeedbackModel: ObservableObject { @Published var text = "" }

/// The two thumbs in a bubble's header (Testing on).
private struct Thumbs: View {
    let fb: FeedbackState
    let tap: (String) -> Void
    var body: some View {
        HStack(spacing: 4) {
            ForEach([(1, "👍", "up"), (-1, "👎", "down")], id: \.0) { t in
                Button(action: { tap("fb:" + t.2) }) {
                    Text(t.1).font(.system(size: 12.5)).padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Capsule().fill(fb.vote == t.0 ? mint.opacity(0.35) : Color.white.opacity(0.1)))
                        .opacity(fb.vote == 0 || fb.vote == t.0 ? 1 : 0.45)
                }.accessibilityLabel(t.0 > 0 ? "Like" : "Dislike")
            }
        }
    }
}

/// After a vote: ready-made reasons, or write your own.
private struct FeedbackRow: View {
    let fb: FeedbackState
    @ObservedObject var model: FeedbackModel
    let tap: (String) -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Rectangle().fill(Color.white.opacity(0.14)).frame(height: 1)
            if fb.saved {
                Text("✓ Saved for testing" + (fb.reason.isEmpty ? "" : " · \(fb.reason)") + " — thanks!")
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded)).foregroundColor(mint)
            } else {
                Text(fb.vote > 0 ? "What did you like?" : "What was wrong?")
                    .font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(.white.opacity(0.7))
                let reasons = fb.vote > 0 ? MitthuBrain.likeReasons : MitthuBrain.dislikeReasons
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(stride(from: 0, to: reasons.count, by: 3)), id: \.self) { i in
                        HStack(spacing: 6) {
                            ForEach(Array(reasons[i..<min(i + 3, reasons.count)]), id: \.self) { r in
                                Button(action: { tap("fb:why:" + r) }) {
                                    Text(r).fixedSize().padding(.horizontal, 9).padding(.vertical, 5)
                                        .background(Capsule().fill(mint.opacity(0.18)))
                                }.foregroundColor(mint)
                            }
                        }
                    }
                }.font(.system(size: 11.5, weight: .semibold, design: .rounded)).fixedSize()
                HStack(spacing: 6) {
                    TextField("Or write it, then Return", text: $model.text, onCommit: { tap("fb:write") })
                        .textFieldStyle(.plain).font(.system(size: 12.5, design: .rounded))
                        .padding(.horizontal, 9).padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.white.opacity(0.13)))
                    Button("Skip") { tap("fb:skip") }.font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.7))
                }
            }
        }
    }
}

// MARK: - The message bubble

private struct Bubble: View {
    let note: MitthuNote
    let petName: String
    let snooze: Int
    var fb: FeedbackState? = nil
    var fbModel = FeedbackModel()
    let tap: (String) -> Void
    private var hasSource: Bool { openLabel.hasPrefix("Open ") }
    /// Where a click goes, said plainly: the site or app it was seen in.
    private var openLabel: String {
        if let u = note.url, let host = URL(string: u)?.host {
            if host == "localhost" || host == "127.0.0.1" { return note.factId != nil ? "Show in Brain" : "Today" }
            return "Open " + String(host.replacingOccurrences(of: "www.", with: "").prefix(24))
        }
        if let a = note.app, !a.isEmpty { return "Open " + String(a.prefix(20)) }
        return note.factId != nil ? "Show in Brain" : "Today"
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 6) {
                Image(systemName: note.effect == "xp" || note.effect == "quest" ? "sparkles" : "bubble.left.fill").foregroundColor(mint)
                Text(note.label).tracking(1.1)
                Spacer()
                if let f = fb { Thumbs(fb: f, tap: tap) }
                Button(action: { tap("close") }) { Image(systemName: "xmark.circle.fill").font(.system(size: 16)) }
                    .accessibilityLabel("Dismiss").foregroundColor(.secondary)
            }.font(.system(size: 10, weight: .bold, design: .rounded))
            Text(note.text).font(.system(size: 14.5, weight: .semibold, design: .rounded))
                .fixedSize(horizontal: false, vertical: true).lineSpacing(2)
                .contentShape(Rectangle()).onTapGesture { if note.choices.isEmpty { tap("open") } }
            if !note.choices.isEmpty {
                // Rows: three short choices a row, fewer when they're longer.
                let longest = note.choices.map { $0.count }.max() ?? 0
                let per = longest > 13 ? 1 : longest > 8 ? 2 : 3
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(Array(stride(from: 0, to: note.choices.count, by: per)), id: \.self) { i in
                        HStack(spacing: 8) {
                            ForEach(Array(note.choices[i..<min(i + per, note.choices.count)]), id: \.self) { c in
                                Button(action: { tap("choice:" + c) }) {
                                    Text(c).fixedSize().padding(.horizontal, 12).padding(.vertical, 6)
                                        .background(Capsule().fill(mint.opacity(0.18)))
                                }.foregroundColor(mint)
                            }
                        }
                    }
                }.font(.system(size: 12, weight: .semibold, design: .rounded)).fixedSize()
            } else {
            HStack(spacing: 9) {
                Button(action: { tap("open") }) {
                    Text(openLabel).lineLimit(1).fixedSize().padding(.horizontal, 10).padding(.vertical, 6)
                        .background(Capsule().fill(mint.opacity(0.18)))
                }.foregroundColor(mint)
                if note.factId != nil && hasSource { Button("Brain") { tap("brain") } }
                if note.factId != nil { Button("Done") { tap("done") } }
                Button("Snooze \(snooze)m") { tap("snooze") }
                Button("Mute") { tap("mute") }
            }.font(.system(size: 11, weight: .semibold, design: .rounded)).fixedSize()
            }
            if let f = fb, f.vote != 0 { FeedbackRow(fb: f, model: fbModel, tap: tap) }
        }.buttonStyle(.plain).foregroundColor(.white)
            .frame(width: 290).padding(.leading, 30).padding(.trailing, 18).padding(.vertical, 15)
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .strokeBorder(LinearGradient(colors: [.white.opacity(0.58), .white.opacity(0.06), .white.opacity(0.24)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
                    .allowsHitTesting(false))
    }
}

// MARK: - A question with a reply box

final class AnswerModel: ObservableObject { @Published var text = "" }

private struct QuestionBubble: View {
    let note: MitthuNote
    @ObservedObject var model: AnswerModel
    var fb: FeedbackState? = nil
    var fbModel = FeedbackModel()
    let tap: (String) -> Void
    private var isCheck: Bool { (note.question ?? "").hasPrefix("confirm:") }
    private var isFollow: Bool { (note.question ?? "").hasPrefix("follow:") }
    private var isRewatch: Bool { (note.question ?? "").hasPrefix("rewatch:") }
    private var isVideo: Bool { (note.question ?? "").hasPrefix("video:") || isTag }
    private var isTag: Bool { (note.question ?? "").hasPrefix("tag:") }
    private var isRound: Bool { (note.question ?? "").hasPrefix("round:") }
    private var hasSource: Bool { note.url != nil || (note.app ?? "").isEmpty == false }
    private var example: String {
        if isCheck { return "or type the right date — e.g. “It's on 9 Dec at 10 am”" }
        if isFollow { return "or type: “done”, “not yet”, or a new date like “moved to 5 Jan”" }
        switch note.question ?? "" {
        case "exam": return "e.g. “Physics on 22 Dec at 10 am”"
        case "studyPlan": return "e.g. “Maths, 4 to 6 pm”"
        case "workPlan": return "e.g. “2–6 pm on the client report”"
        case "task": return "e.g. “Send the invoice by 5 pm”"
        default: return "e.g. “Pay the college fee by Friday”"
        }
    }
    private func pill(_ t: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(t).fixedSize().padding(.horizontal, 11).padding(.vertical, 6)
                .background(Capsule().fill(mint.opacity(0.2)))
        }.foregroundColor(mint)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "questionmark.bubble.fill").foregroundColor(mint)
                Text(note.label).tracking(1.1)
                Spacer()
                // Anything the bubble can't do (edit the title, look at the history): Brain.
                if note.factId != nil {
                    Button(action: { tap("brain") }) { Text("Brain ›") }.foregroundColor(.white.opacity(0.7))
                }
                if let f = fb { Thumbs(fb: f, tap: tap) }
                Button(action: { tap("later") }) { Image(systemName: "xmark.circle.fill").font(.system(size: 16)) }
                    .accessibilityLabel("Later").foregroundColor(.secondary)
            }.font(.system(size: 10, weight: .bold, design: .rounded))
            Text(note.text).font(.system(size: 14.5, weight: .semibold, design: .rounded))
                .fixedSize(horizontal: false, vertical: true)
            if !isRewatch && !isVideo && !isFollow && !isCheck && !isRound {
                TextField("Type your answer, then Return", text: $model.text, onCommit: { tap("send") })
                    .textFieldStyle(.plain).font(.system(size: 13.5, design: .rounded))
                    .padding(.horizontal, 10).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.white.opacity(0.13)))
                Text(example).font(.system(size: 11, design: .rounded)).foregroundColor(.white.opacity(0.55))
            }
            // Two short rows, so nothing is wider than the bubble: the main
            // choices first, the quieter ones under them.
            HStack(spacing: 8) {
                if isVideo {
                    ForEach([("study", "📚 Study"), ("work", "💼 Work"), ("fun", "🎬 Fun")], id: \.0) { c in
                        pill(c.1) { tap("cat:" + c.0) }
                    }
                } else if isRound {
                    pill("Done ✓") { tap("done") }
                    pill("Next ›") { tap("next") }
                } else if isFollow {
                    pill("Done ✓") { tap("done") }
                    pill("Not yet") { tap("notyet") }
                } else if isRewatch {
                    pill("Rewatch") { tap("source") }
                    pill("Done ✓") { tap("done") }
                } else if isCheck {
                    pill("Yes, right") { tap("yes") }
                    pill("Send") { tap("send") }
                } else {
                    pill("Send") { tap("send") }
                }
            }.font(.system(size: 12, weight: .semibold, design: .rounded)).fixedSize()
            HStack(spacing: 14) {
                if isVideo {
                    if isTag { Button("Leave it") { tap("cat:other") } }
                    else { Button("Later") { tap("later") }; Button("Don't ask this") { tap("stop") } }
                } else if isRound {
                    if hasSource { Button("See it") { tap("source") } }
                    Button("Stop") { tap("stop") }
                } else if isFollow {
                    Button("Not for me") { tap("notmine") }
                    if hasSource { Button("See it") { tap("source") } }
                    Button("Later") { tap("later") }
                } else if isRewatch {
                    Button("Skip") { tap("skip") }
                    Button("Later") { tap("later") }
                } else if isCheck {
                    if note.url != nil || note.app != nil { Button("See it") { tap("source") } }
                    Button("Not mine") { tap("notmine") }
                    Button("Later") { tap("later") }
                } else {
                    Button("Later") { tap("later") }
                    Button("Don't ask this") { tap("stop") }
                }
            }.font(.system(size: 11.5, weight: .semibold, design: .rounded)).foregroundColor(.white.opacity(0.75)).fixedSize()
            if isFollow || isCheck || isRound {
                HStack(spacing: 7) {
                    ForEach([("1", "Tomorrow"), ("3", "+3 days"), ("7", "Next week")], id: \.0) { c in
                        Button(action: { tap("date:" + c.0) }) {
                            Text(c.1).fixedSize().padding(.horizontal, 8).padding(.vertical, 4)
                                .background(Capsule().strokeBorder(Color.white.opacity(0.25)))
                        }
                    }
                    Button("Other ›") { tap("brain") }.foregroundColor(.white.opacity(0.7))
                }.font(.system(size: 11, weight: .medium, design: .rounded)).fixedSize()
            }
            if let f = fb, f.vote != 0 { FeedbackRow(fb: f, model: fbModel, tap: tap) }
        }.buttonStyle(.plain).foregroundColor(.white)
            .frame(width: 300).padding(.leading, 30).padding(.trailing, 18).padding(.vertical, 15)
    }
}

// MARK: - The click card ("Today")

struct GlanceRow: Equatable { let icon: String; let title: String; let tag: String; var factId: Int64? = nil; var opens = false }
struct GlanceBar: Equatable { let title: String; let dur: String; let share: Double }

struct Glance: Equatable {
    var progress: String, verb: String, held: Int, focus: String, chat: String
    var done: Int, total: Int, busy: Bool    // today's tasks: a busy day leads with the list
    var barsTitle: String
    var bars: [GlanceBar]
    var insight: String, insightTitle: String
    var plans: [GlanceRow]
    var due: [GlanceRow]
    var revise: [GlanceRow]
    var smart: String
    var important: [GlanceRow]
    var later: [GlanceRow]     // due after this week (up to 30 days): click opens the source
    var style: String, speed: String, seconds: Int
}

private struct GlanceCard: View {
    let data: Glance
    let close: () -> Void
    let open: () -> Void
    let tell: () -> Void
    let markDone: (Int64) -> Void
    let openSource: (Int64) -> Void
    let animate: Bool
    let height: CGFloat
    let start = Date()

    private var duration: Double {
        guard animate && data.style == "terminal" else { return 0 }
        return data.speed == "slow" ? 3.8 : (data.speed == "fast" ? 1.0 : 2.1)
    }
    private var rows: [GlanceRow] { data.plans + data.due + data.revise }
    // Same "hacker typing" reveal as StudyWell: the layout is fixed first and
    // each row types itself in, so nothing jumps.
    private func line(_ title: String, _ t: Double) -> Text {
        guard t < 1 else { return Text(verbatim: title) }
        guard t >= 0 else { return Text("") }
        let n = Int(t * Double(title.count))
        let glyphs = Array("01A9F7C4")
        let cursor = Text(verbatim: String(glyphs[n % glyphs.count]) + "▍").foregroundColor(mint)
        return Text(verbatim: String(title.prefix(n))) + cursor
    }
    private func row(_ item: GlanceRow, _ t: Double) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 9) {
            Text(item.icon).font(.system(size: 12))
            Text(verbatim: item.title).hidden().fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(line(item.title, t).accessibilityHidden(true), alignment: .topLeading)
                .accessibilityElement(children: .ignore).accessibilityLabel(item.title)
            Text(item.tag).font(.system(size: 11, weight: .semibold, design: .monospaced))
                .padding(.horizontal, 7).padding(.vertical, 3)
                .foregroundColor(mint).background(Capsule().fill(mint.opacity(0.12)))
                .opacity(t >= 1 ? 1 : 0)
        }.font(.system(size: 13, weight: .medium, design: data.style == "terminal" ? .monospaced : .rounded))
            .opacity(t >= 0 ? 1 : 0).padding(.vertical, 5)
            .contentShape(Rectangle())
            .onTapGesture { if let id = item.factId { item.opens ? openSource(id) : markDone(id) } }
    }
    private func section(_ title: String, _ items: [GlanceRow], offset: Int, _ t: Double) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).tracking(1.1).font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(mint).padding(.top, 6)
            ForEach(items.indices, id: \.self) { i in
                let k = Double(min(8, max(rows.count, 1)))
                row(items[i], (t - 0.14) / 0.85 * k - Double(min(offset + i, 7)))
            }
        }
    }
    @ViewBuilder private func barsView(_ n: Int, _ t: Double) -> some View {
        if !data.bars.isEmpty {
            VStack(alignment: .leading, spacing: 5) {
                Text(data.barsTitle).tracking(1.1).font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundColor(mint)
                ForEach(Array(data.bars.prefix(n).enumerated()), id: \.offset) { i, b in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(b.title).lineLimit(1).truncationMode(.tail)
                            Spacer()
                            Text(b.dur).monospacedDigit().foregroundColor(.white.opacity(0.75))
                        }.font(.system(size: 12, weight: .medium, design: .rounded))
                        GeometryReader { g in
                            Capsule().fill(Color.white.opacity(0.10))
                                .overlay(Capsule().fill(mint.opacity(0.85))
                                    .frame(width: max(4, g.size.width * CGFloat(b.share) * CGFloat(min(1, max(0, t * 1.6 - Double(i) * 0.12))))),
                                         alignment: .leading)
                        }.frame(height: 5)
                    }
                }
            }
        }
    }
    @ViewBuilder private func list(_ t: Double) -> some View {
        if rows.isEmpty && data.later.isEmpty {
            Label("Nothing due in the next 30 days", systemImage: "checkmark.seal.fill").foregroundColor(mint)
                .font(.system(size: 13, weight: .medium, design: .rounded))
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if data.busy && !data.due.isEmpty { section("PENDING · \(data.due.count)", data.due, offset: 0, t) }
                    if !data.plans.isEmpty { section("PLANS", data.plans, offset: data.busy ? data.due.count : 0, t) }
                    if !data.busy && !data.due.isEmpty { section("DUE · \(data.due.count)", data.due, offset: data.plans.count, t) }
                    if !data.revise.isEmpty { section("REVISE · \(data.revise.count)", data.revise, offset: data.plans.count + data.due.count, t) }
                    if !data.later.isEmpty { section("COMING UP · click to open", data.later, offset: rows.count, t) }
                }
            }.frame(maxHeight: height)
        }
    }
    private func content(_ t: Double) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 7) {
                Image(systemName: "terminal.fill")
                Text("TODAY").tracking(1.6)
                Spacer()
                if data.total > 0 { Text("\(data.done)/\(data.total) done").foregroundColor(.white.opacity(0.8)) }
                Button(action: tell) { Text("＋ Tell me") }.foregroundColor(mint)
                Button(action: open) { Text("Dashboard ›") }.foregroundColor(.white.opacity(0.75))
                Button(action: close) { Image(systemName: "xmark.circle.fill").font(.system(size: 17)) }
                    .accessibilityLabel("Close").foregroundColor(.white.opacity(0.7))
            }.font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundColor(mint)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(data.progress).font(.system(size: 27, weight: .bold, design: .rounded)).monospacedDigit()
                Text(data.verb).foregroundColor(.white.opacity(0.72))
            }.font(.system(size: 13, weight: .semibold, design: .rounded))
            Text("best focus \(data.focus) · chat \(data.chat)").font(.system(size: 12, design: .rounded))
                .foregroundColor(.white.opacity(0.72))
            if data.total > 0 {
                GeometryReader { g in
                    Capsule().fill(Color.white.opacity(0.12))
                        .overlay(Capsule().fill(mint).frame(width: max(6, g.size.width * CGFloat(data.done) / CGFloat(max(1, data.total)))), alignment: .leading)
                }.frame(height: 6)
            }
            if data.busy {
                list(t)
                barsView(2, t)
                Text("Click a task to mark it done").font(.system(size: 10.5, design: .rounded)).foregroundColor(.white.opacity(0.5))
            } else {
                barsView(5, t)
                if !data.insight.isEmpty {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(data.insightTitle).tracking(1.1).font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundColor(mint)
                        Text(data.insight).font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.88)).fixedSize(horizontal: false, vertical: true)
                    }.opacity(t >= 0.5 ? 1 : 0)
                }
                list(t)
            }
            if data.held > 0 {
                Text("🤫 Held back \(data.held) reminder\(data.held == 1 ? "" : "s") as noise — see Mitthu → Log")
                    .font(.system(size: 11, design: .rounded)).foregroundColor(.white.opacity(0.6))
            }
            if !data.important.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    Text("✨ MATTERS MOST · click to open").tracking(1.1).font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundColor(mint)
                    ForEach(data.important.indices, id: \.self) { i in row(data.important[i], 1) }
                }
            }
            if !data.smart.isEmpty {
                Text("✨ " + data.smart).font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.85)).fixedSize(horizontal: false, vertical: true)
            }
        }.foregroundColor(.white).buttonStyle(.plain)
            .frame(width: 296).padding(.horizontal, 22).padding(.vertical, 17)
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(Color.white.opacity(0.22), lineWidth: 1).allowsHitTesting(false))
    }
    var body: some View {
        if duration > 0 {
            let frames = Int(ceil(duration * 30))
            let dates = (0...frames).map { start.addingTimeInterval(Double($0) / 30) }
            TimelineView(.explicit(dates)) { context in
                content(min(1, max(0, context.date.timeIntervalSince(start) / duration)))
            }
        } else { content(1) }
    }
}

// MARK: - Ask (double-click the pet)

final class AskModel: ObservableObject {
    @Published var text = ""
    @Published var asked = ""
    @Published var answer = ""
    @Published var error = ""
    @Published var busy = false
    @Published var items: [GlanceRow] = []
    @Published var field = 0          // a new text field after each send, so it empties
    @Published var greeting = ""
    var touched = Date()
}

private struct AskView: View {
    let petName: String
    let suggestions: [(label: String, question: String)]
    @ObservedObject var model: AskModel
    let ask: (String) -> Void
    let openItem: (Int64) -> Void
    let close: () -> Void
    private func chip(_ c: (label: String, question: String)) -> some View {
        Button(action: { ask(c.question) }) {
            Text(c.label).font(.system(size: 12, weight: .semibold, design: .rounded)).lineLimit(1)
                .frame(maxWidth: .infinity).padding(.vertical, 6)
                .background(Capsule().fill(mint.opacity(0.14)))
        }.foregroundColor(mint).disabled(model.busy)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "sparkles").foregroundColor(mint)
                Text("ASK \(petName.uppercased())").tracking(1.2)
                Spacer()
                Button(action: close) { Image(systemName: "xmark.circle.fill").font(.system(size: 16)) }
                    .accessibilityLabel("Close").foregroundColor(.white.opacity(0.7))
            }.font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundColor(mint)
            if !model.asked.isEmpty {
                Text("“\(model.asked)”").font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.7)).fixedSize(horizontal: false, vertical: true)
            }
            if model.busy {
                HStack(spacing: 8) { ProgressView().scaleEffect(0.6).frame(width: 16, height: 16); Text("Thinking with your data…") }
                    .font(.system(size: 13, design: .rounded)).foregroundColor(.white.opacity(0.85))
            } else if !model.answer.isEmpty {
                if !model.greeting.isEmpty {
                    Text(model.greeting).font(.system(size: 14.5, weight: .bold, design: .rounded))
                        .fixedSize(horizontal: false, vertical: true)
                }
                // One row per point; a point that starts with an emoji uses it as its bullet.
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(Array(model.answer.split(separator: "\n").map(String.init).enumerated()), id: \.offset) { _, line in
                        let first = line.first.map(String.init) ?? ""
                        let emoji = line.unicodeScalars.first.map { $0.properties.isEmojiPresentation || $0.properties.isEmoji && $0.value > 0x2000 } ?? false
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(emoji ? first : "•").foregroundColor(mint).frame(width: 18, alignment: .center)
                            Text(emoji ? String(line.dropFirst()).trimmingCharacters(in: .whitespaces) : line)
                                .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }.font(.system(size: 13, weight: .medium, design: .rounded)).textSelection(.enabled)
            } else if !model.error.isEmpty {
                Text(model.error).font(.system(size: 12.5, design: .rounded)).foregroundColor(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) { ForEach(0..<min(2, suggestions.count), id: \.self) { chip(suggestions[$0]) } }
                HStack(spacing: 6) { ForEach(2..<min(4, suggestions.count), id: \.self) { chip(suggestions[$0]) } }
            }
            HStack(spacing: 6) {
                TextField("Or ask anything…", text: $model.text, onCommit: { ask(model.text) })
                    .id(model.field)
                    .textFieldStyle(.plain).font(.system(size: 12.5, design: .rounded))
                    .padding(.horizontal, 9).padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.white.opacity(0.12)))
                Button(action: { ask(model.text) }) {
                    Text("Ask").fixedSize().padding(.horizontal, 11).padding(.vertical, 6).background(Capsule().fill(mint.opacity(0.22)))
                }.foregroundColor(mint).font(.system(size: 12, weight: .semibold, design: .rounded)).disabled(model.busy)
            }
        }.foregroundColor(.white).buttonStyle(.plain)
            .frame(width: 300).padding(.horizontal, 20).padding(.vertical, 16)
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.white.opacity(0.22), lineWidth: 1).allowsHitTesting(false))
    }
}

// MARK: - Panels

private final class EmojiPet: NSTextField {
    var onClick: (() -> Void)?
    var onDoubleClick: (() -> Void)?
    var onRightClick: ((NSEvent) -> Void)?
    override func rightMouseDown(with event: NSEvent) { onRightClick?(event) }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { event.clickCount >= 2 ? onDoubleClick?() : onClick?() }
}

/// Liquid Glass on macOS 26, frosted glass before that, or a solid card.
private func glassPanel<V: View>(_ content: V, surface: String) -> NSView {
    let message = NSHostingView(rootView: content)
    let size = message.fittingSize
    if #available(macOS 13.0, *) { message.sizingOptions = [] }
    let rect = NSRect(origin: .zero, size: size)
    message.frame = rect
    message.autoresizingMask = [.width, .height]
    let solid = NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency || surface == "solid"
    func frost() -> NSView {
        let v = NSVisualEffectView(frame: rect)
        v.appearance = NSAppearance(named: .darkAqua)
        v.material = .hudWindow
        v.state = .active
        v.blendingMode = .behindWindow
        v.wantsLayer = true
        v.layer?.cornerRadius = 26
        v.layer?.masksToBounds = true
        v.addSubview(message)
        return v
    }
    if solid {
        let v = NSView(frame: rect)
        v.wantsLayer = true
        v.layer?.cornerRadius = 26
        v.layer?.backgroundColor = NSColor(srgbRed: 0.11, green: 0.16, blue: 0.19, alpha: 1).cgColor
        v.appearance = NSAppearance(named: .darkAqua)
        v.addSubview(message)
        return v
    }
    #if compiler(>=6.2)
    if #available(macOS 26.0, *), surface != "frost" {
        let glass = NSGlassEffectView(frame: rect)
        glass.style = .clear
        glass.tintColor = NSColor(srgbRed: 0.08, green: 0.18, blue: 0.24, alpha: 0.36)
        glass.appearance = NSAppearance(named: .darkAqua)
        glass.cornerRadius = 26
        glass.contentView = message
        return glass
    }
    #endif
    return frost()
}

/// A panel that can take typing when you click into it — without taking
/// the keyboard from the app you're in until you do.
private final class KeyPanel: NSPanel { override var canBecomeKey: Bool { true } }

private func floatingPanel(_ view: NSView, typing: Bool = false) -> NSPanel {
    let window = (typing ? KeyPanel.self : NSPanel.self).init(contentRect: view.frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    window.level = .floating
    window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
    window.isOpaque = false
    window.backgroundColor = .clear
    window.hasShadow = true
    window.hidesOnDeactivate = false
    window.contentView = view
    return window
}

// MARK: - Mitthu

final class Mitthu {
    static let shared = Mitthu()
    private let brain = MitthuBrain.shared
    private var panel: NSPanel?          // bubble or glance
    private var animal: NSPanel?
    private var petView: PetView? { animal?.contentView as? PetView }
    private var showing: MitthuSettings?
    private var glance: Glance?
    private var timer: Timer?
    private var closing: Timer?
    private var locked = false
    private var thinking = false
    private var queue: [MitthuNote] = []
    private var current: MitthuNote?
    // Testing: the feedback on the bubble that's up, kept across rebuilds.
    private var fb = FeedbackState()
    private let fbModel = FeedbackModel()
    private var answerModel: AnswerModel?

    func start(store: Store) {
        brain.attach(store)
        let center = DistributedNotificationCenter.default()
        center.addObserver(self, selector: #selector(lock), name: Notification.Name("com.apple.screenIsLocked"), object: nil)
        center.addObserver(self, selector: #selector(unlock), name: Notification.Name("com.apple.screenIsUnlocked"), object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(screenChange),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in self?.tick() }
        timer?.tolerance = 5
        apply()
        DispatchQueue.main.asyncAfter(deadline: .now() + 20) { [weak self] in self?.tick() }
    }

    /// Settings changed (or first start): show, move or hide the pet.
    func apply() {
        let c = brain.settings
        if c.visible && !locked { placeAnimal(c) } else { hideAll(); removeAnimal() }
    }

    var isOnDesktop: Bool { animal != nil }

    /// The reminder scheduler asks: will Mitthu say this one? If yes, no banner.
    func takeReminder(_ n: ReminderScheduler.Nudge, factId: Int64, kind: String) -> Bool {
        let c = brain.settings
        guard c.visible, c.handlesReminders, !locked, animal != nil else { return false }
        var text = n.header
        let raw = n.body.components(separatedBy: "\n").first ?? ""
        let rawTitle = brain.store?.db.query("SELECT title FROM facts WHERE id = ?", [factId]).first?.str("title") ?? raw
        let main = raw.isEmpty ? "" : brain.shortTitle(factId, rawTitle)
        if !main.isEmpty { text += ": “\(main.prefix(110))”" }
        if !n.subtitle.isEmpty { text += " — \(n.subtitle.prefix(70))" }
        let note = MitthuNote(id: "reminder", label: kind == "watched" ? "REVISE" : kind == "bill" ? "BILL" : "DEADLINE",
                              text: text, effect: nil, factId: factId,
                              url: n.openURL.isEmpty ? nil : n.openURL,
                              app: n.openApp.isEmpty ? nil : n.openApp, urgent: true)
        if brain.reviewsReminders {
            // The model reads it first: it may reword it, mark it important,
            // or hold it back as noise. If it can't answer, it's shown as is.
            DispatchQueue.global(qos: .utility).async { [weak self] in
                guard let self = self, let shown = self.brain.review(n, plain: note, kind: kind, factId: factId) else { return }
                DispatchQueue.main.async { self.say(shown) }
            }
        } else {
            brain.log("reminder", title: n.header, said: text, factId: factId)
            DispatchQueue.main.async { self.say(note) }
        }
        return true
    }

    /// First run: what matters most? Shapes every message and the AI's choices.
    func askPriorityIfNeeded() {
        let c = brain.settings
        guard !c.askedPriority, c.visible, animal != nil, !locked else { return }
        say(MitthuNote(id: "ask", label: "HI, I'M \(c.petName.uppercased())",
                       text: "What should I help you with most, {name}? I'll shape my reminders around it.",
                       effect: "quest", urgent: true, choices: ["Study", "Work", "Both"]))
    }

    @objc private func lock(_ note: Notification) { locked = true; hideAll(); removeAnimal() }
    @objc private func unlock(_ note: Notification) { locked = false; apply() }
    @objc private func screenChange(_ note: Notification) { hideAll(); removeAnimal(); apply() }

    // MARK: Thinking

    private func tick() {
        guard !locked, animal != nil, !thinking else { return }
        thinking = true
        DispatchQueue.global(qos: .utility).async { [weak self] in
            guard let self = self else { return }
            // New in Brain: said now, whatever else is going on.
            let fresh = (self.brain.meetingSoon().map { [$0] } ?? []) + self.brain.newInBrain()
            var note = self.brain.tick()
            // Urgent and still open: back every few hours until you pick something.
            if note == nil, let n = self.brain.nagDue() { note = n }
            // Regular updates: the AI writes the next half hour ahead; one shows every 15 min.
            if self.brain.pulsePrepDue() { self.brain.preparePulse() }
            // The end of your day: everything pending, one by one.
            var roundNotes: [MitthuNote] = []
            if note == nil, self.brain.roundDue() { roundNotes = self.brain.eveningRound() }
            if note == nil, let due = self.brain.smartDue() {
                note = self.brain.runSmart(digest: due.digest, sum: due.sum, snapshot: due.snapshot).note
            }
            // Titles first: the AI shortens what may be shown soon.
            if self.brain.titlesDue() { self.brain.shortenTitles() }
            // The AI writes upcoming questions ahead; they're stored and shown when due.
            if self.brain.prepDue() { _ = self.brain.prepareLines() }
            // Sunday evening / month end: what you achieved.
            if note == nil, let r = self.brain.recapDue() { note = self.brain.recap(kind: r.kind, date: r.date) }
            // Reading new captured text for deadlines: Brain gets them either
            // way; Mitthu mentions it only when it's free to talk.
            // Hourly notes: the AI reads the last full hour of your screen
            // into notes (and files any deadlines in Brain).
            if self.brain.notesDue() {
                let r = self.brain.runNotes()
                if note == nil, let n = r.note, self.brain.canSpeak { note = n; self.brain.countSaid() }
            }
            if self.brain.scanDue() {
                let r = self.brain.runScan()
                if note == nil, let n = r.note, self.brain.canSpeak { note = n; self.brain.countSaid() }
            }
            if note == nil, roundNotes.isEmpty, fresh.isEmpty, let p = self.brain.pulseDue() { note = p }
            DispatchQueue.main.async {
                self.thinking = false
                fresh.forEach { self.say($0) }
                if !roundNotes.isEmpty { self.round = roundNotes; if fresh.isEmpty { self.nextRound(nil) } }
                else if let n = note { self.say(n) }
            }
        }
    }

    /// Show a message beside the pet (queued if one is already up).
    func say(_ note0: MitthuNote) {
        guard animal != nil, !locked else { return }
        var note = note0
        note.text = brain.named(note.text)
        if panel != nil && glance == nil && (current != nil || asking != nil) { queue.append(note); return }
        hidePanel()
        current = note
        let c = brain.settings
        let react = (c.motion || c.reactionMotion) && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        petView?.setTalking(true, cheer: react && note.effect == "quest")
        if react, let e = note.effect { petView?.reflect(xpTier: 0, effect: e, motion: true) }
        fb = FeedbackState(); fbModel.text = ""; answerModel = nil
        let window = makePanel(note)
        panel = window
        alignPanel()
        let fade = c.motion && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        if fade { window.alphaValue = 0 }
        window.orderFrontRegardless()
        animal?.orderFrontRegardless()
        if fade { NSAnimationContext.runAnimationGroup { $0.duration = 0.28; window.animator().alphaValue = 1 } }
        closeAfter(lifetime(note))
    }

    private func lifetime(_ note: MitthuNote) -> Double {
        let c = brain.settings
        return Double(note.question != nil ? 300 : !note.choices.isEmpty ? 120 : note.urgent ? max(c.seconds, 30) : c.seconds)
    }

    private func closeAfter(_ secs: Double) {
        closing?.invalidate()
        closing = Timer.scheduledTimer(withTimeInterval: secs, repeats: false) { [weak self] _ in
            self?.hidePanel(); self?.next()
        }
    }

    /// The bubble for a message, with 👍/👎 while Testing is on. A typing
    /// panel when there's a box to type in.
    private func makePanel(_ note: MitthuNote) -> NSPanel {
        let c = brain.settings
        let f: FeedbackState? = c.testing && note.id != "thinking" ? fb : nil
        if note.question != nil {
            let model = answerModel ?? AnswerModel(); answerModel = model
            let view = QuestionBubble(note: note, model: model, fb: f, fbModel: fbModel) { [weak self] action in self?.answerAction(action, note, model) }
            return floatingPanel(glassPanel(view, surface: c.surface), typing: true)
        }
        let view = Bubble(note: note, petName: c.petName, snooze: c.snooze, fb: f, fbModel: fbModel) { [weak self] action in self?.act(action, note) }
        return floatingPanel(glassPanel(view, surface: c.surface), typing: (f?.vote ?? 0) != 0)
    }

    /// 👍/👎, a reason, or your own words: saved, and the bubble is redrawn
    /// in place (its size changes) — the message itself stays up.
    private func feedback(_ action: String, _ note: MitthuNote) -> Bool {
        guard action.hasPrefix("fb:") else { return false }
        let rest = String(action.dropFirst(3))
        switch rest {
        case "up", "down":
            let v = rest == "up" ? 1 : -1
            fb.id = brain.vote(said: note.text, label: note.label, noteId: note.id, vote: v)
            fb.vote = v; fb.reason = ""; fb.saved = false
        case "write":
            let t = fbModel.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !t.isEmpty else { return true }
            brain.feedbackEdit(fb.id, comment: t); fb.reason = "your words"; fb.saved = true
        case "skip": fb.saved = true
        default:
            guard rest.hasPrefix("why:") else { return true }
            let r = String(rest.dropFirst(4))
            brain.feedbackEdit(fb.id, reason: r); fb.reason = r; fb.saved = true
        }
        rebuild(note)
        return true
    }

    private func rebuild(_ note: MitthuNote) {
        guard let old = panel, current != nil else { return }
        let w = makePanel(note)
        old.orderOut(nil); old.contentView = nil
        panel = w
        alignPanel()
        w.orderFrontRegardless()
        animal?.orderFrontRegardless()
        if fb.vote != 0 && !fb.saved { w.makeKey() }
        // Time to pick or write; once saved, the message's own time again.
        closeAfter(fb.saved ? max(6, lifetime(note) / 2) : 120)
    }

    private func next() {
        guard !queue.isEmpty else { return }
        let n = queue.removeFirst()
        // A moment to look at what just happened before the next one: you may
        // have just marked its item done, dropped it, or put it off.
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            guard let self = self else { return }
            if let why = self.brain.noLongerNeeded(n) {
                self.brain.log("held", title: "Not shown — \(why)", said: "", input: n.text, factId: n.factId)
                self.next(); return
            }
            self.say(n)
        }
    }

    private func act(_ action: String, _ note: MitthuNote) {
        if feedback(action, note) { return }
        hidePanel()
        switch action {
        case "open":
            // The source first: the page it was on, else the app it was seen in.
            if let u = note.url, let url = URL(string: u) { NSWorkspace.shared.open(url) }
            else if let a = note.app, !a.isEmpty, let appURL = ReminderScheduler.applicationURL(named: a) {
                NSWorkspace.shared.openApplication(at: appURL, configuration: NSWorkspace.OpenConfiguration())
            } else { openDashboard(note.factId != nil ? "brain" : "story") }
        case "brain": openDashboard("brain")
        case "done":
            if let id = note.factId { brain.store?.setFactStatus(id: id, status: "done") }
        case let a where a.hasPrefix("choice:") && (note.id.hasPrefix("nag:") || note.id == "chat"):
            let c0 = String(a.dropFirst(7))
            let reply = note.id == "chat" ? brain.chatAnswer(c0) : brain.nagChoice(Int64(note.id.dropFirst(4)) ?? 0, c0)
            let label = brain.settings.petName.uppercased()
            if reply.isEmpty { next(); return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                self?.say(MitthuNote(id: "answer", label: label, text: reply, effect: c0.contains("Done") ? "xp" : nil))
            }
            return
        case let a where a.hasPrefix("choice:"):
            let p = String(a.dropFirst(7)).lowercased()
            brain.setPriority(p)
            brain.log("choice", title: "Priority set to \(p)", said: "What should I help you with most? → \(p.capitalized)")
            let c = brain.settings
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                self?.say(MitthuNote(id: "test", label: c.petName.uppercased(),
                                     text: "Got it — \(self?.brain.goal ?? "that") first. Click me any time to see today.", effect: "xp"))
            }
            return
        case "snooze": brain.snooze(); queue.removeAll()
        case "mute": brain.muteToday(); queue.removeAll()
        default: break
        }
        if action != "snooze" && action != "mute" { next() }
    }

    private func answerAction(_ action: String, _ note: MitthuNote, _ model: AnswerModel) {
        guard let qid = note.question else { return }
        if feedback(action, note) { return }
        if qid.hasPrefix("round:") { roundAction(action, note); return }
        switch action {
        case "send":
            let text = model.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { return }
            hidePanel()
            let c = brain.settings
            say(MitthuNote(id: "thinking", label: c.petName.uppercased(), text: "✍️ Noting that down…"))
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                guard let self = self else { return }
                let reply = self.brain.answer(questionId: qid, text: text)
                DispatchQueue.main.async {
                    self.hidePanel()
                    if !reply.isEmpty { self.say(MitthuNote(id: "answer", label: c.petName.uppercased(), text: reply, effect: "xp")) }
                }
            }
        case "source":
            // Look first, answer after: the bubble stays.
            if let u = note.url, let url = URL(string: u) { NSWorkspace.shared.open(url) }
            else if let a = note.app, let appURL = ReminderScheduler.applicationURL(named: a) {
                NSWorkspace.shared.openApplication(at: appURL, configuration: NSWorkspace.OpenConfiguration())
            }
        case "yes", "notmine":
            if let id = note.factId { action == "yes" ? brain.confirm(id) : brain.notMine(id) }
            hidePanel()
            say(MitthuNote(id: "answer", label: brain.settings.petName.uppercased(),
                           text: action == "yes" ? "👍 Keeping it. I'll remind you on time." : "Okay — removed it from Brain.", effect: action == "yes" ? "xp" : nil))
        case "done", "skip":
            let rewatch = qid.hasPrefix("rewatch:")
            if rewatch, let rid = Int64(qid.dropFirst(8)) {
                action == "done" ? brain.rewatchDone(rid, factId: note.factId) : brain.rewatchSkip(rid, factId: note.factId)
            } else if let id = note.factId { brain.followDone(id) }
            hidePanel()
            say(MitthuNote(id: "answer", label: brain.settings.petName.uppercased(),
                           text: action == "skip" ? "Skipped this rewatch — the next one stays on." : rewatch ? "🎉 Rewatch done — it'll stick now." : "🎉 Nice! Marked done in Brain.",
                           effect: action == "skip" ? nil : "xp"))
        case "brain": hidePanel(); openDashboard("brain")
        case "notyet":
            hidePanel()
            if let id = note.factId { brain.notYet(id) }
            say(MitthuNote(id: "answer", label: brain.settings.petName.uppercased(), text: "No worries — I'll check again tomorrow. You've got this!"))
        case let a where a.hasPrefix("date:"):
            guard let id = note.factId, let days = Int(a.dropFirst(5)) else { return }
            hidePanel()
            say(MitthuNote(id: "answer", label: brain.settings.petName.uppercased(), text: brain.moveDue(id, days: days), effect: "xp"))
        case let a where a.hasPrefix("cat:"):
            let choice = String(a.dropFirst(4))
            let tagLabel = qid.hasPrefix("tag:") ? String(qid.dropFirst(4)) : nil
            guard tagLabel != nil || note.factId != nil else { return }
            hidePanel()
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                guard let self = self else { return }
                let reply = tagLabel.map { self.brain.tagAnswer($0, choice) } ?? self.brain.videoAnswer(note.factId!, choice)
                DispatchQueue.main.async {
                    self.say(MitthuNote(id: "answer", label: self.brain.settings.petName.uppercased(), text: reply, effect: "xp"))
                }
            }
        case "stop": brain.stopAsking(qid); hidePanel(); next()
        default: brain.later(qid); hidePanel(); next()
        }
    }

    // MARK: Evening round

    private var round: [MitthuNote] = []

    /// Build tonight's round (blocking work off the main thread) and start it.
    func startRound() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let notes = self.brain.eveningRound()
            DispatchQueue.main.async { self.round = notes; self.nextRound(nil) }
        }
    }

    private func nextRound(_ feedback: String?) {
        hidePanel()
        guard !round.isEmpty else {
            if feedback != nil {
                say(MitthuNote(id: "answer", label: brain.settings.petName.uppercased(), text: "🌙 That's everything for tonight, {name}. Rest well!", effect: "xp"))
            }
            return
        }
        var n = round.removeFirst()
        if let f = feedback { n.text = f + "  " + n.text }
        say(n)
    }

    private func roundAction(_ action: String, _ note: MitthuNote) {
        let id = note.factId
        switch action {
        case "done":
            if let id = id { brain.followDone(id) }
            nextRound("✓ Marked done.")
        case "next":
            brain.log("choice", title: "Evening round — next", factId: id)
            nextRound("")
        case "source":
            if let id = id { openSource(id) }          // look first; the bubble stays
        case let a where a.hasPrefix("date:"):
            if let id = id, let days = Int(a.dropFirst(5)) { _ = brain.moveDue(id, days: days) }
            nextRound("📅 Moved.")
        case "brain":
            round = []; hidePanel(); openDashboard("brain")
        default:
            brain.log("choice", title: "Evening round — stopped", factId: id)
            round = []; hidePanel()
        }
    }

    /// A follow-up right now (Settings → Pet → Try).
    func followUp(_ id: Int64? = nil) -> Bool {
        guard let n = brain.followUpNow(id) else { return false }
        hidePanel()
        say(n)
        return true
    }

    /// Ask a question now: from the click card's "Tell me", or the settings page.
    func ask(_ id: String? = nil) {
        guard let n = brain.nextQuestion(id) else { return }
        hidePanel()
        say(n)
    }

    private func openDashboard(_ tab: String) {
        if var s = AppState.shared.dashboardURL { s += "#" + tab; if let u = URL(string: s) { NSWorkspace.shared.open(u) } }
    }

    // MARK: Click → today

    /// Right-click the pet: the same menu as the menu-bar icon, so MitthuAI
    /// can always be opened or quit, even if the icon is hidden.
    private func petMenu(_ event: NSEvent, in view: NSView) {
        guard let d = NSApp.delegate as? AppDelegate else { return }
        let m = d.quickMenu(starting: false)
        m.insertItem(NSMenuItem(title: "Ask \(brain.settings.petName)…", action: #selector(askItem), keyEquivalent: ""), at: 0)
        m.items.first?.target = self
        NSMenu.popUpContextMenu(m, with: event, for: view)
    }
    @objc private func askItem() { doubleClickPet() }

    /// Show or hide the pet (menu-bar and right-click menus).
    func setVisible(_ on: Bool) {
        var s = brain.settings; s.visible = on; brain.save(s)
        apply()
    }

    /// One click waits out the double-click time first, so a double click
    /// opens Ask without the card flashing up.
    private var pendingClick: DispatchWorkItem?
    fileprivate func clickPet() {
        pendingClick?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.showCard() }
        pendingClick = work
        DispatchQueue.main.asyncAfter(deadline: .now() + NSEvent.doubleClickInterval, execute: work)
    }

    /// Double click: ask anything. The question and your data go to the AI;
    /// the answer shows in the same panel.
    private var asking: AskModel?
    private var lastAsk: AskModel?
    private var askView: (() -> AskView)?
    private var askWatch: AnyCancellable?
    fileprivate func doubleClickPet() {
        pendingClick?.cancel(); pendingClick = nil
        if asking != nil { hidePanel(); return }
        hidePanel()
        // Within 5 minutes, it opens where you left it: the last question and answer.
        let model: AskModel
        if let last = lastAsk, Date().timeIntervalSince(last.touched) < 300 { model = last } else { model = AskModel() }
        lastAsk = model
        let c = brain.settings
        let suggestions = brain.askSuggestions
        let make: () -> AskView = { [weak self] in
            AskView(petName: c.petName, suggestions: suggestions, model: model,
                    ask: { q in self?.runAsk(q, model) },
                    openItem: { id in self?.hidePanel(); self?.openSource(id) },
                    close: { self?.hidePanel(); self?.next() })
        }
        askView = make
        let p = floatingPanel(glassPanel(make(), surface: c.surface), typing: true)
        // Whenever the question, "thinking" or the answer changes, fit the panel to it.
        askWatch = model.objectWillChange.sink { [weak self] _ in DispatchQueue.main.async { self?.fitAsk() } }
        panel = p
        asking = model
        alignPanel()
        p.makeKeyAndOrderFront(nil)
        petView?.setTalking(true)
    }

    private func runAsk(_ q: String, _ model: AskModel) {
        let question = q.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !model.busy else { return }
        model.asked = question; model.text = ""; model.field += 1; model.answer = ""; model.greeting = ""; model.error = ""; model.items = []; model.busy = true
        model.touched = Date()
        relayout()
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let r = self.brain.askAnything(question)
            DispatchQueue.main.async {
                model.busy = false
                model.touched = Date()
                model.greeting = r.greeting
                model.answer = r.answer
                model.error = r.error ?? ""
                let f = DateFormatter(); f.dateFormat = "d MMM"
                model.items = r.items.map { it in
                    let due = self.brain.store?.db.query("SELECT due_ts FROM facts WHERE id = ?", [it.id]).first?.double("due_ts") ?? 0
                    return GlanceRow(icon: "↗︎", title: it.title, tag: due > 0 ? f.string(from: Date(timeIntervalSince1970: due)) : "", factId: it.id, opens: true)
                }
                // Panel closed meanwhile: the answer still comes, as a bubble
                // (and it's on the dashboard's Today page either way).
                guard self.asking === model else {
                    self.say(MitthuNote(id: "answer", label: "YOU ASKED", text: r.answer.isEmpty ? "😕 I couldn't answer “\(question.prefix(60))” — \(r.error ?? "try again")." : (r.greeting.isEmpty ? "" : r.greeting + "\n") + r.answer,
                                        effect: "quest", factId: r.items.first?.id, urgent: true))
                    return
                }
                self.relayout()
            }
        }
    }

    /// The ask panel grows with its answer; keep it sized and by the pet.
    /// The ask panel follows the size its content reports (see AskView).
    private func relayout() { fitAsk() }
    /// Measures a fresh copy of the view in its current state (a hosting
    /// view with default sizing reports its true fitting size), then sizes
    /// the panel and everything inside it to that.
    private func fitAsk() {
        guard let p = panel, asking != nil, let make = askView else { return }
        let size = NSHostingView(rootView: make()).fittingSize
        guard size.width > 10, size.height > 10 else { return }
        let cur = p.contentView?.frame.size ?? .zero
        guard abs(cur.height - size.height) > 1 || abs(cur.width - size.width) > 1 else { return }
        p.setContentSize(size)
        func fill(_ v: NSView, _ depth: Int) {
            v.frame = NSRect(origin: .zero, size: size)
            if depth < 2 { v.subviews.filter { !($0 is NSHostingView<AskView>) || true }.forEach { sv in
                if sv is NSHostingView<AskView> || String(describing: type(of: sv)).contains("ContentHolder") || String(describing: type(of: sv)).contains("CoreHosting") { fill(sv, depth + 1) }
            } }
        }
        if let cv = p.contentView { fill(cv, 0) }
        alignPanel()
    }

    private func showCard() {
        pendingClick = nil
        if glance != nil || asking != nil { hidePanel(); return }
        guard brain.settings.clickSummary else { return }
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let g = self.makeGlance()
            DispatchQueue.main.async { self.presentGlance(g) }
        }
    }

    private func makeGlance() -> Glance {
        let s = brain.snapshot()
        let c = brain.settings
        func short(_ t0: String, _ id: Int64? = nil) -> String {
            let t = id.map { brain.shortTitle($0, t0) } ?? MitthuBrain.plain(t0); return t.count > 60 ? String(t.prefix(58)) + "…" : t
        }
        // Each deadline: time left, time on it today, and (with AI) on track or not.
        let due = brain.tracks(s).prefix(6).map { d -> GlanceRow in
            let icon = d.status == "on track" ? "✅" : (d.status == "behind" || d.status == "at risk") ? "⚠️"
                : d.kind == "bill" ? "💳" : d.due < Date().timeIntervalSince1970 ? "⚠️" : "⏰"
            var title = short(d.title)
            if d.spent >= 60 { title += " · \(Story.dur(d.spent)) on it today" }
            if !d.status.isEmpty { title += " · \(d.status)" }
            return GlanceRow(icon: icon, title: title, tag: d.left.replacingOccurrences(of: " left", with: ""), factId: d.id)
        }
        // Today's tasks: what's due by tonight (and overdue), and what you finished today.
        let endOfDay = Calendar.current.startOfDay(for: Date()).addingTimeInterval(86400).timeIntervalSince1970
        let pendingToday = s.deadlines.filter { $0.due < endOfDay }.count
        let doneToday = brain.store?.db.query("""
            SELECT COUNT(*) AS n FROM facts WHERE status = 'done' AND done_ts >= ? AND kind IN ('deadline','bill','meeting','task')
            """, [Calendar.current.startOfDay(for: Date()).timeIntervalSince1970]).first?.int("n") ?? 0
        let b = brain.bars(s)
        let top = b.rows.first?.secs ?? 1
        let bars = b.rows.map { GlanceBar(title: short($0.label), dur: Story.dur($0.secs), share: $0.secs / max(top, 1)) }
        let insight = c.smart ? (brain.smartPick["insight"] ?? "") : ""
        let insightTitle = brain.priority == "work" ? "SUGGESTION" : "CONNECTING THE DOTS"
        let rev = s.revisions.prefix(4).map { GlanceRow(icon: "📚", title: short($0.title), tag: "R\($0.step)") }
        let now = Date().timeIntervalSince1970
        let plans = brain.plansToday(Date()).filter { $0.end > now }.prefix(3).map { p -> GlanceRow in
            let t = DateFormatter(); t.dateFormat = "h a"
            return GlanceRow(icon: p.kind == "work_plan" ? "💼" : "🗓", title: short(p.title),
                             tag: p.start <= now ? "now" : t.string(from: Date(timeIntervalSince1970: p.start)).lowercased())
        }
        // Already in Brain but past this week: shown now, not when the deadline nears.
        let later: [GlanceRow] = (brain.store?.db.query("""
            SELECT id, kind, title, due_ts FROM facts
            WHERE status = 'open' AND kind IN ('deadline','bill','meeting','task') AND due_ts > ? AND due_ts <= ?
            ORDER BY due_ts ASC LIMIT 4
            """, [now + 7 * 86400, now + 30 * 86400]) ?? []).map { f in
            let d = Date(timeIntervalSince1970: f.double("due_ts"))
            let fmt = DateFormatter(); fmt.dateFormat = "d MMM"
            return GlanceRow(icon: f.str("kind") == "bill" ? "💳" : "↗︎", title: short(f.str("title"), Int64(f.int("id"))),
                             tag: fmt.string(from: d), factId: Int64(f.int("id")), opens: true)
        }
        var smart = ""
        // What the AI said matters most — only items still open, each opening its source.
        let impIds = (brain.smartPick["importantIds"] ?? "").split(separator: ",").compactMap { Int64($0) }
        let important: [GlanceRow] = c.smart ? brain.tracks(s).filter { impIds.contains($0.id) }.map {
            GlanceRow(icon: "↗︎", title: short($0.title), tag: $0.left.replacingOccurrences(of: " left", with: ""), factId: $0.id, opens: true)
        } : []
        let pr = brain.priority
        let verb = pr == "study" ? "studied" : pr == "work" ? "of work" : "of study & work"
        return Glance(progress: Story.dur(s.progress), verb: verb, held: brain.heldToday.count, focus: s.bestFocus > 0 ? Story.dur(s.bestFocus) : "—",
                      chat: Story.dur(s.chat), done: doneToday, total: pendingToday + doneToday,
                      busy: pendingToday + brain.plansToday(Date()).filter { $0.end > Date().timeIntervalSince1970 }.count >= 3,
                      barsTitle: b.title, bars: bars, insight: insight, insightTitle: insightTitle, plans: Array(plans), due: Array(due), revise: Array(rev), smart: smart, important: important, later: later,
                      style: c.clickStyle, speed: c.clickSpeed, seconds: max(15, c.seconds))
    }

    /// Open where a Brain item was seen: its page, else the app, else Brain.
    func openSource(_ id: Int64) {
        guard let row = brain.store?.db.query("SELECT url, source FROM facts WHERE id = ?", [id]).first else { return }
        let url = ReminderScheduler.bestLink(row.str("url"), title: brain.store?.db.query("SELECT title FROM facts WHERE id = ?", [id]).first?.str("title") ?? "", store: brain.store)
        let app = ReminderScheduler.splitSource(row.str("source")).app
        if !url.isEmpty, let u = URL(string: url) { NSWorkspace.shared.open(u) }
        else if !app.isEmpty, app != "Mitthu", let appURL = ReminderScheduler.applicationURL(named: app) {
            NSWorkspace.shared.openApplication(at: appURL, configuration: NSWorkspace.OpenConfiguration())
        } else { openDashboard("brain") }
    }

    /// A task clicked on the card: done in Brain, and the card redrawn.
    private func markDoneFromCard(_ id: Int64) {
        brain.store?.setFactStatus(id: id, status: "done")
        brain.log("answer", title: "Marked done from the card", said: "Done ✓", factId: id)
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            var g = self.makeGlance()
            g.style = "instant"
            DispatchQueue.main.async { self.presentGlance(g) }
        }
    }

    private func presentGlance(_ g: Glance) {
        guard let animal = animal else { return }
        hidePanel()
        let height = min(260, max(80, (animal.screen?.visibleFrame.height ?? 640) - 220))
        let view = GlanceCard(data: g, close: { [weak self] in self?.hidePanel() },
                              open: { [weak self] in self?.hidePanel(); self?.openDashboard("story") },
                              tell: { [weak self] in self?.ask("care") },
                              markDone: { [weak self] id in self?.markDoneFromCard(id) },
                              openSource: { [weak self] id in self?.hidePanel(); self?.openSource(id) },
                              animate: !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion, height: height)
        glance = g
        petView?.setTalking(true)
        panel = floatingPanel(glassPanel(view, surface: brain.settings.surface))
        alignPanel()
        panel?.orderFrontRegardless()
        animal.orderFrontRegardless()
        closing?.invalidate()
        closing = Timer.scheduledTimer(withTimeInterval: Double(g.seconds), repeats: false) { [weak self] _ in self?.hidePanel() }
    }

    // MARK: Windows

    private func hidePanel() {
        closing?.invalidate()
        panel?.orderOut(nil)
        panel?.contentView = nil
        panel = nil
        glance = nil
        asking = nil
        current = nil
        petView?.setTalking(false)
    }

    private func hideAll() { hidePanel(); queue.removeAll() }

    private func removeAnimal() {
        animal?.orderOut(nil)
        animal?.contentView = nil
        animal = nil
        showing = nil
    }

    private func placeAnimal(_ c: MitthuSettings) {
        if let s = showing, s.pet == c.pet, s.size == c.size, s.motion == c.motion, s.tracking == c.tracking,
           s.position == c.position, animal != nil { showing = c; return }
        let samePlace = showing != nil && showing?.position == c.position
        let old = samePlace ? animal?.frame : nil
        removeAnimal()
        let width = CGFloat(c.width)
        let rect = NSRect(x: 0, y: 0, width: width, height: width)
        let view: NSView
        if MTLCreateSystemDefaultDevice() != nil {
            let pet = PetView(frame: rect)
            pet.animate = c.motion && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
            pet.tracking = c.tracking
            pet.resident = c.motion          // walking around only when motion is on
            pet.onMove = { [weak self] in self?.alignPanel(); self?.saveOrigin() }
            pet.onClick = { [weak self] in self?.clickPet() }
            pet.onDoubleClick = { [weak self] in self?.doubleClickPet() }
            pet.onRightClick = { [weak self, weak pet] e in if let v = pet { self?.petMenu(e, in: v) } }
            pet.preparePet(c.pet)
            pet.dragAlways = true
            view = pet
        } else {
            let label = EmojiPet(labelWithString: c.pet)
            label.onClick = { [weak self] in self?.clickPet() }
            label.onDoubleClick = { [weak self] in self?.doubleClickPet() }
            label.onRightClick = { [weak self, weak label] e in if let v = label { self?.petMenu(e, in: v) } }
            label.frame = rect
            label.font = .systemFont(ofSize: width * 0.68)
            label.alignment = .center
            view = label
        }
        let window = floatingPanel(view)
        window.hasShadow = false
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) ?? NSScreen.main
        guard let area = screen?.visibleFrame.insetBy(dx: 8, dy: 8) else { return }
        var x = c.position.hasSuffix("right") ? area.maxX - width : area.minX
        var y = c.position.hasPrefix("top") ? area.maxY - width : area.minY
        if let o = old { x = o.midX - width / 2; y = o.minY }
        else if let (sx, sy) = brain.savedOrigin,
                NSScreen.screens.contains(where: { $0.visibleFrame.contains(NSPoint(x: sx + Double(width) / 2, y: sy + 4)) }) {
            x = CGFloat(sx); y = CGFloat(sy)
        }
        let target = NSScreen.screens.first(where: { $0.visibleFrame.contains(NSPoint(x: x + width / 2, y: y + 4)) })?.visibleFrame ?? area
        window.setFrameOrigin(NSPoint(x: max(target.minX, min(target.maxX - width, x)),
                                      y: max(target.minY, min(target.maxY - width, y))))
        showing = c
        animal = window
        window.orderFrontRegardless()
    }

    private func saveOrigin() {
        guard let f = animal?.frame else { return }
        brain.rememberOrigin(x: Double(f.minX), y: Double(f.minY))
    }

    /// Moving the position setting puts Mitthu back in that corner.
    func resetPlace() { brain.forgetOrigin(); removeAnimal(); apply() }

    private func alignPanel() {
        guard let pet = animal, let window = panel, let area = pet.screen?.visibleFrame else { return }
        let edge = area.insetBy(dx: 6, dy: 6)
        let size = window.frame.size
        let p = pet.frame
        let right = p.maxX - p.width * 0.16
        let left = p.minX - size.width + p.width * 0.16
        let x = right + size.width <= edge.maxX ? right : left
        let y = p.midY - size.height / 2
        window.setFrameOrigin(NSPoint(x: max(edge.minX, min(edge.maxX - size.width, x)),
                                      y: max(edge.minY, min(edge.maxY - size.height, y))))
    }
}
