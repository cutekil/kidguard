import Foundation
import ScreenCaptureKit
import CoreImage
import AppKit

/// Captures the primary display at 10 fps and pushes JPEG frames to the MJPEG server.
@available(macOS 13.0, *)
class ScreenCapturer: NSObject, SCStreamOutput, SCStreamDelegate {
    private let server: MJPEGServer
    private var stream: SCStream?
    private let ciContext = CIContext(options: [.useSoftwareRenderer: false])
    private var frameCount = 0

    init(server: MJPEGServer) {
        self.server = server
    }

    func start() {
        SCShareableContent.getExcludingDesktopWindows(false, onScreenWindowsOnly: true) { [weak self] content, error in
            guard let self else { return }
            if let error { print("[Screen] getShareableContent error: \(error)"); return }
            guard let display = content?.displays.first else { print("[Screen] No display found"); return }

            let filter = SCContentFilter(display: display, excludingWindows: [])
            let config = SCStreamConfiguration()
            // 1280×800 at 10 fps — enough for monitoring, light on bandwidth
            config.width  = 1280
            config.height = 800
            config.minimumFrameInterval = CMTime(value: 1, timescale: 10)
            config.queueDepth = 3
            config.showsCursor = true
            config.scalesToFit = true

            let s = SCStream(filter: filter, configuration: config, delegate: self)
            do {
                try s.addStreamOutput(self, type: .screen, sampleHandlerQueue: .global(qos: .utility))
                s.startCapture { err in
                    if let err { print("[Screen] startCapture error: \(err)") }
                    else { print("[Screen] Capture started") }
                }
                self.stream = s
            } catch {
                print("[Screen] addStreamOutput error: \(error)")
            }
        }
    }

    // MARK: SCStreamOutput

    func stream(_ stream: SCStream, didOutputSampleBuffer sample: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen,
              let imageBuffer = sample.imageBuffer else { return }

        // Throttle to every other frame to reduce load
        frameCount += 1
        if frameCount % 2 != 0 { return }

        let ci = CIImage(cvImageBuffer: imageBuffer)
        guard let cg = ciContext.createCGImage(ci, from: ci.extent) else { return }

        let rep = NSBitmapImageRep(cgImage: cg)
        guard let jpeg = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.55]) else { return }
        server.pushFrame(jpeg, streamType: .screen)
    }

    // MARK: SCStreamDelegate

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        print("[Screen] Stream stopped: \(error)")
        // Re-start after a brief delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in self?.start() }
    }
}
