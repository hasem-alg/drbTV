import SwiftUI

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
    @State private var showNotConnected = false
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

                        Text("TV drb")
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

                DRBRoadSign(isArabic: isArabic)
                    .position(x: geometry.size.width * 0.76, y: geometry.size.height * 0.71)
                    .allowsHitTesting(false)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .background(.black)
        }
        .preferredColorScheme(.light)
        .sheet(item: $authMode) { mode in
            AuthFormView(mode: mode, isArabic: isArabic) {
                showNotConnected = true
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .alert(isArabic ? "تعذر الاتصال" : "Connection unavailable", isPresented: $showNotConnected) {
            Button(isArabic ? "حسنًا" : "OK", role: .cancel) {}
        } message: {
            Text(isArabic ? "يمكنك المتابعة كضيف حاليًا." : "You can continue as a guest for now.")
        }
    }
}

private struct DRBRoadSign: View {
    let isArabic: Bool

    private var destinations: [String] {
        isArabic
            ? ["الرياض 100 كم", "الدمام 500 كم", "جدة 1050 كم"]
            : ["Riyadh 100 km", "Dammam 500 km", "Jeddah 1050 km"]
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 1) {
                ForEach(destinations, id: \.self) { destination in
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 10, weight: .heavy))
                            .frame(width: 10)
                        Text(destination)
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                    .environment(\.layoutDirection, .leftToRight)
                    .foregroundStyle(.white)
                    .frame(height: 15)
                    .overlay(alignment: .bottom) {
                        if destination != destinations.last {
                            Rectangle()
                                .fill(.white.opacity(0.75))
                                .frame(height: 0.5)
                        }
                    }
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .frame(width: 116)
            .background(Color(red: 0.04, green: 0.31, blue: 0.17))
            .overlay(
                RoundedRectangle(cornerRadius: 3)
                    .stroke(.white.opacity(0.92), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 3))

            HStack(spacing: 38) {
                Rectangle().fill(Color.gray.opacity(0.95)).frame(width: 2, height: 14)
                Rectangle().fill(Color.gray.opacity(0.95)).frame(width: 2, height: 14)
            }
            .frame(width: 88)
        }
        .shadow(color: .black.opacity(0.28), radius: 2, y: 1)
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

    private var title: String {
        isArabic
            ? (mode == .signUp ? "إنشاء حساب" : "تسجيل الدخول")
            : (mode == .signUp ? "Create account" : "Log in")
    }

    private var isValid: Bool {
        (mode == .login || !name.trimmingCharacters(in: .whitespaces).isEmpty)
            && email.contains("@")
            && password.count >= 6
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
                    Text(isArabic ? "أدخل بياناتك للمتابعة." : "Enter your details to continue.")
                }

                Section {
                    Button(title, action: onSubmit)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .disabled(!isValid)
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(isArabic ? "إغلاق" : "Close") { dismiss() }
                }
            }
        }
    }
}
