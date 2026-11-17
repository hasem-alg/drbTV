import Foundation

/// إعدادات الاتصال المشتركة بين امتداد البث والتطبيق.
/// الامتداد يرسل كل إطار كـ JPEG عبر TCP محلي (127.0.0.1)،
/// وكل إطار يسبقه طوله في 4 بايت (Big Endian).
enum MirrorProtocol {
    static let host = "127.0.0.1"
    static let port: UInt16 = 47652

    /// أقصى عرض/ارتفاع للإطار المرسل (يقلل استهلاك الذاكرة في الامتداد).
    static let maxDimension: CGFloat = 1280

    /// عدد الإطارات في الثانية.
    static let framesPerSecond: Double = 15

    /// جودة ضغط JPEG.
    static let jpegQuality: CGFloat = 0.55

    static func frameHeader(length: Int) -> Data {
        var be = UInt32(length).bigEndian
        return Data(bytes: &be, count: 4)
    }

    static func readLength(_ data: Data) -> Int {
        data.prefix(4).reduce(0) { ($0 << 8) | Int($1) }
    }
}
