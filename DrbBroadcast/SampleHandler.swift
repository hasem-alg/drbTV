import ReplayKit
import Network
import CoreImage
import ImageIO
import UIKit

/// امتداد البث: يلتقط شاشة الجوال ويرسلها لتطبيق درب.
final class SampleHandler: RPBroadcastSampleHandler {

    private let queue = DispatchQueue(label: "drb.broadcast.send")
    private var connection: NWConnection?
    private var isReady = false
    private var isSending = false
    private var lastFrameTime: CFTimeInterval = 0
    private let ciContext = CIContext(options: [.useSoftwareRenderer: false])
    private let colorSpace = CGColorSpaceCreateDeviceRGB()

    // MARK: - دورة حياة البث

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        connect()
    }

    override func broadcastPaused() {}
    override func broadcastResumed() {}

    override func broadcastFinished() {
        connection?.cancel()
        connection = nil
    }

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video else { return }

        let now = CACurrentMediaTime()
        guard now - lastFrameTime >= 1.0 / MirrorProtocol.framesPerSecond else { return }
        guard isReady, !isSending else { return }
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        lastFrameTime = now

        var image = CIImage(cvPixelBuffer: pixelBuffer)

        // تصحيح الاتجاه لو الجوال مقلوب
        if let raw = CMGetAttachment(sampleBuffer, key: RPVideoSampleOrientationKey as CFString, attachmentModeOut: nil) as? NSNumber,
           let orientation = CGImagePropertyOrientation(rawValue: raw.uint32Value) {
            image = image.oriented(orientation)
        }

        // تصغير الإطار
        let extent = image.extent
        let scale = min(1, MirrorProtocol.maxDimension / max(extent.width, extent.height))
        if scale < 1 {
            image = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        }

        guard let jpeg = ciContext.jpegRepresentation(
            of: image,
            colorSpace: colorSpace,
            options: [kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption: MirrorProtocol.jpegQuality]
        ) else { return }

        send(jpeg)
    }

    // MARK: - الاتصال بالتطبيق

    private func connect() {
        let conn = NWConnection(
            host: NWEndpoint.Host(MirrorProtocol.host),
            port: NWEndpoint.Port(rawValue: MirrorProtocol.port)!,
            using: .tcp
        )
        conn.stateUpdateHandler = { [weak self] state in
            guard let self else { return }
            switch state {
            case .ready:
                self.isReady = true
            case .failed, .cancelled:
                self.isReady = false
                // إعادة المحاولة بعد ثانية (لو التطبيق كان مقفل)
                self.queue.asyncAfter(deadline: .now() + 1) { [weak self] in
                    guard let self, self.connection === conn else { return }
                    self.connect()
                }
            case .waiting:
                self.isReady = false
                conn.cancel()
            default:
                break
            }
        }
        connection = conn
        conn.start(queue: queue)
    }

    private func send(_ jpeg: Data) {
        guard let connection else { return }
        isSending = true
        var packet = MirrorProtocol.frameHeader(length: jpeg.count)
        packet.append(jpeg)
        connection.send(content: packet, completion: .contentProcessed { [weak self] error in
            self?.isSending = false
            if error != nil { self?.isReady = false }
        })
    }
}
