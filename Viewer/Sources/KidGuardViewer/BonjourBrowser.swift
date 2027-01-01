import Foundation

/// Searches the local network for KidGuard agents published as _kidguard._tcp.
class BonjourBrowser: NSObject, NetServiceBrowserDelegate, NetServiceDelegate {
    private var netBrowser: NetServiceBrowser?
    private var resolving = [NetService]()

    var onFound: ((_ name: String, _ host: String, _ port: Int) -> Void)?
    var onLost:  ((_ name: String) -> Void)?

    func start() {
        netBrowser = NetServiceBrowser()
        netBrowser?.delegate = self
        netBrowser?.searchForServices(ofType: "_kidguard._tcp.", inDomain: "local.")
        print("[Bonjour] Browsing for _kidguard._tcp.")
    }

    // MARK: NetServiceBrowserDelegate

    func netServiceBrowser(_ browser: NetServiceBrowser,
                           didFind service: NetService,
                           moreComing: Bool) {
        print("[Bonjour] Found: \(service.name)")
        service.delegate = self
        service.resolve(withTimeout: 10)
        resolving.append(service)
    }

    func netServiceBrowser(_ browser: NetServiceBrowser,
                           didRemove service: NetService,
                           moreComing: Bool) {
        print("[Bonjour] Lost: \(service.name)")
        resolving.removeAll { $0 === service }
        onLost?(service.name)
    }

    // MARK: NetServiceDelegate

    func netServiceDidResolveAddress(_ sender: NetService) {
        guard let host = sender.hostName else { return }
        // Strip trailing dot from mDNS hostname
        let cleanHost = host.hasSuffix(".") ? String(host.dropLast()) : host
        print("[Bonjour] Resolved: \(sender.name) → \(cleanHost):\(sender.port)")
        onFound?(sender.name, cleanHost, sender.port)
        resolving.removeAll { $0 === sender }
    }

    func netService(_ sender: NetService, didNotResolve error: [String: NSNumber]) {
        print("[Bonjour] Resolve failed for \(sender.name): \(error)")
        resolving.removeAll { $0 === sender }
    }
}
