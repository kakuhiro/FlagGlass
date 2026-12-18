import SwiftUI

/// The Settings window.
public struct SettingsView: View {
    private let model: AppModel

    public init(model: AppModel) {
        self.model = model
    }

    public var body: some View {
        TabView {
            DisplaySettingsTab(settings: model.settings)
                .tabItem { Label("Display", systemImage: "display") }
            AppearanceSettingsTab(model: model)
                .tabItem { Label("Appearance", systemImage: "circle.lefthalf.filled") }
            AppsSettingsTab(model: model)
                .tabItem { Label("Apps", systemImage: "square.grid.2x2") }
            GeneralSettingsTab(model: model)
                .tabItem { Label("General", systemImage: "gearshape") }
        }
        .formStyle(.grouped)
        .frame(width: 540, height: 520)
    }
}

/// Explanatory text below a settings section.
struct SectionFooter: View {
    private let text: LocalizedStringKey

    init(_ text: LocalizedStringKey) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
