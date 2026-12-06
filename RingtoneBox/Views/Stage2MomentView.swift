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

                    Button {
                        moment.preview.stop()
                        model.path.append(.nameCheck)
                    } label: {
                        Text(L("stage2.make"))
                    }
                    .buttonStyle(.b2ndExport)
                }
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
        }
        .onDisappear { moment.preview.stop() }
        .sheet(isPresented: $showAdvanced) { AdvancedSheet(moment: moment) }
    }

    private func waveformCard(_ moment: MomentModel) -> some View {
        VStack(spacing: 14) {
            Text(L("stage2.range", TimeFormat.clock(moment.start), TimeFormat.clock(moment.start + moment.length)))
                .font(.headline.monospacedDigit())

            WaveformWindowView(bins: moment.bins, duration: moment.duration,
                               windowLength: moment.length, start: moment.start,
                               onMove: { moment.setStart($0) },
                               onDragBegan: { moment.dragBegan() },
                               onDragEnded: { moment.dragEnded() })

            Text(L("stage2.selected", TimeFormat.seconds(moment.length)))
                .font(.subheadline).foregroundStyle(.secondary)

            // Single-state play/pause: the label always names the current state.
            Button {
                moment.togglePlayback()
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: moment.preview.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(Palette.ink)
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

            Button(L("stage2.nextCandidate")) { moment.nextCandidate() }
                .buttonStyle(.b2ndSecondary)
                .disabled(!moment.canCycle)

            Button(L("stage2.advanced")) { showAdvanced = true }
                .font(.subheadline)
        }
        .glassCard()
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
                    Button(L("adv.reset")) { moment.resetFades() }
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
            .toolbar { Button(L("common.done")) { dismiss() } }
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
