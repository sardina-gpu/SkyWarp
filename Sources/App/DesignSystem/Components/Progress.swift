import SwiftUI

/// Material 3 linear progress indicator: 4 pt track in `secondaryContainer`,
/// active indicator in `primary`, and a 4 pt stop indicator dot after a 4 pt gap.
struct M3LinearProgress: View {
    /// 0...1
    let fraction: Double

    @Environment(\.m3) private var m3
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let clamped = min(max(fraction, 0), 1)
        HStack(spacing: 4) {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(m3.secondaryContainer)
                    Capsule()
                        .fill(m3.primary)
                        .frame(width: max(geometry.size.height, geometry.size.width * CGFloat(clamped)))
                }
            }
            .frame(height: 4)
            .accessibilityHidden(true)

            Circle()
                .fill(m3.primary)
                .frame(width: 4, height: 4)
                .accessibilityHidden(true)
        }
        .frame(height: 4)
        .animation(m3Motion(M3Motion.spatialDefault, reduceMotion: reduceMotion), value: clamped)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(L10n.t("common.progress")))
        .accessibilityValue(Text("\(Int(clamped * 100))%"))
    }
}
