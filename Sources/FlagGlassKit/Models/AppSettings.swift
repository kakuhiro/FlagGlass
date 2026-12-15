import Foundation
import Observation

/// Every user preference, persisted to `UserDefaults` as soon as it changes.
@MainActor
@Observable
public final class AppSettings {
    public nonisolated static let opacityRange: ClosedRange<Double> = 0...0.25
    public nonisolated static let pulseOpacityRange: ClosedRange<Double> = 0.05...0.40
    public nonisolated static let pulseDurationRange: ClosedRange<Double> = 0.1...1.5
    public nonisolated static let darkModeFactorRange: ClosedRange<Double> = 0.3...1.5
    public nonisolated static let scrollingOpacityRange: ClosedRange<Double> = 0...0.10
    public nonisolated static let scrollReturnDelayRange: ClosedRange<Double> = 1...10
    public nonisolated static let badgeOpacityRange: ClosedRange<Double> = 0.3...1
    public nonisolated static let edgeThicknessRange: ClosedRange<Double> = 6...48

    private enum Key: String {
        case isPaused
        case displayStyle, showsBadgeWithStyle, edgeFinish, edgeThickness, badgeCorner
        case overlayLevel, displayTarget
        case japaneseOpacity, englishOpacity, badgeOpacity
        case adjustsForDarkMode, darkModeFactor, redCircleOnly
        case fadesWhileScrolling, scrollingOpacity, scrollReturnDelay
        case pulseEnabled, pulseOpacity, pulseDuration, pulsesWhenHidden
        case excludedApps, inputSourceOverrides, menuBarIconStyle
    }

    @ObservationIgnored private let defaults: UserDefaults

    public var isPaused: Bool { didSet { store(isPaused, .isPaused) } }

    // MARK: Display

    public var displayStyle: DisplayStyle { didSet { store(displayStyle.rawValue, .displayStyle) } }
    /// Adds the floating badge on top of the watermark or edge style.
    public var showsBadgeWithStyle: Bool { didSet { store(showsBadgeWithStyle, .showsBadgeWithStyle) } }
    public var edgeFinish: EdgeFinish { didSet { store(edgeFinish.rawValue, .edgeFinish) } }
    public var edgeThickness: Double { didSet { store(edgeThickness, .edgeThickness) } }
    public var badgeCorner: BadgeCorner { didSet { store(badgeCorner.rawValue, .badgeCorner) } }
    public var overlayLevel: OverlayLevel { didSet { store(overlayLevel.rawValue, .overlayLevel) } }
    public var displayTarget: DisplayTarget { didSet { store(displayTarget.rawValue, .displayTarget) } }

    // MARK: Appearance

    public var japaneseOpacity: Double { didSet { store(japaneseOpacity, .japaneseOpacity) } }
    public var englishOpacity: Double { didSet { store(englishOpacity, .englishOpacity) } }
    public var badgeOpacity: Double { didSet { store(badgeOpacity, .badgeOpacity) } }
    public var adjustsForDarkMode: Bool { didSet { store(adjustsForDarkMode, .adjustsForDarkMode) } }
    public var darkModeFactor: Double { didSet { store(darkModeFactor, .darkModeFactor) } }
    public var redCircleOnly: Bool { didSet { store(redCircleOnly, .redCircleOnly) } }

    // MARK: Scrolling

    /// Fades the watermark while the user scrolls through something.
    public var fadesWhileScrolling: Bool { didSet { store(fadesWhileScrolling, .fadesWhileScrolling) } }
    public var scrollingOpacity: Double { didSet { store(scrollingOpacity, .scrollingOpacity) } }
    /// Seconds after the last scroll before the watermark returns by itself.
    public var scrollReturnDelay: Double { didSet { store(scrollReturnDelay, .scrollReturnDelay) } }

    // MARK: Switch Pulse

    public var pulseEnabled: Bool { didSet { store(pulseEnabled, .pulseEnabled) } }
    public var pulseOpacity: Double { didSet { store(pulseOpacity, .pulseOpacity) } }
    public var pulseDuration: Double { didSet { store(pulseDuration, .pulseDuration) } }
    /// Also pulses for a language whose resting opacity is 0%.
    public var pulsesWhenHidden: Bool { didSet { store(pulsesWhenHidden, .pulsesWhenHidden) } }

    // MARK: Apps and input sources

    public var excludedApps: [ExcludedApp] { didSet { storeJSON(excludedApps, .excludedApps) } }
    /// Languages the user assigned by hand, keyed by input source ID.
    public var inputSourceOverrides: [String: InputLanguage] {
        didSet { storeJSON(inputSourceOverrides, .inputSourceOverrides) }
    }
    public var menuBarIconStyle: MenuBarIconStyle {
        didSet { store(menuBarIconStyle.rawValue, .menuBarIconStyle) }
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        func bool(_ key: Key, _ fallback: Bool) -> Bool {
            defaults.object(forKey: key.rawValue) as? Bool ?? fallback
        }
        func number(_ key: Key, _ fallback: Double, in range: ClosedRange<Double>) -> Double {
            let value = defaults.object(forKey: key.rawValue) as? Double ?? fallback
            return value.isFinite ? value.clamped(to: range) : fallback
        }
        func option<T: RawRepresentable>(_ key: Key, _ fallback: T) -> T where T.RawValue == String {
            defaults.string(forKey: key.rawValue).flatMap { T(rawValue: $0) } ?? fallback
        }
        func json<T: Decodable>(_ key: Key, _ fallback: T) -> T {
            defaults.data(forKey: key.rawValue)
                .flatMap { try? JSONDecoder().decode(T.self, from: $0) } ?? fallback
        }

        isPaused = bool(.isPaused, false)

        displayStyle = option(.displayStyle, .watermark)
        showsBadgeWithStyle = bool(.showsBadgeWithStyle, false)
        edgeFinish = option(.edgeFinish, .glow)
        edgeThickness = number(.edgeThickness, 18, in: Self.edgeThicknessRange)
        badgeCorner = option(.badgeCorner, .topRight)
        overlayLevel = option(.overlayLevel, .statusBar)
        displayTarget = option(.displayTarget, .all)

        japaneseOpacity = number(.japaneseOpacity, 0.08, in: Self.opacityRange)
        englishOpacity = number(.englishOpacity, 0.08, in: Self.opacityRange)
        badgeOpacity = number(.badgeOpacity, 0.85, in: Self.badgeOpacityRange)
        adjustsForDarkMode = bool(.adjustsForDarkMode, true)
        darkModeFactor = number(.darkModeFactor, 0.8, in: Self.darkModeFactorRange)
        redCircleOnly = bool(.redCircleOnly, false)

        fadesWhileScrolling = bool(.fadesWhileScrolling, true)
        scrollingOpacity = number(.scrollingOpacity, 0.02, in: Self.scrollingOpacityRange)
        scrollReturnDelay = number(.scrollReturnDelay, 3, in: Self.scrollReturnDelayRange)

        pulseEnabled = bool(.pulseEnabled, true)
        pulseOpacity = number(.pulseOpacity, 0.20, in: Self.pulseOpacityRange)
        pulseDuration = number(.pulseDuration, 0.35, in: Self.pulseDurationRange)
        pulsesWhenHidden = bool(.pulsesWhenHidden, false)

        excludedApps = json(.excludedApps, [])
        inputSourceOverrides = json(.inputSourceOverrides, [:])
        menuBarIconStyle = option(.menuBarIconStyle, .flag)
    }

    // MARK: Excluded apps

    public func exclude(_ app: ExcludedApp) {
        guard !isExcluded(app.bundleID) else { return }
        excludedApps.append(app)
        excludedApps.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    public func removeExclusion(_ bundleID: String) {
        excludedApps.removeAll { $0.bundleID == bundleID }
    }

    public func isExcluded(_ bundleID: String?) -> Bool {
        excludedApps.contains { $0.bundleID == bundleID }
    }

    // MARK: Persistence

    private func store(_ value: some Any, _ key: Key) {
        defaults.set(value, forKey: key.rawValue)
    }

    private func storeJSON(_ value: some Encodable, _ key: Key) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        defaults.set(data, forKey: key.rawValue)
    }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
