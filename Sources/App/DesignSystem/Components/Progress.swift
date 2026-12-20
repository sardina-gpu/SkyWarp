import SwiftUI

/// Material 3 style linear progress indicator: rounded track, rounded active edge.
struct M3LinearProgress: View {
    /// 0...1
    let fraction: Double

    @Environment(\.m3) private var m3

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(m3.surfaceContainerHighest)
                Capsule()
                    .fill(m3.primary)
                    .frame(width: max(geometry.size.height, geometry.size.width * clampedFraction))
            }
        }
        .frame(height: 8)
        .animation(M3Motion.spatialDefault, value: clampedFraction)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(L10n.t("common.progress")))
        .accessibilityValue(Text("\(Int(clampedFraction * 100))%"))
    }

    private var clampedFraction: Double {
        min(max(fraction, 0), 1)
    }
}

/// Soft two-tone aurora used behind secondary tabs.
struct AuroraBackdrop: View {
    let top: Color
    let bottom: Color

    @Environment(\.m3) private var m3

    var body: some View {
        ZStack {
            m3.surface
            RadialGradient(
                colors: [top.opacity(m3.isDarkScheme ? 0.45 : 0.7), .clear],
                center: .topTrailing,
                startRadius: 20,
                endRadius: 430
            )
            RadialGradient(
                colors: [bottom.opacity(m3.isDarkScheme ? 0.35 : 0.55), .clear],
                center: .bottomLeading,
                startRadius: 20,
                endRadius: 380
            )
        }
        .ignoresSafeArea()
    }
}
