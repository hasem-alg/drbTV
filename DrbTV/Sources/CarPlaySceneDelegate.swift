import CarPlay
import UIKit
import Combine

/// واجهة CarPlay: نافذة "خريطة" نرسم فيها شاشة الجوال.
/// تحتاج صلاحية com.apple.developer.carplay-maps من أبل حتى تظهر في السيارة.
final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {

    private var interfaceController: CPInterfaceController?
    private var carWindow: CPWindow?

    func templateApplicationScene(_ templateApplicationScene: CPTemplateApplicationScene,
                                  didConnect interfaceController: CPInterfaceController,
                                  to window: CPWindow) {
        self.interfaceController = interfaceController
        self.carWindow = window
        window.rootViewController = CarMirrorViewController()

        let mapTemplate = CPMapTemplate()
        mapTemplate.automaticallyHidesNavigationBar = true
        interfaceController.setRootTemplate(mapTemplate, animated: false, completion: nil)

        DispatchQueue.main.async { CarPlayState.shared.isConnected = true }
    }

    func templateApplicationScene(_ templateApplicationScene: CPTemplateApplicationScene,
                                  didDisconnect interfaceController: CPInterfaceController,
                                  from window: CPWindow) {
        self.interfaceController = nil
        self.carWindow = nil
        DispatchQueue.main.async { CarPlayState.shared.isConnected = false }
    }
}

/// يعرض آخر إطار مستلم على شاشة السيارة.
final class CarMirrorViewController: UIViewController {
    private let imageView = UIImageView()
    private let hintLabel = UILabel()
    private var cancellables = Set<AnyCancellable>()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        imageView.contentMode = .scaleAspectFit
        imageView.frame = view.bounds
        imageView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(imageView)

        hintLabel.text = "افتح درب في الجوال واضغط «انعكاس iPhone»"
        hintLabel.textColor = .lightGray
        hintLabel.textAlignment = .center
        hintLabel.numberOfLines = 0
        hintLabel.font = .systemFont(ofSize: 20, weight: .medium)
        hintLabel.frame = view.bounds.insetBy(dx: 24, dy: 24)
        hintLabel.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(hintLabel)

        MirrorReceiver.shared.$latestFrame
            .receive(on: DispatchQueue.main)
            .sink { [weak self] image in
                self?.imageView.image = image
                self?.hintLabel.isHidden = image != nil
            }
            .store(in: &cancellables)
    }
}
