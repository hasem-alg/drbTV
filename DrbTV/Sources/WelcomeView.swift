import SwiftUI
import FirebaseAuth

struct DRBWelcomeBackground: View {
    var body: some View {
        GeometryReader { geometry in
            Image("Background")
                .resizable()
                .scaledToFill()
                .frame(width: geometry.size.width, height: geometry.size.height)
                .clipped()
                .overlay {
                    LinearGradient(
                        stops: [
                            .init(color: .black.opacity(0.00), location: 0.58),
                            .init(color: .black.opacity(0.08), location: 0.76),
                            .init(color: .black.opacity(0.36), location: 1.0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
        }
        .ignoresSafeArea()
    }
}

struct WelcomeView: View {
    @Binding var hasEnteredApp: Bool
    @AppStorage("drb.language") private var language = "ar"
    @State private var authMode: AuthMode?
    private var isArabic: Bool { language == "ar" }

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .bottom) {
                DRBWelcomeBackground()

                VStack(spacing: 0) {
                    HStack {
                        Button(isArabic ? "English" : "العربية") {
                            language = isArabic ? "en" : "ar"
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.95))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.black.opacity(0.18))
                        .clipShape(Capsule())
                        .accessibilityLabel(isArabic ? "Switch to English" : "التبديل إلى العربية")

                        Spacer()

                        Text("drb carply")
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .shadow(color: .black.opacity(0.18), radius: 2, y: 1)
                    }
                    .environment(\.layoutDirection, .leftToRight)
                    .padding(.horizontal, 24)
                    .padding(.top, max(geometry.safeAreaInsets.top, 12) + 4)

                    Spacer(minLength: 24)

                    VStack(spacing: 0) {
                        Text(isArabic ? "اعرض شاشة جوالك على شاشة سيارتك" : "Mirror your phone screen on your car display")
                            .font(.system(size: 25, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .lineLimit(1)
                            .minimumScaleFactor(0.68)
                            .shadow(color: .black.opacity(0.26), radius: 3, y: 1)
                            .padding(.bottom, 24)

                        Button { authMode = .signUp } label: {
                            Text(isArabic ? "إنشاء حساب" : "Create account")
                                .font(.system(size: 20, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 58)
                                .background(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 0.43, green: 0.10, blue: 0.96),
                                            Color(red: 0.34, green: 0.16, blue: 0.98)
                                        ],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .clipShape(Capsule())
                        }
                        .padding(.bottom, 14)

                        Button { authMode = .login } label: {
                            Text(isArabic ? "تسجيل الدخول" : "Log in")
                                .font(.system(size: 20, weight: .medium, design: .rounded))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(Color.black.opacity(0.24))
                                .clipShape(Capsule())
                        }
                        .overlay(Capsule().stroke(.white.opacity(0.88), lineWidth: 1.2))
                        .padding(.bottom, 14)

                        Button(isArabic ? "متابعة كضيف" : "Continue as guest") {
                            hasEnteredApp = true
                        }
                        .font(.system(size: 19, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.96))
                        .shadow(color: .black.opacity(0.25), radius: 3, y: 1)
                        .frame(height: 38)
                    }
                    .padding(.horizontal, 36)
                    .padding(.bottom, max(geometry.safeAreaInsets.bottom, 18) + 14)
                    .offset(y: geometry.size.height * 0.025)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .background(.black)
        }
        .preferredColorScheme(.light)
        .sheet(item: $authMode) { mode in
            AuthFormView(mode: mode, isArabic: isArabic) {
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
    let isArabic: Bool
    let onSubmit: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var busy = false
    @State private var message: String?

    private var title: String {
        isArabic ? (mode == .signUp ? "إنشاء حساب" : "تسجيل الدخول")
                 : (mode == .signUp ? "Create account" : "Log in")
    }

    private var cleanEmail: String {
        email.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isValid: Bool {
        (mode == .login || !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && cleanEmail.contains("@") && password.count >= 6
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if mode == .signUp {
                        TextField(isArabic ? "الاسم" : "Name", text: $name)
                            .textContentType(.name)
                    }
                    TextField(isArabic ? "البريد الإلكتروني" : "Email", text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField(isArabic ? "كلمة المرور" : "Password", text: $password)
                        .textContentType(mode == .login ? .password : .newPassword)
                } footer: {
                    Text(isArabic ? "كلمة المرور 6 أحرف على الأقل." : "Use at least 6 characters for your password.")
                }
                Section {
                    Button { submit() } label: {
                        HStack {
                            Spacer()
                            if busy { ProgressView() } else { Text(title) }
                            Spacer()
                        }
                    }
                    .disabled(!isValid || busy)
                    if mode == .login {
                        Button(isArabic ? "نسيت كلمة المرور؟" : "Forgot password?") { resetPassword() }
                            .disabled(cleanEmail.isEmpty || busy)
                    }
                }
                if let message = message {
                    Section { Text(message).font(.footnote) }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(isArabic ? "إغلاق" : "Close") { dismiss() }
                        .disabled(busy)
                }
            }
        }
    }

    private func submit() {
        guard isValid, !busy else { return }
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
                message = isArabic ? "تعذر إكمال العملية. تحقق من البريد وكلمة المرور والاتصال."
                                   : "Could not complete the request. Check your email, password and connection."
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
                message = isArabic ? "إذا كان البريد مسجلاً فستصلك رسالة إعادة التعيين."
                                   : "If this email is registered, you will receive a reset link."
            } catch {
                message = isArabic ? "تعذر إرسال الرابط. تحقق من البريد والاتصال."
                                   : "Could not send the link. Check the email and connection."
            }
        }
    }
}
