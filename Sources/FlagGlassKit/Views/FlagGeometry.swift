import SwiftUI

/// Japan: a red disc, 3/5 of the flag's height, centered on a 2:3 white field.
struct JapaneseFlagGeometry {
    static let aspectRatio: CGFloat = 3 / 2

    let disc: CGRect

    init(in rect: CGRect) {
        // On a canvas narrower than 2:3 the width limits the disc instead.
        let diameter = min(rect.height, rect.width / Self.aspectRatio) * 3 / 5
        disc = CGRect(
            x: rect.midX - diameter / 2,
            y: rect.midY - diameter / 2,
            width: diameter,
            height: diameter
        )
    }
}

/// United States: the proportions of Executive Order 10834.
///
/// When the canvas is not exactly 10:19 the stripes simply run longer or shorter,
/// so the stars are never stretched, whatever the shape of the display.
struct AmericanFlagGeometry {
    static let aspectRatio: CGFloat = 1.9
    static let stripeCount = 13

    let stripes: [CGRect]
    let canton: CGRect
    let starCenters: [CGPoint]
    let starRadius: CGFloat

    init(in rect: CGRect) {
        let stripeHeight = rect.height / CGFloat(Self.stripeCount)
        stripes = (0..<Self.stripeCount).map { index in
            CGRect(
                x: rect.minX,
                y: rect.minY + CGFloat(index) * stripeHeight,
                width: rect.width,
                height: stripeHeight
            )
        }

        let canton = CGRect(
            x: rect.minX,
            y: rect.minY,
            width: min(rect.height * 0.76, rect.width * 0.4),
            height: stripeHeight * 7
        )
        self.canton = canton

        // Nine rows alternate between six and five stars on a 12 × 10 grid.
        let column = canton.width / 12
        let row = canton.height / 10
        starCenters = (0..<9).flatMap { rowIndex in
            let isLongRow = rowIndex.isMultiple(of: 2)
            return (0..<(isLongRow ? 6 : 5)).map { index in
                CGPoint(
                    x: canton.minX + column * CGFloat(index * 2 + (isLongRow ? 1 : 2)),
                    y: canton.minY + row * CGFloat(rowIndex + 1)
                )
            }
        }
        starRadius = min(rect.height * 0.0616, column * 0.0616 / 0.0633) / 2
    }

    /// A five-pointed star, one point up.
    static func star(center: CGPoint, radius: CGFloat) -> Path {
        let innerRadius = radius * sin(.pi / 10) / sin(.pi * 3 / 10)
        var path = Path()
        for index in 0..<10 {
            let angle = -CGFloat.pi / 2 + CGFloat(index) * .pi / 5
            let distance = index.isMultiple(of: 2) ? radius : innerRadius
            let point = CGPoint(x: center.x + cos(angle) * distance, y: center.y + sin(angle) * distance)
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
}
