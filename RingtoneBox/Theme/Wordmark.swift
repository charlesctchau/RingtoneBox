import SwiftUI

struct Wordmark: View {
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let text = Text(L("app.title").uppercased())
            .font(.system(.title, design: .monospaced).weight(.heavy))
        Group {
            if contrast == .increased {
                text.foregroundStyle(Color.primary)
            } else {
                text.foregroundStyle(Palette.wordmarkGradient)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .accessibilityAddTraits(.isHeader)
    }
}

struct OfflineBadge: View {
    var body: some View {
        Label {
            Text(L("badge.offline")).font(.subheadline.weight(.bold))
        } icon: {
            Image(systemName: "checkmark.shield.fill").foregroundStyle(Palette.shieldGreen)
        }
        .foregroundStyle(Palette.ink)
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(Palette.mint, in: Capsule())
        .fixedSize()
    }
}
