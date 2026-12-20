import SwiftUI

enum M3ButtonVariant {
    case filled
    case elevated
    case tonal
    case outlined
    case text
    case destructive
    case destructiveText
}

/// Material 3 Expressive button sizes: XS 32, S 40, M 56, L 96, XL 136 pt.
enum M3ButtonSize {
    case xSmall
    case small
    case medium
    case large
    case xLarge

    var height: CGFloat {
        switch self {
        case .xSmall: return 32
        case .small: return 40
        case .medium: return 56
        case .large: return 96
        case .xLarge: return 136
        }
    }

    /// Corner radius the round button morphs to while pressed.
    var pressedCornerRadius: CGFloat {
        switch self {
        case .xSmall, .small: return M3Shape.small
        case .medium: return M3Shape.medium
        case .large, .xLarge: return M3Shape.large
        }
    }

    var horizontalPadding: CGFloat {
        switch self {
        case .xSmall, .small: return 16
        case .medium: return 24
        case .large: return 32
        case .xLarge: return 40
        }
    }

    var iconSize: CGFloat {
        switch self {
        case .xSmall, .small: return 20
        case .medium: return 24
        case .large: return 32
        case .xLarge: return 40
        }
    }

    var iconSpacing: CGFloat {
        switch self {
        case .xSmall, .small, .medium: return 8
        case .large, .xLarge: return 12
        }
    }

    var font: Font {
        switch self {
        case .xSmall, .small: return M3Type.labelLargeEmphasized
        case .medium: return M3Type.titleMediumEmphasized
        case .large: return M3Type.titleLargeEmphasized
        case .xLarge: return M3Type.headlineMediumEmphasized
        }
    }

    /// Extra small and small buttons keep a 48 pt accessible target around their
    /// shorter visible container.
    var minimumTargetHeight: CGFloat {
        max(height, 48)
    }
}

struct M3ButtonColors {
    let background: Color
    let foreground: Color
    let border: Color?
    let hasElevation: Bool

    static func resolve(variant: M3ButtonVariant, palette: M3Colors, enabled: Bool) -> M3ButtonColors {
        let disabledContainer = palette.onSurface.opacity(M3StateLayer.disabledContainer)
        let disabledContent = palette.onSurface.opacity(M3StateLayer.disabledContent)
        switch variant {
        case .filled:
            return M3ButtonColors(
                background: enabled ? palette.primary : disabledContainer,
                foreground: enabled ? palette.onPrimary : disabledContent,
                border: nil,
                hasElevation: false
            )
        case .elevated:
            return M3ButtonColors(
                background: enabled ? palette.surfaceContainerLow : disabledContainer,
                foreground: enabled ? palette.primary : disabledContent,
                border: nil,
                hasElevation: enabled
            )
        case .tonal:
            return M3ButtonColors(
                background: enabled ? palette.secondaryContainer : disabledContainer,
                foreground: enabled ? palette.onSecondaryContainer : disabledContent,
                border: nil,
                hasElevation: false
            )
        case .outlined:
            return M3ButtonColors(
                background: .clear,
                foreground: enabled ? palette.primary : disabledContent,
                border: enabled ? palette.outline : disabledContainer,
                hasElevation: false
            )
        case .text:
            return M3ButtonColors(
                background: .clear,
                foreground: enabled ? palette.primary : disabledContent,
                border: nil,
                hasElevation: false
            )
        case .destructive:
            return M3ButtonColors(
                background: enabled ? palette.errorContainer : disabledContainer,
                foreground: enabled ? palette.onErrorContainer : disabledContent,
                border: nil,
                hasElevation: false
            )
        case .destructiveText:
            return M3ButtonColors(
                background: .clear,
                foreground: enabled ? palette.error : disabledContent,
                border: nil,
                hasElevation: false
            )
        }
    }
}

/// Material 3 Expressive button: state layer, rounded container that morphs to a
/// squarer shape on press, optional leading icon or inline loading indicator.
struct M3Button: View {
    let title: String
    var systemImage: String? = nil
    var variant: M3ButtonVariant = .filled
    var size: M3ButtonSize = .medium
    var expand: Bool = false
    var isLoading: Bool = false
    var isEnabled: Bool = true
    let action: () -> Void

    @Environment(\.m3) private var m3
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isInteractive: Bool { isEnabled && !isLoading }

    var body: some View {
        let colors = M3ButtonColors.resolve(variant: variant, palette: m3, enabled: isInteractive)
        Button(action: action) {
            HStack(spacing: size.iconSpacing) {
                if isLoading {
                    ExpressiveLoadingIndicator(color: colors.foreground, size: size.iconSize)
                } else if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: size.iconSize, weight: .semibold))
                        .accessibilityHidden(true)
                }
                Text(title)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .buttonStyle(
            M3ButtonStyle(
                variant: variant,
                size: size,
                palette: m3,
                isEnabled: isInteractive,
                expand: expand,
                reduceMotion: reduceMotion
            )
        )
        .disabled(!isInteractive)
        .accessibilityAddTraits(.isButton)
    }
}

struct M3ButtonStyle: ButtonStyle {
    let variant: M3ButtonVariant
    let size: M3ButtonSize
    let palette: M3Colors
    let isEnabled: Bool
    var expand: Bool = false
    var reduceMotion: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        let colors = M3ButtonColors.resolve(variant: variant, palette: palette, enabled: isEnabled)
        let pressed = configuration.isPressed && isEnabled
        let radius = pressed ? size.pressedCornerRadius : size.height / 2
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let visual = configuration.label
            .font(size.font)
            .foregroundStyle(colors.foreground)
            .padding(.horizontal, size.horizontalPadding)
            .frame(maxWidth: expand ? .infinity : nil)
            .frame(minHeight: size.height)
            .background(colors.background, in: shape)
            .overlay {
                if let border = colors.border {
                    shape.strokeBorder(border, lineWidth: 1)
                }
            }
            .overlay {
                shape.fill(colors.foreground.opacity(pressed ? M3StateLayer.pressed : 0))
            }
            .contentShape(shape)
        return Group {
            if colors.hasElevation {
                visual.m3Shadow(M3Elevation.level1)
            } else {
                visual
            }
        }
        .frame(maxWidth: expand ? .infinity : nil, minHeight: size.minimumTargetHeight)
        .contentShape(Rectangle())
        .animation(reduceMotion ? nil : M3Motion.spatialFast, value: pressed)
    }
}
