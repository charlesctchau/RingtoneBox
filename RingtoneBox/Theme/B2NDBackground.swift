import SwiftUI

/// Full-screen pastel aurora with faint pixel sparkles. Drifts slowly unless Reduce Motion is on.
struct B2NDBackground: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let colors: [Color] = [
        Palette.sky, Palette.lavender, Palette.pink,
        Palette.sky, Palette.lavender, Palette.peach,
        Palette.lavender, Palette.pink, Palette.peach
    ]

    /// Fixed sparkle layout: x, y (fractions), side in points, base opacity.
    private let sparkles: [(x: CGFloat, y: CGFloat, side: CGFloat, alpha: Double)] = [
        (0.06, 0.05, 4, 0.7), (0.92, 0.08, 4, 0.6), (0.78, 0.14, 2, 0.8), (0.14, 0.22, 2, 0.7),
        (0.95, 0.31, 4, 0.5), (0.04, 0.42, 2, 0.8), (0.88, 0.50, 2, 0.7), (0.10, 0.61, 4, 0.5),
        (0.97, 0.68, 2, 0.8), (0.30, 0.74, 2, 0.6), (0.07, 0.86, 4, 0.6), (0.84, 0.90, 4, 0.5),
        (0.55, 0.96, 2, 0.7), (0.66, 0.03, 2, 0.6), (0.40, 0.12, 2, 0.5)
    ]

    var body: some View {
        Group {
            if reduceMotion {
                layers(phase: 0, twinkle: false)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
                    layers(phase: timeline.date.timeIntervalSinceReferenceDate, twinkle: true)
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func layers(phase: TimeInterval, twinkle: Bool) -> some View {
        ZStack {
            mesh(phase: phase)
            Canvas { context, size in
                for (i, s) in sparkles.enumerated() {
                    let alpha = twinkle ? s.alpha * (0.6 + 0.4 * sin(phase * 0.8 + Double(i))) : s.alpha
                    let rect = CGRect(x: s.x * size.width, y: s.y * size.height, width: s.side, height: s.side)
                    context.fill(Path(rect), with: .color(.white.opacity(alpha * 0.8)))
                }
            }
        }
    }

    /// One 20-second drift cycle moves the interior points a few percent.
    private func mesh(phase: TimeInterval) -> some View {
        let t = Float(phase * 2 * .pi / 20)
        func drift(_ x: Float, _ y: Float, _ k: Float) -> SIMD2<Float> {
            SIMD2(x + 0.06 * sin(t + k), y + 0.06 * cos(t * 0.8 + k))
        }
        let points: [SIMD2<Float>] = [
            [0, 0], [0.5, 0], [1, 0],
            [0, 0.5], drift(0.5, 0.5, 1.0), [1, 0.5],
            [0, 1], [0.5, 1], [1, 1]
        ]
        return MeshGradient(width: 3, height: 3, points: points, colors: colors)
    }
}
