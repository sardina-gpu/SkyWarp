import SwiftUI

/// The signature shape of SkyWarp: a circle that blooms into a softly scalloped
/// "warp bloom". `lobes` and `amplitude` are animatable, so the shape can morph
/// between a calm circle (idle), a breathing bloom (connecting) and a settled seal
/// (connected).
struct WarpBloomShape: Shape {
    var lobes: Double
    var amplitude: Double
    var phase: Double = 0

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(lobes, amplitude) }
        set {
            lobes = newValue.first
            amplitude = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let safeAmplitude = max(0, min(amplitude, 0.35))
        let radius = min(rect.width, rect.height) / 2 / (1 + safeAmplitude)
        let steps = 240
        var path = Path()
        for step in 0...steps {
            let angle = Double(step) / Double(steps) * 2 * .pi
            let modulation = 1 + safeAmplitude * cos(lobes * angle + phase)
            let currentRadius = radius * modulation
            let point = CGPoint(
                x: center.x + CGFloat(cos(angle) * currentRadius),
                y: center.y + CGFloat(sin(angle) * currentRadius)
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

/// A 12-scallop cookie / seal shape used for the app mark and decorative badges.
struct SealShape: Shape {
    var lobes: Double = 12
    var amplitude: Double = 0.055

    func path(in rect: CGRect) -> Path {
        WarpBloomShape(lobes: lobes, amplitude: amplitude).path(in: rect)
    }
}
