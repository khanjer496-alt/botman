import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let monitor = SessionMonitor()
    private var panelController: PanelController?
    private var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        monitor.start()
        panelController = PanelController(monitor: monitor)
        setupStatusItem()
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(
            systemSymbolName: "rectangle.topthird.inset.filled",
            accessibilityDescription: "NotchDeck"
        )

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Toggle Panel", action: #selector(togglePanel), keyEquivalent: "t"))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit NotchDeck", action: #selector(quit), keyEquivalent: "q"))
        menu.items.forEach { $0.target = self }
        item.menu = menu

        statusItem = item
    }

    @objc private func togglePanel() {
        guard let panelController else { return }
        panelController.isVisible ? panelController.hide() : panelController.show()
    }

    @objc private func quit() {
        monitor.stop()
        NSApp.terminate(nil)
    }
}
