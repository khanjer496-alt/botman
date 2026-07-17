import AppKit
import SwiftUI

/// Owns the borderless, non-activating panel pinned under the notch.
final class PanelController {
    static let collapsedSize = NSSize(width: 230, height: 30)
    static let expandedSize = NSSize(width: 380, height: 320)

    private let panel: NSPanel
    private let monitor: SessionMonitor

    init(monitor: SessionMonitor) {
        self.monitor = monitor

        panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: Self.collapsedSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]

        let root = NotchBarView(monitor: monitor) { [weak self] expanded in
            self?.setExpanded(expanded)
        }
        let hosting = NSHostingView(rootView: root)
        panel.contentView = hosting

        position(size: Self.collapsedSize)
        panel.orderFrontRegardless()

        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil, queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            self.position(size: self.panel.frame.size)
        }
    }

    func setExpanded(_ expanded: Bool) {
        let size = expanded ? Self.expandedSize : Self.collapsedSize
        position(size: size, animate: true)
    }

    /// Center horizontally at the very top of the main screen (under the notch).
    private func position(size: NSSize, animate: Bool = false) {
        guard let screen = NSScreen.main else { return }
        let frame = screen.frame
        let x = frame.midX - size.width / 2
        let y = frame.maxY - size.height
        let target = NSRect(x: x, y: y, width: size.width, height: size.height)
        panel.setFrame(target, display: true, animate: animate)
    }

    func show() { panel.orderFrontRegardless() }
    func hide() { panel.orderOut(nil) }
    var isVisible: Bool { panel.isVisible }
}
