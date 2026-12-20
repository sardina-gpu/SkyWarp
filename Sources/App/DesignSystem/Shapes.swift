import Foundation
import SwiftUI

/// Canonical Material 3 Expressive shape motifs. Each motif is a closed, star-shaped
/// outline around the center described by a radial function normalised to a maximum
/// radius of 1, so any two motifs can be blended without translating.
enum M3ShapeKind: Int, CaseIterable {
    case circle
    case cookie
    case softBurst
    case sunny
    case clover
    case pentagon
    case pill
    case diamond

    /// The seven-shape family cycled by the Material 3 Expressive loading indicator.
    static let loadingSequence: [M3ShapeKind] = [
        .softBurst, .cookie, .pentagon, .pill, .sunny, .diamond, .circle
    ]

    /// Radius multiplier (0...1) for the direction `theta` (radians).
    func radius(at theta: Double) -> Double {
        let c = cos(theta)
        let s = sin(theta)
        switch self {
        case .circle:
            return 1
        case .cookie:
            // 12-scallop cookie / seal.
            return (1 + 0.085 * cos(12 * theta)) / 1.085
        case .softBurst:
            // 10 rounded lobes.
            return (1 + 0.14 * cos(10 * theta)) / 1.14
        case .sunny:
            // 8 pronounced rays softened at the base.
            let wave = cos(8 * theta)
            let shaped = wave >= 0 ? pow(wave, 0.8) : wave
            return (1 + 0.26 * shaped) / 1.26
        case .clover:
            return (1 + 0.22 * cos(4 * theta)) / 1.22
        case .pentagon:
            let turn = 2 * Double.pi / 5
            let local = theta.truncatingRemainder(dividingBy: turn) - turn / 2
            return cos(Double.pi / 5) / cos(local)
        case .pill:
            // Horizontal stadium-like ellipse (1.56 : 1).
            let rx = 1.25
            let ry = 0.8
            let raw = 1 / sqrt(pow(c / rx, 2) + pow(s / ry, 2))
            return raw / rx
        case .diamond:
            // Squircle-diamond between a rhombus and an ellipse.
            let exponent = 1.3
            return 1 / pow(pow(abs(c), exponent) + pow(abs(s), exponent), 1 / exponent)
        }
    }
}

/// A Material 3 Expressive shape that rests as one motif or morphs smoothly through a
/// sequence of motifs. `progress` is animatable: the integer part selects the current
/// motif and the fraction blends towards the next one with a smoothstep curve.
struct M3ExpressiveShape: Shape {
    let kinds: [M3ShapeKind]
    var progress: Double

    init(_ kind: M3ShapeKind) {
        self.kinds = [kind]
        self.progress = 0
    }

    init(kinds: [M3ShapeKind], progress: Double) {
        self.kinds = kinds.isEmpty ? [.circle] : kinds
        self.progress = progress
    }

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let count = kinds.count
        let clamped = max(0, progress)
        let index = Int(floor(clamped)) % count
        let nextIndex = (index + 1) % count
        let rawFraction = clamped - floor(clamped)
        let fraction = rawFraction * rawFraction * (3 - 2 * rawFraction)
        let first = kinds[index]
        let second = kinds[nextIndex]

        let center = CGPoint(x: rect.midX, y: rect.midY)
        let base = min(rect.width, rect.height) / 2
        let steps = 168
        var path = Path()
        for step in 0...steps {
            let theta = Double(step) / Double(steps) * 2 * Double.pi
            let r1 = first.radius(at: theta)
            let r2 = second.radius(at: theta)
            let r = r1 + (r2 - r1) * fraction
            let point = CGPoint(
                x: center.x + CGFloat(cos(theta) * r) * base,
                y: center.y + CGFloat(sin(theta) * r) * base
            )
            if step == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }
}
