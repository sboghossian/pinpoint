import AppKit

protocol OverlayViewDelegate: AnyObject {
    func overlay(_ view: OverlayView, didPlacePinAt normalized: CGPoint, note: String, severity: Severity, source: String)
    func overlayDidRequestStop()
    func overlayDidRequestPause()
}

/// A frozen full-screen frame. Click anywhere to drop a numbered pin; each pin
/// gets an inline note + severity. Esc = done, H = pause to navigate.
final class OverlayView: NSView {
    private let frozen: NSImage
    weak var delegate: OverlayViewDelegate?

    private var placed: [(point: CGPoint, severity: Severity, n: Int)] = []
    private var editor: NoteEditorView?
    private var pending: CGPoint?  // normalized

    init(frame: NSRect, image: CGImage) {
        self.frozen = NSImage(cgImage: image, size: NSSize(width: image.width, height: image.height))
        super.init(frame: frame)
        wantsLayer = true
    }
    required init?(coder: NSCoder) { fatalError("not implemented") }

    override var isFlipped: Bool { true }          // top-left origin, matches image + clicks
    override var acceptsFirstResponder: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        frozen.draw(in: bounds)
        NSColor.black.withAlphaComponent(0.16).setFill()
        bounds.fill()

        for m in placed {
            let c = CGPoint(x: m.point.x * bounds.width, y: m.point.y * bounds.height)
            let rect = CGRect(x: c.x - 12, y: c.y - 12, width: 24, height: 24)
            let path = NSBezierPath(ovalIn: rect)
            NSColor(hex: m.severity.color).setFill(); path.fill()
            NSColor.white.setStroke(); path.lineWidth = 2; path.stroke()
            let s = "\(m.n)" as NSString
            let attrs: [NSAttributedString.Key: Any] = [
                .foregroundColor: NSColor.white,
                .font: NSFont.boldSystemFont(ofSize: 12),
            ]
            let sz = s.size(withAttributes: attrs)
            s.draw(at: CGPoint(x: c.x - sz.width / 2, y: c.y - sz.height / 2), withAttributes: attrs)
        }
    }

    override func mouseDown(with event: NSEvent) {
        guard editor == nil else { return }
        let pt = convert(event.locationInWindow, from: nil)
        pending = CGPoint(x: pt.x / bounds.width, y: pt.y / bounds.height)
        showEditor(at: pt)
    }

    private func showEditor(at point: CGPoint) {
        let w: CGFloat = 300, h: CGFloat = 140
        let x = min(max(point.x, 0), bounds.width - w)
        let y = min(max(point.y, 0), bounds.height - h)
        let ed = NoteEditorView(frame: NSRect(x: x, y: y, width: w, height: h))
        ed.onCommit = { [weak self] text, sev, source in self?.commitPin(text, sev, source) }
        ed.onCancel = { [weak self] in self?.dismissEditor() }
        addSubview(ed)
        editor = ed
        DispatchQueue.main.async { ed.focus() }
    }

    private func commitPin(_ text: String, _ severity: Severity, _ source: String) {
        guard let norm = pending else { return }
        placed.append((norm, severity, placed.count + 1))
        delegate?.overlay(self, didPlacePinAt: norm, note: text, severity: severity, source: source)
        dismissEditor()
        needsDisplay = true
    }

    private func dismissEditor() {
        editor?.removeFromSuperview()
        editor = nil
        pending = nil
        window?.makeFirstResponder(self)
    }

    override func keyDown(with event: NSEvent) {
        guard editor == nil else { super.keyDown(with: event); return }
        switch event.keyCode {
        case 53: delegate?.overlayDidRequestStop()    // esc
        case 4:  delegate?.overlayDidRequestPause()   // h
        default: super.keyDown(with: event)
        }
    }
}
