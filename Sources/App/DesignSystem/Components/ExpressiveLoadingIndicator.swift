import SwiftUI

/// Material 3 Expressive loading indicator: morphs through seven shape motifs
/// (soft burst, cookie, pentagon, pill, sunny, diamond, circle) while slowly
/// rotating. With Reduce Motion on it rests as a static shape.
struct ExpressiveLoadingIndicator: View {
    var color: Color
    var size: CGFloat = 24
    var accessibilityLabel: String? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var morphing = false
    @State private var rotating = false

    private let sequence = M3ShapeKind.loadingSequence

    var body: some View {
        M3ExpressiveShape(
            kinds: sequence,
            progress: reduceMotion ? 0 : (morphing ? Double(sequence.count) : 0)
        )
        .fill(color)
        .frame(width: size, height: size)
        .rotationEffect(.degrees(reduceMotion ? 0 : (rotating ? 360 : 0)))
        .animation(
            reduceMotion ? nil : .linear(duration: 2.8).repeatForever(autoreverses: false),
            value: morphing
        )
        .animation(
            reduceMotion ? nil : .linear(duration: 5.6).repeatForever(autoreverses: false),
            value: rotating
        )
        .onAppear { startIfAllowed() }
        .onChange(of: reduceMotion) { _, newValue in
            if newValue {
                morphing = false
                rotating = false
            } else {
                startIfAllowed()
            }
        }
        .modifier(OptionalAccessibilityLabel(label: accessibilityLabel))
    }

    private func startIfAllowed() {
        guard !reduceMotion else { return }
        morphing = true
        rotating = true
    }
}

private struct OptionalAccessibilityLabel: ViewModifier {
    let label: String?

    func body(content: Content) -> some View {
        if let label {
            content
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(label))
                .accessibilityAddTraits(.updatesFrequently)
        } else {
            content.accessibilityHidden(true)
        }
    }
}
