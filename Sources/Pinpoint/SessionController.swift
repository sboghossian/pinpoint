import AppKit

/// Owns one feedback session end-to-end: capture → pin → review → export.
final class SessionController: NSObject, OverlayViewDelegate {
    private enum State { case idle, capturing, paused }

    private var session: Session?
    private var frames: [String: CGImage] = [:]   // frameFile -> image
    private var currentFrameFile: String?
    private var frameCount = 0
    private var state: State = .idle

    private var overlay: OverlayWindow?
    private var hud: HUDPanel?
    private var result: ResultWindow?
    private var lastOutputDir: URL?

    var isActive: Bool { state != .idle }

    // MARK: hotkey entry

    /// ⌥Space: start a session, capture the next frame, or resume from paused.
    func toggleOrCapture() {
        switch state {
        case .idle:      start()
        case .capturing: captureFrame()
        case .paused:    captureFrame()
        }
    }

    func start() {
        let now = ISO8601DateFormatter.shared.string(from: Date())
        session = Session(id: UUID().uuidString, startedAt: now, endedAt: nil,
                          displayScale: Double(NSScreen.main?.backingScaleFactor ?? 2), pins: [])
        frames.removeAll()
        frameCount = 0
        captureFrame(first: true)
    }

    private func captureFrame(first: Bool = false) {
        Task { @MainActor in
            guard let frame = await ScreenCapture.captureUnderCursor() else {
                Toast.show("Couldn't capture — enable Screen Recording in System Settings ▸ Privacy.")
                if first { session = nil; state = .idle }
                return
            }
            frameCount += 1
            let file = "shots/frame-\(frameCount).png"
            frames[file] = frame.image
            currentFrameFile = file
            state = .capturing
            showOverlay(image: frame.image, on: frame.screen)
        }
    }

    private func showOverlay(image: CGImage, on screen: NSScreen) {
        dismissOverlay()
        let win = OverlayWindow(contentRect: screen.frame, styleMask: [.borderless],
                                backing: .buffered, defer: false)
        win.level = .floating
        win.isOpaque = true
        win.backgroundColor = .black
        win.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        let view = OverlayView(frame: NSRect(origin: .zero, size: screen.frame.size), image: image)
        view.delegate = self
        win.contentView = view
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        win.makeFirstResponder(view)
        overlay = win

        if hud == nil {
            let h = HUDPanel(on: screen)
            h.onToggle = { [weak self] in self?.pauseResume() }
            h.onStop = { [weak self] in self?.stop() }
            h.orderFront(nil)
            hud = h
        }
        hud?.setState(.capturing)
        hud?.setCount(session?.pins.count ?? 0)
    }

    private func dismissOverlay() {
        overlay?.orderOut(nil)
        overlay = nil
    }

    // MARK: pause / resume

    func pauseResume() {
        switch state {
        case .capturing: pause()
        case .paused:    captureFrame()
        case .idle:      break
        }
    }

    private func pause() {
        dismissOverlay()
        state = .paused
        hud?.setState(.paused)
        Toast.show("Paused — navigate, then Resume or ⌥Space to capture the next frame.")
    }

    // MARK: OverlayViewDelegate

    func overlay(_ view: OverlayView, didPlacePinAt normalized: CGPoint, note: String, severity: Severity, source: String) {
        guard var s = session, let file = currentFrameFile else { return }
        s.pins.append(Pin(n: s.pins.count + 1,
                          ts: ISO8601DateFormatter.shared.string(from: Date()),
                          nx: Double(normalized.x), ny: Double(normalized.y),
                          frameFile: file, noteRaw: note, noteClean: nil,
                          severity: severity, source: source))
        session = s
        hud?.setCount(s.pins.count)
    }

    func overlayDidRequestStop() { stop() }
    func overlayDidRequestPause() { pause() }

    // MARK: finish → review → export

    func stop() {
        guard var s = session else { return }
        dismissOverlay()
        hud?.orderOut(nil)
        hud = nil
        state = .idle
        s.endedAt = ISO8601DateFormatter.shared.string(from: Date())
        AutoStructure.apply(to: &s)
        session = nil

        guard !s.pins.isEmpty else {
            Toast.show("No pins captured — nothing to export.")
            return
        }

        let rw = ResultWindow(session: s)
        rw.onFinalize = { [weak self] edited in self?.finalize(edited) }
        rw.onClose = { [weak self] in self?.result = nil }
        result = rw
        rw.show()
    }

    /// Writes the edited session to disk + clipboard; returns the folder.
    private func finalize(_ s: Session) -> URL? {
        let fm = FileManager.default
        let stamp = ISO8601DateFormatter.shared.string(from: Date())
            .replacingOccurrences(of: ":", with: "-")
        let base = fm.homeDirectoryForCurrentUser
            .appendingPathComponent("Documents/Pinpoint/session-\(stamp)", isDirectory: true)
        try? fm.createDirectory(at: base.appendingPathComponent("shots", isDirectory: true),
                                withIntermediateDirectories: true)

        // Only write frames still referenced by a surviving pin.
        let used = Set(s.pins.map { $0.frameFile })
        var kept: [String: CGImage] = [:]
        for (file, img) in frames where used.contains(file) {
            kept[file] = img
            if let data = ImageUtil.pngData(img) {
                try? data.write(to: base.appendingPathComponent(file))
            }
        }

        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? enc.encode(s) {
            try? data.write(to: base.appendingPathComponent("session.json"))
        }

        let md = MarkdownRenderer.render(s)
        try? md.data(using: .utf8)?.write(to: base.appendingPathComponent("prompt.md"))
        try? HTMLRenderer.render(s, frames: kept).data(using: .utf8)?
            .write(to: base.appendingPathComponent("session.html"))

        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(md, forType: .string)

        lastOutputDir = base
        return base
    }

    func openLastFolder() {
        guard let dir = lastOutputDir else {
            Toast.show("No session yet — press ⌥Space to start one.")
            return
        }
        NSWorkspace.shared.open(dir)
    }
}
