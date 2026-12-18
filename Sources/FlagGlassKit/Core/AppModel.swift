import Observation

/// Connects the monitors, the settings and the overlay. One instance lives as long as the app.
@MainActor
@Observable
public final class AppModel {
    public let settings: AppSettings
    public let inputMonitor: InputSourceMonitor
    public let appsMonitor: ExcludedAppsMonitor
    public let loginItem: LoginItemController
    let pulse: SwitchPulse
    let scrolling: ScrollMonitor

    /// Shown instead of the current language while its opacity slider is being dragged.
    var previewLanguage: InputLanguage?
    /// Shows the faded level while its slider is being dragged.
    var previewsScrolling = false

    @ObservationIgnored private var overlayManager: OverlayWindowManager?
    @ObservationIgnored private var lastLanguage: InputLanguage?

    public convenience init(settings: AppSettings = AppSettings()) {
        self.init(settings: settings, scrolling: ScrollMonitor())
    }

    init(settings: AppSettings, scrolling: ScrollMonitor) {
        self.settings = settings
        self.scrolling = scrolling
        inputMonitor = InputSourceMonitor()
        appsMonitor = ExcludedAppsMonitor(settings: settings)
        loginItem = LoginItemController()
        pulse = SwitchPulse()
    }

    public func start() {
        guard overlayManager == nil else { return }

        appsMonitor.onActivation = { [weak self] in
            // Per-document input sources can change along with the app.
            self?.inputMonitor.refresh()
            self?.overlayManager?.update()
        }
        inputMonitor.start()
        appsMonitor.start()
        loginItem.refresh()

        let manager = OverlayWindowManager(model: self)
        overlayManager = manager
        manager.start()
        observeLanguage()
        observeScrollingDemand()
    }

    // MARK: Derived state

    /// The detected language, unless the user assigned one to this input source.
    public var currentLanguage: InputLanguage {
        settings.inputSourceOverrides[inputMonitor.current.id]
            ?? InputSourceClassifier.language(of: inputMonitor.current)
    }

    var displayedLanguage: InputLanguage {
        previewLanguage ?? currentLanguage
    }

    var isOverlayVisible: Bool {
        if previewLanguage != nil { return true }
        return !settings.isPaused && !appsMonitor.isExcludedAppFrontmost && currentLanguage != .other
    }

    var isFadedForScrolling: Bool {
        if previewLanguage != nil { return previewsScrolling }
        return settings.fadesWhileScrolling && scrolling.isScrolling
    }

    /// A short explanation for the menu when nothing is drawn, or `nil` while the overlay is on.
    var hiddenReason: String? {
        if settings.isPaused { return String(localized: "Paused") }
        if appsMonitor.isExcludedAppFrontmost {
            let app = appsMonitor.frontmostName ?? String(localized: "an excluded app")
            return String(localized: "Hidden while \(app) is in front")
        }
        if currentLanguage == .other { return String(localized: "No flag for this input source") }
        if settings.opacity(for: currentLanguage) == 0 {
            // The percentage is an argument, so the key holds no bare % sign.
            let zero = 0.0.formatted(.percent)
            return String(localized: "\(currentLanguage.displayName) is set to \(zero)")
        }
        return nil
    }

    // MARK: Switch Pulse

    private func observeLanguage() {
        let language = withObservationTracking {
            currentLanguage
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeLanguage() }
        }
        defer { lastLanguage = language }
        guard let lastLanguage, lastLanguage != language else { return }
        scrolling.noteSwitch()
        firePulse()
    }

    func firePulse() {
        if settings.pulseEnabled {
            pulse.fire(holdingFor: settings.pulseDuration)
        } else {
            pulse.cancel()
        }
    }

    // MARK: Scrolling

    /// Runs the monitor only while there is a visible watermark to fade.
    private func observeScrollingDemand() {
        let returnDelay = withObservationTracking { () -> Double? in
            let isNeeded = settings.fadesWhileScrolling && settings.displayStyle == .watermark && isOverlayVisible
            return isNeeded ? settings.scrollReturnDelay : nil
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeScrollingDemand() }
        }
        if let returnDelay {
            scrolling.start(returnDelay: returnDelay)
        } else {
            scrolling.stop()
        }
    }
}
