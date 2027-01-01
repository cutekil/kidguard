import Foundation

/// Owns and wires together the MJPEG server, Bonjour publisher,
/// screen capturer, and camera capturer.
class StreamManager {
    let server    = MJPEGServer()
    let bonjour   = BonjourService()
    private var screenCapturer: ScreenCapturer?
    private var cameraCapturer: CameraCapturer?

    func start() {
        server.start()
        bonjour.publish(port: server.port)

        if #available(macOS 13.0, *) {
            screenCapturer = ScreenCapturer(server: server)
            screenCapturer?.start()
        } else {
            print("[StreamManager] Screen capture requires macOS 13+")
        }

        cameraCapturer = CameraCapturer(server: server)
        cameraCapturer?.start()
    }
}
