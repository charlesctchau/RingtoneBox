import SwiftUI

/// White splash with drifting pixel particles; logo position matches the static launch screen.
struct SplashView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appear = false
    /// Called once every title letter has popped in.
    var onTitleFinished: () -> Void = {}

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            if !reduceMotion { PixelParticleField().ignoresSafeArea() }
            Image("LaunchMascot")
                .resizable()
                .scaledToFit()
                .frame(width: 189)   // matches the launch logo so launch -> splash has no jump
                .scaleEffect(appear ? 1.0 : 0.9)
            VStack(spacing: 6) {
                Spacer()
                AnimatedBrandTitle(text: "BANANATHESECOND", size: 24, onFinished: onTitleFinished)
                Text("RINGTONE")
                    .font(.system(size: 16, weight: .black, design: .monospaced))
                    .foregroundStyle(.secondary)
                Text("0 ADS • 0 SUBSCRIPTION • 0 TRACKING")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
            }
            .opacity(appear ? 1 : 0)
            .padding(.bottom, 80)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L("app.title"))
        .onAppear {
            if reduceMotion { appear = true } else {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { appear = true }
            }
        }
    }
}

/// Soft coloured square "pixels" floating upward with a gentle twinkle.
struct PixelParticleField: View {
    private struct Particle {
        let x: CGFloat, speed: CGFloat, size: CGFloat, phase: Double, color: Color
    }

    private let particles: [Particle] = {
        var rng = SystemRandomNumberGenerator()
        let colors: [Color] = [.yellow, .orange, .pink, .cyan, .mint, .purple]
        return (0..<46).map { _ in
            Particle(
                x: CGFloat.random(in: 0...1, using: &rng),
                speed: CGFloat.random(in: 0.04...0.12, using: &rng),
                size: [4, 6, 8, 10].randomElement(using: &rng)!,
                phase: Double.random(in: 0...1, using: &rng),
                color: colors.randomElement(using: &rng)!
            )
        }
    }()

    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                for p in particles {
                    let progress = (CGFloat(t) * p.speed + CGFloat(p.phase)).truncatingRemainder(dividingBy: 1)
                    let y = size.height * (1 - progress)
                    // Snap to a 2pt grid so motion reads as pixel-stepped.
                    let px = (p.x * size.width / 2).rounded() * 2
                    let py = (y / 2).rounded() * 2
                    let alpha = 0.25 + 0.35 * (0.5 + 0.5 * sin(t * 3 + p.phase * 6.28))
                    ctx.fill(Path(CGRect(x: px, y: py, width: p.size, height: p.size)),
                             with: .color(p.color.opacity(alpha)))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Monospaced black title whose letters pop in one by one, then glow with a moving rainbow.
/// With Reduce Motion the title is static.
struct AnimatedBrandTitle: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let text: String
    var size: CGFloat = 22
    /// Pop the letters in only the first time any title appears in this launch.
    var popOnce = false
    var onFinished: () -> Void = {}
    @State private var shown = 0

    private static var hasPopped = false

    var body: some View {
        Group {
            if reduceMotion {
                titleRow(t: 0, allShown: true)
            } else {
                TimelineView(.animation) { context in
                    titleRow(t: context.date.timeIntervalSinceReferenceDate, allShown: false)
                }
            }
        }
        .task {
            guard !reduceMotion else { onFinished(); return }
            if popOnce && Self.hasPopped {
                shown = text.count
                onFinished()
                return
            }
            for i in 1...text.count {
                try? await Task.sleep(nanoseconds: 45_000_000)
                shown = i
            }
            if popOnce { Self.hasPopped = true }
            onFinished()
        }
    }

    private func titleRow(t: Double, allShown: Bool) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(text.enumerated()), id: \.offset) { i, ch in
                let visible = allShown || i < shown
                let hue = allShown
                    ? Double(i) / Double(max(1, text.count))
                    : (Double(i) / Double(max(1, text.count)) + t * 0.15).truncatingRemainder(dividingBy: 1)
                Text(String(ch))
                    .font(.system(size: size, weight: .black, design: .monospaced))
                    .foregroundStyle(Color(hue: hue, saturation: 0.75, brightness: 0.85))
                    .fixedSize()
                    .scaleEffect(visible ? (allShown ? 1 : 1 + 0.06 * sin(t * 4 + Double(i) * 0.6)) : 0.2)
                    .opacity(visible ? 1 : 0)
                    .animation(.spring(response: 0.35, dampingFraction: 0.5), value: visible)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }
}
