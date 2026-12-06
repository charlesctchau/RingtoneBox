import SwiftUI

/// Shown after the "Use as Ringtone" action returns; iOS reports no reliable result, so ask.
struct CheckInView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    private enum Step { case choose, success, duplicate, other }

    @State private var step: Step = .choose
    @State private var newName = ""
    @State private var anchor = ShareAnchor()
    @State private var copiedSummary = false

    var body: some View {
        NavigationStack {
            if let tone = model.exported {
                Form {
                    switch step {
                    case .choose: choose(tone)
                    case .success: success(tone)
                    case .duplicate: duplicate(tone)
                    case .other: other(tone)
                    }
                }
                .navigationTitle(L("checkin.title"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    if step != .choose {
                        ToolbarItem(placement: .topBarLeading) {
                            Button(L("common.back")) { step = .choose }
                        }
                    }
                }
            }
        }
        .presentationDetents([.large])
    }

    // MARK: Steps

    @ViewBuilder private func choose(_ tone: ExportedTone) -> some View {
        if tone.mode == .alert {
            Section(L("checkin.alertGuide.title")) {
                Text(L("checkin.alertGuide.step1", tone.name))
                Text(L("checkin.alertGuide.step2"))
                copyNameButton(tone)
            }
        }
        Section(L("checkin.question")) {
            Button(L("checkin.success")) {
                ToneNameRegistry.register(tone.name)
                step = .success
            }
            Button(L("checkin.duplicate")) {
                // iOS already has this name, so remember it and prefill the next free suffix.
                ToneNameRegistry.register(tone.name)
                newName = ToneNameRegistry.uniqueName(tone.name)
                step = .duplicate
            }
            Button(L("checkin.other")) { step = .other }
        }
    }

    @ViewBuilder private func success(_ tone: ExportedTone) -> some View {
        Section {
            Label(L("checkin.success.done", tone.name), systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
        }
        Section(L("checkin.sim.title")) { Text(L("checkin.sim.body")) }
        Section(L("checkin.contact.title")) { Text(L("checkin.contact.body")) }
        Section {
            Button(L("common.done")) {
                dismiss()
                model.finish()
            }
        }
    }

    @ViewBuilder private func duplicate(_ tone: ExportedTone) -> some View {
        Section {
            TextField(L("name.field"), text: $newName).autocorrectionDisabled()
        } header: {
            Text(L("checkin.dup.header"))
        } footer: {
            Text(L("checkin.dup.footer"))
        }
        Section {
            Button {
                reshareRenamed(tone)
            } label: {
                Text(L("checkin.dup.reshare")).background(ShareAnchorView(anchor: anchor))
            }
            .disabled(ToneNameRegistry.sanitize(newName).isEmpty)
        }
    }

    @ViewBuilder private func other(_ tone: ExportedTone) -> some View {
        Section(L("checkin.other.title")) {
            Text(L("checkin.other.body"))
        }
        Section {
            Button {
                UIPasteboard.general.string = summary(tone)
                copiedSummary = true
            } label: {
                Label(copiedSummary ? L("install.copied") : L("checkin.other.copy"), systemImage: "doc.on.doc")
            }
        }
    }

    // MARK: Actions

    private func copyNameButton(_ tone: ExportedTone) -> some View {
        Button {
            UIPasteboard.general.string = tone.name
        } label: {
            Label(L("install.copyName"), systemImage: "doc.on.doc")
        }
    }

    private func reshareRenamed(_ tone: ExportedTone) {
        let finalName = ToneNameRegistry.uniqueName(newName)
        guard !finalName.isEmpty,
              let dir = try? AppFiles.exportsDirectory() else { return }
        let target = dir.appendingPathComponent("\(finalName).m4a")
        try? FileManager.default.removeItem(at: target)
        guard (try? FileManager.default.copyItem(at: tone.url, to: target)) != nil else { return }
        model.didExport(ExportedTone(name: finalName, url: target, duration: tone.duration, mode: tone.mode))
        step = .choose
        model.share(anchor: anchor)
    }

    private func summary(_ tone: ExportedTone) -> String {
        [
            "iOS \(UIDevice.current.systemVersion)",
            "mode: \(tone.mode.rawValue)",
            "activity: \(model.lastActivityType ?? "nil")",
            String(format: "duration: %.3fs", tone.duration)
        ].joined(separator: "\n")
    }
}
