import SwiftUI

/// Shared chrome for every stage: aurora background, header, back button and stage pill.
struct B2NDScreen<Content: View>: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var showAbout = false
    let stage: Int
    /// Stage the back button returns to; nil on the first stage.
    var backTo: Int?
    @ViewBuilder let content: Content

    var body: some View {
        ZStack {
            B2NDBackground()
            VStack(spacing: 12) {
                header
                StagePill(active: stage, reached: model.reachedStage) { model.go(toStage: $0) }
                if let backTo { backButton(to: backTo) }
                content
            }
            .padding(.horizontal, 16)
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { model.reachedStage = max(model.reachedStage, stage) }
        .sheet(isPresented: $showAbout) { SupportView() }
    }

    private func backButton(to target: Int) -> some View {
        Button { model.go(toStage: target) } label: {
            Label(L("stage.pill.\(target)"), systemImage: "chevron.left")
                .font(.body.weight(.semibold))
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Wordmark and badge share one row; only accessibility sizes stack them.
    @ViewBuilder private var header: some View {
        if typeSize >= .accessibility1 {
            VStack(alignment: .leading, spacing: 8) {
                titleBlock
                HStack { OfflineBadge(); aboutButton }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(alignment: .top, spacing: 8) {
                titleBlock
                Spacer(minLength: 0)
                OfflineBadge()
                aboutButton
            }
            .padding(.top, 8)
        }
    }

    private var aboutButton: some View {
        Button { showAbout = true } label: {
            Image(systemName: "info.circle")
                .font(.title3)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(L("about.open"))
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
