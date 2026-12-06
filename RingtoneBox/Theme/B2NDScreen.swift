import SwiftUI

/// Shared chrome for every stage: aurora background, header and stage pill.
struct B2NDScreen<Content: View>: View {
    @Environment(AppModel.self) private var model
    let stage: Int
    @ViewBuilder let content: Content

    var body: some View {
        ZStack {
            B2NDBackground()
            VStack(spacing: 14) {
                header
                StagePill(active: stage) { target in
                    model.path = target == 1 ? [] : [.moment]
                }
                content
            }
            .padding(.horizontal, 16)
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private var header: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top) {
                titleBlock
                Spacer(minLength: 8)
                OfflineBadge()
            }
            VStack(alignment: .leading, spacing: 8) {
                titleBlock
                OfflineBadge()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 2) {
            Wordmark()
            Text(L("app.subtitle")).font(.footnote).foregroundStyle(.secondary)
        }
    }
}
