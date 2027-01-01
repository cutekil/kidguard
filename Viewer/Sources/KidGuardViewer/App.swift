import SwiftUI
import AppKit
import ServiceManagement

@main
struct KidGuardViewerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem?
    let browser = BonjourBrowser()
    var viewerWindows = [String: ViewerWindowController]()   // keyed by service name

    func applicationDidFinishLaunching(_ note: Notification) {
        NSApp.setActivationPolicy(.accessory)
        registerLoginItem()
        setupMenuBar()
        startBrowsing()
    }

    // MARK: - Login item

    func registerLoginItem() {
        if #available(macOS 13.0, *) {
            do {
                try SMAppService.mainApp.register()
            } catch {
                // Already registered, or running outside an app bundle — both fine.
            }
        }
    }

    // MARK: - Menu bar

    func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let btn = statusItem?.button
        btn?.image = NSImage(systemSymbolName: "eye.fill", accessibilityDescription: "KidGuard Viewer")
        btn?.image?.isTemplate = true
        refreshMenu()
    }

    func refreshMenu() {
        let menu = NSMenu()

        if viewerWindows.isEmpty {
            let item = NSMenuItem(title: "Searching for KidGuard…", action: nil, keyEquivalent: "")
            item.isEnabled = false
            menu.addItem(item)
        } else {
            for (name, wc) in viewerWindows {
                let item = NSMenuItem(title: "👁  \(name)", action: #selector(showWindow(_:)), keyEquivalent: "")
                item.representedObject = wc
                menu.addItem(item)
            }
        }

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit KidGuard Viewer", action: #selector(quit), keyEquivalent: "q"))
        statusItem?.menu = menu
    }

    @objc func showWindow(_ item: NSMenuItem) {
        (item.representedObject as? ViewerWindowController)?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc func quit() { NSApp.terminate(nil) }

    // MARK: - Bonjour

    func startBrowsing() {
        browser.onFound = { [weak self] name, host, port in
            DispatchQueue.main.async {
                guard let self, self.viewerWindows[name] == nil else { return }
                print("[App] Found \(name) at \(host):\(port)")
                let wc = ViewerWindowController(childName: name, host: host, port: port)
                self.viewerWindows[name] = wc
                self.refreshMenu()
                wc.showWindow(nil)
                NSApp.activate(ignoringOtherApps: true)
            }
        }
        browser.onLost = { [weak self] name in
            DispatchQueue.main.async {
                self?.viewerWindows.removeValue(forKey: name)
                self?.refreshMenu()
            }
        }
        browser.start()
    }
}
