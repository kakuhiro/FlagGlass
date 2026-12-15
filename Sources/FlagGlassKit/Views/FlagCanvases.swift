import SwiftUI

enum FlagColor {
    static let hinomaruRed = Color(.sRGB, red: 188 / 255, green: 0, blue: 45 / 255)
    static let gloryRed = Color(.sRGB, red: 179 / 255, green: 25 / 255, blue: 66 / 255)
    static let gloryBlue = Color(.sRGB, red: 10 / 255, green: 49 / 255, blue: 97 / 255)
}

/// The Hinomaru, filling whatever size it is given.
struct JapaneseFlagCanvas: View {
    /// Leaves out the white field so nothing glares on a dark screen.
    var redCircleOnly = false

    var body: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size)
            if !redCircleOnly {
                context.fill(Path(rect), with: .color(.white))
            }
            context.fill(
                Path(ellipseIn: JapaneseFlagGeometry(in: rect).disc),
                with: .color(FlagColor.hinomaruRed)
            )
        }
    }
}

/// The Stars and Stripes, filling whatever size it is given.
struct AmericanFlagCanvas: View {
    var body: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size)
            let flag = AmericanFlagGeometry(in: rect)

            // White goes underneath as one piece, so no seams show between stripes.
            context.fill(Path(rect), with: .color(.white))
            var redStripes = Path()
            for (index, stripe) in flag.stripes.enumerated() where index.isMultiple(of: 2) {
                redStripes.addRect(stripe)
            }
            context.fill(redStripes, with: .color(FlagColor.gloryRed))
            context.fill(Path(flag.canton), with: .color(FlagColor.gloryBlue))

            var stars = Path()
            for center in flag.starCenters {
                stars.addPath(AmericanFlagGeometry.star(center: center, radius: flag.starRadius))
            }
            context.fill(stars, with: .color(.white))
        }
    }
}

/// The flag for a language. Draws nothing for languages without one.
struct FlagCanvas: View {
    let language: InputLanguage
    var redCircleOnly = false

    var body: some View {
        switch language {
        case .japanese: JapaneseFlagCanvas(redCircleOnly: redCircleOnly)
        case .english: AmericanFlagCanvas()
        case .other: EmptyView()
        }
    }
}

/// A small flag at its official proportions, for the badge and menus.
struct FlagIcon: View {
    let language: InputLanguage
    let height: CGFloat

    private var aspectRatio: CGFloat {
        language == .english ? AmericanFlagGeometry.aspectRatio : JapaneseFlagGeometry.aspectRatio
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: height * 0.16, style: .continuous)
        Group {
            if language == .other {
                Image(systemName: "globe").resizable().scaledToFit()
            } else {
                FlagCanvas(language: language)
                    .clipShape(shape)
                    .overlay(shape.strokeBorder(.black.opacity(0.15), lineWidth: 0.5))
            }
        }
        .frame(width: height * aspectRatio, height: height)
        .accessibilityHidden(true)
    }
}
