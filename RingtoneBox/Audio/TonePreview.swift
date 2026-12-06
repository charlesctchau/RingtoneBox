import AVFoundation
import Observation

/// Loops the exact composition + audio mix that export uses (WYSIWYG).
@MainActor @Observable
final class TonePreview {
    private(set) var isPlaying = false

    @ObservationIgnored private var player: AVQueuePlayer?
    @ObservationIgnored private var looper: AVPlayerLooper?
    @ObservationIgnored private var generation = 0

    func play(sourceURL: URL, start: Double, length: Double, fades: FadeSpec) async {
        stop()
        generation += 1
        let token = generation
        isPlaying = true
        do {
            let built = try await ToneComposer.build(sourceURL: sourceURL, start: start,
                                                     length: length, fades: fades)
            guard token == generation else { return }
            try AVAudioSession.sharedInstance().setCategory(.playback)
            try AVAudioSession.sharedInstance().setActive(true)
            let item = AVPlayerItem(asset: built.composition)
            item.audioMix = built.mix
            let queue = AVQueuePlayer()
            looper = AVPlayerLooper(player: queue, templateItem: item)
            player = queue
            queue.play()
        } catch {
            guard token == generation else { return }
            isPlaying = false
        }
    }

    func stop() {
        generation += 1
        player?.pause()
        looper = nil
        player = nil
        isPlaying = false
    }
}
