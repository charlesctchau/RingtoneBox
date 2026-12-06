import SwiftUI
import UniformTypeIdentifiers

struct Stage1PickView: View {
    @Environment(AppModel.self) private var model
    @Environment(LibraryScanner.self) private var scanner

    private enum SortOrder: String, CaseIterable { case recent, title }

    @State private var showLibrary = Demo.screen == "library"
    @State private var showImporter = false
    @State private var query = ""
    @State private var sort: SortOrder = .recent
    @State private var usableOnly = true
    @State private var shareAnchor = ShareAnchor()

    var body: some View {
        B2NDScreen(stage: 1, onActiveTap: showLibrary ? { showLibrary = false } : nil) {
            if showLibrary { listBackButton }
            if showsSongList { searchField }
            ScrollView {
                VStack(spacing: 16) {
                    if showLibrary { librarySections } else { heroCard }
                }
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
            .safeAreaInset(edge: .bottom) { lastMadeFooter }
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.audio]) { result in
            if case .success(let url) = result { Task { await model.openFile(url: url) } }
        }
        .task {
            scanner.refreshAccess()
            if scanner.access == .authorized && !scanner.hasScanned { await scanner.scan() }
        }
    }

    private var showsSongList: Bool {
        showLibrary && scanner.access == .authorized && scanner.hasScanned && !scanner.isScanning
            && scanner.state == .mixed
    }

    // MARK: Entry

    private var heroCard: some View {
        VStack(spacing: 16) {
            PixelMascot(height: 200)
            Text(L("stage1.hero"))
                .font(.title.bold())
                .multilineTextAlignment(.center)
            Button {
                showLibrary = true
                Task { await scanner.requestAccessAndScan() }
            } label: {
                PixelLabel(L("stage1.pickLibrary"), icon: .note)
            }
            .buttonStyle(.b2ndPrimary)
            filesButton
            Text(L("stage1.formats"))
                .font(.footnote).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .glassCard()
    }

    private var filesButton: some View {
        Button { showImporter = true } label: {
            PixelLabel(L("stage1.importFiles"), icon: .folder)
        }
        .buttonStyle(.b2ndSecondary)
    }

    // MARK: Library

    @ViewBuilder private var librarySections: some View {
        if scanner.access == .denied {
            messageCard {
                Text(L("stage1.denied.message"))
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                } label: { PixelLabel(L("stage1.denied.openSettings"), icon: .sliders) }
                .buttonStyle(.b2ndPrimary)
                filesButton
            }
        } else if scanner.isScanning || !scanner.hasScanned {
            messageCard {
                HStack { ProgressView(); Text(L("stage1.loading")).padding(.leading, 8) }
            }
        } else {
            switch scanner.state {
            case .empty:
                messageCard { Text(L("stage1.empty")); filesButton }
            case .noneUsableInCloud:
                messageCard { Text(L("stage1.cloud", scanner.cloudCount)); filesButton }
            case .allProtected:
                messageCard { Text(L("stage1.protected")); filesButton }
            case .mixed:
                mixedSections
            }
        }
    }

    private var listBackButton: some View {
        Button { showLibrary = false } label: {
            PixelLabel(L("stage1.back"), icon: .back)
                .font(.body.weight(.semibold))
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Empty-state card with the small mascot.
    private func messageCard<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 14) {
            PixelMascotView(height: 80)
            content()
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .glassCard()
    }

    private var visibleTracks: [LibraryTrack] {
        var list = scanner.tracks.filter { usableOnly ? $0.bucket == .usable : true }
        if !query.isEmpty {
            list = list.filter { $0.title.localizedStandardContains(query) || $0.artist.localizedStandardContains(query) }
        }
        switch sort {
        case .recent: list.sort { $0.dateAdded > $1.dateAdded }
        case .title: list.sort { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        }
        return list
    }

    @ViewBuilder private var mixedSections: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("stage1.mixed", scanner.total, scanner.usableCount)).font(.headline)
            Picker(L("stage1.sort"), selection: $sort) {
                Text(L("stage1.sort.recent")).tag(SortOrder.recent)
                Text(L("stage1.sort.title")).tag(SortOrder.title)
            }
            .pickerStyle(.segmented)
            Toggle(L("stage1.usableOnly"), isOn: $usableOnly)
            Text(L("stage1.findHint")).font(.footnote).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()

        if visibleTracks.isEmpty {
            VStack(spacing: 12) {
                Text(L("stage1.noResults")).font(.headline)
                Text(L("stage1.findHint")).font(.footnote).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                filesButton
            }
            .frame(maxWidth: .infinity)
            .glassCard()
        }

        if !visibleTracks.isEmpty { trackList }
        filesButton
    }

    private var searchField: some View {
        HStack {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField(L("stage1.search"), text: $query)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            if !query.isEmpty {
                Button { query = "" } label: { Image(systemName: "xmark.circle.fill") }
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .frame(minHeight: 44)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.6), lineWidth: 1))
    }

    private var trackList: some View {
        LazyVStack(spacing: 0) {
            ForEach(visibleTracks) { track in
                Button {
                    Task { await model.openLibrary(track: track) }
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(track.title).foregroundStyle(.primary)
                        Text(track.bucket == .usable ? track.artist : L("stage1.unavailable"))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .padding(.vertical, 6)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(track.bucket != .usable)
                Divider()
            }
        }
        .glassCard(padding: 16)
    }

    // MARK: Footer

    @ViewBuilder private var lastMadeFooter: some View {
        if let last = model.lastMade, last.fileURL != nil {
            HStack {
                Text(L("stage1.lastMade", last.name)).font(.footnote).lineLimit(2)
                Spacer()
                Button {
                    model.reshareLast(anchor: shareAnchor)
                } label: {
                    PixelIconView(icon: .share, size: 24)
                        .frame(width: 44, height: 44)
                        .background(ShareAnchorView(anchor: shareAnchor))
                }
                .accessibilityLabel(L("stage1.reshare"))
            }
            .glassCard(padding: 12)
            .padding(.bottom, 4)
        }
    }
}
