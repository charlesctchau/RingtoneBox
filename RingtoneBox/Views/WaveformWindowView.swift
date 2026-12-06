import SwiftUI

/// True-scale waveform with a fixed-length window and a single centre grabber.
struct WaveformWindowView: View {
    let bins: [Float]
    let duration: Double
    let windowLength: Double
    let start: Double
    let onMove: (Double) -> Void
    let onDragBegan: () -> Void
    let onDragEnded: () -> Void
    var height: CGFloat = 72

    @State private var isDragging = false
    @State private var grabOffset: CGFloat = 0

    private let minHitWidth: CGFloat = 44

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            let scale = width / max(duration, 0.001)
            let windowWidth = min(width, windowLength * scale)
            let windowX = start * scale
            let hitWidth = max(minHitWidth, windowWidth)
            let centerX = windowX + windowWidth / 2

            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Palette.orange)
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Palette.orangeDeep, lineWidth: 2))
                    .frame(width: max(windowWidth, 4), height: height)
                    .offset(x: windowX)

                Canvas { context, size in
                    let count = max(bins.count, 1)
                    let barWidth = size.width / CGFloat(count)
                    for i in 0..<count {
                        let value = bins.indices.contains(i) ? CGFloat(bins[i]) : 0
                        let barHeight = max(2, value * size.height * 0.85)
                        let x = CGFloat(i) * barWidth
                        let mid = x + barWidth / 2
                        let inside = mid >= windowX && mid <= windowX + windowWidth
                        let rect = CGRect(x: x + barWidth * 0.2, y: (size.height - barHeight) / 2,
                                          width: barWidth * 0.6, height: barHeight)
                        context.fill(Path(roundedRect: rect, cornerRadius: barWidth * 0.3),
                                     with: .color(inside ? Color.white : Palette.barPink))
                    }
                }

                // Centre grip; the invisible hit area is at least 44pt wide.
                Capsule()
                    .fill(Color.white)
                    .overlay(Capsule().strokeBorder(Palette.orangeDeep.opacity(0.6), lineWidth: 1))
                    .frame(width: 12, height: max(24, height * 0.6))
                    .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
                    .position(x: centerX, y: height / 2)
                Color.clear
                    .frame(width: hitWidth, height: height)
                    .position(x: centerX, y: height / 2)
                    .allowsHitTesting(false)
            }
            .frame(width: width, height: height)
            .coordinateSpace(name: "wave")
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .named("wave"))
                    .onChanged { value in
                        if !isDragging {
                            isDragging = true
                            // Grabbing the window keeps the finger offset; tapping elsewhere recentres.
                            let inside = abs(value.startLocation.x - centerX) <= hitWidth / 2
                            grabOffset = inside ? value.startLocation.x - centerX : 0
                            onDragBegan()
                        }
                        let newCenter = value.location.x - grabOffset
                        onMove((newCenter - windowWidth / 2) / scale)
                    }
                    .onEnded { _ in
                        isDragging = false
                        onDragEnded()
                    }
            )
        }
        .frame(height: max(height, 44))
        .accessibilityElement()
        .accessibilityLabel(L("wave.a11y"))
        .accessibilityValue(L("wave.range", TimeFormat.clock(start), TimeFormat.clock(start + windowLength)))
        .accessibilityAdjustableAction { direction in
            let step: Double = direction == .increment ? 1 : -1
            onDragBegan()
            onMove(start + step)
            onDragEnded()
        }
    }
}
