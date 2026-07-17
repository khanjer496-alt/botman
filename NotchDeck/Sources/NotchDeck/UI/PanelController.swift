import AppKit
import SwiftUI

/// Owns the borderless, non-activating panel pinned under the notch.
final class PanelController {
    /// Height of the physical notch (0 on Macs without one).
    private static var notchInset: CGFloat {
        NSScreen.main?.safeAreaInsets.top ?? 0
    }

    static var collapsedSize: NSSize {
        NSSize(width: 300, height: max(34, notchInset + 26))
    }
    static var expandedSize: NSSize {
        NSSize(width: 400, height: 380 + notchInset)
    }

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

        let root = NotchBarView(monitor: monitor, topInset: Self.notchInset) { [weak self] expanded in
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
        // Frame changes are instant; SwiftUI eases the content itself.
        let size = expanded ? Self.expandedSize : Self.collapsedSize
        position(size: size)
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
