import AVFoundation

enum WaveformAnalyzer {
    static let binCount = 200
    private static let sampleRate = 8000.0

    /// Computes normalised RMS bins with AVAssetReader (mono float). `progress` receives
    /// partial snapshots so the UI can render while analysis continues.
    nonisolated static func analyze(url: URL, duration: Double,
                                    progress: @escaping @Sendable ([Float]) -> Void) async throws -> [Float] {
        let asset = AVURLAsset(url: url)
        guard let track = try await asset.loadTracks(withMediaType: .audio).first else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let reader = try AVAssetReader(asset: asset)
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: sampleRate,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 32,
            AVLinearPCMIsFloatKey: true,
            AVLinearPCMIsBigEndianKey: false,
            AVLinearPCMIsNonInterleaved: false
        ])
        reader.add(output)
        guard reader.startReading() else { throw reader.error ?? CocoaError(.fileReadUnknown) }

        let bins = binCount
        let samplesPerBin = max(1.0, duration * sampleRate / Double(bins))
        var sums = [Double](repeating: 0, count: bins)
        var counts = [Int](repeating: 0, count: bins)
        var sampleIndex = 0
        var lastReported = 0

        while let buffer = output.copyNextSampleBuffer() {
            try Task.checkCancellation()
            guard let block = CMSampleBufferGetDataBuffer(buffer) else { continue }
            let byteCount = CMBlockBufferGetDataLength(block)
            let sampleCount = byteCount / MemoryLayout<Float>.size
            var samples = [Float](repeating: 0, count: sampleCount)
            let status = samples.withUnsafeMutableBytes { raw -> OSStatus in
                guard let base = raw.baseAddress else { return -1 }
                return CMBlockBufferCopyDataBytes(block, atOffset: 0,
                                                  dataLength: sampleCount * MemoryLayout<Float>.size,
                                                  destination: base)
            }
            guard status == kCMBlockBufferNoErr else { continue }
            for s in samples {
                let bin = min(bins - 1, Int(Double(sampleIndex) / samplesPerBin))
                sums[bin] += Double(s * s)
                counts[bin] += 1
                sampleIndex += 1
            }
            let current = min(bins - 1, Int(Double(sampleIndex) / samplesPerBin))
            if current - lastReported >= 10 {
                lastReported = current
                progress(normalize(sums: sums, counts: counts))
            }
        }
        if reader.status == .failed { throw reader.error ?? CocoaError(.fileReadUnknown) }
        return normalize(sums: sums, counts: counts)
    }

    private nonisolated static func normalize(sums: [Double], counts: [Int]) -> [Float] {
        let rms = zip(sums, counts).map { $1 > 0 ? Float(($0 / Double($1)).squareRoot()) : 0 }
        let peak = rms.max() ?? 0
        guard peak > 0 else { return rms }
        // Mild compression keeps quiet passages visible.
        return rms.map { powf($0 / peak, 0.7) }
    }

    /// Start times of the loudest windows, at least one window length apart, best first.
    nonisolated static func candidateStarts(bins: [Float], duration: Double,
                                            windowLength: Double, limit: Int = 6) -> [Double] {
        let maxStart = max(0, duration - windowLength)
        guard !bins.isEmpty, maxStart > 0 else { return [0] }
        let binDuration = duration / Double(bins.count)
        let n = max(1, min(bins.count, Int((windowLength / binDuration).rounded())))
        var prefix = [Float](repeating: 0, count: bins.count + 1)
        for (i, v) in bins.enumerated() { prefix[i + 1] = prefix[i] + v * v }

        var scored: [(start: Double, score: Float)] = []
        for i in 0...(bins.count - n) {
            scored.append((min(Double(i) * binDuration, maxStart), prefix[i + n] - prefix[i]))
        }
        scored.sort { $0.score > $1.score }

        var picked: [Double] = []
        for item in scored where picked.count < limit {
            if picked.allSatisfy({ abs($0 - item.start) >= windowLength }) { picked.append(item.start) }
        }
        return picked.isEmpty ? [0] : picked
    }
}
