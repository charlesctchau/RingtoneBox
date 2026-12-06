import SwiftUI
import UniformTypeIdentifiers

struct Stage1PickView: View {
    @Environment(AppModel.self) private var model
    @Environment(LibraryScanner.self) private var scanner

    private enum SortOrder: String, CaseIterable { case recent, title }

    @State private var showLibrary = false
    @State private var showImporter = false
    @State private var query = ""
    @State private var sort: SortOrder = .recent
    @State private var usableOnly = true
    @State private var shareAnchor = ShareAnchor()

    var body: some View {
        List {
            if showLibrary { librarySections } else { entrySections }
        }
        .navigationTitle(L("app.title"))
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) { lastMadeFooter }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.audio]) { result in
            if case .success(let url) = result { Task { await model.openFile(url: url) } }
        }
        .task {
            scanner.refreshAccess()
            if scanner.access == .authorized && !scanner.hasScanned { await scanner.scan() }
        }
    }

    // MARK: Entry

    @ViewBuilder private var entrySections: some View {
        Section {
            Text(L("stage1.intro")).foregroundStyle(.secondary)
        }
        Section {
            Button {
                showLibrary = true
                Task { await scanner.requestAccessAndScan() }
            } label: {
                Label(L("stage1.pickLibrary"), systemImage: "music.note.list")
            }
            filesButton
        }
    }

    private var filesButton: some View {
        Button { showImporter = true } label: {
            Label(L("stage1.importFiles"), systemImage: "folder")
        }
    }

    // MARK: Library

    @ViewBuilder private var librarySections: some View {
        if scanner.access == .denied {
            Section {
                Text(L("stage1.denied.message"))
                Button(L("stage1.denied.openSettings")) {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                filesButton
            }
        } else if scanner.isScanning || !scanner.hasScanned {
            Section { HStack { ProgressView(); Text(L("stage1.loading")).padding(.leading, 8) } }
        } else {
            switch scanner.state {
            case .empty:
                Section {
                    Text(L("stage1.empty"))
                    filesButton
                }
            case .noneUsableInCloud:
                Section {
                    Text(L("stage1.cloud", scanner.cloudCount))
                    filesButton
                }
            case .allProtected:
                Section {
                    Text(L("stage1.protected"))
                    filesButton
                }
            case .mixed:
                mixedSections
            }
        }
        Section {
            Button(L("stage1.back")) { showLibrary = false }
        }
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
        Section {
            Text(L("stage1.mixed", scanner.total, scanner.usableCount))
            Picker(L("stage1.sort"), selection: $sort) {
                Text(L("stage1.sort.recent")).tag(SortOrder.recent)
                Text(L("stage1.sort.title")).tag(SortOrder.title)
            }
            Toggle(L("stage1.usableOnly"), isOn: $usableOnly)
            TextField(L("stage1.search"), text: $query)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
        Section {
            ForEach(visibleTracks) { track in
                Button {
                    Task { await model.openLibrary(track: track) }
                } label: {
                    VStack(alignment: .leading) {
                        Text(track.title).foregroundStyle(.primary)
                        Text(track.bucket == .usable ? track.artist : L("stage1.unavailable"))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                .disabled(track.bucket != .usable)
            }
        }
        Section { filesButton }
    }

    // MARK: Footer

    @ViewBuilder private var lastMadeFooter: some View {
        if let last = model.lastMade, last.fileURL != nil {
            HStack {
                Text(L("stage1.lastMade", last.name)).font(.footnote).lineLimit(1)
                Spacer()
                Button {
                    model.reshareLast(anchor: shareAnchor)
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .background(ShareAnchorView(anchor: shareAnchor))
                }
                .accessibilityLabel(L("stage1.reshare"))
            }
            .padding(.horizontal).padding(.vertical, 10)
            .background(.bar)
        }
    }
}
