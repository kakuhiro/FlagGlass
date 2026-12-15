import SwiftUI

struct DisplaySettingsTab: View {
    @Bindable var settings: AppSettings

    private var showsBadge: Bool {
        settings.displayStyle == .badge || settings.showsBadgeWithStyle
    }

    var body: some View {
        Form {
            Section("Style") {
                Picker("Style", selection: $settings.displayStyle) {
                    ForEach(DisplayStyle.allCases) { style in
                        VStack(alignment: .leading, spacing: 1) {
                            Text(style.title)
                            Text(style.summary)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                        .tag(style)
                    }
                }
                .pickerStyle(.radioGroup)
                .labelsHidden()

                if settings.displayStyle != .badge {
                    Toggle("Also show the floating badge", isOn: $settings.showsBadgeWithStyle)
                }
            }

            if settings.displayStyle == .edge {
                Section("Edge Frame") {
                    Picker("Finish", selection: $settings.edgeFinish) {
                        ForEach(EdgeFinish.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    LabeledContent("Thickness") {
                        Slider(value: $settings.edgeThickness, in: AppSettings.edgeThicknessRange)
                            .labelsHidden()
                            .accessibilityLabel("Thickness")
                    }
                }
            }

            if showsBadge {
                Section("Floating Badge") {
                    Picker("Corner", selection: $settings.badgeCorner) {
                        ForEach(BadgeCorner.allCases) { Text($0.title).tag($0) }
                    }
                    PercentSlider(
                        title: "Opacity",
                        value: $settings.badgeOpacity,
                        range: AppSettings.badgeOpacityRange
                    )
                }
            }

            Section {
                Picker("Show on", selection: $settings.displayTarget) {
                    ForEach(DisplayTarget.allCases) { Text($0.title).tag($0) }
                }
                Picker("Window level", selection: $settings.overlayLevel) {
                    ForEach(OverlayLevel.allCases) { Text($0.title).tag($0) }
                }
            } header: {
                Text("Placement")
            } footer: {
                SectionFooter("Status Bar stays above nearly everything. Choose Floating if the overlay gets in the way of full-screen video or games.")
            }
        }
    }
}
