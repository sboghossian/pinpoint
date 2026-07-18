import AppKit

private final class FlippedView: NSView { override var isFlipped: Bool { true } }

/// The end-of-session experience, matching the flow sketch:
///   reasoning beat  →  result card (one big Copy)  →  "paste anywhere" modal.
/// Delete junk pins inline; Copy / Open-in-AI / Export all finalize first.
final class ResultWindow: NSObject {
    private let window: NSWindow
    private var session: Session

    /// Writes the (edited) session to disk + clipboard; returns the folder.
    var onFinalize: ((Session) -> URL?)?
    var onClose: (() -> Void)?

    private let docView = FlippedView()
    private let scroll = NSScrollView()

    init(session: Session) {
        self.session = session
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 480, height: 460),
                          styleMask: [.titled, .closable, .fullSizeContentView],
                          backing: .buffered, defer: false)
        super.init()
        window.title = "Pinpoint"
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.center()
    }

    func show() {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        showReasoning()
    }

    private func swap(to view: NSView) {
        view.frame = NSRect(origin: .zero, size: window.contentLayoutRect.size)
        view.autoresizingMask = [.width, .height]
        window.contentView = view
    }

    // MARK: 1 — reasoning beat

    private func showReasoning() {
        let v = NSView()
        let spinner = NSProgressIndicator()
        spinner.style = .spinning
        spinner.controlSize = .regular
        spinner.startAnimation(nil)
        spinner.translatesAutoresizingMaskIntoConstraints = false

        let n = session.pins.count
        let label = NSTextField(labelWithString: "Structuring your \(n) note\(n == 1 ? "" : "s")…")
        label.font = .systemFont(ofSize: 15, weight: .medium)
        label.textColor = .secondaryLabelColor
        label.translatesAutoresizingMaskIntoConstraints = false

        v.addSubview(spinner)
        v.addSubview(label)
        NSLayoutConstraint.activate([
            spinner.centerXAnchor.constraint(equalTo: v.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: v.centerYAnchor, constant: -14),
            label.centerXAnchor.constraint(equalTo: v.centerXAnchor),
            label.topAnchor.constraint(equalTo: spinner.bottomAnchor, constant: 14),
        ])
        swap(to: v)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
            self?.showResult()
        }
    }

    // MARK: 2 — result card

    private func showResult() {
        let v = NSView()
        let pad: CGFloat = 20
        let w = window.contentLayoutRect.size.width
        let h = window.contentLayoutRect.size.height

        let n = session.pins.count
        let title = NSTextField(labelWithString: "Feedback ready — \(n) note\(n == 1 ? "" : "s")")
        title.font = .systemFont(ofSize: 17, weight: .semibold)
        title.frame = NSRect(x: pad, y: h - 44, width: w - pad * 2, height: 24)
        title.autoresizingMask = [.width, .minYMargin]
        v.addSubview(title)

        // list
        let barH: CGFloat = 96
        scroll.frame = NSRect(x: pad, y: barH, width: w - pad * 2, height: h - 44 - barH - 8)
        scroll.autoresizingMask = [.width, .height]
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        scroll.wantsLayer = true
        scroll.layer?.cornerRadius = 8
        docView.frame = NSRect(x: 0, y: 0, width: scroll.contentSize.width, height: 10)
        docView.autoresizingMask = [.width]
        scroll.documentView = docView
        v.addSubview(scroll)
        rebuildRows()

        // primary Copy button — big, default blue
        let copy = NSButton(title: "Copy feedback", target: self, action: #selector(copyTapped))
        copy.bezelStyle = .rounded
        copy.controlSize = .large
        copy.keyEquivalent = "\r"
        copy.frame = NSRect(x: pad, y: 52, width: w - pad * 2, height: 34)
        copy.autoresizingMask = [.width, .minYMargin]
        v.addSubview(copy)

        // secondary actions
        var x = pad
        func mini(_ t: String, _ sel: Selector, _ bw: CGFloat) {
            let b = NSButton(title: t, target: self, action: sel)
            b.bezelStyle = .rounded
            b.font = .systemFont(ofSize: 11)
            b.frame = NSRect(x: x, y: 14, width: bw, height: 26)
            b.autoresizingMask = [.minYMargin]
            v.addSubview(b)
            x += bw + 6
        }
        mini("Open Claude", #selector(openClaude), 100)
        mini("ChatGPT", #selector(openChatGPT), 78)
        mini("Export", #selector(exportSave), 66)

        swap(to: v)
    }

    private func rebuildRows() {
        docView.subviews.forEach { $0.removeFromSuperview() }
        let rowH: CGFloat = 34
        let width = scroll.contentSize.width

        for (i, pin) in session.pins.enumerated() {
            let row = NSView(frame: NSRect(x: 0, y: CGFloat(i) * rowH, width: width, height: rowH))
            row.autoresizingMask = [.width]

            let dot = NSView(frame: NSRect(x: 10, y: 11, width: 12, height: 12))
            dot.wantsLayer = true
            dot.layer?.backgroundColor = NSColor(hex: pin.severity.color).cgColor
            dot.layer?.cornerRadius = 6
            row.addSubview(dot)

            let note = pin.noteClean ?? pin.noteRaw
            let label = NSTextField(labelWithString: "\(i + 1). \(note.isEmpty ? "(no note)" : note)")
            label.frame = NSRect(x: 30, y: 8, width: width - 70, height: 18)
            label.lineBreakMode = .byTruncatingTail
            label.autoresizingMask = [.width]
            row.addSubview(label)

            let del = NSButton()
            del.image = NSImage(systemSymbolName: "xmark.circle.fill", accessibilityDescription: "delete")
            del.imagePosition = .imageOnly
            del.isBordered = false
            del.contentTintColor = .tertiaryLabelColor
            del.target = self
            del.action = #selector(deleteRow(_:))
            del.tag = i
            del.frame = NSRect(x: width - 30, y: 7, width: 20, height: 20)
            del.autoresizingMask = [.minXMargin]
            row.addSubview(del)

            docView.addSubview(row)
        }
        docView.frame = NSRect(x: 0, y: 0, width: width,
                               height: max(CGFloat(session.pins.count) * rowH, scroll.contentSize.height))
    }

    // MARK: 3 — paste-anywhere confirmation

    private func showPasteAnywhere() {
        let v = NSView()
        let check = NSImageView()
        check.image = NSImage(systemSymbolName: "checkmark.circle.fill", accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 48, weight: .regular))
        check.contentTintColor = .systemGreen
        check.translatesAutoresizingMaskIntoConstraints = false

        let title = NSTextField(labelWithString: "Copied to clipboard")
        title.font = .systemFont(ofSize: 18, weight: .semibold)
        title.alignment = .center
        title.translatesAutoresizingMaskIntoConstraints = false

        let sub = NSTextField(wrappingLabelWithString: "Paste anywhere — Claude, ChatGPT, Cursor, any AI. Your screenshots are saved in the session folder; drag them in alongside the prompt.")
        sub.font = .systemFont(ofSize: 13)
        sub.textColor = .secondaryLabelColor
        sub.alignment = .center
        sub.isEditable = false
        sub.isBordered = false
        sub.drawsBackground = false
        sub.translatesAutoresizingMaskIntoConstraints = false

        let reveal = NSButton(title: "Reveal screenshots", target: self, action: #selector(revealShots))
        reveal.bezelStyle = .rounded
        let done = NSButton(title: "Done", target: self, action: #selector(doneTapped))
        done.bezelStyle = .rounded
        done.keyEquivalent = "\r"
        let buttons = NSStackView(views: [reveal, done])
        buttons.orientation = .horizontal
        buttons.spacing = 10
        buttons.translatesAutoresizingMaskIntoConstraints = false

        v.addSubview(check); v.addSubview(title); v.addSubview(sub); v.addSubview(buttons)
        NSLayoutConstraint.activate([
            check.centerXAnchor.constraint(equalTo: v.centerXAnchor),
            check.centerYAnchor.constraint(equalTo: v.centerYAnchor, constant: -70),
            title.centerXAnchor.constraint(equalTo: v.centerXAnchor),
            title.topAnchor.constraint(equalTo: check.bottomAnchor, constant: 16),
            sub.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 40),
            sub.trailingAnchor.constraint(equalTo: v.trailingAnchor, constant: -40),
            sub.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 10),
            buttons.centerXAnchor.constraint(equalTo: v.centerXAnchor),
            buttons.topAnchor.constraint(equalTo: sub.bottomAnchor, constant: 22),
        ])
        swap(to: v)
    }

    // MARK: actions

    @objc private func deleteRow(_ sender: NSButton) {
        let i = sender.tag
        guard session.pins.indices.contains(i) else { return }
        session.pins.remove(at: i)
        renumber()
        rebuildRows()
    }

    @objc private func copyTapped() {
        _ = onFinalize?(prepared())
        showPasteAnywhere()
    }

    @objc private func openClaude()  { handoff("https://claude.ai/new") }
    @objc private func openChatGPT() { handoff("https://chatgpt.com/") }

    private func handoff(_ urlString: String) {
        let folder = onFinalize?(prepared())
        if let url = URL(string: urlString) { NSWorkspace.shared.open(url) }
        if let folder { NSWorkspace.shared.activateFileViewerSelecting([folder]) }
        showPasteAnywhere()
    }

    @objc private func exportSave() {
        if let folder = onFinalize?(prepared()) {
            NSWorkspace.shared.activateFileViewerSelecting([folder])
        }
        close()
    }

    @objc private func revealShots() {
        if let folder = onFinalize?(prepared()) {
            NSWorkspace.shared.activateFileViewerSelecting([folder])
        }
    }

    @objc private func doneTapped() { close() }

    // MARK: helpers

    private func renumber() { for i in session.pins.indices { session.pins[i].n = i + 1 } }
    private func prepared() -> Session { renumber(); return session }

    private func close() {
        window.orderOut(nil)
        NSApp.setActivationPolicy(.accessory)
        onClose?()
    }
}
