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

    /// The hero gradient of the connection orb when the tunnel is up.
    /// Fixed brand values keep the orb glowing in both schemes instead of turning pastel in dark mode.
    var orbConnectedGradient: [Color] {
        [Color(hex: 0x0043D6), Color(hex: 0x1C6BFF), Color(hex: 0x3BC0FF)]
    }

    var orbConnectedIcon: Color { Color.white }

    var orbConnectedHalo: Color {
        isDarkScheme ? Color(hex: 0x4C8DFF, opacity: 0.38) : Color(hex: 0x004EE7, opacity: 0.22)
    }

    var orbIdleGradient: [Color] {
        [surfaceContainerHighest, surfaceContainerHigh]
    }

    var orbConnectingGradient: [Color] {
        isDarkScheme
            ? [primaryContainer, Color(hex: 0x1D4FC4), secondaryContainer]
            : [primaryContainer, Color(hex: 0xB9CCFF), secondaryContainer]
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
}

/// Material 3 Expressive corner radii used across SkyWarp.
enum M3Shape {
    static let extraSmall: CGFloat = 8
    static let small: CGFloat = 12
    static let medium: CGFloat = 16
    static let large: CGFloat = 20
    static let largeIncreased: CGFloat = 24
    static let extraLarge: CGFloat = 28
    static let extraLargeIncreased: CGFloat = 32

    static func rounded(_ radius: CGFloat) -> RoundedRectangle {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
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
