import AVFoundation

enum AudioIntake {
    /// Copies a user-selected or inbound file into WorkingAudio/ and validates it.
    nonisolated static func importFile(at url: URL) async throws -> SourceAudio {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }

        let dir = try AppFiles.workingDirectory()
        // Only one working file is needed at a time.
        for old in (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? [] {
            try? FileManager.default.removeItem(at: old)
        }
        let local = dir.appendingPathComponent(url.lastPathComponent)
        try FileManager.default.copyItem(at: url, to: local)
        return try await makeSource(url: local,
                                    title: url.deletingPathExtension().lastPathComponent,
                                    artist: "")
    }

    /// Loads duration and checks the file has an audio track.
    nonisolated static func makeSource(url: URL, title: String, artist: String) async throws -> SourceAudio {
        let asset = AVURLAsset(url: url)
        let duration = try await asset.load(.duration).seconds
        let tracks = try await asset.loadTracks(withMediaType: .audio)
        guard !tracks.isEmpty, duration.isFinite, duration > 0.5 else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return SourceAudio(url: url, title: title, artist: artist, duration: duration)
    }
}
