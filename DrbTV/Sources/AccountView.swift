import SwiftUI
import FirebaseAuth

struct AccountView: View {
    @Binding var hasEnteredApp: Bool
    @ObservedObject private var sub = SubscriptionManager.shared
    @AppStorage("drb.language") private var language = "ar"
    @Environment(\.scenePhase) private var scenePhase
    @State private var verificationMessage: String?
    @State private var showPaywall = false
    @State private var showUnlock = false
    @State private var showSignOutError = false
    @State private var code = ""
    @State private var taps = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(Color.drbAccent)
                        .onTapGesture {
                            taps += 1
                            if taps >= 7 { taps = 0; showUnlock = true }
                        }
                    Text(L10n.t("Account")).font(.title3.bold())
                    VStack(alignment: .leading, spacing: 14) {
                        Label(statusText, systemImage: sub.isPro ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(sub.isPro ? Color.green : Color.orange)
                        if let email = Auth.auth().currentUser?.email {
                            Text(email).font(.footnote).textSelection(.enabled)
                            if !sub.isOwnerAccount && Auth.auth().currentUser?.isEmailVerified == false {
                                Button(L10n.t("Verify email")) {
                                    Task { await sendVerification() }
                                }
                            }
                            if let verificationMessage {
                                Text(verificationMessage).font(.footnote)
                            }
                        }
                        if !sub.isPro {
                            Button { showPaywall = true } label: {
                                Text(L10n.t("View plans"))
                                    .frame(maxWidth: .infinity).padding()
                                    .foregroundStyle(.white)
                                    .background(Color.drbAccent)
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                            }
                        }
                        Button(L10n.t("Restore purchases")) {
                            Task { await sub.restorePurchases() }
                        }
                        Divider()
                        LanguageMenu()
                        Divider()
                        Button {
                            signOut()
                        } label: {
                            Label(L10n.t("Log out"), systemImage: "rectangle.portrait.and.arrow.right")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.borderless)
                        .foregroundStyle(.red)
                        .accessibilityIdentifier("signOutButton")
                    }
                    .padding()
                    .background(Color.drbCard)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                }
                .padding()
            }
            .background(Color.clear)
            .navigationTitle(L10n.t("Account"))
            .toolbarBackground(.hidden, for: .navigationBar)
            .task { await sub.refreshOwnerAccount() }
            .onChange(of: scenePhase) { phase in
                if phase == .active { Task { await sub.refreshOwnerAccount() } }
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .alert(L10n.t("Owner code"), isPresented: $showUnlock) {
                SecureField(L10n.t("Owner code"), text: $code)
                Button(L10n.t("Unlock")) {
                    _ = sub.unlockForOwner(code: code)
                    code = ""
                }
                Button(L10n.t("Cancel"), role: .cancel) { code = "" }
            }
            .alert(L10n.t("Sign out failed"), isPresented: $showSignOutError) {
                Button(L10n.t("Close"), role: .cancel) {}
            }
        }
    }

    private var statusText: String {
        if sub.isOwnerUnlocked || sub.isOwnerAccount { return L10n.t("Owner access") }
        switch sub.activeProductID {
        case ProductID.monthly: return L10n.t("Monthly subscription")
        case ProductID.yearly: return L10n.t("Yearly subscription")
        default: return L10n.t("Not subscribed")
        }
    }

    @MainActor
    private func sendVerification() async {
        guard let user = Auth.auth().currentUser else { return }
        do {
            Auth.auth().languageCode = language
            try await user.sendEmailVerification()
            verificationMessage = L10n.t("Verification email sent")
        } catch {
            verificationMessage = L10n.t("Request failed. Check your details and connection.")
        }
    }

    private func signOut() {
        do {
            if Auth.auth().currentUser != nil { try Auth.auth().signOut() }
            hasEnteredApp = false
        } catch {
            showSignOutError = true
        }
    }
}
