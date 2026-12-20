import SwiftUI

/// Material 3 Expressive type scale. Material ships Roboto Flex; SkyWarp maps the
/// same 15 roles and their 15 emphasized counterparts onto SF Pro dynamic text
/// styles, so Dynamic Type, bold text and platform legibility keep working.
enum M3Type {
    // Display
    static let displayLarge: Font = .system(.largeTitle, weight: .bold)
    static let displayMedium: Font = .system(.title, weight: .bold)
    static let displaySmall: Font = .system(.title2, weight: .bold)
    static let displayLargeEmphasized: Font = .system(.largeTitle, weight: .heavy)
    static let displayMediumEmphasized: Font = .system(.title, weight: .heavy)
    static let displaySmallEmphasized: Font = .system(.title2, weight: .heavy)

    // Headline
    static let headlineLarge: Font = .system(.title2, weight: .bold)
    static let headlineMedium: Font = .system(.title3, weight: .bold)
    static let headlineSmall: Font = .system(.headline, weight: .semibold)
    static let headlineLargeEmphasized: Font = .system(.title2, weight: .heavy)
    static let headlineMediumEmphasized: Font = .system(.title3, weight: .heavy)
    static let headlineSmallEmphasized: Font = .system(.headline, weight: .bold)

    // Title
    static let titleLarge: Font = .system(.title3, weight: .semibold)
    static let titleMedium: Font = .system(.headline, weight: .semibold)
    static let titleSmall: Font = .system(.subheadline, weight: .semibold)
    static let titleLargeEmphasized: Font = .system(.title3, weight: .bold)
    static let titleMediumEmphasized: Font = .system(.headline, weight: .bold)
    static let titleSmallEmphasized: Font = .system(.subheadline, weight: .bold)

    // Body
    static let bodyLarge: Font = .system(.body)
    static let bodyMedium: Font = .system(.callout)
    static let bodySmall: Font = .system(.footnote)
    static let bodyLargeEmphasized: Font = .system(.body, weight: .semibold)
    static let bodyMediumEmphasized: Font = .system(.callout, weight: .semibold)
    static let bodySmallEmphasized: Font = .system(.footnote, weight: .semibold)

    // Label
    static let labelLarge: Font = .system(.subheadline, weight: .medium)
    static let labelMedium: Font = .system(.footnote, weight: .medium)
    static let labelSmall: Font = .system(.caption, weight: .medium)
    static let labelLargeEmphasized: Font = .system(.subheadline, weight: .semibold)
    static let labelMediumEmphasized: Font = .system(.footnote, weight: .semibold)
    static let labelSmallEmphasized: Font = .system(.caption, weight: .semibold)

    // Numeric roles for counters, addresses and timers
    static let numericLarge: Font = .system(.title2, design: .rounded, weight: .bold).monospacedDigit()
    static let numericMedium: Font = .system(.headline, design: .rounded, weight: .bold).monospacedDigit()
    static let numericSmall: Font = .system(.footnote, weight: .semibold).monospacedDigit()
}
