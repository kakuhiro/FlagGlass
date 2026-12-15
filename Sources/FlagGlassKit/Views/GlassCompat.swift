import SwiftUI

extension View {
    /// Liquid Glass where it exists, a material look-alike everywhere else.
    ///
    /// `#available` only guards the running system. The compiler check is what keeps this
    /// building with toolchains older than Swift 6.2, whose SDK has no `glassEffect` at all.
    @ViewBuilder
    func liquidGlass(in shape: some InsettableShape) -> some View {
        #if compiler(>=6.2) && !FLAGGLASS_NO_LIQUID_GLASS
        if #available(macOS 26.0, *) {
            glassEffect(.regular, in: shape)
        } else {
            materialGlass(in: shape)
        }
        #else
        materialGlass(in: shape)
        #endif
    }

    private func materialGlass(in shape: some InsettableShape) -> some View {
        background {
            shape.fill(.regularMaterial)
        }
        .overlay {
            shape.strokeBorder(
                LinearGradient(
                    colors: [.white.opacity(0.55), .white.opacity(0.08)],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                lineWidth: 1
            )
        }
        .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
    }
}
