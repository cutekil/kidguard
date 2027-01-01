import SwiftUI
import AppKit
import ServiceManagement

@main
struct KidGuardAgentApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate

    var body: some Scene {
        // Menu-bar-only app — no window scene needed.
        Settings { EmptyView() }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem?
    var confirmationWindow: NSWindow?
    let streamManager = StreamManager()
    // Persistent: once child confirms, streaming starts on every launch.
    static let confirmedKey = "kidguard.streamingConfirmed"

    func applicationDidFinishLaunching(_ note: Notification) {
        NSApp.setActivationPolicy(.accessory)   // no Dock icon
        setupMenuBar(streaming: false)

        if UserDefaults.standard.bool(forKey: Self.confirmedKey) {
            beginStreaming()
        } else {
            showConfirmation()
        }
    }

    // MARK: - Menu bar

    func setupMenuBar(streaming: Bool) {
        if statusItem == nil {
            statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        }
        let icon = streaming ? "eye.circle.fill" : "eye.slash.circle"
        statusItem?.button?.image = NSImage(systemSymbolName: icon, accessibilityDescription: "KidGuard")
        statusItem?.button?.image?.isTemplate = true

        let menu = NSMenu()
        let title = NSMenuItem(title: streaming ? "KidGuard — Streaming" : "KidGuard", action: nil, keyEquivalent: "")
        title.isEnabled = false
        menu.addItem(title)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit KidGuard", action: #selector(quit), keyEquivalent: "q"))
        statusItem?.menu = menu
    }

    // MARK: - Confirmation

    func showConfirmation() {
        let view = ConfirmationView(
            onConfirm: { [weak self] in
                UserDefaults.standard.set(true, forKey: AppDelegate.confirmedKey)
                self?.confirmationWindow?.orderOut(nil)
                self?.beginStreaming()
            },
            onDecline: { NSApp.terminate(nil) }
        )
        let vc = NSHostingController(rootView: view)
        let win = NSPanel(contentViewController: vc)
        win.title = "KidGuard"
        win.styleMask = [.titled, .closable, .fullSizeContentView]
        win.titlebarAppearsTransparent = true
        win.isMovableByWindowBackground = true
        win.center()
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        confirmationWindow = win
    }

    // MARK: - Streaming

    func beginStreaming() {
        setupMenuBar(streaming: true)
        streamManager.start()
    }

    @objc func quit() { NSApp.terminate(nil) }
}
