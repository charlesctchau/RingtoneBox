import SwiftUI

struct Stage2MomentView: View {
    @Environment(AppModel.self) private var model
    @State private var showAdvanced = false

    var body: some View {
        if let moment = model.moment {
            content(moment)
        }
    }

    private func content(_ moment: MomentModel) -> some View {
        @Bindable var moment = moment
        let cta = Button {
            moment.preview.stop()
            model.path.append(.nameCheck)
        } label: {
            PixelLabel(L("stage2.make"), icon: .bell)
        }
        .buttonStyle(.b2ndExport)
        return B2NDScreen(stage: 2, backTo: 1,
                          backInfo: (moment.source.title, moment.source.artist),
                          bottomCTA: AnyView(cta)) {
            ScrollView {
                VStack(spacing: 10) {
                    Picker(L("stage2.mode"), selection: $moment.mode) {
                        Text(L("stage2.mode.ringtone")).tag(ToneMode.ringtone)
                        Text(L("stage2.mode.alert")).tag(ToneMode.alert)
                    }
                    .pickerStyle(.segmented)
                    .frame(height: 36)

                    waveformCard(moment)

                    Text(L("stage2.silentHint")).font(.caption2).foregroundStyle(.secondary)
                        .lineLimit(1).truncationMode(.tail)
                        .accessibilityLabel(L("stage2.silentHint"))
                }
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
        }
        .onDisappear { moment.preview.stop() }
        .sheet(isPresented: $showAdvanced) { AdvancedSheet(moment: moment) }
    }

    private func waveformCard(_ moment: MomentModel) -> some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Text(L("stage2.range", TimeFormat.clock(moment.start), TimeFormat.clock(moment.start + moment.length)))
                    .font(.headline.monospacedDigit())
                    .lineLimit(1).minimumScaleFactor(0.7)
                Text(L("stage2.selected", TimeFormat.seconds(moment.length)))
                    .font(.caption).foregroundStyle(.secondary)
                    .lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 4)
                Button { moment.undo() } label: { PixelLabel(L("stage2.undo"), icon: .back, size: 18) }
                    .font(.footnote.weight(.semibold))
                    .frame(minHeight: 32)
                    .disabled(!moment.canUndo)
            }

            WaveformWindowView(bins: moment.bins, duration: moment.duration,
                               windowLength: moment.length, start: moment.start,
                               onMove: { moment.setStart($0) },
                               onDragBegan: { moment.dragBegan() },
                               onDragEnded: { moment.dragEnded() },
                               height: 72)

            nudgeRow(moment)
            transportRow(moment)

            Button { showAdvanced = true } label: { PixelLabel(L("stage2.advanced"), icon: .sliders, size: 18) }
                .font(.footnote)
                .frame(minHeight: 28)
        }
        .glassCard(padding: 12, cornerRadius: 24)
    }

    /// Previous / play / next in one row, with the suggestion counter under the play button.
    private func transportRow(_ moment: MomentModel) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Button { moment.previousSection() } label: {
                PixelLabel(L("stage2.prevSection"), icon: .prev, size: 18).font(.subheadline.bold())
            }
            .buttonStyle(.b2ndSecondary)
            .environment(\.b2ndButtonMetrics, .transport)
            .frame(maxWidth: .infinity)
            .padding(.top, 4)

            VStack(spacing: 2) {
                Button { moment.togglePlayback() } label: {
                    PixelIconView(icon: moment.preview.isPlaying ? .pause : .play, size: 32)
                        .frame(width: 64, height: 64)
                        .background(Palette.exportStart, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(moment.preview.isPlaying ? L("stage2.pause") : L("stage2.play"))
                if let label = moment.candidateLabel {
                    Text(L("stage2.candidate", label)).font(.caption2).foregroundStyle(.secondary)
                        .lineLimit(1).fixedSize()
                }
            }

            Button { moment.nextSection() } label: {
                HStack(spacing: 6) {
                    Text(L("stage2.nextSection"))
                    PixelIconView(icon: .next, size: 18)
                }
                .font(.subheadline.bold())
            }
            .buttonStyle(.b2ndSecondary)
            .environment(\.b2ndButtonMetrics, .transport)
            .frame(maxWidth: .infinity)
            .padding(.top, 4)
        }
    }

    private func nudgeLabel(_ delta: Double) -> String {
        let whole = delta.rounded() == delta
        return String(format: whole ? "%+.0fs" : "%+.1fs", delta)
    }

    private func nudgeRow(_ moment: MomentModel) -> some View {
        let steps = moment.nudgeSteps
        return HStack(spacing: 6) {
            ForEach([-steps.large, -steps.small, steps.small, steps.large], id: \.self) { delta in
                let isLarge = abs(delta) > steps.small
                let icon: PixelIcon = delta < 0 ? (isLarge ? .doubleBack : .singleBack) : (isLarge ? .doubleForward : .singleForward)
                NudgeButton(label: nudgeLabel(delta), icon: icon, trailingIcon: delta > 0,
                            begin: { moment.pushUndo() },
                            step: { moment.nudge(by: delta, restart: false) },
                            finish: { moment.restartIfPlaying() })
            }
        }
    }
}

/// Pixel nudge button: one tap moves one step, holding repeats.
private struct NudgeButton: View {
    let label: String
    let icon: PixelIcon
    let trailingIcon: Bool
    let begin: () -> Void
    let step: () -> Void
    let finish: () -> Void
    @State private var holdTask: Task<Void, Never>?
    @State private var repeated = false

    var body: some View {
        HStack(spacing: 4) {
            if !trailingIcon { PixelIconView(icon: icon, size: 16) }
            Text(label).font(.footnote.weight(.bold).monospacedDigit()).lineLimit(1).minimumScaleFactor(0.7)
            if trailingIcon { PixelIconView(icon: icon, size: 16) }
        }
        .frame(maxWidth: .infinity, minHeight: 40)
        .background(.thinMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.15), lineWidth: 1))
        .opacity(holdTask == nil ? 1 : 0.7)
        .contentShape(Capsule())
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { _ in
                guard holdTask == nil else { return }
                repeated = false
                begin()
                holdTask = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(450))
                    while !Task.isCancelled {
                        repeated = true
                        step()
                        try? await Task.sleep(for: .milliseconds(120))
                    }
                }
            }
            .onEnded { _ in
                holdTask?.cancel()
                holdTask = nil
                if !repeated { step() }
                finish()
            })
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { begin(); step(); finish() }
    }
}

private struct AdvancedSheet: View {
    @Bindable var moment: MomentModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section(L("adv.fades")) {
                    slider(L("adv.fadeIn"), value: $moment.fades.fadeIn)
                    slider(L("adv.fadeOut"), value: $moment.fades.fadeOut)
                    Button { moment.resetFades() } label: { PixelLabel(L("adv.reset"), icon: .sliders, size: 18) }
                }
                Section(L("adv.nudge")) {
                    HStack {
                        Button { moment.nudge(by: -0.1) } label: { Image(systemName: "minus.circle") }
                            .accessibilityLabel(L("adv.earlier"))
                        Spacer()
                        Text(String(format: "%.1f s", moment.start)).monospacedDigit()
                        Spacer()
                        Button { moment.nudge(by: 0.1) } label: { Image(systemName: "plus.circle") }
                            .accessibilityLabel(L("adv.later"))
                    }
                    .buttonStyle(.borderless)
                    .font(.title2)
                }
            }
            .scrollContentBackground(.hidden)
            .background { B2NDBackground() }
            .navigationTitle(L("stage2.advanced"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button { dismiss() } label: { PixelLabel(L("common.done"), icon: .check, size: 18) } }
        }
        .presentationDetents([.medium])
    }

    private func slider(_ title: String, value: Binding<Double>) -> some View {
        VStack(alignment: .leading) {
            Text("\(title)  \(String(format: "%.2f", value.wrappedValue)) s")
            Slider(value: value, in: 0...2, step: 0.05) { editing in
                if !editing { moment.restartIfPlaying() }
            }
        }
    }
}
