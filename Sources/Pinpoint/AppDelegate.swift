import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private let controller = SessionController()
    private var hotKey: HotKey?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "dot.viewfinder", accessibilityDescription: "Pinpoint")
            button.image?.isTemplate = true
        }

        let menu = NSMenu()
        add(menu, "Start / capture frame  (⌃⌥⌘P)", #selector(toggle))
        add(menu, "Stop & export", #selector(stop))
        menu.addItem(.separator())
        add(menu, "Open last session…", #selector(openLast))
        menu.addItem(.separator())
        add(menu, "Quit Pinpoint", #selector(quit), key: "q")
        statusItem.menu = menu

        hotKey = HotKey(keyCode: HotKey.pKey, modifiers: HotKey.captureChord) { [weak self] in
            self?.controller.toggleOrCapture()
        }

        // Warm up speech-recognition auth so the first voice note isn't a cold prompt.
        SpeechTranscriber.requestAuthorization { _ in }

        Toast.show("Pinpoint ready — press ⌃⌥⌘P to start a feedback session.")
    }

    private func add(_ menu: NSMenu, _ title: String, _ action: Selector, key: String = "") {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        menu.addItem(item)
    }

    @objc private func toggle()  { controller.toggleOrCapture() }
    @objc private func stop()    { controller.stop() }
    @objc private func openLast(){ controller.openLastFolder() }
    @objc private func quit()    { NSApp.terminate(nil) }
}
