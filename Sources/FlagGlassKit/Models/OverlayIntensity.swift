import Foundation

/// How strongly each overlay style is drawn at one moment.
///
/// The per-language opacity is the single source of truth. A language set to 0%
/// hides every style; above that, each style maps the value to what its size needs.
struct OverlayIntensity: Equatable {
    var watermark: Double
    var edge: Double
    var badge: Double

    static let hidden = OverlayIntensity(watermark: 0, edge: 0, badge: 0)
}

extension AppSettings {
    func opacity(for language: InputLanguage) -> Double {
        switch language {
        case .japanese: japaneseOpacity
        case .english: englishOpacity
        case .other: 0
        }
    }

    func intensity(
        for language: InputLanguage,
        isDark: Bool,
        isBoosted: Bool,
        isScrolling: Bool = false
    ) -> OverlayIntensity {
        guard language != .other else { return .hidden }

        let base = opacity(for: language)
        let boosts = isBoosted && pulseEnabled && (base > 0 || pulsesWhenHidden)
        guard base > 0 || boosts else { return .hidden }

        func level(scaledBy factor: Double) -> Double {
            let resting = (base * factor).clamped(to: Self.opacityRange)
            let boosted = (pulseOpacity * factor).clamped(to: 0...Self.pulseOpacityRange.upperBound)
            return boosts ? max(resting, boosted) : resting
        }

        let factor = isDark && adjustsForDarkMode ? darkModeFactor : 1
        // Dimming tames the white areas of a flag. The bare red circle has none, and on a
        // dark screen it already needs its full opacity to match the contrast of Light Mode.
        let hasWhiteAreas = !(language == .japanese && redCircleOnly)

        let watermarkFactor = hasWhiteAreas ? factor : max(factor, 1)

        // Only the watermark covers text, so it is the only style that fades.
        var watermark = level(scaledBy: watermarkFactor)
        if isScrolling && !boosts {
            watermark = min(watermark, scrollingOpacity * watermarkFactor)
        }

        return OverlayIntensity(
            watermark: watermark,
            edge: Self.edgeStrength(forOpacity: level(scaledBy: factor)),
            badge: boosts ? 1 : badgeOpacity
        )
    }

    /// The frame only covers a thin strip, where a watermark-level opacity would barely show.
    /// This curve lifts low values while keeping the whole 0–25% slider range distinguishable.
    nonisolated static func edgeStrength(forOpacity opacity: Double) -> Double {
        pow((opacity / opacityRange.upperBound).clamped(to: 0...1), 0.6)
    }
}
