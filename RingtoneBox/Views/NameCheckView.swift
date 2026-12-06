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
        Form {
            Section {
                TextField(L("name.field"), text: $name)
                    .autocorrectionDisabled()
                if renamed {
                    Text(L("name.collision", resolved)).font(.footnote).foregroundStyle(.orange)
                }
            } footer: {
                Text(L("name.hint"))
            }
            Section {
                Button {
                    Task { await makeTone() }
                } label: {
                    HStack {
                        Text(L("name.make"))
                        if isExporting { Spacer(); ProgressView() }
                    }
                }
                .disabled(resolved.isEmpty || isExporting)
            }
            if failed {
                Section { Text(L("name.failed")).foregroundStyle(.red) }
            }
        }
        .navigationTitle(L("name.title"))
        .navigationBarTitleDisplayMode(.inline)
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
