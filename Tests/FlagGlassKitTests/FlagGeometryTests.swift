import CoreGraphics
import Testing
@testable import FlagGlassKit

@Suite("Flag geometry")
struct FlagGeometryTests {
    private static let canvases = [
        CGRect(x: 0, y: 0, width: 1900, height: 1000),  // official proportions
        CGRect(x: 0, y: 0, width: 1440, height: 932),   // laptop
        CGRect(x: 0, y: 0, width: 3440, height: 1440),  // ultrawide
        CGRect(x: 0, y: 0, width: 1080, height: 1920),  // portrait
    ]

    @Test("13 stripes fill the canvas and 50 stars fit the canton", arguments: canvases)
    func americanFlag(canvas: CGRect) {
        let flag = AmericanFlagGeometry(in: canvas)
        #expect(flag.stripes.count == 13)
        #expect(abs(flag.stripes[12].maxY - canvas.maxY) < 0.001)
        #expect(flag.starCenters.count == 50)
        #expect(Set(flag.starCenters.map { "\($0)" }).count == 50)
        #expect(canvas.contains(flag.canton))
        for center in flag.starCenters {
            let star = CGRect(
                x: center.x - flag.starRadius, y: center.y - flag.starRadius,
                width: flag.starRadius * 2, height: flag.starRadius * 2
            )
            #expect(flag.canton.contains(star))
        }
    }

    @Test("The canton matches the official proportions on a 10:19 canvas")
    func officialCanton() {
        let flag = AmericanFlagGeometry(in: Self.canvases[0])
        #expect(abs(flag.canton.width - 760) < 0.001)
        #expect(abs(flag.canton.height - 538.4615) < 0.001)
    }

    @Test("The disc is a centered circle that fits", arguments: canvases)
    func japaneseFlag(canvas: CGRect) {
        let disc = JapaneseFlagGeometry(in: canvas).disc
        #expect(disc.width == disc.height)
        #expect(abs(disc.midX - canvas.midX) < 0.001)
        #expect(abs(disc.midY - canvas.midY) < 0.001)
        #expect(canvas.contains(disc))
    }

    @Test("The disc is 3/5 of the height on a 2:3 canvas")
    func officialDisc() {
        let disc = JapaneseFlagGeometry(in: CGRect(x: 0, y: 0, width: 300, height: 200)).disc
        #expect(abs(disc.width - 120) < 0.001)
    }
}
