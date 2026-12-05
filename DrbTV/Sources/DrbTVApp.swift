import SwiftUI

@main
struct DrbTVApp: App {
    init() {
        MirrorReceiver.shared.start()
        _ = SubscriptionManager.shared
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "ar"))
                .preferredColorScheme(.dark)
        }
    }
}

/// حالة اتصال CarPlay (تتحدث من CarPlaySceneDelegate).
final class CarPlayState: ObservableObject {
    static let shared = CarPlayState()
    @Published var isConnected = false
}
