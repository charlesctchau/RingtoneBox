import SwiftUI
import AVFoundation
import MediaPlayer
import UniformTypeIdentifiers

struct SpikeView: View {
    @State private var logs: [String] = ["Ready for Milestone 0 Real-Device Spike."]
    @State private var exportedM4A: URL?
    @State private var exportedM4R: URL?
    @State private var showFileImporter = false
    @State private var showFileExporter = false
    @State private var libraryStats = (usable: 0, downloadable: 0, protected: 0)
    @State private var isGarageBandInstalled = false

    var body: some View {
        NavigationStack {
            List {
                Section("Device & Environment") {
                    Text("iOS Version: \(UIDevice.current.systemVersion)")
                    Text("Device Idiom: \(UIDevice.current.userInterfaceIdiom == .pad ? "iPad" : "iPhone")")
                    Text("GarageBand Installed: \(isGarageBandInstalled ? "YES" : "NO")")
                }

                Section("1. Generate 15s WYSIWYG Test Tone (Linear Fade)") {
                    Button("Synthesize & Export 15s Tone (.m4a + .m4r)") {
                        Task { await generateTestTone() }
                    }
                    Button("Pick Audio File from Files / Voice Memos") {
                        showFileImporter = true
                    }
                }

                Section("2. Test Paths A, B & C") {
                    Button("Path A1: Share .m4a via UIActivityViewController") {
                        if let url = exportedM4A { presentShareSheet(url: url) }
                    }
                    .disabled(exportedM4A == nil)

                    Button("Path A2: Share .m4r via UIActivityViewController") {
                        if let url = exportedM4R { presentShareSheet(url: url) }
                    }
                    .disabled(exportedM4R == nil)

                    Button("Path B: Save .m4a to Files App (Then Test Files -> Share)") {
                        showFileExporter = true
                    }
                    .disabled(exportedM4A == nil)
                }

                Section("3. Music Library 3-Bucket Audit") {
                    Button("Scan Music Library") { scanMusicLibrary() }
                    Text("Usable (Local DRM-free): \(libraryStats.usable)")
                    Text("Downloadable (Cloud DRM-free): \(libraryStats.downloadable)")
                    Text("Protected / No Asset URL: \(libraryStats.protected)")
                }

                Section("Spike Logs") {
                    ForEach(logs, id: \.self) { line in
                        Text(line).font(.caption.monospaced())
                    }
                }
            }
            .navigationTitle("B2ND Milestone 0 Spike")
            .onAppear {
                if let url = URL(string: "garageband://") {
                    isGarageBandInstalled = UIApplication.shared.canOpenURL(url)
                }
            }
            .fileImporter(isPresented: $showFileImporter, allowedContentTypes: [.audio]) { result in
                switch result {
                case .success(let url):
                    log("Imported external file: \(url.lastPathComponent)")
                    Task { await processExternalFile(url: url) }
                case .failure(let err):
                    log("Import failed: \(err.localizedDescription)")
                }
            }
            .fileExporter(
                isPresented: $showFileExporter,
                document: AudioFileDocument(url: exportedM4A),
                contentType: .mpeg4Audio,
                defaultFilename: "B2ND_Spike_15s"
            ) { result in
                switch result {
                case .success(let url):
                    log("Path B saved to Files: \(url.lastPathComponent). Open Files app -> Share -> check 'Use as Ringtone'.")
                case .failure(let err):
                    log("Path B save error: \(err.localizedDescription)")
                }
            }
        }
    }

    private func log(_ msg: String) {
        let ts = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        logs.insert("[\(ts)] \(msg)", at: 0)
    }

    private func generateTestTone() async {
        do {
            let tempDir = FileManager.default.temporaryDirectory
            let rawAAC = tempDir.appendingPathComponent("raw_tone.m4a")
            try? FileManager.default.removeItem(at: rawAAC)

            // Write 15s 440Hz sine wave directly to AAC .m4a via AVAssetWriter
            let writer = try AVAssetWriter(outputURL: rawAAC, fileType: .m4a)
            let audioSettings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: 44100,
                AVNumberOfChannelsKey: 1,
                AVEncoderBitRateKey: 128000
            ]
            let input = AVAssetWriterInput(mediaType: .audio, outputSettings: audioSettings)
            input.expectsMediaDataInRealTime = false
            writer.add(input)
            writer.startWriting()
            writer.startSession(atSourceTime: .zero)

            let sampleRate: Double = 44100
            let totalSamples = Int(sampleRate * 15.0)
            let chunkFrames = 4096
            var currentSample = 0

            var asbd = AudioStreamBasicDescription(
                mSampleRate: sampleRate,
                mFormatID: kAudioFormatLinearPCM,
                mFormatFlags: kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked,
                mBytesPerPacket: 2,
                mFramesPerPacket: 1,
                mBytesPerFrame: 2,
                mChannelsPerFrame: 1,
                mBitsPerChannel: 16,
                mReserved: 0
            )
            var formatDesc: CMAudioFormatDescription?
            CMAudioFormatDescriptionCreate(allocator: nil, asbd: &asbd, layoutSize: 0, layout: nil, magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &formatDesc)

            while currentSample < totalSamples {
                if input.isReadyForMoreMediaData {
                    let count = min(chunkFrames, totalSamples - currentSample)
                    let byteCount = count * 2
                    var blockBuffer: CMBlockBuffer?
                    CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: byteCount, blockAllocator: nil, customBlockSource: nil, offsetToData: 0, dataLength: byteCount, flags: 0, blockBufferOut: &blockBuffer)
                    if let blockBuffer {
                        var dataPtr: UnsafeMutablePointer<Int8>?
                        CMBlockBufferGetDataPointer(blockBuffer, atOffset: 0, lengthAtOffsetOut: nil, totalLengthOut: nil, dataPointerOut: &dataPtr)
                        if let ptr = dataPtr {
                            let samples = UnsafeMutableRawPointer(ptr).bindMemory(to: Int16.self, capacity: count)
                            for i in 0..<count {
                                let t = Double(currentSample + i) / sampleRate
                                samples[i] = Int16(sin(2.0 * .pi * 440.0 * t) * 16000.0)
                            }
                        }
                        var sampleBuffer: CMSampleBuffer?
                        let pts = CMTime(value: CMTimeValue(currentSample), timescale: 44100)
                        CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: nil, dataBuffer: blockBuffer, formatDescription: formatDesc!, sampleCount: count, presentationTimeStamp: pts, packetDescriptions: nil, sampleBufferOut: &sampleBuffer)
                        if let sampleBuffer {
                            input.append(sampleBuffer)
                        }
                    }
                    currentSample += count
                } else {
                    try await Task.sleep(nanoseconds: 5_000_000)
                }
            }
            input.markAsFinished()
            await writer.finishWriting()
            if let writerErr = writer.error { throw writerErr }

            try await runSharedFadeExportPipeline(sourceURL: rawAAC)
        } catch {
            let nsErr = error as NSError
            log("Synthesize error [\(nsErr.domain):\(nsErr.code)]: \(nsErr.localizedDescription)")
        }
    }

    private func processExternalFile(url: URL) async {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        do {
            let localCopy = FileManager.default.temporaryDirectory.appendingPathComponent(url.lastPathComponent)
            try? FileManager.default.removeItem(at: localCopy)
            try FileManager.default.copyItem(at: url, to: localCopy)
            try await runSharedFadeExportPipeline(sourceURL: localCopy)
        } catch {
            let nsErr = error as NSError
            log("External process error [\(nsErr.domain):\(nsErr.code)]: \(nsErr.localizedDescription)")
        }
    }

    private func runSharedFadeExportPipeline(sourceURL: URL) async throws {
        let asset = AVURLAsset(url: sourceURL)
        let duration = try await asset.load(.duration)
        let clipDuration = min(CMTimeGetSeconds(duration), 15.0)
        let timeRange = CMTimeRange(start: .zero, duration: CMTime(seconds: clipDuration, preferredTimescale: 44100))

        let comp = AVMutableComposition()
        guard let compTrack = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid),
              let srcTrack = try await asset.loadTracks(withMediaType: .audio).first else {
            log("Failed to load audio track.")
            return
        }
        try compTrack.insertTimeRange(timeRange, of: srcTrack, at: .zero)

        let audioMix = AVMutableAudioMix()
        let params = AVMutableAudioMixInputParameters(track: compTrack)
        params.setVolumeRamp(fromStartVolume: 0.0, toEndVolume: 1.0, timeRange: CMTimeRange(start: .zero, duration: CMTime(seconds: 0.5, preferredTimescale: 44100)))
        if clipDuration > 1.5 {
            params.setVolumeRamp(fromStartVolume: 1.0, toEndVolume: 0.0, timeRange: CMTimeRange(start: CMTime(seconds: clipDuration - 1.0, preferredTimescale: 44100), duration: CMTime(seconds: 1.0, preferredTimescale: 44100)))
        }
        audioMix.inputParameters = [params]

        let tempDir = FileManager.default.temporaryDirectory
        let m4aOut = tempDir.appendingPathComponent("B2ND_Spike_15s.m4a")
        let m4rOut = tempDir.appendingPathComponent("B2ND_Spike_15s.m4r")
        try? FileManager.default.removeItem(at: m4aOut)
        try? FileManager.default.removeItem(at: m4rOut)

        guard let exporter = AVAssetExportSession(asset: comp, presetName: AVAssetExportPresetAppleM4A) else {
            log("Could not create AVAssetExportSession.")
            return
        }
        exporter.outputURL = m4aOut
        exporter.outputFileType = .m4a
        exporter.audioMix = audioMix
        await exporter.export()

        if exporter.status == .completed {
            try FileManager.default.copyItem(at: m4aOut, to: m4rOut)
            exportedM4A = m4aOut
            exportedM4R = m4rOut
            log("Export OK (\(String(format: "%.1f", clipDuration))s): .m4a & .m4r ready!")
        } else {
            let nsErr = (exporter.error as NSError?) ?? NSError(domain: "Export", code: -1)
            log("Export failed [\(nsErr.domain):\(nsErr.code)]: \(nsErr.localizedDescription)")
        }
    }

    private func presentShareSheet(url: URL) {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let root = scene.windows.first?.rootViewController else { return }
        let ac = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        if let popover = ac.popoverPresentationController {
            popover.sourceView = root.view
            popover.sourceRect = CGRect(x: root.view.bounds.midX, y: root.view.bounds.midY, width: 0, height: 0)
            popover.permittedArrowDirections = []
        }
        root.present(ac, animated: true)
        log("Presented Share Sheet for \(url.lastPathComponent)")
    }

    private func scanMusicLibrary() {
        MPMediaLibrary.requestAuthorization { status in
            DispatchQueue.main.async {
                guard status == .authorized else {
                    log("Music permission status: \(status.rawValue)")
                    return
                }
                let items = MPMediaQuery.songs().items ?? []
                var usable = 0, downloadable = 0, noAsset = 0
                for item in items {
                    if item.assetURL != nil {
                        usable += 1
                    } else if item.isCloudItem {
                        downloadable += 1
                    } else {
                        noAsset += 1
                    }
                }
                libraryStats = (usable, downloadable, noAsset)
                log("Scanned \(items.count) tracks -> Usable: \(usable), Cloud: \(downloadable), NoAsset/DRM: \(noAsset)")
            }
        }
    }
}

struct AudioFileDocument: FileDocument {
    static var readableContentTypes: [UTType] { [UTType(filenameExtension: "m4a") ?? .mpeg4Audio] }
    var url: URL?
    init(url: URL?) { self.url = url }
    init(configuration: ReadConfiguration) throws {}
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        guard let url else { throw CocoaError(.fileNoSuchFile) }
        return try FileWrapper(url: url, options: .immediate)
    }
}
