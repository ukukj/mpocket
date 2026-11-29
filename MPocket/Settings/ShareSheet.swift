import SwiftUI
import UIKit

struct ShareSheet: UIViewControllerRepresentable {
    @Binding var url: URL?
    let onFinish: (_ completed: Bool) -> Void

    final class Coordinator {
        var isPresenting = false
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIViewController(context: Context) -> UIViewController {
        UIViewController()
    }

    func updateUIViewController(_ host: UIViewController, context: Context) {
        let coordinator = context.coordinator
        guard let url, !coordinator.isPresenting else {
            return
        }
        coordinator.isPresenting = true
        let activity = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        // 복사도 completed 로 와서 파일이 폰 밖에 안 나가도 마지막 백업이 오늘로 찍히지 않도록 복사를 뺌
        activity.excludedActivityTypes = [.copyToPasteboard]
        activity.completionWithItemsHandler = { _, completed, _, _ in
            coordinator.isPresenting = false
            self.url = nil
            onFinish(completed)
        }
        host.present(activity, animated: true)
    }
}
