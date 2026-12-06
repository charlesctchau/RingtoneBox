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
        B2NDScreen(stage: 3, backTo: 2) {
            ScrollView {
                VStack(spacing: 16) {
                    if tone.mode == .alert && !model.alertWarningAcknowledged {
                        VStack(spacing: 14) {
                            Label(L("install.alertWarning"), systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(Palette.orangeDeep)
                            Button(L("install.alertAck")) { model.alertWarningAcknowledged = true }
                                .buttonStyle(.b2ndPrimary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glassCard()
                    } else {
                        nameCard(tone)
                        Button {
                            model.share(anchor: anchor)
                        } label: {
                            Text(L("install.set")).background(ShareAnchorView(anchor: anchor))
                        }
                        .buttonStyle(.b2ndPrimary)
                        Text(L("install.returnHint")).font(.footnote.weight(.semibold))
                            .multilineTextAlignment(.center)
                        Text(L("install.hint")).font(.footnote).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        Button(L("install.alreadyDone")) { model.showCheckIn = true }
                            .buttonStyle(.b2ndSecondary)
                    }
                }
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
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
                Label(copied ? L("install.copied") : L("install.copyName"), systemImage: "doc.on.doc")
            }
            .buttonStyle(.b2ndSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }
}
