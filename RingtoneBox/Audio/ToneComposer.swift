import AVFoundation

/// A composition plus its audio mix. Preview and export both consume this pair.
struct ToneComposition: @unchecked Sendable {
    let composition: AVMutableComposition
    let mix: AVMutableAudioMix
    let length: Double
}

/// Single source of truth for window math and the composition + mix builder.
enum ToneComposer {
    static let hardLimit = 30.0
    private static let timescale: CMTimeScale = 44100

    static func windowLength(mode: ToneMode, duration: Double) -> Double {
        min(mode.maxLength, duration, hardLimit)
    }

    static func initialStart(duration: Double, length: Double) -> Double {
        min(max(0, duration - length), min(15.0, duration * 0.15))
    }

    nonisolated static func build(sourceURL: URL, start: Double, length: Double,
                                  fades: FadeSpec) async throws -> ToneComposition {
        let asset = AVURLAsset(url: sourceURL)
        let duration = try await asset.load(.duration).seconds
        let safeStart = max(0, min(start, duration))
        let clipLength = max(0.1, min(length, duration - safeStart, hardLimit))

        let comp = AVMutableComposition()
        guard let compTrack = comp.addMutableTrack(withMediaType: .audio,
                                                   preferredTrackID: kCMPersistentTrackID_Invalid),
              let srcTrack = try await asset.loadTracks(withMediaType: .audio).first else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let range = CMTimeRange(start: CMTime(seconds: safeStart, preferredTimescale: timescale),
                                duration: CMTime(seconds: clipLength, preferredTimescale: timescale))
        try compTrack.insertTimeRange(range, of: srcTrack, at: .zero)

        let f = fades.clamped(to: clipLength)
        let params = AVMutableAudioMixInputParameters(track: compTrack)
        if f.fadeIn > 0 {
            params.setVolumeRamp(fromStartVolume: 0, toEndVolume: 1,
                                 timeRange: CMTimeRange(start: .zero,
                                                        duration: CMTime(seconds: f.fadeIn, preferredTimescale: timescale)))
        }
        if f.fadeOut > 0 {
            params.setVolumeRamp(fromStartVolume: 1, toEndVolume: 0,
                                 timeRange: CMTimeRange(start: CMTime(seconds: clipLength - f.fadeOut, preferredTimescale: timescale),
                                                        duration: CMTime(seconds: f.fadeOut, preferredTimescale: timescale)))
        }
        let mix = AVMutableAudioMix()
        mix.inputParameters = [params]
        return ToneComposition(composition: comp, mix: mix, length: clipLength)
    }
}
