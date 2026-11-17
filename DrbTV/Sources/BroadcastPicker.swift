import SwiftUI
import ReplayKit

/// زر النظام لبدء البث (مخفي) - نضغطه برمجياً من أي زر في الواجهة.
final class BroadcastPicker {
    static let shared = BroadcastPicker()

    let pickerView: RPSystemBroadcastPickerView = {
        let view = RPSystemBroadcastPickerView(frame: CGRect(x: 0, y: 0, width: 1, height: 1))
        // اسم الامتداد = اسم التطبيق + .broadcast (يشتغل حتى لو Sideloadly غيّر المعرّف)
        if let appId = Bundle.main.bundleIdentifier {
            view.preferredExtension = appId + ".broadcast"
        }
        view.showsMicrophoneButton = false
        view.alpha = 0.011
        return view
    }()

    func present() {
        for case let button as UIButton in pickerView.subviews {
            button.sendActions(for: .touchUpInside)
            return
        }
    }
}

/// نضيف زر النظام المخفي داخل شجرة الواجهة عشان يشتغل.
struct BroadcastPickerHost: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let container = UIView(frame: CGRect(x: 0, y: 0, width: 1, height: 1))
        container.isUserInteractionEnabled = false
        container.addSubview(BroadcastPicker.shared.pickerView)
        return container
    }
    func updateUIView(_ uiView: UIView, context: Context) {}
}
