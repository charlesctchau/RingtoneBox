import AVFoundation

struct ExportedFile: Sendable {
    let url: URL
    let duration: Double
}

enum ToneExporter {
    /// Exports the selected window as .m4a. Re-exports with a shorter window if the
    /// encoded file ends up longer than 30.000s (iOS rejects such tones silently).
    nonisolated static func export(sourceURL: URL, start: Double, length: Double,
                                   fades: FadeSpec, to outputURL: URL) async throws -> ExportedFile {
        var clipLength = min(length, ToneComposer.hardLimit)
        for _ in 0..<4 {
            let built = try await ToneComposer.build(sourceURL: sourceURL, start: start,
                                                     length: clipLength, fades: fades)
            try? FileManager.default.removeItem(at: outputURL)
            guard let session = AVAssetExportSession(asset: built.composition,
                                                     presetName: AVAssetExportPresetAppleM4A) else {
                throw CocoaError(.fileWriteUnknown)
            }
            session.audioMix = built.mix
            try await session.export(to: outputURL, as: .m4a)

            let exported = try await AVURLAsset(url: outputURL).load(.duration).seconds
            if exported <= ToneComposer.hardLimit {
                return ExportedFile(url: outputURL, duration: exported)
            }
            // Shorten by the overshoot plus a small margin and try again.
            clipLength = built.length - (exported - ToneComposer.hardLimit) - 0.01
        }
        throw CocoaError(.fileWriteUnknown)
    }
}
