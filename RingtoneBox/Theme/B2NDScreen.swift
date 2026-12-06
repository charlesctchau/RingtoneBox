import SwiftUI

/// Shared chrome for every stage: aurora background, header, back button and stage pill.
struct B2NDScreen<Content: View>: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    let stage: Int
    /// Stage the back button returns to; nil on the first stage.
    var backTo: Int?
    /// When set, tapping the already-active pill segment runs this (used by the Stage 1 song list).
    var onActiveTap: (() -> Void)?
    /// Song shown to the right of the back button (Stage 2).
    var backInfo: (title: String, artist: String)?
    /// Pinned call to action; the heart button beside it opens About. Without it the full support row shows.
    var bottomCTA: AnyView?
    @ViewBuilder let content: Content

    var body: some View {
        ZStack {
            B2NDBackground()
            VStack(spacing: 12) {
                header
                StagePill(active: stage, reached: model.reachedStage, onActiveTap: onActiveTap) { model.go(toStage: $0) }
                if let backTo { backRow(to: backTo) }
                content
            }
            .padding(.horizontal, 16)
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { model.reachedStage = max(model.reachedStage, stage) }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Group {
                if let bottomCTA {
                    HStack(spacing: 10) {
                        bottomCTA.environment(\.b2ndButtonMetrics, .bar)
                        HeartButton()
                    }
                } else {
                    SupportBar()
                }
            }
            .padding(.horizontal, 16).padding(.top, 6).padding(.bottom, 4)
        }
    }

    private func backRow(to target: Int) -> some View {
        HStack(spacing: 10) {
            Button { model.go(toStage: target) } label: {
                PixelLabel(L("stage.pill.\(target)"), icon: .back)
                    .font(.body.weight(.semibold))
                    .lineLimit(1)
                    .fixedSize()
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            if let backInfo {
                VStack(alignment: .leading, spacing: 0) {
                    Text(backInfo.title).font(.headline).lineLimit(1).truncationMode(.middle)
                    if !backInfo.artist.isEmpty {
                        Text(backInfo.artist).font(.caption).foregroundStyle(.secondary)
                            .lineLimit(1).truncationMode(.middle)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Spacer(minLength: 0)
            }
        }
    }

    /// Wordmark and badge share one row; only accessibility sizes stack them.
    @ViewBuilder private var header: some View {
        if typeSize >= .accessibility1 {
            VStack(alignment: .leading, spacing: 8) {
                titleBlock
                OfflineBadge()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(alignment: .top, spacing: 8) {
                titleBlock
                Spacer(minLength: 0)
                OfflineBadge()
            }
            .padding(.top, 8)
        }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 2) {
            Wordmark()
            Text(L("app.subtitle")).font(.caption).foregroundStyle(.secondary)
                .lineLimit(2).fixedSize(horizontal: false, vertical: true)
        }
        .layoutPriority(1)
    }
}
