import ServiceManagement
import SwiftUI

struct GeneralSettingsTab: View {
    let model: AppModel

    var body: some View {
        @Bindable var settings = model.settings

        Form {
            Section("Startup") {
                loginItem
            }

            Section("Menu Bar") {
                Picker("Icon", selection: $settings.menuBarIconStyle) {
                    ForEach(MenuBarIconStyle.allCases) { Text($0.title).tag($0) }
                }
            }

            Section {
                detection
            } header: {
                Text("Current Input Source")
            } footer: {
                SectionFooter("This updates live as you switch. If a source is detected as the wrong language, choose the right one under Treat as.")
            }
        }
        // Login items can also be changed in System Settings while this window is open.
        .onAppear { model.loginItem.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.loginItem.refresh()
        }
    }

    @ViewBuilder
    private var loginItem: some View {
        let controller = model.loginItem
        Toggle(isOn: Binding(get: { controller.isEnabled }, set: { controller.setEnabled($0) })) {
            Text("Launch at login")
            if !controller.isAvailable {
                Text("Available when FlagGlass runs from its app bundle.")
            }
        }
        .disabled(!controller.isAvailable)

        if controller.status == .requiresApproval {
            LabeledContent("Waiting for your approval in System Settings") {
                Button("Open Login Items…") { controller.openSystemSettings() }
            }
        }
        if let message = controller.errorMessage {
            Label(message, systemImage: "exclamationmark.triangle")
                .foregroundStyle(.red)
        }
    }

    @ViewBuilder
    private var detection: some View {
        let source = model.inputMonitor.current
        LabeledContent("Name", value: source.name)
        identifier("Input Source ID", source.id)
        if let modeID = source.modeID {
            identifier("Input Mode ID", modeID)
        }
        LabeledContent("Detected as") {
            let detected = InputSourceClassifier.language(of: source)
            Text("\(detected.flagEmoji) \(detected.displayName)")
        }
        Picker("Treat as", selection: override(for: source.id)) {
            Text("Automatic").tag(InputLanguage?.none)
            ForEach(InputLanguage.allCases, id: \.self) { language in
                Text(language == .other ? String(localized: "Other (no flag)") : language.displayName)
                    .tag(InputLanguage?.some(language))
            }
        }
    }

    private func identifier(_ title: LocalizedStringKey, _ value: String) -> some View {
        LabeledContent(title) {
            Text(value)
                .font(.callout.monospaced())
                .textSelection(.enabled)
        }
    }

    private func override(for id: String) -> Binding<InputLanguage?> {
        let settings = model.settings
        return Binding(
            get: { settings.inputSourceOverrides[id] },
            set: { settings.inputSourceOverrides[id] = $0 }
        )
    }
}
