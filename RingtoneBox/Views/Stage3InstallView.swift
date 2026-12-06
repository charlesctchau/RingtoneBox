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
        List {
            if tone.mode == .alert && !model.alertWarningAcknowledged {
                Section {
                    Label(L("install.alertWarning"), systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Button(L("install.alertAck")) { model.alertWarningAcknowledged = true }
                }
            } else {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(tone.name).font(.title3.bold())
                        Text(L("install.duration", String(format: "%.1f", tone.duration)))
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    Button {
                        UIPasteboard.general.string = tone.name
                        copied = true
                    } label: {
                        Label(copied ? L("install.copied") : L("install.copyName"), systemImage: "doc.on.doc")
                    }
                    Button {
                        model.share(anchor: anchor)
                    } label: {
                        Text(L("install.set"))
                            .font(.title3.bold())
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(ShareAnchorView(anchor: anchor))
                    }
                    .buttonStyle(.borderedProminent)
                    .listRowInsets(EdgeInsets())
                } footer: {
                    Text(L("install.hint"))
                }
                Section {
                    Button(L("install.alreadyDone")) { model.showCheckIn = true }
                }
            }
        }
        .navigationTitle(L("install.title"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
