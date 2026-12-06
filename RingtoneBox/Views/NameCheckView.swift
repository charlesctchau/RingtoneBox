import SwiftUI

/// Name Check: default name, collision avoidance, then export with the 30.000s guard.
struct NameCheckView: View {
    @Environment(AppModel.self) private var model
    @State private var name = ""
    @State private var isExporting = false
    @State private var failed = false

    private var resolved: String {
        let clean = ToneNameRegistry.sanitize(name)
        return clean.isEmpty ? "" : ToneNameRegistry.uniqueName(clean)
    }

    private var renamed: Bool {
        !resolved.isEmpty && resolved != ToneNameRegistry.sanitize(name)
    }

    var body: some View {
        B2NDScreen(stage: 2) {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(L("name.title")).font(.headline)
                        TextField(L("name.field"), text: $name)
                            .autocorrectionDisabled()
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
                        if renamed {
                            Text(L("name.collision", resolved)).font(.footnote).foregroundStyle(Palette.orangeDeep)
                        }
                        Text(L("name.hint")).font(.footnote).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard()

                    Button {
                        Task { await makeTone() }
                    } label: {
                        HStack {
                            Text(L("name.make"))
                            if isExporting { ProgressView() }
                        }
                    }
                    .buttonStyle(.b2ndExport)
                    .disabled(resolved.isEmpty || isExporting)

                    if failed {
                        Text(L("name.failed")).foregroundStyle(.red)
                    }
                }
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
        }
        .onAppear {
            if name.isEmpty, let moment = model.moment {
                name = ToneNameRegistry.defaultName(title: moment.source.title, mode: moment.mode)
            }
        }
    }

    private func makeTone() async {
        guard let moment = model.moment, !resolved.isEmpty else { return }
        let finalName = resolved
        name = finalName
        isExporting = true
        failed = false
        defer { isExporting = false }
        do {
            let output = try AppFiles.exportsDirectory().appendingPathComponent("\(finalName).m4a")
            let file = try await ToneExporter.export(sourceURL: moment.source.url, start: moment.start,
                                                     length: moment.length, fades: moment.fades, to: output)
            model.didExport(ExportedTone(name: finalName, url: file.url, duration: file.duration, mode: moment.mode))
            model.path.append(.install)
        } catch {
            failed = true
        }
    }
}
