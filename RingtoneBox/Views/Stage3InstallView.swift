import SwiftUI

struct Stage3InstallView: View {
    @Environment(AppModel.self) private var model
    @State private var anchor = ShareAnchor()
    @State private var copied = false

    var body: some View {
        if let tone = model.exported {
            content(tone)
        }
    }

    private func content(_ tone: ExportedTone) -> some View {
        B2NDScreen(stage: 3, backTo: 2, bottomCTA: AnyView(cta(tone))) {
            ScrollView {
                VStack(spacing: 16) {
                    if tone.mode == .alert && !model.alertWarningAcknowledged {
                        VStack(spacing: 14) {
                            PixelLabel(L("install.alertWarning"), icon: .warning)
                                .foregroundStyle(Palette.orangeDeep)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glassCard()
                    } else {
                        nameCard(tone)
                        Text(L("install.returnHint")).font(.footnote.weight(.semibold))
                            .multilineTextAlignment(.center)
                        Text(L("install.hint")).font(.footnote).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        Button { model.showCheckIn = true } label: {
                            PixelLabel(L("install.alreadyDone"), icon: .check)
                        }
                        .buttonStyle(.b2ndSecondary)
                    }
                }
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
        }
    }

    @ViewBuilder private func cta(_ tone: ExportedTone) -> some View {
        if tone.mode == .alert && !model.alertWarningAcknowledged {
            Button { model.alertWarningAcknowledged = true } label: {
                PixelLabel(L("install.alertAck"), icon: .warning)
            }
            .buttonStyle(.b2ndPrimary)
        } else {
            Button {
                model.share(anchor: anchor)
            } label: {
                PixelLabel(L("install.set"), icon: .bell).background(ShareAnchorView(anchor: anchor))
            }
            .buttonStyle(.b2ndPrimary)
        }
    }

    private func nameCard(_ tone: ExportedTone) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(tone.name).font(.title3.bold())
            Text(L("install.duration", String(format: "%.1f", tone.duration)))
                .font(.footnote).foregroundStyle(.secondary)
            Button {
                UIPasteboard.general.string = tone.name
                copied = true
            } label: {
                PixelLabel(copied ? L("install.copied") : L("install.copyName"), icon: .copy)
            }
            .buttonStyle(.b2ndSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }
}
