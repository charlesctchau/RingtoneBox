import SwiftUI
import AVFoundation
import MediaPlayer
import UniformTypeIdentifiers

// Milestone 0 spike: verifies Path A/B/C install flows, library buckets,
// WYSIWYG preview/export parity, and inbound "Open In" / Share intake.

struct LogLine: Identifiable {
    let id = UUID()
    let text: String
}

struct LibraryTrack: Identifiable {
    let id: UInt64
    let title: String
    let artist: String
    let assetURL: URL
}

enum TonePurpose: String, CaseIterable, Identifiable {
    case call = "Call"
    case alert = "Alert"
    var id: String { rawValue }
}

struct SpikeView: View {
    @State private var logs: [LogLine] = [LogLine(text: "Ready for Milestone 0 Real-Device Spike.")]
    @State private var exportedM4A: URL?
    @State private var exportedM4R: URL?
    @State private var showFileImporter = false
    @State private var exportM4RToFiles = false
    @State private var showFileExporter = false
    @State private var libraryStats = (total: 0, usable: 0, downloadable: 0, protected: 0, other: 0)
    @State private var usableTracks: [LibraryTrack] = []
    @State private var isGarageBandInstalled = false

    // Test parameters
    @State private var toneName = "晴天_來電"
    @State private var clipLength: Double = 30.0
    @State private var purpose: TonePurpose = .call
    @State private var lastSourceURL: URL?

    // Preview (same composition + audio mix as export)
    @State private var player: AVQueuePlayer?
    @State private var looper: AVPlayerLooper?

    private let lengthPresets: [Double] = [3.0, 15.0, 29.9, 30.0, 30.1, 45.0]

    var body: some View {
        NavigationStack {
            List {
                Section("Device & Environment") {
                    Text("iOS \(UIDevice.current.systemVersion) · \(UIDevice.current.userInterfaceIdiom == .pad ? "iPad" : "iPhone")")
                    Text("GarageBand installed: \(isGarageBandInstalled ? "YES" : "NO")")
                }

                Section("0. Test Parameters") {
                    TextField("Tone file name", text: $toneName)
                    Picker("Purpose", selection: $purpose) {
                        ForEach(TonePurpose.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Picker("Clip length", selection: $clipLength) {
                        ForEach(lengthPresets, id: \.self) { Text(String(format: "%.1fs", $0)).tag($0) }
                    }
                    Text("Fade: in \(String(format: "%.2f", fades(for: clipLength).fadeIn))s / out \(String(format: "%.2f", fades(for: clipLength).fadeOut))s")
                        .font(.caption)
                }

                Section("1. Source") {
                    Button("Synthesize 60s test tone as source") {
                        Task { await synthesizeSource() }
                    }
                    Button("Pick audio from Files / Voice Memos") {
                        showFileImporter = true
                    }
                    if let lastSourceURL {
                        Text("Source: \(lastSourceURL.lastPathComponent)").font(.caption)
                        Button("Re-export current source with parameters") {
                            Task { await exportFrom(sourceURL: lastSourceURL) }
                        }
                    }
                }

                Section("2. WYSIWYG Preview (same mix as export)") {
                    Button(player == nil ? "Play loop preview" : "Stop preview") {
                        Task { await togglePreview() }
                    }
                    .disabled(lastSourceURL == nil)
                }

                Section("3. Paths A, B & C") {
                    Button("Path A1: Share .m4a") {
                        if let url = exportedM4A { presentShareSheet(url: url) }
                    }
                    .disabled(exportedM4A == nil)
                    Button("Path A2: Share .m4r") {
                        if let url = exportedM4R { presentShareSheet(url: url) }
                    }
                    .disabled(exportedM4R == nil)
                    Button("Path B1: Save .m4a to Files") {
                        exportM4RToFiles = false
                        showFileExporter = true
                    }
                    .disabled(exportedM4A == nil)
                    Button("Path B2: Save .m4r to Files") {
                        exportM4RToFiles = true
                        showFileExporter = true
                    }
                    .disabled(exportedM4R == nil)
                    Text("Path C: use A1 and pick GarageBand in the Share Sheet.").font(.caption)
                }

                Section("4. Music Library 3-Bucket Audit") {
                    Button("Scan Music Library") { Task { await scanMusicLibrary() } }
                    Text("Total \(libraryStats.total) · Usable \(libraryStats.usable) · Downloadable \(libraryStats.downloadable) · Protected \(libraryStats.protected) · Other \(libraryStats.other)")
                        .font(.caption)
                    ForEach(usableTracks.prefix(20)) { track in
                        Button("\(track.title) — \(track.artist)") {
                            log("Library pick: \(track.title) (\(track.assetURL.absoluteString))")
                            Task { await exportFrom(sourceURL: track.assetURL) }
                        }
                        .font(.caption)
                    }
                }

                Section("Spike Logs") {
                    Button("Copy all logs") {
                        UIPasteboard.general.string = logs.reversed().map(\.text).joined(separator: "\n")
                    }
                    ForEach(logs) { line in
                        Text(line.text).font(.caption.monospaced())
                    }
                }
            }
            .navigationTitle("B2ND Milestone 0 Spike")
            .onAppear {
                if let url = URL(string: "garageband://") {
                    isGarageBandInstalled = UIApplication.shared.canOpenURL(url)
                }
            }
            .onOpenURL { url in
                // Inbound "Open In" / Share Sheet intake (e.g. from Voice Memos)
                log("Inbound openURL: \(url.lastPathComponent)")
                Task { await importExternal(url: url) }
            }
            .fileImporter(isPresented: $showFileImporter, allowedContentTypes: [.audio]) { result in
                switch result {
                case .success(let url):
                    Task { await importExternal(url: url) }
                case .failure(let err):
                    log("Import failed: \(err.localizedDescription)")
                }
            }
            .fileExporter(
                isPresented: $showFileExporter,
                document: AudioFileDocument(url: exportM4RToFiles ? exportedM4R : exportedM4A),
                contentType: exportM4RToFiles ? AudioFileDocument.m4rType : .mpeg4Audio,
                defaultFilename: sanitizedName
            ) { result in
                switch result {
                case .success(let url):
                    log("Path B saved: \(url.lastPathComponent). Files -> Share -> check 'Use as Ringtone'.")
                case .failure(let err):
                    log("Path B save error: \(err.localizedDescription)")
                }
            }
        }
    }

    // MARK: - Helpers

    private var sanitizedName: String {
        let invalid = CharacterSet(charactersIn: "/\\:?%*|\"<>")
        let cleaned = toneName.components(separatedBy: invalid).joined().trimmingCharacters(in: .whitespaces)
        return cleaned.isEmpty ? "B2ND_Tone" : cleaned
    }

    private var effectiveLength: Double {
        purpose == .alert ? min(clipLength, 3.0) : clipLength
    }

    private func fades(for length: Double) -> (fadeIn: Double, fadeOut: Double) {
        if length <= 3.0 { return (min(0.10, length * 0.033), min(0.20, length * 0.067)) }
        return (min(0.50, length * 0.033), min(1.00, length * 0.067))
    }

    private func log(_ msg: String) {
        let ts = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        logs.insert(LogLine(text: "[\(ts)] \(msg)"), at: 0)
    }

    private func exportsDirectory() throws -> URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Exports", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    // MARK: - Source generation / intake

    private func synthesizeSource() async {
        do {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("raw_tone_60s.m4a")
            try? FileManager.default.removeItem(at: url)
            try await ToneSynth.writeSine(to: url, seconds: 60.0)
            log("Synthesized 60s source.")
            await exportFrom(sourceURL: url)
        } catch {
            logError("Synthesize", error)
        }
    }

    private func importExternal(url: URL) async {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        do {
            let dir = FileManager.default.temporaryDirectory.appendingPathComponent("WorkingAudio", isDirectory: true)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let localCopy = dir.appendingPathComponent(url.lastPathComponent)
            try? FileManager.default.removeItem(at: localCopy)
            try FileManager.default.copyItem(at: url, to: localCopy)
            log("Imported external file: \(url.lastPathComponent)")
            await exportFrom(sourceURL: localCopy)
        } catch {
            logError("Import", error)
        }
    }

    // MARK: - Shared composition (preview + export)

    private func buildComposition(sourceURL: URL) async throws -> (AVMutableComposition, AVMutableAudioMix, Double) {
        let asset = AVURLAsset(url: sourceURL)
        let duration = try await asset.load(.duration).seconds
        let length = min(duration, effectiveLength)
        let start = max(0, min(duration - length, min(15.0, duration * 0.15)))

        let comp = AVMutableComposition()
        guard let compTrack = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid),
              let srcTrack = try await asset.loadTracks(withMediaType: .audio).first else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let ts: CMTimeScale = 44100
        let range = CMTimeRange(start: CMTime(seconds: start, preferredTimescale: ts),
                                duration: CMTime(seconds: length, preferredTimescale: ts))
        try compTrack.insertTimeRange(range, of: srcTrack, at: .zero)

        let f = fades(for: length)
        let params = AVMutableAudioMixInputParameters(track: compTrack)
        params.setVolumeRamp(fromStartVolume: 0, toEndVolume: 1,
                             timeRange: CMTimeRange(start: .zero, duration: CMTime(seconds: f.fadeIn, preferredTimescale: ts)))
        params.setVolumeRamp(fromStartVolume: 1, toEndVolume: 0,
                             timeRange: CMTimeRange(start: CMTime(seconds: length - f.fadeOut, preferredTimescale: ts),
                                                    duration: CMTime(seconds: f.fadeOut, preferredTimescale: ts)))
        let mix = AVMutableAudioMix()
        mix.inputParameters = [params]
        log(String(format: "Composition: src %.1fs, start %.2fs, length %.2fs", duration, start, length))
        return (comp, mix, length)
    }

    private func exportFrom(sourceURL: URL) async {
        stopPreview()
        lastSourceURL = sourceURL
        do {
            let (comp, mix, length) = try await buildComposition(sourceURL: sourceURL)
            let dir = try exportsDirectory()
            let m4aOut = dir.appendingPathComponent("\(sanitizedName).m4a")
            let m4rOut = dir.appendingPathComponent("\(sanitizedName).m4r")
            try? FileManager.default.removeItem(at: m4aOut)
            try? FileManager.default.removeItem(at: m4rOut)

            guard let exporter = AVAssetExportSession(asset: comp, presetName: AVAssetExportPresetAppleM4A) else {
                log("Could not create AVAssetExportSession.")
                return
            }
            exporter.outputURL = m4aOut
            exporter.outputFileType = .m4a
            exporter.audioMix = mix
            await exporter.export()

            guard exporter.status == .completed else {
                logError("Export", exporter.error ?? CocoaError(.fileWriteUnknown))
                return
            }
            try FileManager.default.copyItem(at: m4aOut, to: m4rOut)
            exportedM4A = m4aOut
            exportedM4R = m4rOut
            let outDuration = try await AVURLAsset(url: m4aOut).load(.duration).seconds
            log(String(format: "Export OK: %@ (target %.2fs, actual %.3fs)", sanitizedName, length, outDuration))
        } catch {
            logError("Export", error)
        }
    }

    private func togglePreview() async {
        if player != nil { stopPreview(); return }
        guard let src = lastSourceURL else { return }
        do {
            let (comp, mix, _) = try await buildComposition(sourceURL: src)
            try AVAudioSession.sharedInstance().setCategory(.playback)
            try AVAudioSession.sharedInstance().setActive(true)
            let item = AVPlayerItem(asset: comp)
            item.audioMix = mix
            let queue = AVQueuePlayer()
            looper = AVPlayerLooper(player: queue, templateItem: item)
            player = queue
            queue.play()
            log("Preview looping. Verify fade-in/out audible on every loop (AVPlayerLooper audioMix check).")
        } catch {
            logError("Preview", error)
        }
    }

    private func stopPreview() {
        player?.pause()
        looper = nil
        player = nil
    }

    private func logError(_ stage: String, _ error: Error) {
        let ns = error as NSError
        log("\(stage) error [\(ns.domain):\(ns.code)]: \(ns.localizedDescription)")
    }

    // MARK: - Share Sheet

    private func presentShareSheet(url: URL) {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              var top = scene.windows.first(where: \.isKeyWindow)?.rootViewController else { return }
        while let presented = top.presentedViewController { top = presented }
        let ac = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        ac.completionWithItemsHandler = { activity, completed, _, error in
            Task { @MainActor in
                log("Share result: activity=\(activity?.rawValue ?? "nil") completed=\(completed) error=\(error?.localizedDescription ?? "nil")")
            }
        }
        if let popover = ac.popoverPresentationController {
            popover.sourceView = top.view
            popover.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY, width: 0, height: 0)
            popover.permittedArrowDirections = []
        }
        top.present(ac, animated: true)
        log("Presented Share Sheet for \(url.lastPathComponent)")
    }

    // MARK: - Library audit

    private func scanMusicLibrary() async {
        let status = await withCheckedContinuation { (c: CheckedContinuation<MPMediaLibraryAuthorizationStatus, Never>) in
            MPMediaLibrary.requestAuthorization { c.resume(returning: $0) }
        }
        guard status == .authorized else {
            log("Music permission status: \(status.rawValue)")
            return
        }
        let items = MPMediaQuery.songs().items ?? []
        var usable = 0, downloadable = 0, protected = 0, other = 0
        var tracks: [LibraryTrack] = []
        for item in items {
            // Protected check must come first: Apple Music items are also cloud items
            if item.hasProtectedContent {
                protected += 1
            } else if let url = item.assetURL {
                usable += 1
                tracks.append(LibraryTrack(id: item.persistentID, title: item.title ?? "?", artist: item.artist ?? "?", assetURL: url))
            } else if item.isCloudItem {
                downloadable += 1
            } else {
                other += 1
            }
        }
        libraryStats = (items.count, usable, downloadable, protected, other)
        usableTracks = tracks
        log("Scanned \(items.count): usable \(usable), downloadable \(downloadable), protected \(protected), other \(other)")
    }
}

// MARK: - Sine synthesizer

enum ToneSynth {
    static func writeSine(to url: URL, seconds: Double) async throws {
        let writer = try AVAssetWriter(outputURL: url, fileType: .m4a)
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderBitRateKey: 128000
        ]
        let input = AVAssetWriterInput(mediaType: .audio, outputSettings: settings)
        input.expectsMediaDataInRealTime = false
        writer.add(input)
        writer.startWriting()
        writer.startSession(atSourceTime: .zero)

        let sampleRate = 44100.0
        let totalSamples = Int(sampleRate * seconds)
        let chunk = 4096
        var current = 0

        var asbd = AudioStreamBasicDescription(
            mSampleRate: sampleRate, mFormatID: kAudioFormatLinearPCM,
            mFormatFlags: kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked,
            mBytesPerPacket: 2, mFramesPerPacket: 1, mBytesPerFrame: 2,
            mChannelsPerFrame: 1, mBitsPerChannel: 16, mReserved: 0)
        var formatDesc: CMAudioFormatDescription?
        CMAudioFormatDescriptionCreate(allocator: nil, asbd: &asbd, layoutSize: 0, layout: nil,
                                       magicCookieSize: 0, magicCookie: nil, extensions: nil,
                                       formatDescriptionOut: &formatDesc)
        guard let formatDesc else { throw CocoaError(.featureUnsupported) }

        while current < totalSamples {
            guard input.isReadyForMoreMediaData else {
                try await Task.sleep(nanoseconds: 5_000_000)
                continue
            }
            let count = min(chunk, totalSamples - current)
            let bytes = count * 2
            var block: CMBlockBuffer?
            CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: bytes,
                                               blockAllocator: nil, customBlockSource: nil, offsetToData: 0,
                                               dataLength: bytes, flags: 0, blockBufferOut: &block)
            guard let block else { throw CocoaError(.featureUnsupported) }
            var ptr: UnsafeMutablePointer<Int8>?
            CMBlockBufferGetDataPointer(block, atOffset: 0, lengthAtOffsetOut: nil, totalLengthOut: nil, dataPointerOut: &ptr)
            if let ptr {
                let samples = UnsafeMutableRawPointer(ptr).bindMemory(to: Int16.self, capacity: count)
                for i in 0..<count {
                    // Alternate 440/660 Hz every second so trim position is audible
                    let t = Double(current + i) / sampleRate
                    let freq = Int(t) % 2 == 0 ? 440.0 : 660.0
                    samples[i] = Int16(sin(2.0 * .pi * freq * t) * 16000.0)
                }
            }
            var sb: CMSampleBuffer?
            CMAudioSampleBufferCreateReadyWithPacketDescriptions(
                allocator: nil, dataBuffer: block, formatDescription: formatDesc, sampleCount: count,
                presentationTimeStamp: CMTime(value: CMTimeValue(current), timescale: 44100),
                packetDescriptions: nil, sampleBufferOut: &sb)
            if let sb { input.append(sb) }
            current += count
        }
        input.markAsFinished()
        await writer.finishWriting()
        if let err = writer.error { throw err }
    }
}

// MARK: - FileDocument for Path B

struct AudioFileDocument: FileDocument {
    static let m4rType = UTType(filenameExtension: "m4r") ?? .mpeg4Audio
    static var readableContentTypes: [UTType] { [.mpeg4Audio, m4rType] }
    var url: URL?
    init(url: URL?) { self.url = url }
    init(configuration: ReadConfiguration) throws {}
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        guard let url else { throw CocoaError(.fileNoSuchFile) }
        return try FileWrapper(url: url, options: .immediate)
    }
}
