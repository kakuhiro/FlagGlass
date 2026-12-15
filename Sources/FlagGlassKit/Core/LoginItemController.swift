import Foundation
import Observation
import ServiceManagement

/// Wraps `SMAppService.mainApp`, which only works from a real `.app` bundle.
@MainActor
@Observable
public final class LoginItemController {
    public private(set) var status: SMAppService.Status = .notRegistered
    public private(set) var errorMessage: String?

    /// False for `swift run` and other unbundled launches, where registering would fail.
    public let isAvailable = Bundle.main.bundleURL.pathExtension == "app" && Bundle.main.bundleIdentifier != nil

    public var isEnabled: Bool {
        status == .enabled || status == .requiresApproval
    }

    func refresh() {
        guard isAvailable else { return }
        status = SMAppService.mainApp.status
    }

    func setEnabled(_ enabled: Bool) {
        guard isAvailable else { return }
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        refresh()
    }

    func openSystemSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
