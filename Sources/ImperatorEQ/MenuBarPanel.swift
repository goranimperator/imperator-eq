import AppKit
import SwiftUI

final class MenuBarPanel: NSPanel {
    static let cornerRadius: CGFloat = 16.75   // macOS 27.3's own menu bar panels (6.1)

    private let host: NSHostingView<AnyView>
    private let container = NSVisualEffectView()
    private var clickMonitor: Any?
    private var localClickMonitor: Any?
    private var keyMonitor: Any?
    private weak var anchor: NSStatusBarButton?

    /// Called when the panel closes itself, so the owner can keep the status
    /// item's pressed state honest.
    var onClose: (() -> Void)?

    /// The height the panel opens at, when the app computes it itself. A list
    /// whose rows are laid out by hand knows its own height, and SwiftUI's
    /// fitting size can be a point short, which opens the panel clipped.
    var contentHeight: (() -> CGFloat)?

    /// Asked before an outside click closes the panel. An app that owns a
    /// second window (an NSColorPanel, say) has to be able to say so.
    var shouldCloseOnOutsideClick: () -> Bool = { true }

    init<Content: View>(content: Content, width: CGFloat) {
        host = NSHostingView(rootView: AnyView(content))
        super.init(contentRect: NSRect(x: 0, y: 0, width: width, height: 100),
                   styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: true)

        // isFloatingPanel sets the level itself, so it goes first: after
        // .popUpMenu it would drop the panel back under the Dock and the menu bar.
        isFloatingPanel = true
        level = .popUpMenu
        hidesOnDeactivate = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        isMovable = false

        container.material = .popover
        container.blendingMode = .behindWindow
        container.state = .active
        container.wantsLayer = true
        container.layer?.cornerRadius = Self.cornerRadius
        container.layer?.cornerCurve = .continuous
        container.layer?.masksToBounds = true

        host.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(host)
        NSLayoutConstraint.activate([
            host.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            host.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            host.topAnchor.constraint(equalTo: container.topAnchor),
            host.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])
        contentView = container
    }

    var isShown: Bool { isVisible }

    func show(from button: NSStatusBarButton) {
        guard let buttonWindow = button.window else { return }
        anchor = button

        let height = contentHeight?() ?? host.fittingSize.height
        setContentSize(NSSize(width: frame.width, height: height))

        let buttonFrame = buttonWindow.convertToScreen(button.convert(button.bounds, to: nil))
        let screen = buttonWindow.screen ?? NSScreen.main
        var x = buttonFrame.midX - frame.width / 2
        // Keep the panel on screen when the item sits near an edge, the way the
        // system's own panels slide rather than hang off.
        if let visible = screen?.visibleFrame {
            x = min(max(x, visible.minX + 8), visible.maxX - frame.width - 8)
        }
        // The top edge sits on the menu bar's bottom edge, where macOS 27's own panels
        // sit. The status item's window is the full height of the bar; the button in it
        // is shorter, and a panel placed under the button rose 2 pt into the bar.
        setFrameTopLeftPoint(NSPoint(x: x, y: buttonWindow.frame.minY))

        orderFrontRegardless()
        startMonitoring()
    }

    /// An override, so every close() in the app lands here and the monitors go
    /// with the panel. A close(_:) with a default argument would be a second
    /// method beside NSWindow's, and a plain close() call would skip it.
    override func close() {
        stopMonitoring()
        super.close()
        onClose?()
    }

    private func startMonitoring() {
        stopMonitoring()
        clickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] _ in
            // Hidden by AppKit when the app deactivated, or busy with a sheet.
            guard let self, self.isVisible, self.attachedSheet == nil else { return }
            guard self.shouldCloseOnOutsideClick() else { return }
            let pointer = NSEvent.mouseLocation
            // The status item's own click is the toggle. Closing here too races
            // the button's action, which then reopens what it just closed.
            if let window = self.anchor?.window, window.frame.contains(pointer) { return }
            // A global monitor is meant to see only other applications, but the
            // first click into an inactive accessory app reaches it too, ahead
            // of the control under the cursor. Decide outside from where the
            // pointer is, not from which monitor saw the event.
            if self.frame.contains(pointer) { return }
            self.close()
        }
        // The global monitor sees only other applications. A click in another of
        // the app's own windows (its Settings window, say) closes the panel too, as
        // the system's own panels close on any click elsewhere. Menu tracking never
        // reaches a local monitor, so choosing from a pop-up in the panel is safe.
        localClickMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] event in
            guard let self, self.isVisible, self.attachedSheet == nil,
                  let window = event.window, window !== self,
                  window !== self.anchor?.window,
                  self.shouldCloseOnOutsideClick() else { return event }
            self.close()
            return event
        }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            // Escape closes the panel; a sheet on it, or another of the app's
            // windows, gets its own Escape.
            guard event.keyCode == 53, let self, self.isVisible, self.attachedSheet == nil else { return event }
            if let window = event.window, window !== self { return event }
            self.close()
            return nil
        }
    }

    private func stopMonitoring() {
        if let clickMonitor { NSEvent.removeMonitor(clickMonitor) }
        if let localClickMonitor { NSEvent.removeMonitor(localClickMonitor) }
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        clickMonitor = nil
        localClickMonitor = nil
        keyMonitor = nil
    }

    // A borderless panel refuses key status by default, which leaves the
    // SwiftUI content unable to take Escape or drive its controls.
    override var canBecomeKey: Bool { true }

    // Isolated: the monitors are main actor state (see below).
    isolated deinit { stopMonitoring() }
}
