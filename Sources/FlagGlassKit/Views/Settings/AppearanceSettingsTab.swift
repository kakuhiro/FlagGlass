import SwiftUI

struct AppearanceSettingsTab: View {
    let model: AppModel

    var body: some View {
        @Bindable var settings = model.settings

        Form {
            Section {
                OpacitySlider(model: model, language: .japanese)
                OpacitySlider(model: model, language: .english)
            } header: {
                Text("Opacity")
            } footer: {
                SectionFooter("Drag a slider to preview that language on screen. 0% hides every style for that language.")
            }

            Section("Scrolling") {
                Toggle(isOn: $settings.fadesWhileScrolling) {
                    Text("Fade the watermark while scrolling")
                    Text("It returns shortly after you stop, or at once when you press a key or click.")
                }
                if settings.fadesWhileScrolling {
                    PercentSlider(
                        title: "Faded opacity",
                        value: $settings.scrollingOpacity,
                        range: AppSettings.scrollingOpacityRange,
                        onEditingChanged: previewScrolling
                    )
                    SecondsSlider(
                        title: "Return after",
                        value: $settings.scrollReturnDelay,
                        range: AppSettings.scrollReturnDelayRange,
                        fractionDigits: 1
                    )
                }
            }

            Section("Dark Mode") {
                Toggle(isOn: $settings.redCircleOnly) {
                    Text("Red Circle Only")
                    Text("Draws the Japanese flag without its white field.")
                }
                Toggle(isOn: $settings.adjustsForDarkMode) {
                    Text("Adjust opacity in Dark Mode")
                    Text("Tones down white areas while the system is dark. Red Circle Only keeps its opacity.")
                }
                if settings.adjustsForDarkMode {
                    PercentSlider(
                        title: "Dark Mode strength",
                        value: $settings.darkModeFactor,
                        range: AppSettings.darkModeFactorRange
                    )
                }
            }

            Section {
                Toggle(isOn: $settings.pulseEnabled) {
                    Text("Pulse when the language changes")
                    Text("Briefly raises the opacity, then fades back.")
                }
                if settings.pulseEnabled {
                    PercentSlider(
                        title: "Pulse opacity",
                        value: $settings.pulseOpacity,
                        range: AppSettings.pulseOpacityRange
                    )
                    SecondsSlider(
                        title: "Duration",
                        value: $settings.pulseDuration,
                        range: AppSettings.pulseDurationRange,
                        fractionDigits: 2
                    )
                    Toggle("Also pulse for a language set to 0%", isOn: $settings.pulsesWhenHidden)
                    Button("Test Pulse") { model.firePulse() }
                }
            } header: {
                Text("Switch Pulse")
            }
        }
        .onDisappear { previewScrolling(false) }
    }

    private func previewScrolling(_ isEditing: Bool) {
        let language = model.currentLanguage == .other ? .japanese : model.currentLanguage
        model.previewLanguage = isEditing ? language : nil
        model.previewsScrolling = isEditing
    }
}
