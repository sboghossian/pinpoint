import Foundation

/// One-key severity tag per pin.
enum Severity: String, Codable, CaseIterable {
    case nit, bug, idea, question

    var color: String {
        switch self {
        case .nit:      return "#8a8f98"
        case .bug:      return "#e5484d"
        case .idea:     return "#f5a623"
        case .question: return "#4c8dff"
        }
    }
}

/// A single feedback marker: a point on a captured frame plus a note.
struct Pin: Codable {
    var n: Int
    var ts: String
    /// Normalized position within its frame (0…1, top-left origin).
    var nx: Double
    var ny: Double
    /// Relative path of the frame this pin sits on, e.g. "shots/frame-1.png".
    var frameFile: String
    /// Verbatim transcript / typed text.
    var noteRaw: String
    /// After the auto-structure pass (nil until run).
    var noteClean: String?
    var severity: Severity
    /// "type" | "voice"
    var source: String
}

/// The single source of truth. Both renderers read from this.
struct Session: Codable {
    var id: String
    var startedAt: String
    var endedAt: String?
    var displayScale: Double
    var pins: [Pin]
}

extension ISO8601DateFormatter {
    static let shared = ISO8601DateFormatter()
}
