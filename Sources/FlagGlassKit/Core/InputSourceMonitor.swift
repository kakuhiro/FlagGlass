@preconcurrency import Carbon
import Foundation
import Observation

/// Tracks the selected keyboard input source through Text Input Sources.
///
/// This needs no permission: it reads which source is selected, never what is typed.
@MainActor
@Observable
public final class InputSourceMonitor: NSObject {
    public private(set) var current: InputSourceInfo = .unknown

    func start() {
        // AppKit suspends distributed notifications for inactive apps, and a menu bar
        // app is almost always inactive, so immediate delivery has to be requested.
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(selectedInputSourceChanged),
            name: Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String),
            object: nil,
            suspensionBehavior: .deliverImmediately
        )
        refresh()
    }

    func refresh() {
        let source = Self.readCurrentSource()
        if source != current {
            current = source
        }
    }

    @objc private func selectedInputSourceChanged() {
        refresh()
    }

    private static func readCurrentSource() -> InputSourceInfo {
        guard let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() else {
            return .unknown
        }

        func property<T>(_ key: CFString, as type: T.Type) -> T? {
            guard let pointer = TISGetInputSourceProperty(source, key) else { return nil }
            return Unmanaged<AnyObject>.fromOpaque(pointer).takeUnretainedValue() as? T
        }

        guard let id = property(kTISPropertyInputSourceID, as: String.self) else { return .unknown }
        return InputSourceInfo(
            id: id,
            modeID: property(kTISPropertyInputModeID, as: String.self),
            name: property(kTISPropertyLocalizedName, as: String.self) ?? id,
            languages: property(kTISPropertyInputSourceLanguages, as: [String].self) ?? []
        )
    }
}
