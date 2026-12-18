import SwiftUI
import UniformTypeIdentifiers

struct AppsSettingsTab: View {
    let model: AppModel

    private var settings: AppSettings { model.settings }

    var body: some View {
        Form {
            Section {
                if settings.excludedApps.isEmpty {
                    ContentUnavailableView(
                        "No Excluded Apps",
                        systemImage: "eye.slash",
                        description: Text("Add photo viewers, video players or presentation apps.")
                    )
                    .frame(maxWidth: .infinity)
                } else {
                    ForEach(settings.excludedApps) { app in
                        row(for: app)
                    }
                }
            } header: {
                Text("Excluded Apps")
            } footer: {
                VStack(alignment: .leading, spacing: 10) {
                    SectionFooter("The overlay is hidden while one of these apps is in front.")
                    HStack {
                        Menu("Add Running App") {
                            let apps = model.appsMonitor.excludableRunningApps()
                            if apps.isEmpty {
                                Text("No other apps are running")
                            }
                            ForEach(apps) { app in
                                Button {
                                    settings.exclude(app)
                                } label: {
                                    Label {
                                        Text(app.name)
                                    } icon: {
                                        AppIcon(bundleID: app.bundleID)
                                    }
                                }
                            }
                        }
                        .fixedSize()
                        Button("Choose from Applications…") { chooseApps() }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func chooseApps() {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(filePath: "/Applications")
        panel.allowedContentTypes = [.applicationBundle]
        panel.allowsMultipleSelection = true
        panel.prompt = String(localized: "Exclude")
        panel.message = String(localized: "Choose apps that should hide the overlay while they are in front.")
        guard panel.runModal() == .OK else { return }

        let rejected = model.appsMonitor.exclude(bundlesAt: panel.urls)
        guard !rejected.isEmpty else { return }
        let alert = NSAlert()
        alert.messageText = String(localized: "Some apps could not be added")
        let names = rejected.map(\.lastPathComponent).joined(separator: ", ")
        alert.informativeText = String(localized: "No bundle ID was found in: \(names)")
        alert.runModal()
    }

    private func row(for app: ExcludedApp) -> some View {
        HStack(spacing: 10) {
            AppIcon(bundleID: app.bundleID)
                .frame(width: 28, height: 28)
            VStack(alignment: .leading, spacing: 1) {
                Text(app.name)
                Text(app.bundleID)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Remove \(app.name)", systemImage: "minus.circle") {
                settings.removeExclusion(app.bundleID)
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .help("Remove \(app.name)")
        }
    }
}

/// An app's Finder icon, or a placeholder if it is no longer installed.
private struct AppIcon: View {
    let bundleID: String

    var body: some View {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: url.path)).resizable()
        } else {
            Image(systemName: "app.dashed").resizable().foregroundStyle(.secondary)
        }
    }
}
