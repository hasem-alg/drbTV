import SwiftUI

@main
struct DrbTVApp: App {
    @AppStorage("drb.hasEnteredApp") private var hasEnteredApp = false

    init() {
        MirrorReceiver.shared.start()
        _ = SubscriptionManager.shared
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if hasEnteredApp {
                    RootView(hasEnteredApp: $hasEnteredApp)
                } else {
                    WelcomeView(hasEnteredApp: $hasEnteredApp)
                }
            }
            .environment(\.layoutDirection, .rightToLeft)
            .environment(\.locale, Locale(identifier: "ar"))
            .preferredColorScheme(.light)
        }
    }
}

/// ��� ����� CarPlay (����� �� CarPlaySceneDelegate).
final class CarPlayState: ObservableObject {
    static let shared = CarPlayState()
    @Published var isConnected = false
}

