import SwiftUI

/// Material 3 type scale mapped to iOS system text styles so Dynamic Type keeps working
/// everywhere. Rounded faces carry display and headline roles; body copy stays on the
/// default SF face for legibility.
enum M3Type {
    // Display
    static let displayLarge: Font = .system(.largeTitle, design: .rounded, weight: .heavy)
    static let displayMedium: Font = .system(.title, design: .rounded, weight: .heavy)
    static let displaySmall: Font = .system(.title2, design: .rounded, weight: .bold)

    // Headline
    static let headlineLarge: Font = .system(.title2, design: .rounded, weight: .bold)
    static let headlineMedium: Font = .system(.title3, design: .rounded, weight: .bold)
    static let headlineSmall: Font = .system(.headline, design: .rounded, weight: .semibold)

    // Title
    static let titleLarge: Font = .system(.title3, weight: .semibold)
    static let titleMedium: Font = .system(.headline, weight: .semibold)
    static let titleSmall: Font = .system(.subheadline, weight: .semibold)

    // Body
    static let bodyLarge: Font = .system(.body)
    static let bodyMedium: Font = .system(.callout)
    static let bodySmall: Font = .system(.footnote)

    // Label
    static let labelLarge: Font = .system(.body, weight: .semibold)
    static let labelMedium: Font = .system(.subheadline, weight: .semibold)
    static let labelSmall: Font = .system(.caption, weight: .semibold)

    static let numericLarge: Font = .system(.title3, design: .rounded, weight: .bold).monospacedDigit()
    static let numericMedium: Font = .system(.headline, design: .rounded, weight: .bold).monospacedDigit()
    static let numericSmall: Font = .system(.subheadline, weight: .semibold).monospacedDigit()
}
