import SwiftUI

/// Material 3 Expressive style loading indicator: a scalloped shape that breathes
/// while slowly rotating. Falls back to a static shape when Reduce Motion is on.
struct ExpressiveLoadingIndicator: View {
    var color: Color
    var size: CGFloat = 24
    var accessibilityLabel: String? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isSpinning = false
    @State private var isPulsing = false

    var body: some View {
        WarpBloomShape(lobes: isPulsing ? 8 : 5, amplitude: isPulsing ? 0.12 : 0.06)
            .fill(color)
            .frame(width: size, height: size)
            .rotationEffect(.degrees(isSpinning ? 360 : 0))
            .animation(
                reduceMotion ? nil : .linear(duration: 1.9).repeatForever(autoreverses: false),
                value: isSpinning
            )
            .animation(
                reduceMotion ? nil : .easeInOut(duration: 0.72).repeatForever(autoreverses: true),
                value: isPulsing
            )
            .onAppear {
                guard !reduceMotion else { return }
                isSpinning = true
                isPulsing = true
            }
            .modifier(OptionalAccessibilityLabel(label: accessibilityLabel))
    }
}

private struct OptionalAccessibilityLabel: ViewModifier {
    let label: String?

    func body(content: Content) -> some View {
        if let label {
            content
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(label))
        } else {
            content.accessibilityHidden(true)
        }
    }
}
