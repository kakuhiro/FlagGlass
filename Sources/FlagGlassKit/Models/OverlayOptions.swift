import AppKit

public enum DisplayStyle: String, CaseIterable, Identifiable, Sendable {
    case watermark
    case edge
    case badge

    public var id: Self { self }

    var title: String {
        switch self {
        case .watermark: String(localized: "Full-Screen Watermark")
        case .edge: String(localized: "Edge Glow / Glass Frame")
        case .badge: String(localized: "Floating Glass Badge")
        }
    }

    var summary: String {
        switch self {
        case .watermark: String(localized: "A very faint flag covers the whole screen.")
        case .edge: String(localized: "The center stays clear; only the screen edges are tinted.")
        case .badge: String(localized: "A small glass capsule sits in one corner.")
        }
    }
}

public enum EdgeFinish: String, CaseIterable, Identifiable, Sendable {
    case glow
    case glass

    public var id: Self { self }

    var title: String {
        switch self {
        case .glow: String(localized: "Glow")
        case .glass: String(localized: "Glass")
        }
    }
}

public enum BadgeCorner: String, CaseIterable, Identifiable, Sendable {
    case topLeft
    case topRight
    case bottomLeft
    case bottomRight

    public var id: Self { self }

    var title: String {
        switch self {
        case .topLeft: String(localized: "Top Left")
        case .topRight: String(localized: "Top Right")
        case .bottomLeft: String(localized: "Bottom Left")
        case .bottomRight: String(localized: "Bottom Right")
        }
    }
}

public enum OverlayLevel: String, CaseIterable, Identifiable, Sendable {
    case floating
    case statusBar

    public var id: Self { self }

    var title: String {
        switch self {
        case .floating: String(localized: "Floating")
        case .statusBar: String(localized: "Status Bar")
        }
    }

    var windowLevel: NSWindow.Level {
        switch self {
        case .floating: .floating
        case .statusBar: .statusBar
        }
    }
}

public enum DisplayTarget: String, CaseIterable, Identifiable, Sendable {
    case all
    case main
    case active

    public var id: Self { self }

    var title: String {
        switch self {
        case .all: String(localized: "All Displays")
        case .main: String(localized: "Main Display Only")
        case .active: String(localized: "Active Display Only")
        }
    }
}

public enum MenuBarIconStyle: String, CaseIterable, Identifiable, Sendable {
    case flag
    case minimal

    public var id: Self { self }

    var title: String {
        switch self {
        case .flag: String(localized: "Flag (🇯🇵 / 🇺🇸)")
        case .minimal: String(localized: "Minimal (あ / A)")
        }
    }
}
