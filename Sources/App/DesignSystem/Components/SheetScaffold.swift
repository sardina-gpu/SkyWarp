import SwiftUI

/// Shared layout for modal sheets: emphasized headline, supporting line, tonal
/// close button and content on a flat `surface`.
struct M3SheetScaffold<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    let onClose: () -> Void
    @ViewBuilder var content: () -> Content

    @Environment(\.m3) private var m3

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(M3Type.headlineMediumEmphasized)
                        .foregroundStyle(m3.onSurface)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    if let subtitle {
                        Text(subtitle)
                            .font(M3Type.bodyMedium)
                            .foregroundStyle(m3.onSurfaceVariant)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 8)
                M3IconButton(
                    systemName: "xmark",
                    accessibilityLabel: L10n.t("common.close"),
                    variant: .tonal,
                    diameter: 48,
                    action: onClose
                )
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .padding(.bottom, 16)

            content()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(m3.surface.ignoresSafeArea())
    }
}

/// Single-choice row for an expressive segmented list. Rest state sits on
/// `surfaceContainerLow` with 16 pt outer / 4 pt inner corners; selection fills
/// `secondaryContainer` and morphs the row to 16 pt all around.
struct M3SelectRow: View {
    let title: String
    var subtitle: String? = nil
    var position: M3ListPosition = .single
    let isSelected: Bool
    let action: () -> Void

    @Environment(\.m3) private var m3

    var body: some View {
        M3ListButton(position: position, isSelected: isSelected, action: action) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(M3Type.bodyLargeEmphasized)
                        .foregroundStyle(isSelected ? m3.onSecondaryContainer : m3.onSurface)
                        .multilineTextAlignment(.leading)
                    if let subtitle {
                        Text(subtitle)
                            .font(M3Type.bodySmall)
                            .foregroundStyle(
                                isSelected
                                    ? m3.onSecondaryContainer.opacity(0.82)
                                    : m3.onSurfaceVariant
                            )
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
            .accessibilityElement(children: .combine)
        }
    }
}

/// State-layer press feedback for full-width rows and external links that are not
/// `M3ListButton`s (for example `Link` rows in the About sheet).
struct RowPressStyle: ButtonStyle {
    var palette: M3Colors = .light

    func makeBody(configuration: Configuration) -> some View {
        let shape = M3Shape.rounded(M3Shape.large)
        configuration.label
            .background(
                shape.fill(palette.onSurface.opacity(configuration.isPressed ? M3StateLayer.pressed : 0))
            )
            .contentShape(shape)
    }
}

/// Empty-state card for sheets when there is nothing to show yet: a flat
/// `surfaceContainerLow` card with an expressive shape holding the icon.
struct M3EmptyState: View {
    let systemImage: String
    let title: String
    let message: String

    @Environment(\.m3) private var m3

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                M3ExpressiveShape(.softBurst)
                    .fill(m3.primaryContainer)
                Image(systemName: systemImage)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(m3.onPrimaryContainer)
            }
            .frame(width: 76, height: 76)
            .accessibilityHidden(true)

            Text(title)
                .font(M3Type.titleMediumEmphasized)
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
        .accessibilityElement(children: .combine)
    }
}
