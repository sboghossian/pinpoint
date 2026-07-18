import AppKit

/// Lightweight auto-dismissing status pill. Avoids UNUserNotification (which
/// needs a signed bundle + authorization) so the scaffold works from `swift run`.
enum Toast {
    static func show(_ message: String) {
        DispatchQueue.main.async {
            guard let screen = NSScreen.main else { return }
            let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 400, height: 40),
                                styleMask: [.borderless, .nonactivatingPanel],
                                backing: .buffered, defer: false)
            panel.level = .statusBar
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = true

            let bg = NSView(frame: NSRect(x: 0, y: 0, width: 400, height: 40))
            bg.wantsLayer = true
            bg.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.85).cgColor
            bg.layer?.cornerRadius = 10

            let label = NSTextField(labelWithString: message)
            label.textColor = .white
            label.font = .systemFont(ofSize: 13)
            label.frame = NSRect(x: 14, y: 10, width: 372, height: 20)
            bg.addSubview(label)
            panel.contentView = bg

            let f = screen.frame
            panel.setFrameTopLeftPoint(NSPoint(x: f.midX - 200, y: f.maxY - 60))
            panel.orderFrontRegardless()
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { panel.orderOut(nil) }
        }
    }
}
