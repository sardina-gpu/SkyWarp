import SwiftUI

/// Material 3 Expressive motion tokens. Spatial springs are slightly underdamped so
/// movement feels alive; effect changes stay calm.
enum M3Motion {
    /// Small state changes (selection, switches, chips).
    static let spatialFast: Animation = .spring(response: 0.32, dampingFraction: 0.72)
    /// Movement of containers, sheets and indicators.
    static let spatialDefault: Animation = .spring(response: 0.48, dampingFraction: 0.74)
    /// Expressive, bouncy spring for hero moments: shape morph and the connection bloom.
    static let expressive: Animation = .spring(response: 0.62, dampingFraction: 0.62)
    /// Color and opacity cross-fades.
    static let effects: Animation = .easeInOut(duration: 0.22)
}

/// Returns a calm cross-fade when the system asks to reduce motion.
func m3Motion(_ animation: Animation, reduceMotion: Bool) -> Animation {
    reduceMotion ? .easeInOut(duration: 0.15) : animation
}
