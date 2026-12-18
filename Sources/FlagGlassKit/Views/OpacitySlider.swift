import SwiftUI

/// A 0–25% opacity slider that shows its language on screen while it is being dragged.
struct OpacitySlider: View {
    let model: AppModel
    let language: InputLanguage
    /// Lines up the tracks of stacked sliders outside a form, which would do it by itself.
    var titleWidth: CGFloat?

    private var value: Binding<Double> {
        @Bindable var settings = model.settings
        let source = language == .japanese ? $settings.japaneseOpacity : $settings.englishOpacity
        return Binding(
            get: { source.wrappedValue },
            set: { source.wrappedValue = ($0 * 200).rounded() / 200 }
        )
    }

    var body: some View {
        PercentSlider(
            title: "\(language.flagEmoji) \(language.displayName)",
            value: value,
            range: AppSettings.opacityRange,
            titleWidth: titleWidth,
            onEditingChanged: { model.previewLanguage = $0 ? language : nil }
        )
        // Closing the popover mid-drag would otherwise leave the preview on screen.
        .onDisappear { model.previewLanguage = nil }
    }
}

/// A labeled slider with its value spelled out next to it.
struct PercentSlider: View {
    let title: LocalizedStringKey
    @Binding var value: Double
    let range: ClosedRange<Double>
    var titleWidth: CGFloat?
    var onEditingChanged: (Bool) -> Void = { _ in }

    var body: some View {
        LabeledContent {
            HStack(spacing: 8) {
                Slider(value: $value, in: range, onEditingChanged: onEditingChanged)
                    .labelsHidden()
                    .accessibilityLabel(title)
                    .accessibilityValue(formatted)
                Text(formatted)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(width: 44, alignment: .trailing)
            }
        } label: {
            Text(title).frame(width: titleWidth, alignment: .leading)
        }
    }

    private var formatted: String {
        value.formatted(.percent.precision(.fractionLength(0...1)).locale(Locale(identifier: "en_US")))
    }
}

/// A labeled slider for a duration in seconds.
struct SecondsSlider: View {
    let title: LocalizedStringKey
    @Binding var value: Double
    let range: ClosedRange<Double>
    let fractionDigits: Int

    var body: some View {
        LabeledContent(title) {
            HStack(spacing: 8) {
                Slider(value: $value, in: range)
                    .labelsHidden()
                    .accessibilityLabel(title)
                    .accessibilityValue(formatted)
                Text(formatted)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(width: 44, alignment: .trailing)
            }
        }
    }

    private var formatted: String {
        let number = value.formatted(.number.precision(.fractionLength(fractionDigits)).locale(Locale(identifier: "en_US")))
        return String(localized: "\(number) s", comment: "A duration in seconds, such as 3.0 s")
    }
}
