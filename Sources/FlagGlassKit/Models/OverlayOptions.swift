import AppKit

public enum DisplayStyle: String, CaseIterable, Identifiable, Sendable {
    case watermark
    case edge
    case badge

    public var id: Self { self }

    var title: String {
        switch self {
        case .watermark: "Full-Screen Watermark"
        case .edge: "Edge Glow / Glass Frame"
        case .badge: "Liquid Glass Floating Badge"
        }
    }

    var summary: String {
        switch self {
        case .watermark: "A very faint flag covers the whole screen."
        case .edge: "The center stays clear; only the screen edges are tinted."
        case .badge: "A small glass capsule sits in one corner."
        }
    }
}

public enum EdgeFinish: String, CaseIterable, Identifiable, Sendable {
    case glow
    case glass

    public var id: Self { self }

    var title: String {
        switch self {
        case .glow: "Glow"
        case .glass: "Glass"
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
        case .topLeft: "Top Left"
        case .topRight: "Top Right"
        case .bottomLeft: "Bottom Left"
        case .bottomRight: "Bottom Right"
        }
    }
}

public enum OverlayLevel: String, CaseIterable, Identifiable, Sendable {
    case floating
    case statusBar

    public var id: Self { self }

    var title: String {
        switch self {
        case .floating: "Floating"
        case .statusBar: "Status Bar"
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
        case .all: "All Displays"
        case .main: "Main Display Only"
        case .active: "Active Display Only"
        }
    }
}

public enum MenuBarIconStyle: String, CaseIterable, Identifiable, Sendable {
    case flag
    case minimal

    public var id: Self { self }

    var title: String {
        switch self {
        case .flag: "Flag (🇯🇵 / 🇺🇸)"
        case .minimal: "Minimal (あ / A)"
        }
    }
}
