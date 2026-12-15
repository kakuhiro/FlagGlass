// swift-tools-version: 6.0

import PackageDescription

// Building with `FLAGGLASS_NO_LIQUID_GLASS=1 swift build` compiles the fallback
// used by toolchains that predate the macOS 26 SDK, so it can be checked anywhere.
let disableLiquidGlass = Context.environment["FLAGGLASS_NO_LIQUID_GLASS"] == "1"

let package = Package(
    name: "FlagGlass",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "FlagGlass", targets: ["FlagGlass"]),
        .library(name: "FlagGlassKit", targets: ["FlagGlassKit"]),
    ],
    targets: [
        .target(
            name: "FlagGlassKit",
            swiftSettings: disableLiquidGlass ? [.define("FLAGGLASS_NO_LIQUID_GLASS")] : []
        ),
        .executableTarget(
            name: "FlagGlass",
            dependencies: ["FlagGlassKit"]
        ),
        .testTarget(
            name: "FlagGlassKitTests",
            dependencies: ["FlagGlassKit"]
        ),
    ],
    swiftLanguageModes: [.v6]
)
