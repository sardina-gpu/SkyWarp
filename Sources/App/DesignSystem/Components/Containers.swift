import SwiftUI

enum M3CardVariant {
    case filled
    case elevated
    case outlined
}

/// Material 3 card (12 pt medium corners). Filled cards use `surfaceContainerHighest`,
/// elevated cards `surfaceContainerLow` with a level-1 elevation, outlined cards sit
/// on `surface` with a 1 pt `outlineVariant` stroke. No gradients or decorative
/// borders: hierarchy comes from the tonal color roles.
struct M3Card<Content: View>: View {
    var variant: M3CardVariant = .elevated
    var cornerRadius: CGFloat = M3Shape.medium
    var padding: CGFloat = M3Spacing.md
    var fill: Color? = nil
    @ViewBuilder var content: () -> Content

    @Environment(\.m3) private var m3

    var body: some View {
        let shape = M3Shape.rounded(cornerRadius)
        let base = content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(resolvedSurface, in: shape)
            .overlay {
                if variant == .outlined && fill == nil {
                    shape.strokeBorder(m3.outlineVariant, lineWidth: 1)
                }
            }
        if variant == .elevated && fill == nil {
            base.m3Shadow(M3Elevation.level1)
        } else {
            base
        }
    }

    private var resolvedSurface: Color {
        if let fill { return fill }
        switch variant {
        case .filled: return m3.surfaceContainerHighest
        case .elevated: return m3.surfaceContainerLow
        case .outlined: return m3.surface
        }
    }
}

enum M3ChipTone {
    case neutral
    case primary
    case tertiary
    case success
    case outline
}

/// Material 3 Expressive chip: 32 pt tall, 8 pt corners, optional leading icon.
struct M3Chip: View {
    let title: String
    var systemImage: String? = nil
    var tone: M3ChipTone = .neutral

    @Environment(\.m3) private var m3

    var body: some View {
        HStack(spacing: 6) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 15, weight: .semibold))
                    .accessibilityHidden(true)
            }
            Text(title)
                .font(M3Type.labelLargeEmphasized)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .foregroundStyle(foreground)
        .padding(.horizontal, 12)
        .frame(minHeight: 32)
        .background(background, in: M3Shape.rounded(M3Shape.small))
        .overlay {
            if tone == .outline {
                M3Shape.rounded(M3Shape.small).strokeBorder(m3.outline, lineWidth: 1)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var foreground: Color {
        switch tone {
        case .neutral: return m3.onSecondaryContainer
        case .primary: return m3.onPrimary
        case .tertiary: return m3.onTertiaryContainer
        case .success: return m3.onPrimaryContainer
        case .outline: return m3.onSurfaceVariant
        }
    }

    private var background: Color {
        switch tone {
        case .neutral: return m3.secondaryContainer
        case .primary: return m3.primary
        case .tertiary: return m3.tertiaryContainer
        case .success: return m3.primaryContainer
        case .outline: return .clear
        }
    }
}

/// Small status dot that can pulse while a connection is being negotiated.
struct M3StatusDot: View {
    let color: Color
    var pulsing: Bool = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var expanded = false

    var body: some View {
        ZStack {
            if pulsing && !reduceMotion {
                Circle()
                    .fill(color.opacity(0.35))
                    .frame(width: 10, height: 10)
                    .scaleEffect(expanded ? 1.9 : 0.8)
                    .opacity(expanded ? 0 : 1)
                    .animation(
                        .easeOut(duration: 1.3).repeatForever(autoreverses: false),
                        value: expanded
                    )
            }
            Circle()
                .fill(color)
                .frame(width: 10, height: 10)
        }
        .frame(width: 16, height: 16)
        .onAppear { expanded = pulsing && !reduceMotion }
        .onChange(of: pulsing) { _, newValue in
            expanded = newValue && !reduceMotion
        }
        .onChange(of: reduceMotion) { _, newValue in
            expanded = pulsing && !newValue
        }
        .accessibilityHidden(true)
    }
}

/// Section heading with an optional supporting line.
struct M3SectionHeader: View {
    let title: String
    var subtitle: String? = nil

    @Environment(\.m3) private var m3

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(M3Type.titleMediumEmphasized)
                .foregroundStyle(m3.onSurface)
            if let subtitle {
                Text(subtitle)
                    .font(M3Type.bodySmall)
                    .foregroundStyle(m3.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Content row used inside Material 3 Expressive segmented lists: 40 pt tonal
/// leading avatar, title + supporting text, optional trailing value and chevron.
struct M3InfoRow: View {
    let systemImage: String
    let title: String
    var subtitle: String? = nil
    var value: String? = nil
    var valueColor: Color? = nil
    var showsChevron: Bool = false

    @Environment(\.m3) private var m3

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                Circle()
                    .fill(m3.secondaryContainer)
                    .frame(width: 40, height: 40)
                Image(systemName: systemImage)
                    .font(.system(size: 20, weight: .regular))
                    .foregroundStyle(m3.onSecondaryContainer)
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(M3Type.bodyLarge)
                    .foregroundStyle(m3.onSurface)
                    .lineLimit(2)
                if let subtitle {
                    Text(subtitle)
                        .font(M3Type.bodySmall)
                        .foregroundStyle(m3.onSurfaceVariant)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .multilineTextAlignment(.leading)

            Spacer(minLength: 8)

            if let value {
                Text(value)
                    .font(M3Type.labelLargeEmphasized)
                    .foregroundStyle(valueColor ?? m3.onSurfaceVariant)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
            }

            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(m3.onSurfaceVariant)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
