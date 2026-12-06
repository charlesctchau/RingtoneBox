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
        ZStack {
            B2NDBackground()
            if let tone = model.exported {
                VStack(spacing: 14) {
                    topBar
                    ScrollView {
                        VStack(spacing: 16) {
                            switch step {
                            case .choose: choose(tone)
                            case .success: success(tone)
                            case .duplicate: duplicate(tone)
                            case .other: other(tone)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .scrollIndicators(.hidden)
                }
                .padding(.horizontal, 16)
            }
        }
        .presentationDetents([.large])
    }

    private var topBar: some View {
        HStack {
            if step != .choose {
                Button(L("common.back")) { step = .choose }
            }
            Spacer()
            Text(L("checkin.title")).font(.headline)
            Spacer()
            if step != .choose { Color.clear.frame(width: 44, height: 1) }
        }
        .frame(minHeight: 44)
        .padding(.top, 8)
    }

    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) { content() }
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard()
    }

    // MARK: Steps

    @ViewBuilder private func choose(_ tone: ExportedTone) -> some View {
        if tone.mode == .alert {
            card {
                Text(L("checkin.alertGuide.title")).font(.headline)
                Text(L("checkin.alertGuide.step1", tone.name))
                Text(L("checkin.alertGuide.step2"))
                copyNameButton(tone)
            }
        }
        Text(L("checkin.question")).font(.headline).frame(maxWidth: .infinity, alignment: .leading)
        Button(L("checkin.success")) {
            ToneNameRegistry.register(tone.name)
            step = .success
        }
        .buttonStyle(.b2ndPrimary)
        Button(L("checkin.duplicate")) {
            // iOS already has this name, so remember it and prefill the next free suffix.
            ToneNameRegistry.register(tone.name)
            newName = ToneNameRegistry.uniqueName(tone.name)
            step = .duplicate
        }
        .buttonStyle(.b2ndSecondary)
        Button(L("checkin.other")) { step = .other }
            .buttonStyle(.b2ndSecondary)
    }

    @ViewBuilder private func success(_ tone: ExportedTone) -> some View {
        card {
            HStack(spacing: 12) {
                Image("MascotHero").resizable().scaledToFit().frame(height: 80)
                    .accessibilityHidden(true)
                Label(L("checkin.success.done", tone.name), systemImage: "checkmark.circle.fill")
                    .font(.headline).foregroundStyle(Palette.shieldGreen)
            }
        }
        card {
            Text(L("checkin.sim.title")).font(.headline)
            Text(L("checkin.sim.body"))
        }
        card {
            Text(L("checkin.contact.title")).font(.headline)
            Text(L("checkin.contact.body"))
        }
        Button(L("common.done")) {
            dismiss()
            model.finish()
        }
        .buttonStyle(.b2ndPrimary)
    }

    @ViewBuilder private func duplicate(_ tone: ExportedTone) -> some View {
        card {
            Text(L("checkin.dup.header")).font(.headline)
            TextField(L("name.field"), text: $newName)
                .autocorrectionDisabled()
                .padding(12)
                .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
            Text(L("checkin.dup.footer")).font(.footnote).foregroundStyle(.secondary)
        }
        Button {
            reshareRenamed(tone)
        } label: {
            Text(L("checkin.dup.reshare")).background(ShareAnchorView(anchor: anchor))
        }
        .buttonStyle(.b2ndPrimary)
        .disabled(ToneNameRegistry.sanitize(newName).isEmpty)
    }

    @ViewBuilder private func other(_ tone: ExportedTone) -> some View {
        card {
            Text(L("checkin.other.title")).font(.headline)
            Text(L("checkin.other.body"))
        }
        Button {
            UIPasteboard.general.string = summary(tone)
            copiedSummary = true
        } label: {
            Label(copiedSummary ? L("install.copied") : L("checkin.other.copy"), systemImage: "doc.on.doc")
        }
        .buttonStyle(.b2ndSecondary)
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
