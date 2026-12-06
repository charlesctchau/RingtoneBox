import AVFoundation

/// Screenshot demo mode. Debug builds only: Release builds ignore every launch argument.
/// `-RTB_DEMO YES` fakes the music library; `-RTB_SCREEN <name>` jumps straight to a screen.
enum Demo {
    #if DEBUG
    static var isOn: Bool { UserDefaults.standard.string(forKey: "RTB_DEMO") == "YES" }
    static var screen: String? { UserDefaults.standard.string(forKey: "RTB_SCREEN") }

    /// Invented titles only.
    static let tracks: [LibraryTrack] = {
        let list: [(String, String)] = [
            ("Sunny Morning", "Banana Band"), ("Pixel Parade", "The Mango Club"),
            ("Midnight Arcade", "Neon Peel"), ("Paper Planes Over Town", "Lilac Harbor"),
            ("Soda Pop Sunrise", "Banana Band"), ("Cloud Cafe", "Mint Tapes"),
            ("Tiny Robot Waltz", "Gear & Gadget"), ("Rooftop Lemonade", "The Mango Club"),
            ("Bubble Tea Blues", "Lilac Harbor"), ("Skyline Hop", "Neon Peel"),
            ("Quiet Orchard", "Mint Tapes"), ("Starlight Shuffle", "Banana Band")]
        return list.enumerated().map { i, t in
            LibraryTrack(id: UInt64(i + 1), title: t.0, artist: t.1, assetURL: nil,
                         dateAdded: Date(timeIntervalSinceNow: -Double(i) * 86_400), bucket: .usable)
        }
    }()

    /// Loads the synthesized demo song, generating it into Caches on first use.
    static func source(title: String, artist: String) async throws -> SourceAudio {
        let url = try await audioURL()
        return try await AudioIntake.makeSource(url: url, title: title, artist: artist)
    }

    private static func audioURL() async throws -> URL {
        let url = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("RTBDemoSong.m4a")
        if FileManager.default.fileExists(atPath: url.path) { return url }
        return try await Task.detached { try synthesize(to: url) }.value
    }

    /// 3 minutes of original synthesized melody: quiet verses and loud choruses.
    private nonisolated static func synthesize(to url: URL) throws -> URL {
        let rate = 44_100.0
        let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1)!
        let settings: [String: Any] = [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: rate,
                                       AVNumberOfChannelsKey: 1, AVEncoderBitRateKey: 96_000]
        let file = try AVAudioFile(forWriting: url, settings: settings)
        let scale: [Double] = [261.63, 293.66, 329.63, 392.0, 440.0, 523.25, 587.33, 659.25]
        let melody = [0, 2, 4, 5, 4, 2, 3, 1, 2, 4, 6, 7, 6, 4, 5, 3]
        // Eight-second sections: intro, verse, chorus, verse, chorus, bridge, chorus, outro.
        let levels: [Double] = [0.12, 0.25, 0.9, 0.3, 0.95, 0.18, 1.0, 0.1]
        let total = 180
        for second in 0..<total {
            let section = (second / 8) % levels.count
            let level = levels[section]
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(rate))!
            buffer.frameLength = AVAudioFrameCount(rate)
            let data = buffer.floatChannelData![0]
            for i in 0..<Int(rate) {
                let t = Double(second) + Double(i) / rate
                let step = Int(t / 0.25)
                let freq = scale[melody[step % melody.count]]
                let local = t - Double(step) * 0.25
                let envelope = exp(-local * 6)
                let tone = sin(2 * .pi * freq * t) + 0.4 * sin(4 * .pi * freq * t)
                let bass = 0.5 * sin(2 * .pi * (freq / 4) * t) * (step % 2 == 0 ? 1 : 0.6)
                data[i] = Float(0.35 * level * (tone * envelope + bass))
            }
            try file.write(from: buffer)
        }
        return url
    }

    /// Puts the app into the requested screenshot state.
    @MainActor static func apply(model: AppModel) async {
        guard isOn, let screen, screen != "home", screen != "library", screen != "offline",
              let source = try? await source(title: "Sunny Morning", artist: "Banana Band") else { return }
        model.open(source: source)
        if screen == "alert" { model.moment?.mode = .alert }
        guard screen == "install" || screen == "success" else { return }
        let name = ToneNameRegistry.defaultName(title: source.title, mode: .ringtone)
        model.exported = ExportedTone(name: name, url: source.url, duration: 30, mode: .ringtone)
        model.path = [.moment, .nameCheck, .install]
        if screen == "success" { model.showCheckIn = true }
    }
    #else
    static let isOn = false
    static let screen: String? = nil
    #endif
}
