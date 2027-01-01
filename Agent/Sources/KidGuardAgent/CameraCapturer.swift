import AVFoundation
import CoreImage
import AppKit

/// Captures the front-facing camera at ~10 fps and pushes JPEG frames to the MJPEG server.
class CameraCapturer: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    private let server: MJPEGServer
    private let session  = AVCaptureSession()
    private let ciContext = CIContext(options: [.useSoftwareRenderer: false])
    private var frameCount = 0

    init(server: MJPEGServer) {
        self.server = server
    }

    func start() {
        AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
            guard granted else { print("[Camera] Permission denied"); return }
            DispatchQueue.global(qos: .utility).async { self?.setup() }
        }
    }

    private func setup() {
        session.sessionPreset = .vga640x480

        // Prefer the front-facing camera; fall back to any video device
        let device: AVCaptureDevice? = {
            let discovery = AVCaptureDevice.DiscoverySession(
                deviceTypes: [.builtInWideAngleCamera],
                mediaType: .video,
                position: .front
            )
            return discovery.devices.first ?? AVCaptureDevice.default(for: .video)
        }()

        guard let camera = device,
              let input = try? AVCaptureDeviceInput(device: camera) else {
            print("[Camera] No camera available")
            return
        }

        session.addInput(input)

        let output = AVCaptureVideoDataOutput()
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: DispatchQueue.global(qos: .utility))
        session.addOutput(output)

        // Lock frame rate to ~10 fps
        if let conn = output.connection(with: .video) {
            conn.videoMinFrameDuration = CMTime(value: 1, timescale: 10)
            conn.videoMaxFrameDuration = CMTime(value: 1, timescale: 10)
        }

        session.startRunning()
        print("[Camera] Capture started (\(camera.localizedName))")
    }

    // MARK: AVCaptureVideoDataOutputSampleBufferDelegate

    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        frameCount += 1
        if frameCount % 2 != 0 { return }   // further throttle to ~5 fps for camera

        guard let imageBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        let ci = CIImage(cvImageBuffer: imageBuffer)
        guard let cg = ciContext.createCGImage(ci, from: ci.extent) else { return }

        let rep = NSBitmapImageRep(cgImage: cg)
        guard let jpeg = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.65]) else { return }
        server.pushFrame(jpeg, streamType: .camera)
    }
}
