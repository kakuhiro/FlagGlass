/// What macOS reports about a keyboard input source.
public struct InputSourceInfo: Equatable, Sendable {
    /// `kTISPropertyInputSourceID`, e.g. `com.apple.inputmethod.Kotoeri.RomajiTyping.Japanese`.
    public var id: String
    /// `kTISPropertyInputModeID`, e.g. `com.apple.inputmethod.Japanese`. Plain keyboard layouts have none.
    public var modeID: String?
    public var name: String
    /// BCP 47 codes, with the language the source is mainly meant for first.
    public var languages: [String]

    public init(id: String, modeID: String? = nil, name: String = "", languages: [String] = []) {
        self.id = id
        self.modeID = modeID
        self.name = name
        self.languages = languages
    }

    static let unknown = InputSourceInfo(id: "unknown", name: "Unknown")
}

/// Decides which language an input source types in. Pure logic, no system calls.
public enum InputSourceClassifier {
    /// Markers of Japanese input methods, matched against lowercased IDs.
    private static let japaneseMarkers = [
        "japanese",      // Apple modes, Google Japanese Input, ATOK, azooKey
        "kotoeri",       // Apple
        "atok",          // JustSystems
        "skk",           // AquaSKK, macSKK
        "azookey",
        "hiragana", "katakana",
    ]

    /// Markers of an alphanumeric mode *inside* a Japanese input method.
    private static let alphanumericMarkers = [
        "roman", "alphanumeric", "ascii", "eisu", "latin", "direct",
    ]

    public static func language(of source: InputSourceInfo) -> InputLanguage {
        let identifiers = [source.id, source.modeID].compactMap { $0?.lowercased() }
        func matches(_ markers: [String]) -> Bool {
            identifiers.contains { identifier in markers.contains { identifier.contains($0) } }
        }

        let primaryLanguage = source.languages.first.map(baseCode)
        let isJapaneseInputMethod = primaryLanguage == "ja" || matches(japaneseMarkers)

        // The alphanumeric markers only mean "English" within a Japanese input method.
        // Elsewhere they misfire: the Romanian layout is "com.apple.keylayout.Romanian".
        if isJapaneseInputMethod {
            return matches(alphanumericMarkers) ? .english : .japanese
        }
        return primaryLanguage == "en" ? .english : .other
    }

    private static func baseCode(_ tag: String) -> String {
        tag.lowercased().split(whereSeparator: { $0 == "-" || $0 == "_" }).first.map(String.init) ?? ""
    }
}
