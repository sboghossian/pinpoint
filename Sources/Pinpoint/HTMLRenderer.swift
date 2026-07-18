import AppKit

/// The human artifact: one self-contained HTML file with base64 frames and
/// numbered dots overlaid at each pin's normalized position.
enum HTMLRenderer {
    static func render(_ session: Session, frames: [String: CGImage]) -> String {
        var order: [String] = []
        var byFrame: [String: [Pin]] = [:]
        for pin in session.pins {
            if byFrame[pin.frameFile] == nil { order.append(pin.frameFile) }
            byFrame[pin.frameFile, default: []].append(pin)
        }

        var figures = ""
        for frameFile in order {
            let b64 = frames[frameFile].map { ImageUtil.base64PNG($0) } ?? ""
            var dots = ""
            for pin in byFrame[frameFile] ?? [] {
                dots += "<div class=\"pin\" style=\"left:\(pin.nx * 100)%;top:\(pin.ny * 100)%;background:\(pin.severity.color)\">\(pin.n)</div>"
            }
            figures += "<figure class=\"frame\"><div class=\"shot\"><img src=\"data:image/png;base64,\(b64)\" alt=\"frame\">\(dots)</div></figure>"
        }

        var list = ""
        for pin in session.pins {
            let note = pin.noteClean ?? pin.noteRaw
            list += "<li><span class=\"badge\" style=\"background:\(pin.severity.color)\">\(pin.n) · \(pin.severity.rawValue)</span> \(escape(note.isEmpty ? "(no note)" : note))</li>"
        }

        let n = session.pins.count
        return """
        <!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
        <title>Pinpoint feedback</title>
        <style>
          :root{color-scheme:light dark}
          body{font:15px/1.5 -apple-system,system-ui,sans-serif;max-width:900px;margin:40px auto;padding:0 20px}
          h1{font-size:22px;margin:0 0 20px}
          ol{padding:0;list-style:none;margin:0 0 32px}
          ol li{margin:8px 0}
          .badge{display:inline-block;color:#fff;border-radius:6px;padding:1px 7px;font-size:12px;font-weight:600;margin-right:6px}
          .frame{margin:0 0 28px}
          .shot{position:relative;display:inline-block;border-radius:10px;overflow:hidden;box-shadow:0 2px 24px rgba(0,0,0,.28);max-width:100%}
          .shot img{display:block;max-width:100%;height:auto}
          .pin{position:absolute;transform:translate(-50%,-50%);min-width:22px;height:22px;border-radius:11px;color:#fff;font:600 12px/22px sans-serif;text-align:center;padding:0 5px;box-shadow:0 0 0 2px #fff}
        </style></head><body>
        <h1>Feedback — \(n) note\(n == 1 ? "" : "s")</h1>
        <ol>\(list)</ol>
        \(figures)
        </body></html>
        """
    }

    private static func escape(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;")
         .replacingOccurrences(of: "<", with: "&lt;")
         .replacingOccurrences(of: ">", with: "&gt;")
    }
}
