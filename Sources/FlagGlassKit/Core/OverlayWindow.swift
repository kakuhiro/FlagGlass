import AppKit
import Observation
import SwiftUI

/// Where the badge may go on one display: clear of the menu bar, notch and Dock.
@MainActor
@Observable
final class ScreenContext {
    var safeInsets = EdgeInsets()
}

/// A borderless, transparent window that covers one display and ignores the mouse.
final class OverlayWindow: NSWindow {
    private let context = ScreenContext()

    init(screen: NSScreen, model: AppModel) {
        super.init(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        isReleasedWhenClosed = false
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        animationBehavior = .none
        hidesOnDeactivate = false
        isExcludedFromWindowsMenu = true
        setAccessibilityElement(false)

        let host = NSHostingView(rootView: OverlayView(model: model, context: context))
        host.sizingOptions = []
        host.safeAreaRegions = []
        contentView = host
        fit(to: screen)
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// AppKit would otherwise push the window below the menu bar.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }

    func fit(to screen: NSScreen) {
        if frame != screen.frame {
            setFrame(screen.frame, display: true)
        }
        let full = screen.frame
        let visible = screen.visibleFrame
        let insets = EdgeInsets(
            top: full.maxY - visible.maxY,
            leading: visible.minX - full.minX,
            bottom: visible.minY - full.minY,
            trailing: full.maxX - visible.maxX
        )
        if context.safeInsets != insets {
            context.safeInsets = insets
        }
    }
}
