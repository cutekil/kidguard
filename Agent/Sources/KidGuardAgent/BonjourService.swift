import Foundation

/// Publishes a Bonjour _kidguard._tcp service so the viewer can discover
/// the agent on the local network without needing an IP address.
class BonjourService: NSObject, NetServiceDelegate {
    private var netService: NetService?

    func publish(port: UInt16) {
        let name = Host.current().localizedName ?? "KidGuard Mac"
        // _kidguard._tcp is the custom service type recognised by the viewer
        let svc = NetService(domain: "local.", type: "_kidguard._tcp.", name: name, port: Int32(port))
        svc.delegate = self
        svc.publish()
        netService = svc
    }

    func stop() {
        netService?.stop()
        netService = nil
    }

    // MARK: NetServiceDelegate

    func netServiceDidPublish(_ sender: NetService) {
        print("[Bonjour] Published '\(sender.name)' on port \(sender.port)")
    }

    func netService(_ sender: NetService, didNotPublish error: [String: NSNumber]) {
        print("[Bonjour] Publish error: \(error)")
    }
}
