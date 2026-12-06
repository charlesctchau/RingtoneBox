import MediaPlayer
import Observation

enum LibraryBucket: Sendable {
    case protected, usable, cloud, other
}

struct LibraryTrack: Identifiable, Hashable, Sendable {
    let id: UInt64
    let title: String
    let artist: String
    let assetURL: URL?
    let dateAdded: Date
    let bucket: LibraryBucket
}

enum LibraryState {
    case empty, noneUsableInCloud, allProtected, mixed
}

@MainActor @Observable
final class LibraryScanner {
    enum Access { case notDetermined, denied, authorized }

    private(set) var access: Access = .notDetermined
    private(set) var tracks: [LibraryTrack] = []
    private(set) var hasScanned = false
    private(set) var isScanning = false

    var total: Int {
        #if DEBUG
        if Demo.isOn { return 13_506 }
        #endif
        return tracks.count
    }
    var usableCount: Int {
        #if DEBUG
        if Demo.isOn { return 230 }
        #endif
        return tracks.filter { $0.bucket == .usable }.count
    }
    var cloudCount: Int { tracks.filter { $0.bucket == .cloud }.count }

    var state: LibraryState {
        if total == 0 { return .empty }
        if usableCount > 0 { return .mixed }
        if cloudCount > 0 { return .noneUsableInCloud }
        return .allProtected
    }

    init() { refreshAccess() }

    func refreshAccess() {
        #if DEBUG
        if Demo.isOn { access = .authorized; return }
        #endif
        switch MPMediaLibrary.authorizationStatus() {
        case .authorized: access = .authorized
        case .notDetermined: access = .notDetermined
        default: access = .denied
        }
    }

    func requestAccessAndScan() async {
        if access == .notDetermined {
            let status = await withCheckedContinuation { (c: CheckedContinuation<MPMediaLibraryAuthorizationStatus, Never>) in
                MPMediaLibrary.requestAuthorization { c.resume(returning: $0) }
            }
            access = status == .authorized ? .authorized : .denied
        }
        if access == .authorized { await scan() }
    }

    func scan() async {
        guard !isScanning else { return }
        isScanning = true
        #if DEBUG
        if Demo.isOn {
            tracks = Demo.tracks
            hasScanned = true
            isScanning = false
            return
        }
        #endif
        tracks = await Self.fetchTracks()
        hasScanned = true
        isScanning = false
    }

    private nonisolated static func fetchTracks() async -> [LibraryTrack] {
        let items = MPMediaQuery.songs().items ?? []
        return items.map { item in
            // Protected check must come first: Apple Music items are also cloud items.
            let bucket: LibraryBucket
            if item.hasProtectedAsset {
                bucket = .protected
            } else if item.assetURL != nil {
                bucket = .usable
            } else if item.isCloudItem {
                bucket = .cloud
            } else {
                bucket = .other
            }
            return LibraryTrack(id: item.persistentID,
                                title: item.title ?? "?",
                                artist: item.artist ?? "",
                                assetURL: item.assetURL,
                                dateAdded: item.dateAdded,
                                bucket: bucket)
        }
    }
}
