import SwiftUI

/// Read-only stage indicator; earlier stages can be tapped to go back.
struct StagePill: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    let active: Int
    /// Furthest stage reached in this session.
    let reached: Int
    var onActiveTap: (() -> Void)?
    let onSelect: (Int) -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 4) { segments }
            VStack(spacing: 4) { segments }
        }
        .padding(6)
        .background {
            if reduceTransparency || contrast == .increased {
                Capsule().fill(Color(.secondarySystemBackground))
            } else {
                Capsule().fill(.ultraThinMaterial)
            }
        }
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.6), lineWidth: 1))
    }

    @ViewBuilder private var segments: some View {
        ForEach(1...3, id: \.self) { stage in
            let isActive = stage == active
            let label = Text(L("stage.pill.\(stage)"))
                .font(.subheadline.weight(isActive ? .bold : .regular))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .foregroundStyle(isActive ? Palette.ink : Color.primary.opacity(stage <= max(active, reached) ? 0.8 : 0.45))
                .padding(.vertical, 10).padding(.horizontal, 14)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(isActive ? Color.white : Color.clear, in: Capsule())
            if stage != active && stage <= max(active, reached) {
                Button { onSelect(stage) } label: { label }.buttonStyle(.plain)
            } else if isActive, let onActiveTap {
                Button(action: onActiveTap) { label }.buttonStyle(.plain)
                    .accessibilityAddTraits(.isSelected)
            } else {
                label.accessibilityAddTraits(isActive ? .isSelected : [])
                    .accessibilityHidden(false)
            }
        }
    }
}
