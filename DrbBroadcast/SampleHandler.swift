import ReplayKit
import Network
import CoreImage
import ImageIO
import UIKit

/// امتداد البث: يلتقط شاشة الجوال ويرسلها لتطبيق درب.
///
/// التحسينات:
/// - الضغط يتم في طابور منفصل، والإطار الجديد يُتجاهل لو الإطار السابق ما خلص (بدون تراكم وتأخير).
/// - الجودة تتغير مباشرة من التطبيق.
/// - التطبيق يقدر يوقف البث.
final class SampleHandler: RPBroadcastSampleHandler {

    private let netQueue = DispatchQueue(label: "drb.broadcast.net")
    private let encodeQueue = DispatchQueue(label: "drb.broadcast.encode", qos: .userInteractive)
    private let lock = NSLock()

    // حالة مشتركة (محمية بـ lock)
    private var connection: NWConnection?
    private var isReady = false
    private var isBusy = false          // يوجد إطار قيد الضغط أو الإرسال
    private var quality: MirrorQuality = .medium
    private var lastFrameTime: CFTimeInterval = 0
    private var isFinished = false

    private let ciContext = CIContext(options: [
        .useSoftwareRenderer: false,
        .cacheIntermediates: false
    ])
    private let colorSpace = CGColorSpaceCreateDeviceRGB()

    // MARK: - دورة حياة البث

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        connect()
    }

    override func broadcastFinished() {
        lock.locked {
            isFinished = true
            connection?.cancel()
            connection = nil
            isReady = false
        }
    }

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video,
              let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        let now = CACurrentMediaTime()
        let q: MirrorQuality? = lock.locked {
            guard isReady, !isBusy,
                  now - lastFrameTime >= 1.0 / quality.maxFPS else { return nil }
            isBusy = true
            lastFrameTime = now
            return quality
        }
        guard let q else { return }

        var orientation: CGImagePropertyOrientation?
        if let raw = CMGetAttachment(sampleBuffer, key: RPVideoSampleOrientationKey as CFString, attachmentModeOut: nil) as? NSNumber {
            orientation = CGImagePropertyOrientation(rawValue: raw.uint32Value)
        }

        // نحتفظ بالـ pixel buffer لين يخلص الضغط
        encodeQueue.async { [weak self] in
            guard let self else { return }
            guard let jpeg = self.encode(pixelBuffer, orientation: orientation, quality: q) else {
                self.lock.locked { self.isBusy = false }
                return
            }
            self.send(jpeg)
        }
    }

    // MARK: - الضغط

    private func encode(_ pixelBuffer: CVPixelBuffer,
                        orientation: CGImagePropertyOrientation?,
                        quality: MirrorQuality) -> Data? {
        autoreleasepool {
            var image = CIImage(cvPixelBuffer: pixelBuffer)
            if let orientation, orientation != .up {
                image = image.oriented(orientation)
            }
            let extent = image.extent
            let scale = min(1, quality.maxDimension / max(extent.width, extent.height))
            if scale < 1 {
                image = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
            }
            return ciContext.jpegRepresentation(
                of: image,
                colorSpace: colorSpace,
                options: [kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption: quality.jpegQuality]
            )
        }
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
                self.lock.locked {
                    self.isReady = true
                    self.isBusy = false
                }
                self.receiveCommands(conn)
            case .failed, .cancelled:
                let shouldRetry: Bool = self.lock.locked {
                    guard self.connection === conn else { return false }
                    self.isReady = false
                    self.isBusy = false
                    return !self.isFinished
                }
                // إعادة المحاولة كل ثانية (لو التطبيق مقفل أو انعاد تشغيله)
                if shouldRetry {
                    self.netQueue.asyncAfter(deadline: .now() + 1) { [weak self] in
                        guard let self else { return }
                        let stillCurrent = self.lock.locked { self.connection === conn && !self.isFinished }
                        if stillCurrent { self.connect() }
                    }
                }
            case .waiting:
                conn.cancel()
            default:
                break
            }
        }
        lock.locked { connection = conn }
        conn.start(queue: netQueue)
    }

    private func send(_ jpeg: Data) {
        guard let connection = lock.locked({ connection }) else {
            lock.locked { isBusy = false }
            return
        }
        var packet = MirrorProtocol.frameHeader(length: jpeg.count)
        packet.append(jpeg)
        connection.send(content: packet, completion: .contentProcessed { [weak self] error in
            guard let self else { return }
            self.lock.locked {
                self.isBusy = false
                if error != nil { self.isReady = false }
            }
        })
    }

    /// استقبال الأوامر من التطبيق (الجودة / الإيقاف).
    private func receiveCommands(_ conn: NWConnection) {
        conn.receive(minimumIncompleteLength: 2, maximumLength: 2) { [weak self] data, _, isComplete, error in
            guard let self, let data, data.count == 2, error == nil else { return }
            let bytes = [UInt8](data)
            switch MirrorProtocol.Command(rawValue: bytes[0]) {
            case .setQuality:
                if let q = MirrorQuality(rawValue: bytes[1]) {
                    self.lock.locked { self.quality = q }
                }
            case .stop:
                let error = NSError(domain: "drb", code: 1, userInfo: [
                    NSLocalizedDescriptionKey: "تم إيقاف الانعكاس من تطبيق درب."
                ])
                self.finishBroadcastWithError(error)
                return
            case .none:
                break
            }
            if !isComplete { self.receiveCommands(conn) }
        }
    }
}

private extension NSLock {
    func locked<T>(_ body: () -> T) -> T {
        lock(); defer { unlock() }
        return body()
    }
}
