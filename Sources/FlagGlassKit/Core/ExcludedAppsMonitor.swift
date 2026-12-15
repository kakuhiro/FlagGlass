import AppKit
import Observation

/// Tracks the frontmost app so the overlay can step aside for excluded ones.
@MainActor
@Observable
public final class ExcludedAppsMonitor: NSObject {
    public private(set) var frontmostBundleID: String?
    public private(set) var frontmostName: String?

    @ObservationIgnored private let settings: AppSettings
    /// Called after every app switch, whether or not the app is excluded.
    @ObservationIgnored var onActivation: (() -> Void)?

    init(settings: AppSettings) {
        self.settings = settings
    }

    public var isExcludedAppFrontmost: Bool {
        settings.isExcluded(frontmostBundleID)
    }

    func start() {
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(applicationActivated(_:)),
            name: NSWorkspace.didActivateApplicationNotification,
            object: nil
        )
        update(with: NSWorkspace.shared.frontmostApplication)
    }

    @objc private func applicationActivated(_ notification: Notification) {
        update(with: notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)
        onActivation?()
    }

    private func update(with app: NSRunningApplication?) {
        frontmostBundleID = app?.bundleIdentifier
        frontmostName = app?.localizedName
    }

    /// Regular apps that are running now and not excluded yet.
    func excludableRunningApps() -> [ExcludedApp] {
        let apps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap { app -> ExcludedApp? in
                guard let bundleID = app.bundleIdentifier, !settings.isExcluded(bundleID) else { return nil }
                return ExcludedApp(bundleID: bundleID, name: app.localizedName ?? bundleID)
            }
        return Set(apps).sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// Excludes app bundles picked in an open panel. Returns the files that are not usable apps.
    func exclude(bundlesAt urls: [URL]) -> [URL] {
        urls.filter { url in
            guard let bundleID = Bundle(url: url)?.bundleIdentifier else { return true }
            let name = FileManager.default.displayName(atPath: url.path)
            settings.exclude(ExcludedApp(bundleID: bundleID, name: name.replacing(/\.app$/, with: "")))
            return false
        }
    }
}
