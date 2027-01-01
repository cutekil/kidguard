import Foundation
import Network

/// Minimal HTTP server that pushes MJPEG frames over persistent connections.
/// Endpoints:
///   GET /screen  → MJPEG of the display
///   GET /camera  → MJPEG of the front camera
///   GET /info    → JSON { "name": "Mac name" }
class MJPEGServer {
    let port: UInt16 = 47231
    private var listener: NWListener?
    private var screenClients = [NWConnection]()
    private var cameraClients = [NWConnection]()
    // All state accessed on this queue
    private let q = DispatchQueue(label: "com.kidguard.server", qos: .utility)

    enum StreamType { case screen, camera }

    func start() {
        let params = NWParameters.tcp
        params.allowLocalEndpointReuse = true
        guard let p = NWEndpoint.Port(rawValue: port),
              let lsn = try? NWListener(using: params, on: p) else {
            print("[MJPEGServer] Failed to start on port \(port)")
            return
        }
        lsn.newConnectionHandler = { [weak self] conn in self?.accept(conn) }
        lsn.stateUpdateHandler = { state in
            if case .ready = state { print("[MJPEGServer] Listening on :\(self.port)") }
        }
        lsn.start(queue: q)
        listener = lsn
    }

    // MARK: - Connection handling

    private func accept(_ conn: NWConnection) {
        conn.start(queue: q)
        conn.receive(minimumIncompleteLength: 4, maximumLength: 4096) { [weak self] data, _, _, err in
            guard err == nil, let data, let req = String(data: data, encoding: .utf8) else {
                conn.cancel(); return
            }
            if req.contains("GET /screen") {
                self?.register(conn, as: .screen)
            } else if req.contains("GET /camera") {
                self?.register(conn, as: .camera)
            } else if req.contains("GET /info") {
                self?.serveInfo(conn)
            } else {
                conn.cancel()
            }
        }
    }

    private func register(_ conn: NWConnection, as type: StreamType) {
        let hdr = "HTTP/1.1 200 OK\r\n" +
                  "Content-Type: multipart/x-mixed-replace; boundary=KGf\r\n" +
                  "Cache-Control: no-cache\r\n" +
                  "Access-Control-Allow-Origin: *\r\n" +
                  "Connection: keep-alive\r\n\r\n"
        conn.send(content: Data(hdr.utf8), completion: .idempotent)

        // Track state so we can cull dead connections
        conn.stateUpdateHandler = { [weak conn] state in
            if case .failed = state { conn?.cancel() }
        }

        switch type {
        case .screen: screenClients.append(conn)
        case .camera: cameraClients.append(conn)
        }
        print("[MJPEGServer] New \(type) client — total \(type == .screen ? screenClients.count : cameraClients.count)")
    }

    private func serveInfo(_ conn: NWConnection) {
        let name = (Host.current().localizedName ?? "Mac")
            .replacingOccurrences(of: "\"", with: "\\\"")
        let body = "{\"name\":\"\(name)\"}"
        let resp = "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\n" +
                   "Content-Length: \(body.utf8.count)\r\n" +
                   "Access-Control-Allow-Origin: *\r\n\r\n\(body)"
        conn.send(content: Data(resp.utf8), completion: .contentProcessed { _ in conn.cancel() })
    }

    // MARK: - Frame pushing (called from capture threads, dispatched onto q)

    func pushFrame(_ jpeg: Data, streamType: StreamType) {
        q.async { [weak self] in
            guard let self else { return }

            let header = "--KGf\r\nContent-Type: image/jpeg\r\nContent-Length: \(jpeg.count)\r\n\r\n"
            var packet = Data(header.utf8)
            packet.append(jpeg)
            packet.append(Data("\r\n".utf8))

            switch streamType {
            case .screen:
                self.screenClients = self.screenClients.filter { $0.state == .ready }
                self.screenClients.forEach { $0.send(content: packet, completion: .idempotent) }
            case .camera:
                self.cameraClients = self.cameraClients.filter { $0.state == .ready }
                self.cameraClients.forEach { $0.send(content: packet, completion: .idempotent) }
            }
        }
    }
}
