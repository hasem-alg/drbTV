import Foundation
import Network
import UIKit
import Combine

/// يستقبل إطارات الشاشة من امتداد البث (داخل الجوال فقط - loopback).
final class MirrorReceiver: ObservableObject {
    static let shared = MirrorReceiver()

    @Published private(set) var latestFrame: UIImage?
    @Published private(set) var isStreaming = false
    @Published private(set) var fps: Int = 0
    @Published private(set) var kbPerSecond: Int = 0
    @Published private(set) var resolution: CGSize = .zero

    /// الجودة المختارة (تنحفظ وتنرسل للامتداد مباشرة).
    @Published var quality: MirrorQuality {
        didSet {
            UserDefaults.standard.set(Int(quality.rawValue), forKey: "drb.quality")
            pendingLock.lock(); qualityRaw = quality.rawValue; pendingLock.unlock()
            sendCommand(.setQuality, value: quality.rawValue)
        }
    }

    private let queue = DispatchQueue(label: "drb.receiver", qos: .userInteractive)
    private var listener: NWListener?
    private var activeConnection: NWConnection?

    // إحصائيات (على الطابور الرئيسي)
    private var frameCount = 0
    private var byteCount = 0
    private var statsTimer: Timer?
    private var lastFrameDate = Date.distantPast

    /// لو الواجهة لسه ما عرضت الإطار السابق، نتجاهل الجديد بدل ما نكدّس.
    private var displayPending = false
    private let pendingLock = NSLock()
    /// نسخة من الجودة تُقرأ من طابور الشبكة.
    private var qualityRaw: UInt8 = MirrorQuality.medium.rawValue
    /// هل الامتداد متصل (يُقرأ ويُكتب على الطابور الرئيسي فقط).
    private var hasConnection = false

    private init() {
        let saved = UserDefaults.standard.object(forKey: "drb.quality") as? Int
        let q = MirrorQuality(rawValue: UInt8(saved ?? Int(MirrorQuality.medium.rawValue))) ?? .medium
        quality = q
        qualityRaw = q.rawValue

        // لما يرجع التطبيق من الخلفية: iOS ممكن يكون قفل منفذ الاستقبال، فنعيد تشغيله
        NotificationCenter.default.addObserver(
            forName: UIApplication.willEnterForegroundNotification,
            object: nil, queue: .main
        ) { [weak self] _ in
            self?.restartListener()
        }
    }

    private func restartListener() {
        listener?.stateUpdateHandler = nil
        listener?.cancel()
        listener = nil
        start()
    }

    func start() {
        guard listener == nil else { return }
        do {
            let params = NWParameters.tcp
            params.requiredInterfaceType = .loopback
            params.allowLocalEndpointReuse = true
            if let tcp = params.defaultProtocolStack.transportProtocol as? NWProtocolTCP.Options {
                tcp.noDelay = true
            }
            let listener = try NWListener(using: params, on: NWEndpoint.Port(rawValue: MirrorProtocol.port)!)
            listener.newConnectionHandler = { [weak self] conn in
                self?.accept(conn)
            }
            listener.stateUpdateHandler = { [weak self] state in
                if case .failed = state {
                    self?.listener?.cancel()
                    self?.listener = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { self?.start() }
                }
            }
            listener.start(queue: queue)
            self.listener = listener
        } catch {
            print("فشل تشغيل المستقبل: \(error)")
        }
        startStatsTimer()
    }

    /// إيقاف البث (يرسل أمر للامتداد).
    func stopBroadcast() {
        sendCommand(.stop)
        DispatchQueue.main.async {
            self.isStreaming = false
            self.latestFrame = nil
        }
    }

    // MARK: - الاتصالات

    private func accept(_ conn: NWConnection) {
        activeConnection?.cancel()
        activeConnection = conn
        conn.stateUpdateHandler = { [weak self] state in
            switch state {
            case .ready:
                // أول ما يتصل الامتداد نرسل له الجودة المختارة
                guard let self else { return }
                self.pendingLock.lock(); let raw = self.qualityRaw; self.pendingLock.unlock()
                conn.send(content: MirrorProtocol.command(.setQuality, value: raw),
                          completion: .contentProcessed { _ in })
                DispatchQueue.main.async { self.hasConnection = true }
            case .failed, .cancelled:
                guard let self, self.activeConnection === conn else { return }
                self.activeConnection = nil
                DispatchQueue.main.async {
                    self.hasConnection = false
                    self.isStreaming = false
                }
            default: break
            }
        }
        conn.start(queue: queue)
        readHeader(conn)
    }

    private func sendCommand(_ cmd: MirrorProtocol.Command, value: UInt8 = 0) {
        queue.async { [weak self] in
            self?.activeConnection?.send(content: MirrorProtocol.command(cmd, value: value),
                                         completion: .contentProcessed { _ in })
        }
    }

    private func readHeader(_ conn: NWConnection) {
        conn.receive(minimumIncompleteLength: 4, maximumLength: 4) { [weak self] data, _, _, error in
            guard let self, let data, data.count == 4, error == nil else {
                conn.cancel(); return
            }
            let length = MirrorProtocol.readLength(data)
            guard length > 0, length < 20_000_000 else { conn.cancel(); return }
            self.readBody(conn, length: length)
        }
    }

    private func readBody(_ conn: NWConnection, length: Int) {
        conn.receive(minimumIncompleteLength: length, maximumLength: length) { [weak self] data, _, _, error in
            guard let self, let data, data.count == length, error == nil else {
                conn.cancel(); return
            }
            self.handleFrame(data)
            self.readHeader(conn)
        }
    }

    /// فك الصورة خارج الطابور الرئيسي، وعرضها بدون تكديس.
    private func handleFrame(_ data: Data) {
        let skip: Bool = {
            pendingLock.lock(); defer { pendingLock.unlock() }
            if displayPending { return true }
            displayPending = true
            return false
        }()

        let size = data.count
        if skip {
            DispatchQueue.main.async { self.byteCount += size }
            return
        }

        // فك ضغط JPEG هنا (مو في الواجهة) عشان ما يثقّل العرض
        let image = UIImage(data: data)?.preparingForDisplay()

        DispatchQueue.main.async {
            self.pendingLock.lock(); self.displayPending = false; self.pendingLock.unlock()
            guard let image else { return }
            self.latestFrame = image
            if self.resolution != image.size { self.resolution = image.size }
            if !self.isStreaming { self.isStreaming = true }
            self.frameCount += 1
            self.byteCount += size
            self.lastFrameDate = Date()
        }
    }

    // MARK: - الإحصائيات

    private func startStatsTimer() {
        DispatchQueue.main.async {
            self.statsTimer?.invalidate()
            self.statsTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                guard let self else { return }
                self.fps = self.frameCount
                self.kbPerSecond = self.byteCount / 1024
                self.frameCount = 0
                self.byteCount = 0
                // لو الشاشة ثابتة الآيفون ما يرسل إطارات، فنعتبره شغال لين ينقطع الاتصال
                if !self.hasConnection || Date().timeIntervalSince(self.lastFrameDate) > 30 {
                    if self.isStreaming { self.isStreaming = false }
                }
            }
        }
    }
}
