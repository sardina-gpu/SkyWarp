import SwiftUI

enum M3IconButtonVariant {
    case standard
    case filled
    case tonal
    case outlined
}

struct M3IconButtonColors {
    let background: Color
    let foreground: Color
    let border: Color?

    static func resolve(variant: M3IconButtonVariant, palette: M3Colors, enabled: Bool) -> M3IconButtonColors {
        let disabledContainer = palette.onSurface.opacity(M3StateLayer.disabledContainer)
        let disabledContent = palette.onSurface.opacity(M3StateLayer.disabledContent)
        switch variant {
        case .standard:
            return M3IconButtonColors(
                background: .clear,
                foreground: enabled ? palette.onSurfaceVariant : disabledContent,
                border: nil
            )
        case .filled:
            return M3IconButtonColors(
                background: enabled ? palette.primary : disabledContainer,
                foreground: enabled ? palette.onPrimary : disabledContent,
                border: nil
            )
        case .tonal:
            return M3IconButtonColors(
                background: enabled ? palette.secondaryContainer : disabledContainer,
                foreground: enabled ? palette.onSecondaryContainer : disabledContent,
                border: nil
            )
        case .outlined:
            return M3IconButtonColors(
                background: .clear,
                foreground: enabled ? palette.onSurfaceVariant : disabledContent,
                border: enabled ? palette.outline : disabledContainer
            )
        }
    }
}

/// Material 3 Expressive icon button. `diameter` is the visible container (clamped to
/// 32...136 pt); the tappable target is never smaller than 48×48 pt, and the round
/// container morphs to a squarer shape with a state layer while pressed.
struct M3IconButton: View {
    let systemName: String
    let accessibilityLabel: String
    var variant: M3IconButtonVariant = .standard
    var diameter: CGFloat = 48
    var isEnabled: Bool = true
    var showsProgress: Bool = false
    let action: () -> Void

    @Environment(\.m3) private var m3
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var visualDiameter: CGFloat {
        min(max(diameter, 32), 136)
    }

    private var targetDiameter: CGFloat {
        max(visualDiameter, 48)
    }

    private var pressedCornerRadius: CGFloat {
        if visualDiameter < 48 { return M3Shape.small }
        if visualDiameter < 96 { return M3Shape.medium }
        return M3Shape.large
    }

    private var isInteractive: Bool {
        isEnabled && !showsProgress
    }

    var body: some View {
        let colors = M3IconButtonColors.resolve(
            variant: variant,
            palette: m3,
            enabled: isEnabled || showsProgress
        )
        Button(action: action) {
            ZStack {
                if showsProgress {
                    ExpressiveLoadingIndicator(color: colors.foreground, size: visualDiameter * 0.46)
                } else {
                    Image(systemName: systemName)
                        .font(.system(size: visualDiameter * 0.42, weight: .semibold))
                }
            }
        }
        .buttonStyle(
            M3IconButtonStyle(
                diameter: visualDiameter,
                targetDiameter: targetDiameter,
                pressedCornerRadius: pressedCornerRadius,
                colors: colors,
                isInteractive: isInteractive,
                reduceMotion: reduceMotion
            )
        )
        .disabled(!isInteractive)
        .accessibilityLabel(Text(accessibilityLabel))
    }
}

private struct M3IconButtonStyle: ButtonStyle {
    let diameter: CGFloat
    let targetDiameter: CGFloat
    let pressedCornerRadius: CGFloat
    let colors: M3IconButtonColors
    let isInteractive: Bool
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed && isInteractive
        let radius = pressed ? pressedCornerRadius : diameter / 2
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return configuration.label
            .foregroundStyle(colors.foreground)
            .frame(width: diameter, height: diameter)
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
            .frame(width: targetDiameter, height: targetDiameter)
            .contentShape(Rectangle())
            .animation(reduceMotion ? nil : M3Motion.spatialFast, value: pressed)
    }
}
