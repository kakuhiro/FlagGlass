import Testing
@testable import FlagGlassKit

@Suite("Input source classification")
struct InputSourceClassifierTests {
    private func classify(_ id: String, mode: String? = nil, languages: [String] = []) -> InputLanguage {
        InputSourceClassifier.language(of: InputSourceInfo(id: id, modeID: mode, languages: languages))
    }

    // IDs, modes and languages as reported by macOS 27.
    @Test("Apple Japanese kana modes", arguments: [
        ("com.apple.inputmethod.Kotoeri.RomajiTyping.Japanese", "com.apple.inputmethod.Japanese"),
        ("com.apple.inputmethod.Kotoeri.RomajiTyping.Japanese.Katakana", "com.apple.inputmethod.Japanese.Katakana"),
        ("com.apple.inputmethod.Kotoeri.KanaTyping.Japanese", "com.apple.inputmethod.Japanese"),
        ("com.apple.inputmethod.Kotoeri.KanaTyping.Japanese.HalfWidthKana", "com.apple.inputmethod.Japanese.HalfWidthKana"),
    ])
    func appleKana(id: String, mode: String) {
        #expect(classify(id, mode: mode, languages: ["ja"]) == .japanese)
    }

    @Test("Alphanumeric modes of Apple's Japanese input are English", arguments: [
        ("com.apple.inputmethod.Kotoeri.RomajiTyping.Roman", "com.apple.inputmethod.Roman", "en"),
        ("com.apple.inputmethod.Kotoeri.KanaTyping.Roman", "com.apple.inputmethod.Roman", "en"),
        ("com.apple.inputmethod.Kotoeri.RomajiTyping.Japanese.FullWidthRoman", "com.apple.inputmethod.Japanese.FullWidthRoman", "ja"),
    ])
    func appleRoman(id: String, mode: String, language: String) {
        #expect(classify(id, mode: mode, languages: [language]) == .english)
    }

    @Test("Third-party kana modes, even without language metadata", arguments: [
        "com.google.inputmethod.Japanese.base",
        "com.google.inputmethod.Japanese.Katakana",
        "com.justsystems.inputmethod.atok34.Japanese",
        "com.justsystems.inputmethod.atok34.Japanese.Katakana",
        "jp.sourceforge.inputmethod.aquaskk.Hiragana",
        "jp.sourceforge.inputmethod.aquaskk.Katakana",
        "net.mtgto.inputmethod.macSKK.hiragana",
        "dev.ensan.inputmethod.azooKeyMac.Japanese",
    ])
    func thirdPartyKana(id: String) {
        #expect(classify(id) == .japanese)
    }

    @Test("Third-party alphanumeric modes are English", arguments: [
        "com.google.inputmethod.Japanese.Roman",
        "com.google.inputmethod.Japanese.FullWidthRoman",
        "com.justsystems.inputmethod.atok34.Roman",
        "jp.sourceforge.inputmethod.aquaskk.Ascii",
        "net.mtgto.inputmethod.macSKK.ascii",
        "example.inputmethod.Japanese.Alphanumeric",
    ])
    func thirdPartyRoman(id: String) {
        #expect(classify(id, languages: ["ja"]) == .english)
    }

    @Test("English keyboard layouts", arguments: [
        "com.apple.keylayout.US", "com.apple.keylayout.ABC",
        "com.apple.keylayout.British", "com.apple.keylayout.Dvorak",
    ])
    func englishLayouts(id: String) {
        #expect(classify(id, languages: ["en", "acf", "af"]) == .english)
    }

    @Test("Other languages get no flag")
    func otherLanguages() {
        // "Romanian" contains "roman" but has nothing to do with a Roman input mode.
        #expect(classify("com.apple.keylayout.Romanian", languages: ["ro", "af"]) == .other)
        #expect(classify("com.apple.keylayout.French", languages: ["fr"]) == .other)
        #expect(classify("com.apple.inputmethod.SCIM.ITABC", languages: ["zh-Hans"]) == .other)
        #expect(classify("unknown") == .other)
    }

    @Test("Region and script subtags are ignored")
    func languageSubtags() {
        #expect(classify("example.layout", languages: ["en-GB"]) == .english)
        #expect(classify("example.ime", languages: ["ja_JP"]) == .japanese)
    }
}
