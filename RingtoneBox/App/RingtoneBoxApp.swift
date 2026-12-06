import SwiftUI

@main
struct RingtoneBoxApp: App {
    @State private var model = AppModel()
    @State private var scanner = LibraryScanner()
    @Environment(\.scenePhase) private var scenePhase
    @State private var showSplash = Demo.screen == nil
    @State private var splashTitleDone = false

    var body: some Scene {
        WindowGroup {
            ZStack {
                RootView()
                    .environment(model)
                    .environment(scanner)
                if showSplash {
                    SplashView(onTitleFinished: { splashTitleDone = true })
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
            .preferredColorScheme(.light)
            .task {
                #if DEBUG
                await Demo.apply(model: model)
                #endif
                guard showSplash else { return }
                try? await Task.sleep(nanoseconds: 1_600_000_000)
                // Never fade before every title letter is visible.
                while !splashTitleDone { try? await Task.sleep(nanoseconds: 50_000_000) }
                withAnimation(.easeOut(duration: 0.4)) { showSplash = false }
            }
            .onOpenURL { url in
                // Inbound "Open In" / Share Sheet intake (e.g. from Voice Memos).
                Task { await model.openFile(url: url) }
            }
            .onChange(of: scenePhase) { _, phase in
                model.scenePhaseChanged(phase)
            }
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        NavigationStack(path: $model.path) {
            Stage1PickView()
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .moment: Stage2MomentView()
                    case .nameCheck: NameCheckView()
                    case .install: Stage3InstallView()
                    }
                }
        }
        .overlay {
            if model.isLoadingSource {
                ProgressView().controlSize(.large).padding(24)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .tint(Palette.orange)
        .trackSuccess(model.successToken, blocked: model.showCheckIn)
        .foregroundStyle(Palette.ink)
        .alert(L("error.title"), isPresented: Binding(get: { model.errorMessage != nil },
                                                      set: { if !$0 { model.errorMessage = nil } })) {
            Button(L("common.ok"), role: .cancel) {}
        } message: {
            Text(model.errorMessage ?? "")
        }
        .sheet(isPresented: $model.showCheckIn) {
            CheckInView()
        }
    }
}

// With the navigation bar hidden, UIKit disables the swipe-back gesture; re-enable it.
extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        viewControllers.count > 1
    }
}
