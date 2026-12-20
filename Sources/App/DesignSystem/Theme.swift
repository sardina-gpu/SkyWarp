import SwiftUI
import UIKit

extension Color {
    /// Creates an sRGB color from a `0xRRGGBB` literal.
    init(hex: UInt32, opacity: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }
}

private struct M3ColorsKey: EnvironmentKey {
    static let defaultValue: M3Colors = .light
}

extension EnvironmentValues {
    /// The active Material 3 color roles. Injected once at the root of the app.
    var m3: M3Colors {
        get { self[M3ColorsKey.self] }
        set { self[M3ColorsKey.self] = newValue }
    }
}

extension M3Colors {
    var isDarkScheme: Bool { self == .dark }

    /// Accent that stays legible on the inverse surface (used inside snackbars).
    var inverseErrorAccent: Color {
        isDarkScheme ? Color(hex: 0x93000A) : Color(hex: 0xFFB4AB)
    }
}

/// Material 3 state layer opacities.
enum M3StateLayer {
    static let pressed: Double = 0.10
    static let focus: Double = 0.10
    static let hover: Double = 0.08
    static let dragged: Double = 0.16
    static let disabledContainer: Double = 0.12
    static let disabledContent: Double = 0.38
}

/// Shadow values for the two elevation levels SkyWarp actually uses.
struct M3Shadow {
    let color: Color
    let radius: CGFloat
    let x: CGFloat
    let y: CGFloat
}

enum M3Elevation {
    /// Level 1: elevated cards at rest.
    static let level1 = M3Shadow(color: .black.opacity(0.16), radius: 1.5, x: 0, y: 1)
    /// Level 3: dialogs, snackbars and other floating surfaces.
    static let level3 = M3Shadow(color: .black.opacity(0.22), radius: 12, x: 0, y: 6)
}

extension View {
    func m3Shadow(_ shadow: M3Shadow) -> some View {
        self.shadow(color: shadow.color, radius: shadow.radius, x: shadow.x, y: shadow.y)
    }
}

/// User-selectable appearance. `system` follows the device.
enum AppAppearance: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var title: String {
        switch self {
        case .system: return L10n.t("settings.appearance.system")
        case .light: return L10n.t("settings.appearance.light")
        case .dark: return L10n.t("settings.appearance.dark")
        }
    }

    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max"
        case .dark: return "moon"
        }
    }
}

/// Material 3 Expressive corner scale (dp/pt): none 0, extra-small 4, small 8,
/// medium 12, large 16, large increased 20, extra-large 28, extra-large increased 32,
/// extra-extra-large 48, full 999.
enum M3Shape {
    static let none: CGFloat = 0
    static let extraSmall: CGFloat = 4
    static let small: CGFloat = 8
    static let medium: CGFloat = 12
    static let large: CGFloat = 16
    static let largeIncreased: CGFloat = 20
    static let extraLarge: CGFloat = 28
    static let extraLargeIncreased: CGFloat = 32
    static let extraExtraLarge: CGFloat = 48
    static let full: CGFloat = 999

    static func rounded(_ radius: CGFloat) -> RoundedRectangle {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
    }

    /// Per-corner shape used for connected button groups and segmented lists.
    static func unequal(_ radii: M3CornerRadii) -> UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: radii.topLeading,
            bottomLeadingRadius: radii.bottomLeading,
            bottomTrailingRadius: radii.bottomTrailing,
            topTrailingRadius: radii.topTrailing,
            style: .continuous
        )
    }
}

/// The four corner radii of an `UnevenRoundedRectangle`.
struct M3CornerRadii: Equatable {
    var topLeading: CGFloat
    var topTrailing: CGFloat
    var bottomLeading: CGFloat
    var bottomTrailing: CGFloat

    static func all(_ radius: CGFloat) -> M3CornerRadii {
        M3CornerRadii(
            topLeading: radius,
            topTrailing: radius,
            bottomLeading: radius,
            bottomTrailing: radius
        )
    }
}

/// Position of an item inside a Material 3 Expressive segmented list.
enum M3ListPosition: Equatable {
    case single
    case first
    case middle
    case last

    init(index: Int, count: Int) {
        if count <= 1 {
            self = .single
        } else if index <= 0 {
            self = .first
        } else if index >= count - 1 {
            self = .last
        } else {
            self = .middle
        }
    }

    /// Segmented list: 16 pt outer corners and 4 pt inner corners at rest;
    /// pressed or selected rows morph to 16 pt all around.
    func radii(active: Bool) -> M3CornerRadii {
        let outer = M3Shape.large
        let inner = M3Shape.extraSmall
        if active || self == .single { return .all(outer) }
        switch self {
        case .single:
            return .all(outer)
        case .first:
            return M3CornerRadii(topLeading: outer, topTrailing: outer, bottomLeading: inner, bottomTrailing: inner)
        case .middle:
            return .all(inner)
        case .last:
            return M3CornerRadii(topLeading: inner, topTrailing: inner, bottomLeading: outer, bottomTrailing: outer)
        }
    }
}

/// Position of an option inside a Material 3 Expressive connected button group.
enum M3ConnectedPosition: Equatable {
    case single
    case leading
    case middle
    case trailing

    init(index: Int, count: Int) {
        if count <= 1 {
            self = .single
        } else if index <= 0 {
            self = .leading
        } else if index >= count - 1 {
            self = .trailing
        } else {
            self = .middle
        }
    }

    /// Connected button group: outer edges are fully round, seams are square with
    /// 8 pt inner corners. Pressing tightens seams to 4 pt; the selected option
    /// morphs into a full pill.
    func radii(pressed: Bool, selected: Bool) -> M3CornerRadii {
        let outer = M3Shape.full
        let inner: CGFloat = pressed ? M3Shape.extraSmall : M3Shape.small
        if selected || self == .single { return .all(outer) }
        switch self {
        case .single:
            return .all(outer)
        case .leading:
            return M3CornerRadii(topLeading: outer, topTrailing: inner, bottomLeading: outer, bottomTrailing: inner)
        case .middle:
            return .all(inner)
        case .trailing:
            return M3CornerRadii(topLeading: inner, topTrailing: outer, bottomLeading: inner, bottomTrailing: outer)
        }
    }
}

/// Spacing scale (4 pt grid, Material 3 style).
enum M3Spacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let sm: CGFloat = 12
    static let md: CGFloat = 16
    static let lg: CGFloat = 20
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
    static let xxxl: CGFloat = 40
}
