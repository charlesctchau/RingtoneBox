import SwiftUI
import Observation

enum Route: Hashable {
    case moment, nameCheck, install
}

@MainActor @Observable
final class AppModel {
    var path: [Route] = []
    /// Furthest stage reached for the current song; enables forward taps on the stage pill.
    var reachedStage = 1
    private(set) var moment: MomentModel?
    var exported: ExportedTone?
    var lastMade: LastTone? = LastTone.load()

    var isLoadingSource = false
    var errorMessage: String?

    // Install / Check-In state
    var alertWarningAcknowledged = false
    var showCheckIn = false
    /// Bumped each time the user confirms a working install; drives the review prompt.
    var successToken = 0
    private(set) var lastActivityType: String?
    private var awaitingCheckIn = false
    private var shareInFlight = false
    private var backgroundedDuringShare = false
    private var sceneActive = true

    // MARK: Source intake

    func open(source: SourceAudio) {
        moment?.cancel()
        moment = MomentModel(source: source)
        exported = nil
        alertWarningAcknowledged = false
        reachedStage = 1
        path = [.moment]
    }

    func openLibrary(track: LibraryTrack) async {
        #if DEBUG
        if Demo.isOn {
            await load { try await Demo.source(title: track.title, artist: track.artist) }
            return
        }
        #endif
        guard let url = track.assetURL else { return }
        await load { try await AudioIntake.makeSource(url: url, title: track.title, artist: track.artist) }
    }

    func openFile(url: URL) async {
        await load { try await AudioIntake.importFile(at: url) }
    }

    private func load(_ work: @escaping @Sendable () async throws -> SourceAudio) async {
        isLoadingSource = true
        defer { isLoadingSource = false }
        do {
            open(source: try await work())
        } catch {
            errorMessage = L("error.load")
        }
    }

    /// Jumps to a stage. Stage 3 lands on Name Check so the tone is always re-exported.
    func go(toStage stage: Int) {
        switch stage {
        case 1: path = []
        case 2: path = [.moment]
        default: path = [.moment, .nameCheck]
        }
    }

    // MARK: Export bookkeeping

    func didExport(_ tone: ExportedTone) {
        exported = tone
        let last = LastTone(name: tone.name, mode: tone.mode, duration: tone.duration)
        last.save()
        lastMade = last
    }

    func reshareLast(anchor: ShareAnchor?) {
        guard let last = lastMade, let url = last.fileURL else { return }
        exported = ExportedTone(name: last.name, url: url, duration: last.duration, mode: last.mode)
        share(anchor: anchor)
    }

    /// Back to Stage 1 after a successful install.
    func finish() {
        showCheckIn = false
        moment?.cancel()
        moment = nil
        reachedStage = 1
        path = []
    }

    // MARK: Sharing and Check-In

    func share(anchor: ShareAnchor?) {
        guard let tone = exported else { return }
        shareInFlight = true
        backgroundedDuringShare = false
        ShareSheet.present(url: tone.url, anchor: anchor) { [weak self] activity, completed in
            self?.shareFinished(activityType: activity, completed: completed)
        }
    }

    private func shareFinished(activityType: String?, completed: Bool) {
        shareInFlight = false
        lastActivityType = activityType
        // iOS reports completed=true even when install fails; only the activity type is trusted.
        guard completed, activityType == ShareSheet.ringtoneActivityType else { return }
        awaitingCheckIn = true
        if backgroundedDuringShare && sceneActive { presentCheckInSoon() }
    }

    func scenePhaseChanged(_ phase: ScenePhase) {
        sceneActive = phase == .active
        if phase == .background && shareInFlight { backgroundedDuringShare = true }
        if phase == .active && awaitingCheckIn { presentCheckInSoon() }
    }

    private func presentCheckInSoon() {
        awaitingCheckIn = false
        Task {
            // Let the share sheet finish dismissing before presenting a sheet.
            try? await Task.sleep(for: .milliseconds(250))
            if exported != nil { showCheckIn = true }
        }
    }
}
