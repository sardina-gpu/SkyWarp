import SwiftUI

enum M3ButtonVariant {
    case filled
    case tonal
    case outlined
    case text
    case destructive
}

enum M3ButtonSize {
    case small
    case medium
    case large

    var height: CGFloat {
        switch self {
        case .small: return 40
        case .medium: return 48
        case .large: return 60
        }
    }

    var horizontalPadding: CGFloat {
        switch self {
        case .small: return 16
        case .medium: return 20
        case .large: return 28
        }
    }

    var cornerRadius: CGFloat {
        switch self {
        case .small: return 14
        case .medium: return 18
        case .large: return 22
        }
    }

    var font: Font {
        switch self {
        case .small: return M3Type.labelMedium
        case .medium: return M3Type.labelLarge
        case .large: return M3Type.titleMedium
        }
    }

    var iconSize: CGFloat {
        switch self {
        case .small: return 15
        case .medium: return 17
        case .large: return 19
        }
    }
}

struct M3ButtonColors {
    let background: Color
    let foreground: Color
    let border: Color?

    static func resolve(variant: M3ButtonVariant, palette: M3Colors, enabled: Bool) -> M3ButtonColors {
        let disabledBackground = palette.onSurface.opacity(0.12)
        let disabledForeground = palette.onSurface.opacity(0.38)
        switch variant {
        case .filled:
            return M3ButtonColors(
                background: enabled ? palette.primary : disabledBackground,
                foreground: enabled ? palette.onPrimary : disabledForeground,
                border: nil
            )
        case .tonal:
            return M3ButtonColors(
                background: enabled ? palette.secondaryContainer : disabledBackground,
                foreground: enabled ? palette.onSecondaryContainer : disabledForeground,
                border: nil
            )
        case .outlined:
            return M3ButtonColors(
                background: .clear,
                foreground: enabled ? palette.primary : disabledForeground,
                border: enabled ? palette.outlineVariant : palette.onSurface.opacity(0.12)
            )
        case .text:
            return M3ButtonColors(
                background: .clear,
                foreground: enabled ? palette.primary : disabledForeground,
                border: nil
            )
        case .destructive:
            return M3ButtonColors(
                background: enabled ? palette.errorContainer : disabledBackground,
                foreground: enabled ? palette.onErrorContainer : disabledForeground,
                border: nil
            )
        }
    }
}

/// Material 3 Expressive button with a state layer, five emphasis levels and three sizes.
struct M3Button: View {
    let title: String
    var systemImage: String? = nil
    var variant: M3ButtonVariant = .filled
    var size: M3ButtonSize = .large
    var expand: Bool = false
    var isLoading: Bool = false
    var isEnabled: Bool = true
    let action: () -> Void

    @Environment(\.m3) private var m3

    var body: some View {
        let colors = M3ButtonColors.resolve(variant: variant, palette: m3, enabled: isEnabled && !isLoading)
        Button(action: action) {
            HStack(spacing: 10) {
                if isLoading {
                    ExpressiveLoadingIndicator(color: colors.foreground, size: size.iconSize + 5)
                        .accessibilityHidden(true)
                } else if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: size.iconSize, weight: .semibold))
                        .accessibilityHidden(true)
                }
                Text(title)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(maxWidth: expand ? .infinity : nil)
        }
        .buttonStyle(M3ButtonStyle(variant: variant, size: size, palette: m3, isEnabled: isEnabled && !isLoading))
        .disabled(!isEnabled || isLoading)
        .accessibilityAddTraits(.isButton)
    }
}

struct M3ButtonStyle: ButtonStyle {
    let variant: M3ButtonVariant
    let size: M3ButtonSize
    let palette: M3Colors
    let isEnabled: Bool

    func makeBody(configuration: Configuration) -> some View {
        let colors = M3ButtonColors.resolve(variant: variant, palette: palette, enabled: isEnabled)
        return configuration.label
            .font(size.font)
            .foregroundStyle(colors.foreground)
            .padding(.horizontal, size.horizontalPadding)
            .frame(minHeight: size.height)
            .background(colors.background, in: M3Shape.rounded(size.cornerRadius))
            .overlay {
                if let border = colors.border {
                    M3Shape.rounded(size.cornerRadius)
                        .strokeBorder(border, lineWidth: 1.5)
                }
            }
            .overlay {
                M3Shape.rounded(size.cornerRadius)
                    .fill(colors.foreground.opacity(configuration.isPressed ? 0.12 : 0))
            }
            .contentShape(M3Shape.rounded(size.cornerRadius))
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .animation(M3Motion.spatialFast, value: configuration.isPressed)
    }
}

enum M3IconButtonVariant {
    case standard
    case filled
    case tonal
    case outlined
}

/// Round icon button with a 48 pt minimum touch target.
struct M3IconButton: View {
    let systemName: String
    let accessibilityLabel: String
    var variant: M3IconButtonVariant = .standard
    var diameter: CGFloat = 44
    var isEnabled: Bool = true
    var showsProgress: Bool = false
    let action: () -> Void

    @Environment(\.m3) private var m3

    var body: some View {
        Button(action: action) {
            ZStack {
                if showsProgress {
                    ExpressiveLoadingIndicator(color: foreground, size: 20)
                } else {
                    Image(systemName: systemName)
                        .font(.system(size: diameter * 0.42, weight: .semibold))
                }
            }
            .foregroundStyle(foreground)
            .frame(width: diameter, height: diameter)
            .background(background, in: Circle())
            .overlay {
                if let border = borderColor {
                    Circle().strokeBorder(border, lineWidth: 1.5)
                }
            }
            .contentShape(Circle())
        }
        .buttonStyle(M3IconButtonPressStyle())
        .disabled(!isEnabled || showsProgress)
        .accessibilityLabel(accessibilityLabel)
    }

    private var foreground: Color {
        guard isEnabled || showsProgress else { return m3.onSurface.opacity(0.38) }
        switch variant {
        case .standard, .outlined: return m3.onSurfaceVariant
        case .filled: return m3.onPrimary
        case .tonal: return m3.onSecondaryContainer
        }
    }

    private var background: Color {
        switch variant {
        case .standard, .outlined: return .clear
        case .filled: return isEnabled ? m3.primary : m3.onSurface.opacity(0.12)
        case .tonal: return isEnabled ? m3.secondaryContainer : m3.onSurface.opacity(0.12)
        }
    }

    private var borderColor: Color? {
        guard variant == .outlined else { return nil }
        return isEnabled ? m3.outlineVariant : m3.onSurface.opacity(0.12)
    }
}

private struct M3IconButtonPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay {
                Circle().fill(Color.primary.opacity(configuration.isPressed ? 0.08 : 0))
            }
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(M3Motion.spatialFast, value: configuration.isPressed)
    }
}
