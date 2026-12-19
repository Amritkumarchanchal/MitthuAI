import Cocoa
import Foundation
import Combine
import IOKit
import IOKit.pwr_mgt
import CoreAudio

/// How long since you last touched the keyboard, mouse or trackpad.
///
/// macOS keeps this in three places, and any one of them can stop updating:
/// on 18 Dec 2026 `.hidSystemState` froze system-wide and read "14 hours"
/// while the Mac was in use, so whole evenings were logged as Idle. Input
/// seen by any of them is input, so the smallest reading wins; a stuck one
/// only ever grows, and can no longer outvote the others. The session state
/// also sees remote control (Screen Sharing, Chrome Remote Desktop).
enum SystemIdle {
    static func seconds() -> TimeInterval {
        let anyInput = CGEventType(rawValue: ~0)!
        return shortest([CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput),
                         CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: anyInput),
                         hardware()])
    }

    /// The smallest usable reading; 0 (in use) when there is none, so a
    /// failure never logs real work as Idle.
    static func shortest(_ readings: [TimeInterval?]) -> TimeInterval {
        readings.compactMap { $0 }.filter { $0.isFinite && $0 >= 0 }.min() ?? 0
    }

    /// The hardware's own idle timer, from the I/O registry.
    private static func hardware() -> TimeInterval? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOHIDSystem"))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        guard let n = IORegistryEntryCreateCFProperty(service, "HIDIdleTime" as CFString, kCFAllocatorDefault, 0)?
            .takeRetainedValue() as? NSNumber else { return nil }
        return TimeInterval(n.uint64Value) / 1_000_000_000
    }
}

/// The activity logger: samples the frontmost app/window every second,
/// writes timeline events on change, detects idle, and flags watched videos.
/// (Ported and extended from the field-tested mitthu tracker.)
final class Tracker: ObservableObject {
    @Published var currentAppName: String = "Starting…"
    @Published var currentWindowTitle: String = ""
    @Published var isIdle: Bool = false

    private let store: Store
    private var timer: Timer?
    private var lastEventStart = Date()
    private var lastAppName = ""
    private var lastWindowTitle = ""
    private var lastURL: String? = nil
    private var lastIsIdle = false
    /// Playback evidence collected during the current window session.
    private var sessionSignals = Extractors.PlayerSignals()
    /// Watch time per video, surviving tab-aways: flicking to WhatsApp
    /// mid-lecture doesn't reset the clock — the pieces add up. Keyed by URL
    /// when there is one (an SPA portal keeps one title for every lecture),
    /// else by title. `credited` is how much of `total` has already been
    /// written to the Brain entry, so repeated session closes with a growing
    /// total never double-count. `titleSecs` is how long each title held the
    /// screen for this video — see `dominantTitle`. An entry dies after 10
    /// minutes out of sight (the rules engine uses the same ±10 min).
    private var dwell: [String: (total: Double, signals: Extractors.PlayerSignals,
                                 firstTs: Double, lastSeen: Double, credited: Double,
                                 titleSecs: [String: Double])] = [:]

    private let idleThreshold: TimeInterval = 300

    /// The wall clock and a clock nobody can set, read at the last tick. The
    /// tracker samples every second, so a much larger gap between ticks
    /// means time passed without us watching — the Mac slept, or someone
    /// moved the date in System Settings — and none of it was activity.
    /// Without this, stepping the date forward a day logged "24 hours in
    /// System Settings", and a night asleep with Finder in front logged
    /// eight hours of Finder.
    private var lastTickWall = Date()
    private var lastTickSteady = Tracker.steadyNow()
    private let maxTickGap: TimeInterval = 90

    /// Seconds on a clock that keeps running through sleep and cannot be
    /// changed by setting the date (mach continuous time).
    static func steadyNow() -> TimeInterval {
        var info = mach_timebase_info_data_t()
        mach_timebase_info(&info)
        return Double(mach_continuous_time()) * Double(info.numer) / Double(info.denom) / 1e9
    }

    var onWindowChange: (() -> Void)? = nil

    /// The window in front right now. It's only saved as an event when you
    /// switch away, so anything asking "what are they on now?" reads it here.
    struct Live { let app: String, title: String, url: String?, start: Double, idle: Bool }
    private static let liveLock = NSLock()
    private static var _live: Live?
    static var live: Live? { liveLock.lock(); defer { liveLock.unlock() }; return _live }
    private func publishLive() {
        let l = Live(app: lastAppName, title: lastWindowTitle, url: lastURL,
                     start: lastEventStart.timeIntervalSince1970, idle: lastIsIdle || lastAppName == "Paused")
        Tracker.liveLock.lock(); Tracker._live = l; Tracker.liveLock.unlock()
    }

    init(store: Store) {
        self.store = store
    }

    func start() {
        lastEventStart = Date()
        lastTickWall = Date()
        lastTickSteady = Tracker.steadyNow()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        saveCurrentEvent()
    }

    private func tick() {
        let wallNow = Date(), steadyNow = Tracker.steadyNow()
        let wallGap = wallNow.timeIntervalSince(lastTickWall)
        let steadyGap = steadyNow - lastTickSteady
        // The clock was moved (the two disagree), or time passed unwatched
        // (asleep, or the app was stalled): close what was open at the last
        // moment we actually saw it, and start fresh from now.
        if abs(wallGap - steadyGap) > 30 || wallGap > maxTickGap || wallGap < -1 {
            let why = abs(wallGap - steadyGap) > 30 ? "clock changed by \(Int(wallGap - steadyGap))s"
                                                    : "\(Int(steadyGap))s gap (sleep?)"
            print("MitthuAI: \(why) — closing the open event at the last tick")
            if lastAppName != "Paused" {
                saveCurrentEvent(endingAt: lastTickWall.addingTimeInterval(min(max(steadyGap, 0), 1)))
            }
            sessionSignals = Extractors.PlayerSignals()
            lastEventStart = wallNow
            // Watch-time pieces were timed on the old clock; their "last
            // seen" would never expire after a backwards jump.
            if abs(wallGap - steadyGap) > 30 { dwell.removeAll() }
        }
        lastTickWall = wallNow
        lastTickSteady = steadyNow

        if Config.shared.paused {
            // Close out whatever was open and idle-park the tracker.
            if lastAppName != "Paused" {
                saveCurrentEvent()
                lastAppName = "Paused"; lastWindowTitle = ""; lastIsIdle = true
                lastEventStart = Date()
                currentAppName = "Paused"; currentWindowTitle = ""; isIdle = true
            }
            publishLive()
            return
        }

        let idleSecs = SystemIdle.seconds()
        var nowIsIdle = idleSecs >= idleThreshold
        // Playing media holds display sleep off — both a reason not to call this
        // idle and evidence that the front window is playing something.
        let mediaAwake = isDisplaySleepPrevented()
        if nowIsIdle && mediaAwake {
            nowIsIdle = false // Watching a video counts as active.
        }
        if mediaAwake && !nowIsIdle { sessionSignals.mediaAssertion = true }
        // Sound actually coming out of the speakers — catches audio-only
        // lectures and video embeds alike (system-wide, so corroborating only).
        if !nowIsIdle && isAudioPlaying() { sessionSignals.audio = true }

        var activeApp = "Idle"
        var activeTitle = ""

        if !nowIsIdle, let details = AXReader.frontmostDetails() {
            let name = details.app.localizedName ?? "Unknown"
            if name == "loginwindow" {
                nowIsIdle = true
            } else {
                activeApp = name
                activeTitle = details.title
                // URL is carried on `lastURL`, refreshed by ContentCapture and
                // read directly in saveCurrentEvent().
            }
        }

        if activeApp != lastAppName || activeTitle != lastWindowTitle || nowIsIdle != lastIsIdle {
            saveCurrentEvent()
            sessionSignals = Extractors.PlayerSignals()  // evidence belonged to the session just closed
            lastAppName = activeApp
            lastWindowTitle = activeTitle
            lastIsIdle = nowIsIdle
            lastEventStart = Date()

            DispatchQueue.main.async {
                self.currentAppName = activeApp
                self.currentWindowTitle = activeTitle
                self.isIdle = nowIsIdle
            }
            onWindowChange?()
        }
        publishLive()
    }

    /// Called from the capture queue with the freshest browser URL, so it hops
    /// to the main thread where session state lives. A changed URL under an
    /// unchanged title is an SPA moving to the next lecture: close the session
    /// (still carrying the OLD url) so watch time lands on the right video.
    /// Compared as full strings — fragment-routing SPAs ("/#/lesson/12") need
    /// the fragment.
    func noteURL(_ url: String?) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            if let old = self.lastURL, let new = url, !old.isEmpty, !new.isEmpty,
               old != new, !self.lastIsIdle, !self.lastAppName.isEmpty, self.lastAppName != "Paused" {
                self.saveCurrentEvent()
                self.sessionSignals = Extractors.PlayerSignals()
                self.lastEventStart = Date()
            }
            self.lastURL = url
        }
    }

    /// Playback evidence from the latest content capture, accumulated for as
    /// long as this window stays in front. Called from the capture queue, so it
    /// hops to the main thread where the rest of `sessionSignals` is touched.
    func noteVideoSignals(_ signals: Extractors.PlayerSignals) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.sessionSignals = self.sessionSignals.merging(signals)
        }
    }

    private func saveCurrentEvent(endingAt end: Date? = nil) {
        let now = end ?? Date()
        let duration = now.timeIntervalSince(lastEventStart)
        guard duration > 0.5, !lastAppName.isEmpty, lastAppName != "Paused" else { return }

        store.insertEvent(app: lastIsIdle ? "Idle" : lastAppName,
                          title: lastIsIdle ? "" : lastWindowTitle,
                          url: lastIsIdle ? nil : lastURL,
                          start: lastEventStart, end: now,
                          isIdle: lastIsIdle)

        // Accumulate watch time for this video. Detection judges the total —
        // not one continuous stretch — so tab-switching away and back keeps
        // counting; 60s is the floor detectWatched could possibly accept, and
        // its evidence-strength thresholds still apply to the total. Only the
        // uncredited slice is handed over, so the Brain entry's minutes grow
        // by exactly what was newly watched. A URL is enough to go on by
        // itself, so a stretch that arrives without a window title still counts
        // towards the video it belongs to.
        let canonical = Extractors.canonicalURL(lastURL) ?? ""
        if !lastIsIdle && (!lastWindowTitle.isEmpty || !canonical.isEmpty) {
            let nowTs = now.timeIntervalSince1970
            // One video, one key. The old key mixed in the window title, so
            // going fullscreen — or the player rewriting its own address — split
            // a single lecture into pieces that each restarted the watch clock
            // and never cleared the bar to be recorded at all.
            let key = canonical.isEmpty ? "t|" + lastAppName + "|" + lastWindowTitle
                                        : "u|" + lastAppName + "|" + canonical
            var d = dwell[key] ?? (0, Extractors.PlayerSignals(),
                                   lastEventStart.timeIntervalSince1970, nowTs, 0,
                                   [String: Double]())
            d.total += duration
            d.signals = d.signals.merging(sessionSignals)
            d.lastSeen = nowTs
            if !lastWindowTitle.isEmpty { d.titleSecs[lastWindowTitle, default: 0] += duration }
            if d.total >= 60 {
                let recorded = Extractors.detectWatched(app: lastAppName,
                                                        title: Tracker.dominantTitle(d.titleSecs),
                                                        url: lastURL, ts: d.firstTs,
                                                        duration: d.total, newSecs: d.total - d.credited,
                                                        signals: d.signals, store: store)
                if recorded { d.credited = d.total }
            }
            dwell[key] = d
            dwell = dwell.filter { nowTs - $0.value.lastSeen < 600 }
        }
    }

    /// What this video is called: the title that actually held the screen for
    /// it, by seconds.
    ///
    /// The window title and the browser URL are read by two different clocks —
    /// the title every second from the accessibility tree, the URL only when the
    /// ten-second content capture asks the browser for it. So for a moment after
    /// you move to the next lecture, the new title is already being seen while
    /// the address is still the old one, and that instant lands the wrong name
    /// on the wrong video. This used to keep whichever title was *longest*,
    /// which turned that instant into a permanent verdict: one lecture's name
    /// stuck to another's entry and no later, shorter, correct title could
    /// dislodge it. A few seconds of overlap can never outvote the minutes
    /// actually watched. Ties break on the title itself, so the answer is stable.
    private static func dominantTitle(_ titleSecs: [String: Double]) -> String {
        var best = "", bestSecs = -1.0
        for (title, secs) in titleSecs.sorted(by: { $0.key < $1.key }) where secs > bestSecs {
            best = title
            bestSecs = secs
        }
        return best
    }

    /// Whether the default output device is playing for anyone right now.
    /// Public CoreAudio, no permissions, a couple of mach calls per tick.
    private func isAudioPlaying() -> Bool {
        var deviceId = AudioDeviceID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject),
                                         &addr, 0, nil, &size, &deviceId) == noErr,
              deviceId != kAudioObjectUnknown else { return false }

        var running: UInt32 = 0
        size = UInt32(MemoryLayout<UInt32>.size)
        addr.mSelector = kAudioDevicePropertyDeviceIsRunningSomewhere
        guard AudioObjectGetPropertyData(deviceId, &addr, 0, nil, &size, &running) == noErr else { return false }
        return running != 0
    }

    private func isDisplaySleepPrevented() -> Bool {
        var assertions: Unmanaged<CFDictionary>?
        let result = IOPMCopyAssertionsStatus(&assertions)
        if result == kIOReturnSuccess, let dict = assertions?.takeRetainedValue() as? [String: Any] {
            if let level = dict[kIOPMAssertionTypePreventUserIdleDisplaySleep] as? Int {
                return level > 0
            }
            if let level = dict["PreventUserIdleDisplaySleep"] as? Int {
                return level > 0
            }
        }
        return false
    }
}
