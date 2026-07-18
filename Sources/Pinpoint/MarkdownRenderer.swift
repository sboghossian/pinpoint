import Foundation

/// The model payload: markdown prompt that references PNGs in `shots/`.
/// This is what lands on the clipboard and what "Send to AI" would carry.
enum MarkdownRenderer {
    static func render(_ session: Session) -> String {
        let n = session.pins.count
        var out = "# Screen feedback — \(n) note\(n == 1 ? "" : "s")\n\n"
        out += "Feedback captured with Pinpoint. Each item references its screenshot in `shots/`; "
        out += "the marker number matches the numbered dot drawn on that image.\n\n"
        for pin in session.pins {
            let note = pin.noteClean ?? pin.noteRaw
            out += "### \(pin.n). [\(pin.severity.rawValue)] \(note.isEmpty ? "(no note)" : note)\n"
            out += "See `\(pin.frameFile)` — marker \(pin.n).\n\n"
        }
        return out
    }
}
