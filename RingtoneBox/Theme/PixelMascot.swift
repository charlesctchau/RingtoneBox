import SwiftUI

/// Pixel robot banana with SwiftUI-drawn notes, sparkles and heart around it.
struct PixelMascot: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let height: CGFloat
    var decorated = true

    private var assetName: String { UIImage(named: "MascotPixel") != nil ? "MascotPixel" : "MascotHero" }

    var body: some View {
        Group {
            if decorated && !reduceMotion {
                TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
                    scene(phase: timeline.date.timeIntervalSinceReferenceDate)
                }
            } else {
                scene(phase: 0)
            }
        }
        .accessibilityHidden(true)
    }

    private func scene(phase: TimeInterval) -> some View {
        let width = height * 1.35
        return ZStack {
            Image(assetName)
                .resizable()
                .interpolation(.none)
                .scaledToFit()
                .frame(height: height)
                .offset(y: decorated ? CGFloat(sin(phase * 2.1)) * 2 : 0)
            if decorated {
                note(at: CGPoint(x: 0.16, y: 0.24), size: height * 0.14, phase: phase, seed: 0)
                note(at: CGPoint(x: 0.86, y: 0.16), size: height * 0.14, phase: phase, seed: 1.7)
                sparkle(at: CGPoint(x: 0.16, y: 0.50), size: height * 0.09, phase: phase, seed: 0.4)
                sparkle(at: CGPoint(x: 0.35, y: 0.10), size: height * 0.08, phase: phase, seed: 2.2)
                sparkle(at: CGPoint(x: 0.88, y: 0.80), size: height * 0.11, phase: phase, seed: 3.1)
                heart(at: CGPoint(x: 0.88, y: 0.42), size: height * 0.12, phase: phase)
            }
        }
        .frame(width: width, height: height)
    }

    private func place(_ point: CGPoint, phase: TimeInterval, seed: Double) -> CGSize {
        CGSize(width: 0, height: CGFloat(sin(phase * 2.4 + seed)) * 3)
    }

    private func note(at p: CGPoint, size: CGFloat, phase: TimeInterval, seed: Double) -> some View {
        decoration(at: p, phase: phase, seed: seed) {
            Image(systemName: "music.note").font(.system(size: size, weight: .black)).foregroundStyle(Palette.ink)
        }
    }

    private func sparkle(at p: CGPoint, size: CGFloat, phase: TimeInterval, seed: Double) -> some View {
        let twinkle = 0.75 + 0.25 * sin(phase * 3 + seed)
        return decoration(at: p, phase: phase, seed: seed) {
            SparkleShape().fill(Color(hex: 0xFFD84A)).frame(width: size, height: size)
                .scaleEffect(twinkle).opacity(twinkle)
        }
    }

    private func heart(at p: CGPoint, size: CGFloat, phase: TimeInterval) -> some View {
        decoration(at: p, phase: phase, seed: 0.9) {
            Image(systemName: "heart.fill").font(.system(size: size)).foregroundStyle(Color(hex: 0xFF6FA5))
        }
    }

    private func decoration<V: View>(at p: CGPoint, phase: TimeInterval, seed: Double,
                                     @ViewBuilder _ view: () -> V) -> some View {
        let built = view()
        return GeometryReader { geo in
            built
                .position(x: p.x * geo.size.width, y: p.y * geo.size.height)
                .offset(place(p, phase: phase, seed: seed))
        }
    }
}

/// Four-point star.
struct SparkleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let inner = rect.width * 0.14
        var path = Path()
        path.move(to: CGPoint(x: c.x, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: c.y), control: CGPoint(x: c.x + inner, y: c.y - inner))
        path.addQuadCurve(to: CGPoint(x: c.x, y: rect.maxY), control: CGPoint(x: c.x + inner, y: c.y + inner))
        path.addQuadCurve(to: CGPoint(x: rect.minX, y: c.y), control: CGPoint(x: c.x - inner, y: c.y + inner))
        path.addQuadCurve(to: CGPoint(x: c.x, y: rect.minY), control: CGPoint(x: c.x - inner, y: c.y - inner))
        return path
    }
}
