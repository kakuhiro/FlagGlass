import SwiftUI

/// Everything drawn on one display: the watermark or edge frame, plus the badge.
struct OverlayView: View {
    let model: AppModel
    let context: ScreenContext

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var settings: AppSettings { model.settings }
    private var language: InputLanguage { model.displayedLanguage }

    var body: some View {
        let current = intensity(for: language)
        ZStack {
            switch settings.displayStyle {
            case .watermark: watermark
            case .edge: edge
            case .badge: EmptyView()
            }
            if settings.displayStyle == .badge || settings.showsBadgeWithStyle {
                badge(intensity: current)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(isPreviewing ? nil : .easeInOut(duration: 0.2), value: language)
        .animation(isPreviewing ? nil : scrollAnimation, value: model.isFadedForScrolling)
        .animation(isPreviewing ? nil : pulseAnimation, value: model.pulse.isBoosted)
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func intensity(for language: InputLanguage) -> OverlayIntensity {
        settings.intensity(
            for: language,
            isDark: colorScheme == .dark,
            isBoosted: model.pulse.isBoosted,
            isScrolling: model.isFadedForScrolling
        )
    }

    private var isPreviewing: Bool { model.previewLanguage != nil }

    /// Quick on the way up so the switch registers, slow on the way back down.
    private var pulseAnimation: Animation {
        model.pulse.isBoosted ? .easeOut(duration: 0.08) : .easeInOut(duration: 0.6)
    }

    /// Back at once when typing may follow, but gently while the eyes may still be on the text.
    private var scrollAnimation: Animation {
        if model.isFadedForScrolling { return .easeInOut(duration: 0.4) }
        return model.scrolling.wasInterrupted ? .easeOut(duration: 0.12) : .easeInOut(duration: 0.8)
    }

    // Both languages stay in the tree and only their opacity changes. That cross-fades
    // the flags, and each full-screen canvas is drawn once instead of on every switch.

    private var watermark: some View {
        ForEach(InputLanguage.flagged, id: \.self) { candidate in
            FlagCanvas(language: candidate, redCircleOnly: settings.redCircleOnly)
                .opacity(candidate == language ? intensity(for: candidate).watermark : 0)
        }
    }

    private var edge: some View {
        ForEach(InputLanguage.flagged, id: \.self) { candidate in
            EdgeFrameView(
                language: candidate,
                finish: settings.edgeFinish,
                thickness: settings.edgeThickness
            )
            .opacity(candidate == language ? intensity(for: candidate).edge : 0)
        }
    }

    private func badge(intensity: OverlayIntensity) -> some View {
        let isPulsing = model.pulse.isBoosted && !reduceMotion && intensity.badge > 0
        return BadgeView(language: language)
            .scaleEffect(isPulsing ? 1.12 : 1, anchor: settings.badgeCorner.anchor)
            .opacity(intensity.badge)
            .padding(16)
            .padding(context.safeInsets)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: settings.badgeCorner.alignment)
    }
}
