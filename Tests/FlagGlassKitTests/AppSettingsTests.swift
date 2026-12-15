import Foundation
import Testing
@testable import FlagGlassKit

@MainActor
@Suite("Settings")
struct AppSettingsTests {
    private let suiteName = "FlagGlassTests-\(UUID().uuidString)"

    private func withDefaults(_ body: (UserDefaults) throws -> Void) rethrows {
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        try body(defaults)
    }

    @Test("Every change survives a relaunch")
    func persistence() {
        withDefaults { defaults in
            let settings = AppSettings(defaults: defaults)
            settings.isPaused = true
            settings.displayStyle = .edge
            settings.showsBadgeWithStyle = true
            settings.edgeFinish = .glass
            settings.edgeThickness = 30
            settings.badgeCorner = .bottomLeft
            settings.overlayLevel = .floating
            settings.displayTarget = .active
            settings.japaneseOpacity = 0.05
            settings.englishOpacity = 0
            settings.badgeOpacity = 0.5
            settings.adjustsForDarkMode = false
            settings.darkModeFactor = 0.5
            settings.redCircleOnly = true
            settings.fadesWhileScrolling = false
            settings.scrollingOpacity = 0.03
            settings.scrollReturnDelay = 5
            settings.pulseEnabled = false
            settings.pulseOpacity = 0.2
            settings.pulseDuration = 0.5
            settings.pulsesWhenHidden = true
            settings.menuBarIconStyle = .minimal
            settings.exclude(ExcludedApp(bundleID: "com.apple.Photos", name: "Photos"))
            settings.inputSourceOverrides["some.layout"] = .english

            let reloaded = AppSettings(defaults: defaults)
            #expect(reloaded.isPaused)
            #expect(reloaded.displayStyle == .edge)
            #expect(reloaded.showsBadgeWithStyle)
            #expect(reloaded.edgeFinish == .glass)
            #expect(reloaded.edgeThickness == 30)
            #expect(reloaded.badgeCorner == .bottomLeft)
            #expect(reloaded.overlayLevel == .floating)
            #expect(reloaded.displayTarget == .active)
            #expect(reloaded.japaneseOpacity == 0.05)
            #expect(reloaded.englishOpacity == 0)
            #expect(reloaded.badgeOpacity == 0.5)
            #expect(!reloaded.adjustsForDarkMode)
            #expect(reloaded.darkModeFactor == 0.5)
            #expect(reloaded.redCircleOnly)
            #expect(!reloaded.fadesWhileScrolling)
            #expect(reloaded.scrollingOpacity == 0.03)
            #expect(reloaded.scrollReturnDelay == 5)
            #expect(!reloaded.pulseEnabled)
            #expect(reloaded.pulseOpacity == 0.2)
            #expect(reloaded.pulseDuration == 0.5)
            #expect(reloaded.pulsesWhenHidden)
            #expect(reloaded.menuBarIconStyle == .minimal)
            #expect(reloaded.excludedApps.map(\.bundleID) == ["com.apple.Photos"])
            #expect(reloaded.inputSourceOverrides == ["some.layout": .english])
        }
    }

    @Test("Damaged values fall back instead of breaking the overlay")
    func invalidValues() {
        withDefaults { defaults in
            defaults.set(9.0, forKey: "japaneseOpacity")
            defaults.set("sideways", forKey: "displayStyle")
            defaults.set(Data("nope".utf8), forKey: "excludedApps")

            let settings = AppSettings(defaults: defaults)
            #expect(settings.japaneseOpacity == 0.25)
            #expect(settings.displayStyle == .watermark)
            #expect(settings.excludedApps.isEmpty)
        }
    }

    @Test("An app is excluded only once")
    func exclusions() {
        withDefaults { defaults in
            let settings = AppSettings(defaults: defaults)
            let photos = ExcludedApp(bundleID: "com.apple.Photos", name: "Photos")
            settings.exclude(photos)
            settings.exclude(photos)
            #expect(settings.excludedApps.count == 1)
            #expect(settings.isExcluded("com.apple.Photos"))
            #expect(!settings.isExcluded(nil))
            settings.removeExclusion("com.apple.Photos")
            #expect(settings.excludedApps.isEmpty)
        }
    }

    @Test("The pulse raises 8% to 20%")
    func pulse() {
        withDefaults { defaults in
            let settings = AppSettings(defaults: defaults)
            #expect(settings.intensity(for: .japanese, isDark: false, isBoosted: false).watermark == 0.08)
            #expect(settings.intensity(for: .japanese, isDark: false, isBoosted: true).watermark == 0.20)

            // A resting value above the pulse must not dip during the switch.
            settings.japaneseOpacity = 0.25
            #expect(settings.intensity(for: .japanese, isDark: false, isBoosted: true).watermark == 0.25)
        }
    }

    @Test("0% hides every style, and pulses only when asked to")
    func zeroOpacity() {
        withDefaults { defaults in
            let settings = AppSettings(defaults: defaults)
            settings.englishOpacity = 0
            #expect(settings.intensity(for: .english, isDark: false, isBoosted: false) == .hidden)
            #expect(settings.intensity(for: .english, isDark: false, isBoosted: true) == .hidden)
            #expect(settings.intensity(for: .japanese, isDark: false, isBoosted: false) != .hidden)

            settings.pulsesWhenHidden = true
            #expect(settings.intensity(for: .english, isDark: false, isBoosted: false) == .hidden)
            #expect(settings.intensity(for: .english, isDark: false, isBoosted: true).watermark == 0.20)
        }
    }

    @Test("Scrolling fades only the watermark, and a pulse overrides it")
    func scrolling() {
        withDefaults { defaults in
            let settings = AppSettings(defaults: defaults)
            let resting = settings.intensity(for: .japanese, isDark: false, isBoosted: false)
            let faded = settings.intensity(for: .japanese, isDark: false, isBoosted: false, isScrolling: true)
            #expect(faded.watermark == 0.02)
            #expect(faded.edge == resting.edge)
            #expect(faded.badge == resting.badge)
            #expect(settings.intensity(for: .japanese, isDark: false, isBoosted: true, isScrolling: true).watermark == 0.20)

            // Fading must never make a fainter watermark stronger.
            settings.japaneseOpacity = 0.01
            #expect(settings.intensity(for: .japanese, isDark: false, isBoosted: false, isScrolling: true).watermark == 0.01)
        }
    }

    @Test("Dark Mode scales the opacity unless that is turned off")
    func darkMode() {
        withDefaults { defaults in
            let settings = AppSettings(defaults: defaults)
            settings.japaneseOpacity = 0.1
            settings.darkModeFactor = 0.5
            #expect(settings.intensity(for: .japanese, isDark: true, isBoosted: false).watermark == 0.05)

            // Without the white field there is nothing to tone down.
            settings.redCircleOnly = true
            #expect(settings.intensity(for: .japanese, isDark: true, isBoosted: false).watermark == 0.1)
            settings.redCircleOnly = false

            settings.adjustsForDarkMode = false
            #expect(settings.intensity(for: .japanese, isDark: true, isBoosted: false).watermark == 0.1)
        }
    }
}
