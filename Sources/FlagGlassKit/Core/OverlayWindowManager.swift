import AppKit
import Observation

/// Keeps one overlay window on each targeted display, in step with settings and hardware.
@MainActor
final class OverlayWindowManager: NSObject {
    private struct Configuration: Equatable {
        var isVisible: Bool
        var level: OverlayLevel
        var target: DisplayTarget
    }

    private unowned let model: AppModel
    private var windows: [CGDirectDisplayID: OverlayWindow] = [:]
    private var activeDisplayTask: Task<Void, Never>?

    init(model: AppModel) {
        self.model = model
    }

    func start() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(environmentChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(environmentChanged),
            name: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil
        )
        observeConfiguration()
    }

    /// Adds, moves and removes windows so they match the current displays and settings.
    func update() {
        apply(configuration)
    }

    @objc private func environmentChanged() {
        update()
    }

    private var configuration: Configuration {
        Configuration(
            isVisible: model.isOverlayVisible,
            level: model.settings.overlayLevel,
            target: model.settings.displayTarget
        )
    }

    /// `withObservationTracking` reports one change, so it is set up again after each one.
    private func observeConfiguration() {
        let current = withObservationTracking {
            configuration
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeConfiguration() }
        }
        apply(current)
    }

    private func apply(_ configuration: Configuration) {
        let screens = targetScreens(for: configuration.target)

        for (displayID, window) in windows where screens[displayID] == nil {
            window.close()
            windows[displayID] = nil
        }

        for (displayID, screen) in screens {
            let window = windows[displayID] ?? OverlayWindow(screen: screen, model: model)
            windows[displayID] = window
            window.fit(to: screen)
            window.level = configuration.level.windowLevel
            if !configuration.isVisible {
                window.orderOut(nil)
            } else if !window.isVisible {
                window.orderFrontRegardless()
            }
        }

        followActiveDisplay(configuration.target == .active && NSScreen.screens.count > 1)
    }

    private func targetScreens(for target: DisplayTarget) -> [CGDirectDisplayID: NSScreen] {
        let screens: [NSScreen] = switch target {
        case .all: NSScreen.screens
        // `screens.first` carries the menu bar; `NSScreen.main` has the keyboard focus.
        case .main: Array(NSScreen.screens.prefix(1))
        case .active: (NSScreen.main ?? NSScreen.screens.first).map { [$0] } ?? []
        }
        return Dictionary(
            screens.compactMap { screen in screen.displayID.map { ($0, screen) } },
            uniquingKeysWith: { first, _ in first }
        )
    }

    /// Focus can move to another display within the same app, which posts no notification
    /// that is available without Accessibility access. Checking once a second covers it.
    private func followActiveDisplay(_ follow: Bool) {
        guard follow else {
            activeDisplayTask?.cancel()
            activeDisplayTask = nil
            return
        }
        guard activeDisplayTask == nil else { return }
        activeDisplayTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1), tolerance: .milliseconds(250))
                guard !Task.isCancelled, let self else { return }
                if let active = NSScreen.main?.displayID, self.windows[active] == nil {
                    self.update()
                }
            }
        }
    }
}

extension NSScreen {
    var displayID: CGDirectDisplayID? {
        deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
    }
}
