import SwiftUI

/// Material 3 Expressive segmented list group: items separated by 2 pt seams.
struct M3ListGroup<Content: View>: View {
    var spacing: CGFloat = 2
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(spacing: spacing) {
            content()
        }
    }
}

/// Tappable row of an expressive segmented list. At rest the row uses 16 pt outer
/// corners and 4 pt seams; pressing or selecting morphs it to 16 pt all around and
/// animates the state layer.
struct M3ListButton<Content: View>: View {
    let position: M3ListPosition
    let isSelected: Bool
    let action: () -> Void
    let content: () -> Content

    init(
        position: M3ListPosition,
        isSelected: Bool = false,
        action: @escaping () -> Void,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.position = position
        self.isSelected = isSelected
        self.action = action
        self.content = content
    }

    @Environment(\.m3) private var m3
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            content()
        }
        .buttonStyle(
            M3ListButtonStyle(
                position: position,
                isSelected: isSelected,
                palette: m3,
                reduceMotion: reduceMotion
            )
        )
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct M3ListButtonStyle: ButtonStyle {
    let position: M3ListPosition
    let isSelected: Bool
    let palette: M3Colors
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        let active = configuration.isPressed || isSelected
        let shape = M3Shape.unequal(position.radii(active: active))
        let container = isSelected ? palette.secondaryContainer : palette.surfaceContainerLow
        let contentColor = isSelected ? palette.onSecondaryContainer : palette.onSurface
        return configuration.label
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(container, in: shape)
            .overlay {
                shape.fill(contentColor.opacity(configuration.isPressed ? M3StateLayer.pressed : 0))
            }
            .contentShape(shape)
            .animation(reduceMotion ? nil : M3Motion.spatialFast, value: configuration.isPressed)
            .animation(reduceMotion ? nil : M3Motion.spatialDefault, value: isSelected)
    }
}

extension View {
    /// Paints the segmented-list surface behind a non-interactive row, for example a
    /// row that hosts its own switch.
    func m3ListRowSurface(_ position: M3ListPosition) -> some View {
        modifier(M3ListRowSurfaceModifier(position: position))
    }
}

private struct M3ListRowSurfaceModifier: ViewModifier {
    let position: M3ListPosition
    @Environment(\.m3) private var m3

    func body(content: Content) -> some View {
        let shape = M3Shape.unequal(position.radii(active: false))
        content
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(m3.surfaceContainerLow, in: shape)
            .contentShape(shape)
    }
}
