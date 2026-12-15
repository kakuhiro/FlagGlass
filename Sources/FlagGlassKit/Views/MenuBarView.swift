import SwiftUI

/// The menu bar item itself: a flag, a letter, or a pause symbol.
public struct MenuBarLabel: View {
    private let model: AppModel

    public init(model: AppModel) {
        self.model = model
    }

    public var body: some View {
        if model.settings.isPaused {
            Image(systemName: "pause.circle")
                .accessibilityLabel("FlagGlass, paused")
        } else {
            let language = model.currentLanguage
            Text(model.settings.menuBarIconStyle == .flag ? language.flagEmoji : language.minimalSymbol)
                .accessibilityLabel("FlagGlass, \(language.displayName)")
        }
    }
}

/// The popover behind the menu bar item.
public struct MenuBarView: View {
    private let model: AppModel
    @Environment(\.openSettings) private var openSettings
    @Environment(\.dismiss) private var dismiss

    public init(model: AppModel) {
        self.model = model
    }

    public var body: some View {
        @Bindable var settings = model.settings

        VStack(alignment: .leading, spacing: 14) {
            header

            Divider()

            Toggle(isOn: Binding(get: { !settings.isPaused }, set: { settings.isPaused = !$0 })) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Show Overlay")
                    if let reason = model.hiddenReason {
                        Text(reason)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .toggleStyle(.switch)

            VStack(spacing: 8) {
                OpacitySlider(model: model, language: .japanese, titleWidth: 84)
                OpacitySlider(model: model, language: .english, titleWidth: 84)
            }

            Divider()

            HStack {
                Button("Settings…", action: showSettings)
                    .keyboardShortcut(",")
                Spacer()
                Button("Quit FlagGlass") { NSApp.terminate(nil) }
                    .keyboardShortcut("q")
            }
        }
        .padding(16)
        .frame(width: 320)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            FlagIcon(language: model.currentLanguage, height: 28)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(model.currentLanguage.displayName)
                        .font(.headline)
                    Text(model.inputMonitor.current.name)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Text(model.inputMonitor.current.id)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel("Input source ID: \(model.inputMonitor.current.id)")
            }
        }
    }

    private func showSettings() {
        dismiss()
        // An accessory app is not active, so its window would open behind the others.
        NSApp.activate(ignoringOtherApps: true)
        openSettings()
    }
}
