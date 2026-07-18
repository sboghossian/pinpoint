import AppKit

/// Floating translucent capsule pinned top-center: a status dot, pin count +
/// live line, and a transport (Pause/Resume · Stop). Non-activating so it never
/// steals focus from the overlay.
final class HUDPanel: NSPanel {
    enum State { case capturing, paused }

    private let countLabel = NSTextField(labelWithString: "0 pins")
    private let lineLabel  = NSTextField(labelWithString: "click to pin")
    private let dot        = NSView()
    private let pauseButton = NSButton()
    private let stopButton  = NSButton()

    var onToggle: (() -> Void)?
    var onStop: (() -> Void)?

    init(on screen: NSScreen) {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 360, height: 52),
                   styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        isFloatingPanel = true
        becomesKeyOnlyIfNeeded = true
        level = .popUpMenu
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]

        // Translucent rounded capsule.
        let blur = NSVisualEffectView()
        blur.material = .hudWindow
        blur.blendingMode = .behindWindow
        blur.state = .active
        blur.wantsLayer = true
        blur.layer?.cornerRadius = 16
        blur.layer?.masksToBounds = true
        contentView = blur

        dot.wantsLayer = true
        dot.layer?.backgroundColor = NSColor.systemRed.cgColor
        dot.layer?.cornerRadius = 5
        dot.translatesAutoresizingMaskIntoConstraints = false
        pulse()

        countLabel.textColor = .labelColor
        countLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        lineLabel.textColor = .secondaryLabelColor
        lineLabel.font = .systemFont(ofSize: 11)
        lineLabel.lineBreakMode = .byTruncatingTail

        configure(pauseButton, symbol: "pause.fill", action: #selector(toggleTapped))
        configure(stopButton,  symbol: "stop.fill",  action: #selector(stopTapped))
        stopButton.contentTintColor = .systemRed

        let textCol = NSStackView(views: [countLabel, lineLabel])
        textCol.orientation = .vertical
        textCol.alignment = .leading
        textCol.spacing = 1

        let row = NSStackView(views: [dot, textCol, pauseButton, stopButton])
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 12
        row.translatesAutoresizingMaskIntoConstraints = false
        blur.addSubview(row)

        NSLayoutConstraint.activate([
            dot.widthAnchor.constraint(equalToConstant: 10),
            dot.heightAnchor.constraint(equalToConstant: 10),
            row.leadingAnchor.constraint(equalTo: blur.leadingAnchor, constant: 16),
            row.trailingAnchor.constraint(equalTo: blur.trailingAnchor, constant: -16),
            row.centerYAnchor.constraint(equalTo: blur.centerYAnchor),
        ])

        let f = screen.frame
        setFrameTopLeftPoint(NSPoint(x: f.midX - 180, y: f.maxY - 20))
    }

    private func configure(_ button: NSButton, symbol: String, action: Selector) {
        button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 15, weight: .semibold))
        button.imagePosition = .imageOnly
        button.isBordered = false
        button.bezelStyle = .regularSquare
        button.contentTintColor = .labelColor
        button.target = self
        button.action = action
        button.translatesAutoresizingMaskIntoConstraints = false
    }

    private func pulse() {
        let anim = CABasicAnimation(keyPath: "opacity")
        anim.fromValue = 1.0
        anim.toValue = 0.35
        anim.duration = 0.9
        anim.autoreverses = true
        anim.repeatCount = .infinity
        dot.layer?.add(anim, forKey: "pulse")
    }

    @objc private func toggleTapped() { onToggle?() }
    @objc private func stopTapped()   { onStop?() }

    func setCount(_ n: Int) { countLabel.stringValue = "\(n) pin\(n == 1 ? "" : "s")" }

    /// Fed by whisper/Speech partials during voice capture.
    func setTranscript(_ s: String) { if !s.isEmpty { lineLabel.stringValue = s } }

    func setState(_ state: State) {
        switch state {
        case .capturing:
            dot.layer?.backgroundColor = NSColor.systemRed.cgColor
            pulse()
            pauseButton.image = NSImage(systemSymbolName: "pause.fill", accessibilityDescription: nil)?
                .withSymbolConfiguration(.init(pointSize: 15, weight: .semibold))
            lineLabel.stringValue = "click to pin · H pause · esc done"
        case .paused:
            dot.layer?.removeAnimation(forKey: "pulse")
            dot.layer?.backgroundColor = NSColor.systemYellow.cgColor
            pauseButton.image = NSImage(systemSymbolName: "play.fill", accessibilityDescription: nil)?
                .withSymbolConfiguration(.init(pointSize: 15, weight: .semibold))
            lineLabel.stringValue = "paused · Resume or ⌃⌥⌘P to capture"
        }
    }
}
