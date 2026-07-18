import AppKit
import ScreenCaptureKit

/// One-shot full-screen capture of whichever display the cursor is on, via
/// ScreenCaptureKit. Requires the Screen Recording permission (prompted once).
enum ScreenCapture {

    struct Frame {
        let image: CGImage
        let screen: NSScreen
    }

    static func captureUnderCursor() async -> Frame? {
        guard let content = try? await SCShareableContent.current else { return nil }

        let mouse = NSEvent.mouseLocation // global, bottom-left origin
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) }
            ?? NSScreen.main
        guard let screen,
              let displayID = (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value,
              let scDisplay = content.displays.first(where: { $0.displayID == displayID })
        else { return nil }

        let scale = screen.backingScaleFactor
        let config = SCStreamConfiguration()
        config.width  = Int(CGFloat(scDisplay.width)  * scale)
        config.height = Int(CGFloat(scDisplay.height) * scale)
        config.showsCursor = false

        let filter = SCContentFilter(display: scDisplay, excludingWindows: [])
        guard let image = try? await SCScreenshotManager.captureImage(
            contentFilter: filter, configuration: config
        ) else { return nil }

        return Frame(image: image, screen: screen)
    }
}
