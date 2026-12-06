import SwiftUI

// Sprite helpers ported from PixelMediaBox so both B2ND apps share one look.

/// Sprite-style animation: stepped bob, phone wave and an occasional blink.
struct PixelMascotView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var height: CGFloat = 48
    var fps: Double = 6

    var body: some View {
        Group {
            if reduceMotion {
                frameImage(tick: 0)
            } else {
                TimelineView(.periodic(from: .now, by: 1.0 / fps)) { context in
                    frameImage(tick: Int(context.date.timeIntervalSinceReferenceDate * fps))
                }
            }
        }
        .accessibilityHidden(true)
    }

    private func frameImage(tick: Int) -> some View {
        let bob: [CGFloat] = [0, -1, -2, -1]
        // One sprite pixel in points, so the bob moves in whole pixels.
        let unit = height / 34
        let frame = (tick % 24 == 0 && tick != 0)
            ? "PixelBananaBlink"
            : ((tick / 4) % 2 == 0 ? "PixelBanana" : "PixelBananaWave")
        return Image(frame)
            .resizable()
            .interpolation(.none)
            .scaledToFit()
            .frame(height: height)
            .offset(y: bob[tick % bob.count] * unit)
    }
}

/// RingtoneBox pixel banana with a gentle two-step bob; static under Reduce Motion.
struct MascotBobView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var height: CGFloat = 110

    var body: some View {
        Group {
            if reduceMotion {
                image(up: false)
            } else {
                TimelineView(.periodic(from: .now, by: 0.6)) { context in
                    image(up: Int(context.date.timeIntervalSinceReferenceDate / 0.6) % 2 == 0)
                }
            }
        }
        .accessibilityHidden(true)
    }

    private func image(up: Bool) -> some View {
        Image("MascotPixel")
            .resizable()
            .interpolation(.none)
            .scaledToFit()
            .frame(height: height)
            .offset(y: up ? -3 : 0)
    }
}

/// Pure SwiftUI 8-bit pixel art renderer.
struct PixelSpriteView: View {
    let grid: [String]
    let palette: [Character: Color]
    var pixelSize: CGFloat = 4

    var body: some View {
        Canvas { context, _ in
            for (rowIndex, row) in grid.enumerated() {
                for (colIndex, char) in row.enumerated() {
                    if let color = palette[char] {
                        let rect = CGRect(x: CGFloat(colIndex) * pixelSize,
                                          y: CGFloat(rowIndex) * pixelSize,
                                          width: pixelSize, height: pixelSize)
                        context.fill(Path(rect), with: .color(color))
                    }
                }
            }
        }
        .frame(width: CGFloat(grid.first?.count ?? 0) * pixelSize,
               height: CGFloat(grid.count) * pixelSize)
        .accessibilityHidden(true)
    }
}

/// Compresses on Y while widening on X, anchored to the bottom. Static under Reduce Motion.
struct SquashStretch: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var speed: Double = 3.2
    var phase: Double = 0

    func body(content: Content) -> some View {
        if reduceMotion {
            content
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { context in
                let t = context.date.timeIntervalSinceReferenceDate * speed + phase
                let s = sin(t)
                let squash = s > 0 ? s * s : 0   // brief press, then rest
                content.scaleEffect(x: 1 + 0.12 * squash, y: 1 - 0.16 * squash, anchor: .bottom)
            }
        }
    }
}

extension View {
    func squashStretch(phase: Double = 0) -> some View {
        modifier(SquashStretch(phase: phase))
    }
}
