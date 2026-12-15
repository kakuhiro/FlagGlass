import SwiftUI

extension InputLanguage {
    /// The frame relies on color alone, so each flag is reduced to its most distinct one.
    var edgeColor: Color {
        switch self {
        case .japanese: Color(.sRGB, red: 0.93, green: 0.08, blue: 0.22)
        case .english: Color(.sRGB, red: 0.13, green: 0.42, blue: 0.98)
        case .other: .clear
        }
    }
}

/// The area between the display's edge and an inner rounded rectangle.
struct FrameShape: InsettableShape {
    var thickness: CGFloat
    var innerRadius: CGFloat
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let outer = rect.insetBy(dx: inset, dy: inset)
        let inner = rect.insetBy(dx: thickness - inset, dy: thickness - inset)
        let hole = Path(roundedRect: inner, cornerRadius: innerRadius, style: .continuous)
        return Path(outer).subtracting(hole)
    }

    func inset(by amount: CGFloat) -> FrameShape {
        var copy = self
        copy.inset += amount
        return copy
    }
}

/// Tints the outer edge of the display and leaves everything else untouched.
struct EdgeFrameView: View {
    let language: InputLanguage
    let finish: EdgeFinish
    let thickness: CGFloat

    var body: some View {
        switch finish {
        case .glow: glow
        case .glass: glass
        }
    }

    private var glow: some View {
        let color = language.edgeColor
        return ZStack {
            // Two widths: a soft falloff into the screen and a crisp line at the very edge.
            // The soft one is centered on the edge, so its blur only fades inward.
            Rectangle()
                .stroke(color, lineWidth: thickness * 2)
                .blur(radius: thickness * 0.5)
            Rectangle()
                .strokeBorder(color, lineWidth: max(2, thickness * 0.14))
        }
        .clipped()
    }

    private var glass: some View {
        let shape = FrameShape(thickness: thickness, innerRadius: thickness * 1.2)
        // Liquid Glass drops its tint in inactive windows, and an overlay is never active.
        // The color goes on top instead, or both languages would look the same.
        return Color.clear
            .liquidGlass(in: shape)
            .overlay {
                shape.fill(language.edgeColor.opacity(0.55))
                shape.stroke(language.edgeColor, lineWidth: 1)
            }
    }
}
