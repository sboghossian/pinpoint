import AppKit

/// Borderless full-screen window that must accept key events (Esc / H) — the
/// default for `.borderless` is `canBecomeKey == false`, so override it.
final class OverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}
