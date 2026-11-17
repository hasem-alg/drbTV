import Foundation
import CoreGraphics

/// إعدادات الاتصال المشتركة بين امتداد البث والتطبيق.
///
/// الامتداد → التطبيق: كل إطار JPEG يسبقه طوله في 4 بايت (Big Endian).
/// التطبيق → الامتداد: أوامر من بايتين [نوع الأمر، القيمة].
enum MirrorProtocol {
    static let host = "127.0.0.1"
    static let port: UInt16 = 47652

    static func frameHeader(length: Int) -> Data {
        var be = UInt32(length).bigEndian
        return Data(bytes: &be, count: 4)
    }

    static func readLength(_ data: Data) -> Int {
        data.prefix(4).reduce(0) { ($0 << 8) | Int($1) }
    }

    // MARK: - الأوامر

    enum Command: UInt8 {
        case setQuality = 1   // القيمة = رقم الجودة
        case stop = 2         // إيقاف البث
    }

    static func command(_ cmd: Command, value: UInt8 = 0) -> Data {
        Data([cmd.rawValue, value])
    }
}

/// مستويات الجودة.
enum MirrorQuality: UInt8, CaseIterable, Identifiable {
    case low = 0
    case medium = 1
    case high = 2

    var id: UInt8 { rawValue }

    var title: String {
        switch self {
        case .low: return "سريعة"
        case .medium: return "متوازنة"
        case .high: return "عالية"
        }
    }

    var subtitle: String {
        switch self {
        case .low: return "أقل تأخير وأخف على البطارية"
        case .medium: return "الأنسب لأغلب الاستخدام"
        case .high: return "أوضح صورة، استهلاك أعلى"
        }
    }

    /// أقصى عرض/ارتفاع للإطار.
    var maxDimension: CGFloat {
        switch self {
        case .low: return 960
        case .medium: return 1280
        case .high: return 1600
        }
    }

    /// جودة ضغط JPEG.
    var jpegQuality: CGFloat {
        switch self {
        case .low: return 0.45
        case .medium: return 0.6
        case .high: return 0.75
        }
    }

    /// أقصى عدد إطارات في الثانية.
    var maxFPS: Double {
        switch self {
        case .low: return 30
        case .medium: return 30
        case .high: return 24
        }
    }
}
