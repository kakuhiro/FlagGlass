/// The language an input source types in, as far as the overlay is concerned.
public enum InputLanguage: String, Codable, CaseIterable, Sendable {
    case japanese
    case english
    /// Anything that is neither Japanese nor English. No flag is shown for it.
    case other

    /// Languages that have a flag.
    public static let flagged: [InputLanguage] = [.japanese, .english]

    public var displayName: String {
        switch self {
        case .japanese: String(localized: "Japanese")
        case .english: String(localized: "English")
        case .other: String(localized: "Other")
        }
    }

    /// Text shown in the floating badge, written in the language itself.
    public var nativeName: String {
        switch self {
        case .japanese: "日本語"
        case .english: "English"
        case .other: "—"
        }
    }

    public var flagEmoji: String {
        switch self {
        case .japanese: "🇯🇵"
        case .english: "🇺🇸"
        case .other: "🌐"
        }
    }

    public var minimalSymbol: String {
        switch self {
        case .japanese: "あ"
        case .english: "A"
        case .other: "–"
        }
    }
}
