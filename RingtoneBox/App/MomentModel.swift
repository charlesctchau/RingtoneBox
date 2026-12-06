import Foundation
import Observation

/// State for Stage 2: window position, fades, waveform, recommendations and preview.
@MainActor @Observable
final class MomentModel {
    let source: SourceAudio
    let preview = TonePreview()

    var mode: ToneMode = .ringtone {
        didSet { if mode != oldValue { modeChanged() } }
    }
    private(set) var start: Double
    var fades: FadeSpec
    private(set) var bins: [Float] = []
    private(set) var isAnalyzing = true
    private(set) var candidates: [Double] = []
    private var candidateIndex = -1
    private var analysisTask: Task<Void, Never>?
    private var resumeAfterDrag = false

    var duration: Double { source.duration }
    var length: Double { ToneComposer.windowLength(mode: mode, duration: duration) }
    var maxStart: Double { max(0, duration - length) }
    var canCycle: Bool { candidates.count > 1 }

    init(source: SourceAudio) {
        self.source = source
        let len = ToneComposer.windowLength(mode: .ringtone, duration: source.duration)
        start = ToneComposer.initialStart(duration: source.duration, length: len)
        fades = FadeSpec.defaults(mode: .ringtone, length: len)
        analysisTask = Task { [weak self] in await self?.analyze() }
    }

    func cancel() {
        analysisTask?.cancel()
        preview.stop()
    }

    private func analyze() async {
        let url = source.url
        let duration = source.duration
        do {
            let result = try await WaveformAnalyzer.analyze(url: url, duration: duration) { [weak self] partial in
                Task { @MainActor in self?.bins = partial }
            }
            bins = result
            refreshCandidates()
        } catch {
            // Without a waveform the window can still be positioned manually.
        }
        isAnalyzing = false
    }

    private func refreshCandidates() {
        candidates = WaveformAnalyzer.candidateStarts(bins: bins, duration: duration, windowLength: length)
        candidateIndex = -1
    }

    private func modeChanged() {
        let wasPlaying = preview.isPlaying
        preview.stop()
        fades = FadeSpec.defaults(mode: mode, length: length)
        start = min(start, maxStart)
        if !bins.isEmpty { refreshCandidates() }
        if wasPlaying { play() }
    }

    // MARK: Window

    func setStart(_ value: Double) {
        start = min(max(0, value), maxStart)
    }

    func nudge(by delta: Double) {
        setStart(start + delta)
        restartIfPlaying()
    }

    func nextCandidate() {
        guard !candidates.isEmpty else { return }
        candidateIndex = (candidateIndex + 1) % candidates.count
        setStart(candidates[candidateIndex])
        restartIfPlaying()
    }

    func resetFades() {
        fades = FadeSpec.defaults(mode: mode, length: length)
        restartIfPlaying()
    }

    func dragBegan() {
        resumeAfterDrag = preview.isPlaying
        preview.stop()
    }

    func dragEnded() {
        if resumeAfterDrag { play() }
        resumeAfterDrag = false
    }

    // MARK: Preview

    func togglePlayback() {
        if preview.isPlaying { preview.stop() } else { play() }
    }

    func restartIfPlaying() {
        if preview.isPlaying { play() }
    }

    private func play() {
        let url = source.url, s = start, l = length, f = fades
        Task { await preview.play(sourceURL: url, start: s, length: l, fades: f) }
    }
}
