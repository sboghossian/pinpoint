import Foundation

/// Turns raw notes into ready-to-read issues.
///
/// v1 is a deterministic pass: trim, collapse whitespace, strip leading filler,
/// capitalize. It NEVER invents content — clean + order only.
///
/// TODO(model): optional cheap LLM pass (user's key) for grouping by screen
/// region and light rewriting. Keep it behind this same entry point.
enum AutoStructure {
    private static let fillers = ["um", "uh", "like", "so", "basically", "you know"]

    static func clean(_ raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        s = s.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        for f in fillers where s.lowercased().hasPrefix(f + " ") {
            s = String(s.dropFirst(f.count + 1))
        }
        guard let first = s.first else { return s }
        return first.uppercased() + s.dropFirst()
    }

    static func apply(to session: inout Session) {
        for i in session.pins.indices {
            session.pins[i].noteClean = clean(session.pins[i].noteRaw)
        }
    }
}
