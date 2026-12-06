import SwiftUI

/// Full-screen pastel aurora. Drifts slowly unless Reduce Motion is on.
struct B2NDBackground: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let colors: [Color] = [
        Palette.sky, Palette.lavender, Palette.pink,
        Palette.sky, Palette.lavender, Palette.peach,
        Palette.lavender, Palette.pink, Palette.peach
    ]

    var body: some View {
        ZStack {
            if scheme == .dark { Color.black }
            Group {
                if reduceMotion {
                    mesh(phase: 0)
                } else {
                    TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
                        mesh(phase: timeline.date.timeIntervalSinceReferenceDate)
                    }
                }
            }
            .opacity(scheme == .dark ? 0.35 : 1)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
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
