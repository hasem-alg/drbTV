import SwiftUI
import FirebaseCore

@main
struct DrbTVApp: App {
    @AppStorage("drb.hasEnteredApp") private var hasEnteredApp = false
    @AppStorage("drb.language") private var language = "ar"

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
            .environment(\.layoutDirection, language == "ar" ? .rightToLeft : .leftToRight)
            .environment(\.locale, Locale(identifier: language))
            .preferredColorScheme(.light)
        }
    }
}

final class CarPlayState: ObservableObject {
    static let shared = CarPlayState()
    @Published var isConnected = false
}
