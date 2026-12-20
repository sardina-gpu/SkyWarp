import SwiftUI

/// Filled tonal container in the Material 3 Expressive style: large rounded corners,
/// no decorative shadows, hierarchy through color roles.
struct M3Card<Content: View>: View {
    var fill: Color? = nil
    var border: Color? = nil
    var cornerRadius: CGFloat = M3Shape.extraLarge
    var padding: CGFloat = M3Spacing.lg
    @ViewBuilder var content: () -> Content

    @Environment(\.m3) private var m3

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(fill ?? m3.surfaceContainerLow, in: M3Shape.rounded(cornerRadius))
            .overlay {
                if let border {
                    M3Shape.rounded(cornerRadius).strokeBorder(border, lineWidth: 1)
                }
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

/// Compact pill for status and metadata.
struct M3Chip: View {
    let title: String
    var systemImage: String? = nil
    var tone: M3ChipTone = .neutral

    @Environment(\.m3) private var m3

    var body: some View {
        HStack(spacing: 5) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .bold))
                    .accessibilityHidden(true)
            }
            Text(title)
                .font(M3Type.labelSmall)
                .lineLimit(1)
        }
        .foregroundStyle(foreground)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(background, in: Capsule())
        .overlay {
            if tone == .outline {
                Capsule().strokeBorder(m3.outlineVariant, lineWidth: 1)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var foreground: Color {
        switch tone {
        case .neutral: return m3.onSecondaryContainer
        case .primary: return m3.onPrimaryContainer
        case .tertiary: return m3.onTertiaryContainer
        case .success: return m3.onPrimaryContainer
        case .outline: return m3.onSurfaceVariant
        }
    }

    private var background: Color {
        switch tone {
        case .neutral: return m3.secondaryContainer
        case .primary: return m3.primaryContainer
        case .tertiary: return m3.tertiaryContainer
        case .success: return m3.primaryContainer
        case .outline: return .clear
        }
    }
}

/// Small colored dot used for connection status next to an eyebrow label.
struct M3StatusDot: View {
    let color: Color
    var pulsing: Bool = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var expanded = false

    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.25))
                .frame(width: 16, height: 16)
                .scaleEffect(expanded ? 1.15 : 0.7)
                .opacity(expanded ? 0.35 : 0.9)
                .animation(
                    reduceMotion || !pulsing
                        ? nil
                        : .easeInOut(duration: 1.1).repeatForever(autoreverses: true),
                    value: expanded
                )
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
        }
        .frame(width: 16, height: 16)
        .onAppear {
            if pulsing && !reduceMotion { expanded = true }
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
                .font(M3Type.titleMedium)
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
    }
}

/// One-line icon + title + subtitle row used inside tonal cards.
struct M3InfoRow: View {
    let systemImage: String
    let title: String
    var subtitle: String? = nil
    var value: String? = nil
    var valueColor: Color? = nil
    var showsChevron: Bool = false

    @Environment(\.m3) private var m3

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            ZStack {
                Circle()
                    .fill(m3.secondaryContainer)
                    .frame(width: 40, height: 40)
                Image(systemName: systemImage)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(m3.onSecondaryContainer)
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(M3Type.bodyMedium)
                    .foregroundStyle(m3.onSurfaceVariant)
                    .lineLimit(2)
                if let subtitle {
                    Text(subtitle)
                        .font(M3Type.bodySmall)
                        .foregroundStyle(m3.outline)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .multilineTextAlignment(.leading)

            Spacer(minLength: 8)

            if let value {
                Text(value)
                    .font(M3Type.titleSmall)
                    .foregroundStyle(valueColor ?? m3.onSurface)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }

            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(m3.outline)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
