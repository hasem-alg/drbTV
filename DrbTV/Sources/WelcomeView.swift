import SwiftUI
import FirebaseAuth

private enum AuthPalette {
    static let teal = Color(red: 0.03, green: 0.30, blue: 0.31)
    static let sand = Color(red: 0.91, green: 0.72, blue: 0.46)
    static let cream = Color(red: 0.99, green: 0.96, blue: 0.91)
    static let ink = Color(red: 0.08, green: 0.22, blue: 0.23)
}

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
                        .background(AuthPalette.teal.opacity(0.85), in: Capsule())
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
                        .foregroundStyle(AuthPalette.ink)
                        .background(AuthPalette.sand, in: Capsule())
                }
                Button { authMode = .login } label: {
                    Text(L10n.t("Log in")).font(.headline)
                        .frame(maxWidth: .infinity).padding()
                        .foregroundStyle(.white)
                        .background(AuthPalette.teal, in: Capsule())
                        .overlay(Capsule().stroke(AuthPalette.cream.opacity(0.7), lineWidth: 1))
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
        .fullScreenCover(item: $authMode) { mode in
            AuthFormView(mode: mode) {
                authMode = nil
                hasEnteredApp = true
            }
        }
    }
}

private enum AuthMode: String, Identifiable {
    case signUp, login
    var id: String { rawValue }
}

private struct AuthFormView: View {
    @State private var mode: AuthMode
    let onSubmit: () -> Void
    @Environment(\.dismiss) private var dismiss
    @AppStorage("drb.language") private var language = "ar"
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var busy = false
    @State private var message: String?
    @FocusState private var focus: Field?

    private enum Field { case name, email, password }

    init(mode: AuthMode, onSubmit: @escaping () -> Void) {
        _mode = State(initialValue: mode)
        self.onSubmit = onSubmit
    }

    private var title: String { L10n.t(mode == .signUp ? "Create account" : "Log in") }
    private var cleanEmail: String { email.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var valid: Bool {
        (mode == .login || !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && cleanEmail.contains("@") && password.count >= 6
    }

    private let ink = AuthPalette.ink
    private let paper = AuthPalette.cream

    var body: some View {
        ZStack {
            DRBWelcomeBackground()
            Color.black.opacity(0.22).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        Button { dismiss() } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 15, weight: .semibold))
                                .frame(width: 42, height: 42)
                                .background(AuthPalette.teal.opacity(0.85), in: Circle())
                        }
                        .accessibilityLabel(L10n.t("Close"))
                        .disabled(busy)
                        Spacer()
                        LanguageMenu()
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(AuthPalette.teal.opacity(0.85), in: Capsule())
                    }
                    .foregroundStyle(.white)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("drb carply")
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                        Text(L10n.t(mode == .login ? "Welcome back" : "Create your account"))
                            .font(.system(size: 27, weight: .bold))
                    }
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.35), radius: 5, y: 2)
                    .padding(.top, 30)

                    VStack(alignment: .leading, spacing: 16) {
                        if mode == .signUp {
                            input(L10n.t("Name"), icon: "person", focused: focus == .name) {
                                TextField("", text: $name)
                                    .textContentType(.name)
                                    .focused($focus, equals: .name)
                                    .submitLabel(.next)
                                    .onSubmit { focus = .email }
                            }
                        }
                        input(L10n.t("Email"), icon: "envelope", focused: focus == .email) {
                            TextField("", text: $email)
                                .textContentType(.emailAddress)
                                .keyboardType(.emailAddress)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .focused($focus, equals: .email)
                                .submitLabel(.next)
                                .onSubmit { focus = .password }
                        }
                        input(L10n.t("Password"), icon: "lock", focused: focus == .password) {
                            Group {
                                if showPassword {
                                    TextField("", text: $password)
                                } else {
                                    SecureField("", text: $password)
                                }
                            }
                            .textContentType(mode == .login ? .password : .newPassword)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .focused($focus, equals: .password)
                            .submitLabel(.go)
                            .onSubmit { submit() }
                            Button {
                                showPassword.toggle()
                            } label: {
                                Image(systemName: showPassword ? "eye.slash" : "eye")
                                    .frame(width: 32, height: 36)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(L10n.t(showPassword ? "Hide password" : "Show password"))
                        }
                        if mode == .signUp {
                            Text(L10n.t("Password must have at least 6 characters"))
                                .font(.footnote).foregroundStyle(ink.opacity(0.75))
                        }
                        if mode == .login {
                            Button(L10n.t("Forgot password?")) { resetPassword() }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(ink)
                                .disabled(cleanEmail.isEmpty || busy)
                        }
                        Button { submit() } label: {
                            HStack {
                                Spacer()
                                if busy {
                                    ProgressView().tint(.white)
                                } else {
                                    Text(title).font(.headline)
                                }
                                Spacer()
                            }
                            .frame(minHeight: 52)
                            .foregroundStyle(mode == .signUp ? ink : .white)
                            .background((mode == .signUp ? AuthPalette.sand : AuthPalette.teal).opacity(valid ? 1 : 0.76),
                                        in: RoundedRectangle(cornerRadius: 16))
                        }
                        .disabled(!valid || busy)

                        if let message {
                            Text(message)
                                .font(.footnote)
                                .foregroundStyle(ink)
                                .accessibilityAddTraits(.updatesFrequently)
                        }
                        Divider()
                        Button {
                            mode = mode == .login ? .signUp : .login
                            password = ""
                            showPassword = false
                            message = nil
                            focus = nil
                        } label: {
                            Text(L10n.t(mode == .login ? "Create account" : "Log in"))
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                        }
                        .foregroundStyle(ink)
                        .disabled(busy)
                    }
                    .padding(22)
                    .background(paper, in: RoundedRectangle(cornerRadius: 28))
                    .shadow(color: .black.opacity(0.18), radius: 18, y: 8)
                }
                .padding(.horizontal, 22)
                .padding(.top, 8)
                .padding(.bottom, 24)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .preferredColorScheme(.light)
        .environment(\.layoutDirection, language == "ar" ? .rightToLeft : .leftToRight)
    }

    private func input<Content: View>(_ label: String, icon: String, focused: Bool,
                                      @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(label).font(.subheadline.weight(.semibold)).foregroundStyle(ink)
            HStack(spacing: 10) {
                Image(systemName: icon).foregroundStyle(ink.opacity(0.7))
                content()
                    .foregroundStyle(ink)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 50)
            .background(.white, in: RoundedRectangle(cornerRadius: 14))
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .stroke(focused ? AuthPalette.teal : AuthPalette.sand.opacity(0.65), lineWidth: focused ? 1.5 : 1)
                    .allowsHitTesting(false)
            }
            .accessibilityElement(children: .contain)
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
