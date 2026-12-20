import SwiftUI

/// Material 3 Expressive motion scheme. Spring values follow the expressive
/// token set (spatial: stiffness 800 / 380 / 200, damping 0.6 / 0.8 / 0.8;
/// effects: critically damped stiffness 3800 / 1600 / 800) converted to SwiftUI
/// springs with response = 2π / √stiffness.
enum M3Motion {
    /// Fast spatial spring: press feedback, shape morphs, selection.
    static let spatialFast: Animation = .spring(response: 0.22, dampingFraction: 0.6)
    /// Default spatial spring: containers, sheets, indicators.
    static let spatialDefault: Animation = .spring(response: 0.32, dampingFraction: 0.8)
    /// Slow spatial spring: large shared-axis movements.
    static let spatialSlow: Animation = .spring(response: 0.44, dampingFraction: 0.8)
    /// Critically damped effects springs for color and opacity.
    static let effectsFast: Animation = .spring(response: 0.10, dampingFraction: 1.0)
    static let effectsDefault: Animation = .spring(response: 0.16, dampingFraction: 1.0)
    static let effectsSlow: Animation = .spring(response: 0.22, dampingFraction: 1.0)
}

/// Returns a calm cross-fade when the system asks to reduce motion.
func m3Motion(_ animation: Animation, reduceMotion: Bool) -> Animation {
    reduceMotion ? .easeInOut(duration: 0.15) : animation
}
