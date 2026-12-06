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

/// OFFLINE badge; tapping explains what "offline" means (popover on iPad, small sheet on iPhone).
struct OfflineBadge: View {
    @State private var showInfo = Demo.screen == "offline"
    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    var body: some View {
        Button { showInfo = true } label: {
            HStack(spacing: 6) {
                PixelIconView(icon: .shield, size: 16)
                Text(L("badge.offline")).font(.caption.weight(.bold))
                PixelIconView(icon: .info, size: 10)
            }
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .frame(minHeight: 44)
            .contentShape(Capsule())
            .background(Palette.mint, in: Capsule())
        }
        .buttonStyle(PressScaleStyle())
        .fixedSize()
        .accessibilityLabel(L("badge.offline"))
        .accessibilityHint(L("offline.info.title"))
        .popover(isPresented: Binding(get: { isPad && showInfo }, set: { showInfo = $0 })) {
            OfflineInfoView().frame(width: 340).presentationCompactAdaptation(.popover)
        }
        .sheet(isPresented: Binding(get: { !isPad && showInfo }, set: { showInfo = $0 })) {
            OfflineInfoView().presentationDetents([.height(260)])
        }
    }
}

private struct PressScaleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

private struct OfflineInfoView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                PixelIconView(icon: .shield, size: 28)
                Text(L("offline.info.title")).font(.headline)
            }
            Text(L("offline.info.body")).font(.body)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(24)
        .background { B2NDBackground() }
    }
}
