import SwiftUI

struct M3ConnectedOption<Value: Hashable>: Identifiable {
    let value: Value
    let title: String
    var systemImage: String? = nil

    var id: Value { value }
}

/// Material 3 Expressive connected button group: options sit 2 pt apart with fully
/// rounded outer ends and 8 pt inner corners (4 pt while pressed). The selected
/// option morphs into a full primary pill and swaps its icon for a checkmark.
/// Uses single-choice (radio) semantics for assistive technologies.
struct M3ConnectedButtonGroup<Value: Hashable>: View {
    let options: [M3ConnectedOption<Value>]
    @Binding var selection: Value

    @Environment(\.m3) private var m3
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 2) {
            ForEach(Array(options.enumerated()), id: \.element.id) { index, option in
                let selected = option.value == selection
                let position = M3ConnectedPosition(index: index, count: options.count)
                Button {
                    guard !selected else { return }
                    withAnimation(m3Motion(M3Motion.spatialDefault, reduceMotion: reduceMotion)) {
                        selection = option.value
                    }
                    Haptics.selection()
                } label: {
                    HStack(spacing: 6) {
                        if selected {
                            Image(systemName: "checkmark")
                                .font(.system(size: 16, weight: .bold))
                                .accessibilityHidden(true)
                        } else if let icon = option.systemImage {
                            Image(systemName: icon)
                                .font(.system(size: 16, weight: .semibold))
                                .accessibilityHidden(true)
                        }
                        Text(option.title)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                    }
                }
                .buttonStyle(
                    M3ConnectedButtonStyle(
                        position: position,
                        selected: selected,
                        palette: m3,
                        reduceMotion: reduceMotion
                    )
                )
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .accessibilityElement(children: .contain)
    }
}

private struct M3ConnectedButtonStyle: ButtonStyle {
    let position: M3ConnectedPosition
    let selected: Bool
    let palette: M3Colors
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let shape = M3Shape.unequal(position.radii(pressed: pressed, selected: selected))
        let container = selected ? palette.primary : palette.surfaceContainer
        let content = selected ? palette.onPrimary : palette.onSurfaceVariant
        return configuration.label
            .font(M3Type.labelLargeEmphasized)
            .foregroundStyle(content)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .background(container, in: shape)
            .overlay {
                shape.fill(content.opacity(pressed ? M3StateLayer.pressed : 0))
            }
            .contentShape(shape)
            .frame(maxWidth: .infinity, minHeight: 48)
            .contentShape(Rectangle())
            .animation(reduceMotion ? nil : M3Motion.spatialFast, value: pressed)
            .animation(reduceMotion ? nil : M3Motion.spatialDefault, value: selected)
    }
}
