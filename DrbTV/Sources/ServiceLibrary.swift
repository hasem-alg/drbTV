import Foundation
import UniformTypeIdentifiers
import AVFoundation
import Combine

enum LibraryKind: String, Codable {
    case image, pdf, video, audio, other

    var icon: String {
        switch self {
        case .image: return "photo"
        case .pdf: return "doc.richtext"
        case .video: return "film"
        case .audio: return "music.note"
        case .other: return "doc"
        }
    }

    static func from(_ url: URL) -> LibraryKind {
        guard let type = UTType(filenameExtension: url.pathExtension) else { return .other }
        if type.conforms(to: .pdf) { return .pdf }
        if type.conforms(to: .image) { return .image }
        if type.conforms(to: .audio) { return .audio }
        if type.conforms(to: .movie) { return .video }
        return .other
    }
}

struct LibraryItem: Codable, Identifiable, Equatable {
    let id: UUID
    let title: String
    let storedName: String
    let kind: LibraryKind
    let added: Date
}

@MainActor
final class ServiceLibrary: ObservableObject {
    static let shared = ServiceLibrary()
    @Published private(set) var items: [LibraryItem] = []
    @Published var errorMessage: String?

    private let directory: URL
    private var index: URL { directory.appendingPathComponent("index.json") }

    private init() {
        directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("DrbLibrary", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: index.path) {
                items = try JSONDecoder().decode([LibraryItem].self, from: Data(contentsOf: index))
            }
        } catch {
            errorMessage = "Library operation failed"
        }
    }

    func url(for item: LibraryItem) -> URL {
        directory.appendingPathComponent(item.storedName)
    }

    private func save() throws {
        try JSONEncoder().encode(items).write(to: index, options: .atomic)
    }

    func importFiles(_ urls: [URL]) {
        for source in urls {
            let scoped = source.startAccessingSecurityScopedResource()
            defer { if scoped { source.stopAccessingSecurityScopedResource() } }
            do {
                let kind = LibraryKind.from(source)
                guard kind != .other else { throw CocoaError(.fileReadUnsupportedScheme) }
                let id = UUID()
                let name = id.uuidString + "." + source.pathExtension.lowercased()
                let destination = directory.appendingPathComponent(name)
                try FileManager.default.copyItem(at: source, to: destination)
                let item = LibraryItem(id: id, title: source.lastPathComponent,
                                       storedName: name, kind: kind, added: Date())
                items.insert(item, at: 0)
                do { try save() } catch {
                    items.removeAll { $0.id == id }
                    try? FileManager.default.removeItem(at: destination)
                    throw error
                }
            } catch {
                errorMessage = "Library operation failed"
            }
        }
    }

    func remove(_ item: LibraryItem) {
        do {
            let previous = items
            items.removeAll { $0.id == item.id }
            do { try save() } catch { items = previous; throw error }
            try FileManager.default.removeItem(at: url(for: item))
        } catch {
            errorMessage = "Library operation failed"
        }
    }
}

@MainActor
final class AudioPlayback: NSObject, ObservableObject, AVAudioPlayerDelegate {
    static let shared = AudioPlayback()
    @Published private(set) var current: LibraryItem?
    @Published private(set) var playing = false
    @Published private(set) var position: Double = 0
    @Published private(set) var duration: Double = 0
    @Published var errorMessage: String?
    private var player: AVAudioPlayer?
    private var timer: Timer?

    func play(_ item: LibraryItem) {
        if current?.id == item.id, let player {
            if playing { player.pause(); playing = false; stopTimer() }
            else { resume() }
            return
        }
        stop()
        do {
            let audio = try AVAudioPlayer(contentsOf: ServiceLibrary.shared.url(for: item))
            audio.delegate = self
            audio.prepareToPlay()
            player = audio
            current = item
            duration = audio.duration
            resume()
        } catch {
            errorMessage = "Audio playback failed"
        }
    }

    private func resume() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
            guard let player, player.play() else { throw CocoaError(.fileReadUnknown) }
            playing = true
            stopTimer()
            timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
                Task { @MainActor in
                    guard let self else { return }
                    self.position = self.player?.currentTime ?? 0
                    if self.player?.isPlaying != true { self.playing = false; self.stopTimer() }
                }
            }
        } catch {
            playing = false
            errorMessage = "Audio playback failed"
        }
    }

    func skip(by offset: Int) {
        let tracks = ServiceLibrary.shared.items.filter { $0.kind == .audio }
        guard !tracks.isEmpty else { return }
        guard let index = tracks.firstIndex(where: { $0.id == current?.id }) else {
            play(tracks[0]); return
        }
        let next = index + offset
        guard tracks.indices.contains(next) else { return }
        play(tracks[next])
    }

    func seek(_ time: Double) {
        guard let player else { return }
        player.currentTime = min(max(0, time), duration)
        position = player.currentTime
    }

    func stop() {
        player?.stop()
        player = nil
        current = nil
        playing = false
        position = 0
        duration = 0
        stopTimer()
    }

    private func stopTimer() { timer?.invalidate(); timer = nil }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor [weak self] in
            guard let self, self.player === player else { return }
            self.playing = false
            self.position = self.duration
            self.player?.currentTime = 0
            self.stopTimer()
            if flag { self.skip(by: 1) }
        }
    }
}
