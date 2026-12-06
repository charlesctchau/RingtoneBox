import SwiftUI
import UIKit

/// Holds the UIView a SwiftUI button is rendered in, so iPad popovers can anchor to it.
final class ShareAnchor {
    weak var view: UIView?
}

struct ShareAnchorView: UIViewRepresentable {
    let anchor: ShareAnchor

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        anchor.view = view
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) { anchor.view = uiView }
}

enum ShareSheet {
    static let ringtoneActivityType = "com.apple.ToneLibrary.CustomRingtoneAction"

    /// Presents the system share sheet from the top-most view controller.
    @MainActor
    static func present(url: URL, anchor: ShareAnchor?,
                        completion: @escaping @MainActor (String?, Bool) -> Void) {
        guard let scene = UIApplication.shared.connectedScenes.first(where: { $0 is UIWindowScene }) as? UIWindowScene,
              var top = scene.windows.first(where: \.isKeyWindow)?.rootViewController else { return }
        while let presented = top.presentedViewController { top = presented }

        let controller = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        controller.completionWithItemsHandler = { activity, completed, _, _ in
            let raw = activity?.rawValue
            Task { @MainActor in completion(raw, completed) }
        }
        if let popover = controller.popoverPresentationController {
            if let view = anchor?.view {
                popover.sourceView = view
                popover.sourceRect = view.bounds
            } else {
                popover.sourceView = top.view
                popover.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY, width: 0, height: 0)
                popover.permittedArrowDirections = []
            }
        }
        top.present(controller, animated: true)
    }
}
