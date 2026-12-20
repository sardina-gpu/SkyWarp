import SwiftUI

/// Material 3 Expressive dialog card: `surfaceContainerHigh`, 28 pt corners,
/// 24 pt padding, a 48 pt tonal icon container and text buttons. The scrim and
/// transitions live in `RootView`.
struct M3Dialog: View {
    let systemImage: String
    let title: String
    let message: String
    let confirmTitle: String
    var cancelTitle: String? = nil
    var isDestructive: Bool = false
    var isLoading: Bool = false
    let onCancel: () -> Void
    let onConfirm: () -> Void

    @Environment(\.m3) private var m3

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Image(systemName: systemImage)
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(isDestructive ? m3.onErrorContainer : m3.onSecondaryContainer)
                .frame(width: 48, height: 48)
                .background(
                    isDestructive ? m3.errorContainer : m3.secondaryContainer,
                    in: Circle()
                )
                .accessibilityHidden(true)
                .padding(.bottom, 16)

            Text(title)
                .font(M3Type.headlineSmall)
                .foregroundStyle(m3.onSurface)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 12)

            Text(message)
                .font(M3Type.bodyMedium)
                .foregroundStyle(m3.onSurfaceVariant)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                Spacer(minLength: 0)
                if let cancelTitle {
                    M3Button(
                        title: cancelTitle,
                        variant: .text,
                        size: .small,
                        isEnabled: !isLoading,
                        action: onCancel
                    )
                }
                M3Button(
                    title: confirmTitle,
                    variant: isDestructive ? .destructiveText : .filled,
                    size: .small,
                    isLoading: isLoading,
                    action: onConfirm
                )
            }
            .padding(.top, 20)
        }
        .padding(24)
        .frame(maxWidth: 420, alignment: .leading)
        .background(m3.surfaceContainerHigh, in: M3Shape.rounded(M3Shape.extraLarge))
        .m3Shadow(M3Elevation.level3)
        .padding(.horizontal, 24)
    }
}
