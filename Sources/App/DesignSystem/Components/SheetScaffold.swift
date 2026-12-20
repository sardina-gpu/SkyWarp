import SwiftUI

/// Shared layout for modal sheets: expressive title, tonal close button and content.
struct M3SheetScaffold<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    let onClose: () -> Void
    @ViewBuilder var content: () -> Content

    @Environment(\.m3) private var m3

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(M3Type.headlineMedium)
                        .foregroundStyle(m3.onSurface)
                        .fixedSize(horizontal: false, vertical: true)
                    if let subtitle {
                        Text(subtitle)
                            .font(M3Type.bodySmall)
                            .foregroundStyle(m3.onSurfaceVariant)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 8)
                M3IconButton(
                    systemName: "xmark",
                    accessibilityLabel: L10n.t("common.close"),
                    variant: .tonal,
                    diameter: 40,
                    action: onClose
                )
            }
            .padding(.horizontal, 20)
            .padding(.top, 22)
            .padding(.bottom, 14)

            content()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(m3.surface.ignoresSafeArea())
    }
}

/// Selectable single-choice row with a radio indicator.
struct M3SelectRow: View {
    let title: String
    var subtitle: String? = nil
    let isSelected: Bool
    let action: () -> Void

    @Environment(\.m3) private var m3

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(M3Type.titleSmall)
                        .foregroundStyle(m3.onSurface)
                        .multilineTextAlignment(.leading)
                    if let subtitle {
                        Text(subtitle)
                            .font(M3Type.bodySmall)
                            .foregroundStyle(m3.onSurfaceVariant)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 8)
                ZStack {
                    Circle()
                        .strokeBorder(isSelected ? m3.primary : m3.outline, lineWidth: 2)
                        .frame(width: 22, height: 22)
                    if isSelected {
                        Circle()
                            .fill(m3.primary)
                            .frame(width: 10, height: 10)
                    }
                }
                .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(
                isSelected ? m3.secondaryContainer.opacity(0.7) : m3.surfaceContainerLow,
                in: M3Shape.rounded(M3Shape.large)
            )
            .overlay {
                M3Shape.rounded(M3Shape.large)
                    .strokeBorder(
                        isSelected ? m3.primary.opacity(0.5) : m3.outlineVariant.opacity(0.4),
                        lineWidth: 1
                    )
            }
            .contentShape(M3Shape.rounded(M3Shape.large))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

/// Press feedback for full-width rows inside cards.
struct RowPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.6 : 1)
            .animation(M3Motion.spatialFast, value: configuration.isPressed)
    }
}

/// Empty-state block used inside sheets when there is nothing to show yet.
struct M3EmptyState: View {
    let systemImage: String
    let title: String
    let message: String

    @Environment(\.m3) private var m3

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(m3.onSecondaryContainer)
                .frame(width: 60, height: 60)
                .background(m3.secondaryContainer, in: Circle())
                .accessibilityHidden(true)
            Text(title)
                .font(M3Type.titleMedium)
                .foregroundStyle(m3.onSurface)
                .multilineTextAlignment(.center)
            Text(message)
                .font(M3Type.bodyMedium)
                .foregroundStyle(m3.onSurfaceVariant)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(m3.surfaceContainerLow, in: M3Shape.rounded(M3Shape.extraLarge))
    }
}
