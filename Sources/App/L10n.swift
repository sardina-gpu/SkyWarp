import Foundation

/// Tiny localization helper. All UI strings live in `en.lproj/Localizable.strings`
/// and `ru.lproj/Localizable.strings`.
enum L10n {
    /// Looks up a plain string.
    static func t(_ key: String) -> String {
        NSLocalizedString(key, comment: "")
    }

    /// Looks up a format string and substitutes `arguments`.
    static func t(_ key: String, _ arguments: CVarArg...) -> String {
        let format = NSLocalizedString(key, comment: "")
        return String(format: format, locale: Locale.current, arguments: arguments)
    }
}
