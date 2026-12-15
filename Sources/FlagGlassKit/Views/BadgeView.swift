import SwiftUI

/// The floating capsule with a small flag and the language's own name.
struct BadgeView: View {
    let language: InputLanguage

    var body: some View {
        HStack(spacing: 8) {
            FlagIcon(language: language, height: 18)
            Text(language.nativeName)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(.primary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .fixedSize()
        .liquidGlass(in: .capsule)
    }
}

extension BadgeCorner {
    var alignment: Alignment {
        switch self {
        case .topLeft: .topLeading
        case .topRight: .topTrailing
        case .bottomLeft: .bottomLeading
        case .bottomRight: .bottomTrailing
        }
    }

    var anchor: UnitPoint {
        switch self {
        case .topLeft: .topLeading
        case .topRight: .topTrailing
        case .bottomLeft: .bottomLeading
        case .bottomRight: .bottomTrailing
        }
    }
}
