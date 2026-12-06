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
        return B2NDScreen(stage: 2, backTo: 1) {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(spacing: 2) {
                        Text(moment.source.title).font(.title3.bold()).multilineTextAlignment(.center)
                        if !moment.source.artist.isEmpty {
                            Text(moment.source.artist).foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity)

                    Picker(L("stage2.mode"), selection: $moment.mode) {
                        Text(L("stage2.mode.ringtone")).tag(ToneMode.ringtone)
                        Text(L("stage2.mode.alert")).tag(ToneMode.alert)
                    }
                    .pickerStyle(.segmented)
                    .glassCard(padding: 12)

                    waveformCard(moment)

                    Text(L("stage2.silentHint")).font(.footnote).foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)

                }
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Button {
                    moment.preview.stop()
                    model.path.append(.nameCheck)
                } label: {
                    PixelLabel(L("stage2.make"), icon: .bell)
                }
                .buttonStyle(.b2ndExport)
                .padding(.vertical, 8)
            }
        }
        .onDisappear { moment.preview.stop() }
        .sheet(isPresented: $showAdvanced) { AdvancedSheet(moment: moment) }
    }

    private func waveformCard(_ moment: MomentModel) -> some View {
        VStack(spacing: 14) {
            HStack {
                Text(L("stage2.range", TimeFormat.clock(moment.start), TimeFormat.clock(moment.start + moment.length)))
                    .font(.headline.monospacedDigit())
                Spacer(minLength: 8)
                Button { moment.undo() } label: { PixelLabel(L("stage2.undo"), icon: .back, size: 18) }
                    .font(.footnote.weight(.semibold))
                    .disabled(!moment.canUndo)
            }

            WaveformWindowView(bins: moment.bins, duration: moment.duration,
                               windowLength: moment.length, start: moment.start,
                               onMove: { moment.setStart($0) },
                               onDragBegan: { moment.dragBegan() },
                               onDragEnded: { moment.dragEnded() })

            nudgeRow(moment)

            Text(L("stage2.selected", TimeFormat.seconds(moment.length)))
                .font(.subheadline).foregroundStyle(.secondary)

            // Single-state play/pause: the label always names the current state.
            Button {
                moment.togglePlayback()
            } label: {
                HStack(spacing: 14) {
                    PixelIconView(icon: moment.preview.isPlaying ? .pause : .play, size: 40)
                        .frame(width: 80, height: 80)
                        .background(Palette.exportStart, in: Circle())
                    Text(moment.preview.isPlaying ? L("stage2.pause") : L("stage2.play"))
                        .font(.title2.bold())
                        .foregroundStyle(Color.primary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            sectionRow(moment)

            Button { showAdvanced = true } label: { PixelLabel(L("stage2.advanced"), icon: .sliders, size: 20) }
                .font(.subheadline)
                .frame(minHeight: 44)
        }
        .glassCard()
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

    private func sectionRow(_ moment: MomentModel) -> some View {
        HStack(spacing: 6) {
            Button { moment.previousSection() } label: {
                PixelLabel(L("stage2.prevSection"), icon: .prev, size: 18)
            }
            .buttonStyle(.b2ndCompact)
            PixelLabel(L("stage2.candidate", moment.candidateLabel), icon: .sparkle, size: 16)
                .font(.caption.weight(.semibold))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .layoutPriority(1)
            Button { moment.nextSection() } label: {
                HStack(spacing: 8) { Text(L("stage2.nextSection")); PixelIconView(icon: .next, size: 18) }
            }
            .buttonStyle(.b2ndCompact)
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
        .frame(maxWidth: .infinity, minHeight: 44)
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
