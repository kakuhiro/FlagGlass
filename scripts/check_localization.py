#!/usr/bin/env python3
"""Checks that every piece of UI text in Sources has a Japanese translation.

    python3 scripts/check_localization.py          # report missing and unused keys
    python3 scripts/check_localization.py --list   # print every key found in the code

Keys are the English text itself, with each interpolation written as %@, which is
what SwiftUI and String(localized:) look up for interpolated strings.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STRINGS = ROOT / "Resources/ja.lproj/Localizable.strings"

LITERAL = r'"((?:[^"\\]|\\.)*)"'
# Initializers and modifiers that take a LocalizedStringKey, plus String(localized:).
PATTERNS = [
    re.compile(r'\b(?:Text|Button|Toggle|Section|Picker|LabeledContent|Label|Menu|ContentUnavailableView'
               r'|SectionFooter|identifier)\(\s*' + LITERAL),
    re.compile(r'\.(?:help|accessibilityLabel)\(\s*' + LITERAL),
    re.compile(r'\btitle:\s*' + LITERAL),
    re.compile(r'\bdescription:\s*Text\(\s*' + LITERAL),
    re.compile(r'String\(localized:\s*' + LITERAL),
]
INTERPOLATION = re.compile(r'\\\((?:[^()]|\([^()]*\))*\)')


def keys_in_code() -> dict[str, str]:
    found: dict[str, str] = {}
    for path in sorted((ROOT / "Sources").rglob("*.swift")):
        text = path.read_text(encoding="utf-8")
        for pattern in PATTERNS:
            for match in pattern.finditer(text):
                key = INTERPOLATION.sub("%@", match.group(1))
                # Text made only of interpolations, such as "%@ %@", needs no translation.
                if re.fullmatch(r'[\s%@]*', key.replace("%@", "")) and "%@" in key:
                    continue
                line = text.count("\n", 0, match.start()) + 1
                found.setdefault(key, f"{path.relative_to(ROOT)}:{line}")
    return found


def keys_in_strings() -> set[str]:
    text = STRINGS.read_text(encoding="utf-8")
    return {m.group(1).encode().decode("unicode_escape").encode("latin-1").decode("utf-8")
            for m in re.finditer(r'^' + LITERAL + r'\s*=', text, re.MULTILINE)}


def main() -> int:
    code = keys_in_code()
    if "--list" in sys.argv:
        for key, where in code.items():
            print(f"{where}\t{key}")
        return 0
    translated = keys_in_strings()
    missing = [k for k in code if k not in translated]
    unused = sorted(translated - code.keys())
    for key in missing:
        print(f"Missing:  {key!r}  ({code[key]})")
    for key in unused:
        print(f"Unused:   {key!r}")
    print(f"{len(code)} keys in the code, {len(translated)} translated, "
          f"{len(missing)} missing, {len(unused)} unused")
    return 1 if missing or unused else 0


if __name__ == "__main__":
    sys.exit(main())
