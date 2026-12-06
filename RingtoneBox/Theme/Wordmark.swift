import SwiftUI

struct Wordmark: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if reduceMotion {
                Text(L("app.title").uppercased())
                    .font(.system(size: 20, weight: .heavy, design: .monospaced))
                    .foregroundStyle(Palette.wordmarkGradient)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            } else {
                AnimatedBrandTitle(text: "B2ND RINGTONEBOX", size: 20, popOnce: true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L("app.title"))
        .accessibilityAddTraits(.isHeader)
    }
}

struct OfflineBadge: View {
    var body: some View {
        Label {
            Text(L("badge.offline")).font(.caption.weight(.bold))
        } icon: {
            Image(systemName: "checkmark.shield.fill").foregroundStyle(Palette.shieldGreen)
        }
        .foregroundStyle(Palette.ink)
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(Palette.mint, in: Capsule())
        .fixedSize()
    }
}
