import SwiftUI

/// Material 3 basic dialog card. The scrim and transitions live in `RootView`.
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
        VStack(alignment: .leading, spacing: 16) {
            Image(systemName: systemImage)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(isDestructive ? m3.onErrorContainer : m3.onSecondaryContainer)
                .frame(width: 48, height: 48)
                .background(
                    isDestructive ? m3.errorContainer : m3.secondaryContainer,
                    in: Circle()
                )
                .accessibilityHidden(true)

            Text(title)
                .font(M3Type.headlineMedium)
                .foregroundStyle(m3.onSurface)
                .fixedSize(horizontal: false, vertical: true)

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
                        size: .medium,
                        isEnabled: !isLoading,
                        action: onCancel
                    )
                }
                M3Button(
                    title: confirmTitle,
                    variant: isDestructive ? .destructive : .filled,
                    size: .medium,
                    isLoading: isLoading,
                    action: onConfirm
                )
            }
            .padding(.top, 4)
        }
        .padding(24)
        .frame(maxWidth: 420, alignment: .leading)
        .background(m3.surfaceContainerHigh, in: M3Shape.rounded(M3Shape.extraLarge))
        .overlay {
            M3Shape.rounded(M3Shape.extraLarge)
                .strokeBorder(m3.outlineVariant.opacity(0.4), lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(m3.isDarkScheme ? 0.45 : 0.18), radius: 30, x: 0, y: 14)
        .padding(.horizontal, 24)
    }
}
