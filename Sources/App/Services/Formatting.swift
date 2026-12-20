import Foundation

/// Human friendly representations of counters and timestamps.
enum Formatting {
    private static let byteFormatter: ByteCountFormatter = {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .binary
        formatter.allowsNonnumericFormatting = true
        formatter.includesUnit = true
        formatter.isAdaptive = true
        return formatter
    }()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    private static let dateTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    static func bytes(_ value: UInt64) -> String {
        byteFormatter.string(fromByteCount: Int64(clamping: value))
    }

    /// Formats a duration as `HH:MM:SS`.
    static func duration(_ interval: TimeInterval) -> String {
        let total = max(0, Int(interval))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }

    static func shortTime(_ date: Date) -> String {
        timeFormatter.string(from: date)
    }

    static func dateTime(_ date: Date) -> String {
        dateTimeFormatter.string(from: date)
    }

    /// Returns a flag emoji for a two-letter ISO country code, or an empty string.
    static func flagEmoji(for countryCode: String) -> String {
        let code = countryCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard code.count == 2 else { return "" }
        var scalars = String.UnicodeScalarView()
        for scalar in code.unicodeScalars {
            guard scalar.value >= 65, scalar.value <= 90, let regional = UnicodeScalar(0x1F1E6 + scalar.value - 65) else {
                return ""
            }
            scalars.append(regional)
        }
        return String(scalars)
    }

    /// Masks a license key so only the last group stays visible.
    static func maskedLicense(_ license: String) -> String {
        let parts = license.split(separator: "-").map(String.init)
        guard let last = parts.last, parts.count > 1 else {
            return String(repeating: "•", count: min(8, max(4, license.count)))
        }
        return "••••-••••-••••-\(last)"
    }

    /// A short, readable description of a Cloudflare colo code (e.g. `FRA`).
    static func coloName(_ colo: String) -> String {
        colo.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    }
}
