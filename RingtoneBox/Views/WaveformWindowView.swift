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
                Canvas { context, size in
                    let count = max(bins.count, 1)
                    let barWidth = size.width / CGFloat(count)
                    for i in 0..<count {
                        let value = bins.indices.contains(i) ? CGFloat(bins[i]) : 0
                        let barHeight = max(2, value * size.height)
                        let x = CGFloat(i) * barWidth
                        let mid = x + barWidth / 2
                        let inside = mid >= windowX && mid <= windowX + windowWidth
                        let rect = CGRect(x: x + barWidth * 0.15, y: (size.height - barHeight) / 2,
                                          width: barWidth * 0.7, height: barHeight)
                        context.fill(Path(roundedRect: rect, cornerRadius: barWidth * 0.3),
                                     with: .color(inside ? Color.accentColor : Color.secondary.opacity(0.45)))
                    }
                }

                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.accentColor, lineWidth: 2)
                    .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 6))
                    .frame(width: max(windowWidth, 3), height: height)
                    .offset(x: windowX)

                // Centre grip; the invisible hit area is at least 44pt wide.
                Capsule()
                    .fill(Color.accentColor)
                    .frame(width: 6, height: 36)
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
        .frame(height: 140)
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
