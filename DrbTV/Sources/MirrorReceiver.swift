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

    private let queue = DispatchQueue(label: "drb.receiver")
    private var listener: NWListener?
    private var activeConnection: NWConnection?
    private var frameCount = 0
    private var fpsTimer: Timer?
    private var lastFrameDate = Date.distantPast

    private init() {}

    func start() {
        guard listener == nil else { return }
        do {
            let params = NWParameters.tcp
            params.requiredInterfaceType = .loopback
            params.allowLocalEndpointReuse = true
            let listener = try NWListener(using: params, on: NWEndpoint.Port(rawValue: MirrorProtocol.port)!)
            listener.newConnectionHandler = { [weak self] conn in
                self?.accept(conn)
            }
            listener.stateUpdateHandler = { [weak self] state in
                if case .failed = state {
                    self?.listener?.cancel()
                    self?.listener = nil
                    // إعادة التشغيل بعد ثانيتين
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { self?.start() }
                }
            }
            listener.start(queue: queue)
            self.listener = listener
        } catch {
            print("فشل تشغيل المستقبل: \(error)")
        }
        startFpsTimer()
    }

    // MARK: - الاتصالات

    private func accept(_ conn: NWConnection) {
        activeConnection?.cancel()
        activeConnection = conn
        conn.stateUpdateHandler = { [weak self] state in
            switch state {
            case .failed, .cancelled:
                DispatchQueue.main.async {
                    if self?.activeConnection === conn { self?.isStreaming = false }
                }
            default: break
            }
        }
        conn.start(queue: queue)
        readHeader(conn)
    }

    private func readHeader(_ conn: NWConnection) {
        conn.receive(minimumIncompleteLength: 4, maximumLength: 4) { [weak self] data, _, isComplete, error in
            guard let self, let data, data.count == 4, error == nil else {
                conn.cancel(); return
            }
            let length = MirrorProtocol.readLength(data)
            guard length > 0, length < 20_000_000 else { conn.cancel(); return }
            self.readBody(conn, length: length)
            if isComplete { conn.cancel() }
        }
    }

    private func readBody(_ conn: NWConnection, length: Int) {
        conn.receive(minimumIncompleteLength: length, maximumLength: length) { [weak self] data, _, _, error in
            guard let self, let data, data.count == length, error == nil else {
                conn.cancel(); return
            }
            if let image = UIImage(data: data) {
                DispatchQueue.main.async {
                    self.latestFrame = image
                    self.isStreaming = true
                    self.frameCount += 1
                    self.lastFrameDate = Date()
                }
            }
            self.readHeader(conn)
        }
    }

    // MARK: - عداد الإطارات

    private func startFpsTimer() {
        DispatchQueue.main.async {
            self.fpsTimer?.invalidate()
            self.fpsTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                guard let self else { return }
                self.fps = self.frameCount
                self.frameCount = 0
                if Date().timeIntervalSince(self.lastFrameDate) > 3 {
                    self.isStreaming = false
                }
            }
        }
    }
}
