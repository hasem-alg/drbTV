import SwiftUI
import FirebaseCore
import FirebaseAuth

@main
struct DrbTVApp: App {
    @AppStorage("drb.hasEnteredApp") private var hasEnteredApp = false

    init() {
        FirebaseApp.configure()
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
            .onChange(of: hasEnteredApp) { entered in
                if !entered { try? Auth.auth().signOut() }
            }
        }
    }
}

/// ��� ����� CarPlay (����� �� CarPlaySceneDelegate).
final class CarPlayState: ObservableObject {
    static let shared = CarPlayState()
    @Published var isConnected = false
}

