import SwiftUI
import FirebaseAuth

struct DRBWelcomeBackground: View {
    var body: some View {
        GeometryReader { geometry in
            Image("Background").resizable().scaledToFill()
                .frame(width: geometry.size.width, height: geometry.size.height)
                .clipped()
                .overlay {
                    LinearGradient(colors: [.clear, .black.opacity(0.36)],
                                   startPoint: .center, endPoint: .bottom)
                }
        }.ignoresSafeArea()
    }
}

struct WelcomeView: View {
    @Binding var hasEnteredApp: Bool
    @AppStorage("drb.language") private var language = "ar"
    @State private var authMode: AuthMode?

    var body: some View {
        ZStack {
            DRBWelcomeBackground()
            VStack(spacing: 16) {
                HStack {
                    LanguageMenu()
                        .padding(10)
                        .background(.black.opacity(0.4), in: Capsule())
                    Spacer()
                    Text("drb carply").font(.system(size: 30, weight: .bold, design: .rounded))
                }
                Spacer(minLength: 20)
                Text(L10n.t("Mirror your phone screen on your car display"))
                    .font(.title2.bold()).multilineTextAlignment(.center)
                    .padding(.bottom, 8)
                Button { authMode = .signUp } label: {
                    Text(L10n.t("Create account")).font(.headline)
                        .frame(maxWidth: .infinity).padding()
                        .background(Color(red: 0.39, green: 0.14, blue: 0.97), in: Capsule())
                }
                Button { authMode = .login } label: {
                    Text(L10n.t("Log in")).font(.headline)
                        .frame(maxWidth: .infinity).padding()
                        .background(.black.opacity(0.35), in: Capsule())
                        .overlay(Capsule().stroke(.white.opacity(0.8)))
                }
                Button(L10n.t("Continue as guest")) {
                    hasEnteredApp = true
                }.font(.headline).padding(.vertical, 10)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 26)
            .padding(.top, 8)
            .padding(.bottom, 12)
        }
        .sheet(item: $authMode) { mode in
            AuthFormView(mode: mode) {
                authMode = nil
                hasEnteredApp = true
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }
}

private enum AuthMode: String, Identifiable {
    case signUp, login
    var id: String { rawValue }
}

private struct AuthFormView: View {
    let mode: AuthMode
    let onSubmit: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var busy = false
    @State private var message: String?

    private var title: String { L10n.t(mode == .signUp ? "Create account" : "Log in") }
    private var cleanEmail: String { email.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var valid: Bool {
        (mode == .login || !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && cleanEmail.contains("@") && password.count >= 6
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if mode == .signUp {
                        TextField(L10n.t("Name"), text: $name).textContentType(.name)
                    }
                    TextField(L10n.t("Email"), text: $email)
                        .textContentType(.emailAddress).keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                    SecureField(L10n.t("Password"), text: $password)
                        .textContentType(mode == .login ? .password : .newPassword)
                } footer: {
                    Text(L10n.t("Password must have at least 6 characters"))
                }
                Section {
                    Button { submit() } label: {
                        HStack {
                            Spacer()
                            if busy { ProgressView() } else { Text(title) }
                            Spacer()
                        }
                    }.disabled(!valid || busy)
                    if mode == .login {
                        Button(L10n.t("Forgot password?")) { resetPassword() }
                            .disabled(cleanEmail.isEmpty || busy)
                    }
                }
                if let message { Section { Text(message).font(.footnote) } }
            }
            .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(L10n.t("Close")) { dismiss() }.disabled(busy)
                }
            }
        }
    }

    private func submit() {
        guard valid, !busy else { return }
        busy = true
        message = nil
        Task { @MainActor in
            defer { busy = false }
            do {
                if mode == .signUp {
                    let result = try await Auth.auth().createUser(withEmail: cleanEmail, password: password)
                    let change = result.user.createProfileChangeRequest()
                    change.displayName = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    try? await change.commitChanges()
                } else {
                    _ = try await Auth.auth().signIn(withEmail: cleanEmail, password: password)
                }
                password = ""
                onSubmit()
            } catch {
                message = L10n.t("Request failed. Check your details and connection.")
            }
        }
    }

    private func resetPassword() {
        guard !cleanEmail.isEmpty, !busy else { return }
        busy = true
        message = nil
        Task { @MainActor in
            defer { busy = false }
            do {
                try await Auth.auth().sendPasswordReset(withEmail: cleanEmail)
                message = L10n.t("If registered, you will receive a reset link.")
            } catch {
                message = L10n.t("Request failed. Check your details and connection.")
            }
        }
    }
}
