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
    private(set) var undoStack: [Double] = []
    var canUndo: Bool { undoStack.contains { abs($0 - start) > 0.001 } }
    /// Small and large nudge steps in seconds.
    var nudgeSteps: (small: Double, large: Double) { mode == .alert ? (0.1, 0.5) : (0.1, 1.0) }

    /// "n/N" while the window sits on a recommendation, "–/N" once it has been moved away.
    var candidateLabel: String {
        let total = candidates.count
        if candidates.indices.contains(candidateIndex), abs(candidates[candidateIndex] - start) < 0.05 {
            return "\(candidateIndex + 1)/\(total)"
        }
        return "–/\(total)"
    }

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

    /// Records the current start so the next change can be undone.
    func pushUndo() {
        guard undoStack.last != start else { return }
        undoStack.append(start)
        if undoStack.count > 50 { undoStack.removeFirst() }
    }

    func undo() {
        while let previous = undoStack.popLast() {
            if abs(previous - start) > 0.001 {
                start = previous
                restartIfPlaying()
                return
            }
        }
    }

    func nudge(by delta: Double, restart: Bool = true) {
        pushUndo()
        setStart(start + delta)
        if restart { restartIfPlaying() }
    }

    /// Moves to the next recommendation; after the last one it steps by whole windows, then wraps.
    func nextSection() {
        pushUndo()
        let next = candidateIndex + 1
        if candidates.indices.contains(next) {
            candidateIndex = next
            setStart(candidates[next])
        } else if start < maxStart - 0.01 {
            setStart(start + length)
        } else if let first = candidates.first {
            candidateIndex = 0
            setStart(first)
        } else {
            setStart(0)
        }
        restartIfPlaying()
    }

    /// Moves to the previous recommendation; before the first one it steps back by whole windows, then wraps.
    func previousSection() {
        pushUndo()
        let previous = candidateIndex - 1
        if candidateIndex > 0, candidates.indices.contains(previous) {
            candidateIndex = previous
            setStart(candidates[previous])
        } else if start > 0.01 {
            setStart(start - length)
        } else if let last = candidates.last {
            candidateIndex = candidates.count - 1
            setStart(last)
        } else {
            setStart(maxStart)
        }
        restartIfPlaying()
    }

    func resetFades() {
        fades = FadeSpec.defaults(mode: mode, length: length)
        restartIfPlaying()
    }

    func dragBegan() {
        pushUndo()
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
