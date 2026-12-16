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

    func applicationDidFinishLaunching(_ notification: Notification) {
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
        store.cleanupJunkV4()
        store.repairClockJumpsV1()
        store.cleanupJunkV5()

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

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem?.button {
            // Parrot (mitthu) branding — "bird" is the closest SF Symbol.
            button.image = NSImage(systemSymbolName: "bird.fill",
                                   accessibilityDescription: "MitthuAI")
                ?? NSImage(systemSymbolName: "bird", accessibilityDescription: "MitthuAI")
            button.action = #selector(togglePopover(_:))
            button.target = self
        }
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
