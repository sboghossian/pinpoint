import AppKit

/// Inline editor shown at a click point: note field, voice + AI-tidy actions,
/// and severity chips. Reports whether the note came from voice or typing.
final class NoteEditorView: NSView, NSTextFieldDelegate {
    private let field = NSTextField()
    private let micButton = NSButton()
    private let tidyButton = NSButton()
    private var chips: [Severity: NSButton] = [:]

    private var severity: Severity = .bug
    private let tidier: QuickEditor = LocalTidy()
    private var transcriber: Transcriber?
    private var listening = false
    private var usedVoice = false

    /// (text, severity, source) where source is "voice" or "type".
    var onCommit: ((String, Severity, String) -> Void)?
    var onCancel: (() -> Void)?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
        layer?.cornerRadius = 8
        layer?.shadowOpacity = 0.3
        layer?.shadowRadius = 12
        layer?.shadowOffset = .zero

        field.placeholderString = "Note…  ⏎ save · esc cancel"
        field.font = .systemFont(ofSize: 13)
        field.delegate = self
        field.target = self
        field.action = #selector(commit)
        field.translatesAutoresizingMaskIntoConstraints = false
        addSubview(field)

        micButton.title = "🎤 Talk"
        micButton.bezelStyle = .rounded
        micButton.font = .systemFont(ofSize: 11)
        micButton.target = self
        micButton.action = #selector(toggleMic)

        tidyButton.title = "✨ Tidy"
        tidyButton.bezelStyle = .rounded
        tidyButton.font = .systemFont(ofSize: 11)
        tidyButton.target = self
        tidyButton.action = #selector(tidy)

        let actionRow = NSStackView(views: [micButton, tidyButton])
        actionRow.orientation = .horizontal
        actionRow.spacing = 6
        actionRow.translatesAutoresizingMaskIntoConstraints = false

        let chipRow = NSStackView()
        chipRow.orientation = .horizontal
        chipRow.spacing = 4
        chipRow.translatesAutoresizingMaskIntoConstraints = false
        for sev in Severity.allCases {
            let b = NSButton(title: sev.rawValue, target: self, action: #selector(pickSeverity(_:)))
            b.setButtonType(.pushOnPushOff)
            b.bezelStyle = .rounded
            b.font = .systemFont(ofSize: 11)
            b.tag = Severity.allCases.firstIndex(of: sev) ?? 0
            b.state = (sev == severity) ? .on : .off
            chips[sev] = b
            chipRow.addArrangedSubview(b)
        }

        addSubview(actionRow)
        addSubview(chipRow)

        NSLayoutConstraint.activate([
            field.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            field.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            field.topAnchor.constraint(equalTo: topAnchor, constant: 10),
            actionRow.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            actionRow.topAnchor.constraint(equalTo: field.bottomAnchor, constant: 8),
            chipRow.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            chipRow.topAnchor.constraint(equalTo: actionRow.bottomAnchor, constant: 8),
            chipRow.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10),
        ])
    }
    required init?(coder: NSCoder) { fatalError("not implemented") }

    func focus() { window?.makeFirstResponder(field) }

    // MARK: voice

    @objc private func toggleMic() {
        if listening { stopListening() } else { beginListening() }
    }

    private func beginListening() {
        SpeechTranscriber.requestAuthorization { [weak self] ok in
            guard let self else { return }
            guard ok else { Toast.show("Enable Speech Recognition in Privacy & Security."); return }
            let t = SpeechTranscriber()
            guard t.isAvailable else { Toast.show("Speech recognition unavailable right now."); return }
            self.transcriber = t
            self.usedVoice = true
            t.onPartial = { [weak self] text in self?.field.stringValue = text }
            t.start()
            self.listening = true
            self.micButton.title = "◉ Stop"
        }
    }

    private func stopListening() {
        let final = transcriber?.stop() ?? ""
        if !final.isEmpty { field.stringValue = final }
        transcriber = nil
        listening = false
        micButton.title = "🎤 Talk"
    }

    // MARK: tidy

    @objc private func tidy() { field.stringValue = tidier.tidy(field.stringValue) }

    // MARK: severity + commit

    @objc private func pickSeverity(_ sender: NSButton) {
        severity = Severity.allCases[sender.tag]
        for (s, b) in chips { b.state = (s == severity) ? .on : .off }
        window?.makeFirstResponder(field)
    }

    @objc private func commit() {
        if listening { stopListening() }
        onCommit?(field.stringValue, severity, usedVoice ? "voice" : "type")
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        if commandSelector == #selector(NSResponder.cancelOperation(_:)) {
            if listening { stopListening() }
            onCancel?()
            return true
        }
        return false
    }
}
