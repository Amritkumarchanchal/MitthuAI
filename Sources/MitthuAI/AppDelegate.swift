import Cocoa
import SwiftUI

/// Global handles shared across subsystems.
final class AppState {
    static let shared = AppState()
    var tracker: Tracker?
    /// The dashboard address with its token, for reminders to link to.
    var dashboardURL: String?
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem?
    let popover = NSPopover()

    var store: Store!
    var tracker: Tracker!
    var capture: ContentCapture!
    var scheduler: ReminderScheduler!
    var httpServer: HttpServer!
    var relay: RelayClient!

    /// macOS never lets an app grant itself Accessibility — you have to tick
    /// it. So the next best thing: open exactly that page of System Settings,
    /// then watch, and the moment you allow it restart once so capture picks
    /// the permission up — no hunting for the setting, no manual relaunch.
    private var accessibilityTimer: Timer?

    private func waitForAccessibility() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            if !AXIsProcessTrusted(),
               let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                NSWorkspace.shared.open(url)
            }
        }
        accessibilityTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] t in
            guard AXIsProcessTrusted() else { return }
            t.invalidate()
            self?.accessibilityTimer = nil
            print("MitthuAI: Accessibility allowed — restarting to start capture.")
            AppDelegate.relaunch()
        }
    }

    /// Start a fresh copy of this same bundle a moment after we quit.
    static func relaunch() {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", "sleep 1; /usr/bin/open \"$0\"", Bundle.main.bundlePath]
        try? p.run()
        NSApp.terminate(nil)
    }

    /// An older copy still running (installed over, never quit) keeps the
    /// port, the database and its own menu-bar icon. The newest one wins:
    /// ask the others to quit, and force them if they don't within 3 s.
    private func takeOverFromOldCopies() {
        let me = ProcessInfo.processInfo.processIdentifier
        let id = Bundle.main.bundleIdentifier ?? "com.mitthuai.app"
        let others = NSWorkspace.shared.runningApplications.filter {
            $0.processIdentifier != me && ($0.bundleIdentifier == id || $0.localizedName == "MitthuAI")
        }
        guard !others.isEmpty else { return }
        print("MitthuAI: quitting \(others.count) older copy(s) still running.")
        others.forEach { $0.terminate() }
        let deadline = Date().addingTimeInterval(3)
        while Date() < deadline && others.contains(where: { !$0.isTerminated }) { usleep(100_000) }
        others.filter { !$0.isTerminated }.forEach { $0.forceTerminate() }
        usleep(300_000)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        takeOverFromOldCopies()
        // The menu-bar icon first, before anything slow, so it's always there
        // to open the dashboard or quit — even while startup is still working.
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "bird.fill", accessibilityDescription: "MitthuAI")
                ?? NSImage(systemSymbolName: "bird", accessibilityDescription: "MitthuAI")
            button.action = #selector(statusClicked(_:))
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        // Ask for Accessibility permission (shows the System Settings prompt).
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        let trusted = AXIsProcessTrustedWithOptions(options as CFDictionary)
        if !trusted {
            print("MitthuAI: waiting for Accessibility permission — System Settings → Privacy & Security → Accessibility.")
            waitForAccessibility()
        }

        store = Store()
        Config.shared.load(from: store)
        // Once: tidy what the old, looser rules filed (see cleanupJunkV4).
        // In the background: on a Mac with a big old database these can take
        // a while, and must never hold up the menu-bar icon or the dashboard.
        DispatchQueue.global(qos: .utility).async { [store] in
            store?.cleanupJunkV4()
            store?.repairClockJumpsV1()
            store?.cleanupJunkV5()
        }

        // Start with macOS from now on (opt-in happens on the first launch;
        // afterwards this just mirrors whatever the user chose).
        LoginItem.sync()

        tracker = Tracker(store: store)
        AppState.shared.tracker = tracker

        capture = ContentCapture(store: store)
        tracker.onWindowChange = { [weak self] in
            self?.capture.windowChanged()
        }

        scheduler = ReminderScheduler(store: store)
        httpServer = HttpServer(store: store)
        AppState.shared.dashboardURL = httpServer.dashboardURL
        // Mitthu, the desktop parrot (Settings → Mitthu).
        Mitthu.shared.start(store: store)
        relay = RelayClient(store: store)

        // Restart the relay tunnel whenever the account gets (re)paired.
        AccountPairing.shared.onPaired = { [weak self] in
            self?.relay.stop()
            self?.relay.start()
        }

        tracker.start()
        capture.start()
        scheduler.start()
        httpServer.start()
        relay.start()   // no-op unless an account is paired

        setupMenuBar()
        print("MitthuAI: running. Dashboard: \(httpServer.dashboardURL)")
    }

    func applicationWillTerminate(_ notification: Notification) {
        tracker?.stop()
        capture?.stop()
        scheduler?.stop()
        httpServer?.stop()
        relay?.stop()
    }

    private func setupMenuBar() {
        let contentView = MenuBarView(tracker: tracker, store: store) { [weak self] in
            self?.openDashboard()
        }
        popover.contentSize = NSSize(width: 280, height: 340)
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: contentView)
        ready = true
    }
    private var ready = false

    /// Left click: the popover. Right click (or any click while starting):
    /// a small menu that can always open the dashboard or quit.
    @objc func statusClicked(_ sender: AnyObject?) {
        if ready && NSApp.currentEvent?.type != .rightMouseUp { togglePopover(sender); return }
        guard let item = statusItem else { return }
        item.menu = quickMenu(starting: !ready)
        item.button?.performClick(nil)
        item.menu = nil
    }

    func quickMenu(starting: Bool) -> NSMenu {
        let m = NSMenu()
        if starting { let t = NSMenuItem(title: "MitthuAI is starting…", action: nil, keyEquivalent: ""); t.isEnabled = false; m.addItem(t) }
        m.addItem(withTitle: "Open Dashboard", action: #selector(openDashboardItem), keyEquivalent: "d").target = self
        m.addItem(withTitle: Mitthu.shared.isOnDesktop ? "Hide Mitthu" : "Show Mitthu", action: #selector(toggleMitthu), keyEquivalent: "").target = self
        m.addItem(.separator())
        m.addItem(withTitle: "Quit MitthuAI", action: #selector(quitApp), keyEquivalent: "q").target = self
        return m
    }
    @objc func openDashboardItem() { openDashboard() }
    @objc func toggleMitthu() { Mitthu.shared.setVisible(!Mitthu.shared.isOnDesktop) }
    @objc func quitApp() { NSApp.terminate(nil) }

    /// Opened again (Applications, Spotlight, Launchpad) while running: the
    /// dashboard — and, if the menu-bar icon can't be seen, say why and offer
    /// a way out, so it's never running with no way to reach or quit it.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        let visible = statusItem?.button?.window?.occlusionState.contains(.visible) ?? false
        if visible { openDashboard(); return false }
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert()
        a.messageText = "MitthuAI is running"
        a.informativeText = "Its menu-bar icon (a bird) is hidden — the menu bar may be full, or it's switched off in System Settings → Menu Bar. You can open the dashboard or quit from here, and right-click the parrot on your desktop for the same menu."
        a.addButton(withTitle: "Open Dashboard")
        a.addButton(withTitle: "Menu Bar Settings")
        a.addButton(withTitle: "Quit MitthuAI")
        switch a.runModal() {
        case .alertFirstButtonReturn: openDashboard()
        case .alertSecondButtonReturn:
            if let u = URL(string: "x-apple.systempreferences:com.apple.ControlCenter-Settings.extension") { NSWorkspace.shared.open(u) }
        default: NSApp.terminate(nil)
        }
        return false
    }

    @objc func togglePopover(_ sender: AnyObject?) {
        guard let button = statusItem?.button else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    private func openDashboard() {
        if let url = URL(string: httpServer.dashboardURL) {
            NSWorkspace.shared.open(url)
        }
        popover.performClose(nil)
    }
}
