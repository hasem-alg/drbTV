import SwiftUI

struct DRBWelcomeBackground: View {
    var body: some View {
        GeometryReader { geometry in
            Image("WelcomeRoad")
                .resizable()
                .scaledToFill()
                .frame(width: geometry.size.width, height: geometry.size.height)
                .clipped()
                .overlay {
                    LinearGradient(
                        stops: [
                            .init(color: .black.opacity(0.08), location: 0),
                            .init(color: .black.opacity(0.05), location: 0.48),
                            .init(color: .black.opacity(0.48), location: 0.72),
                            .init(color: .black.opacity(0.96), location: 1)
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
    @AppStorage("drb.hasEnteredApp") private var hasEnteredApp = false
    @State private var authMode: AuthMode?
    @State private var showNotConnected = false

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .bottom) {
                DRBWelcomeBackground()

                VStack(spacing: 0) {
                    HStack {
                        Text("drb")
                            .font(.system(size: 30, weight: .black, design: .rounded))
                        Text("TV")
                            .font(.system(size: 30, weight: .light, design: .rounded))
                        Spacer()
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 28)
                    .padding(.top, 18)

                    Spacer()

                    VStack(spacing: 18) {
                        Text("شاهد بطريقتك")
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)

                        Button {
                            authMode = .signUp
                        } label: {
                            Text("إنشاء حساب")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 54)
                                .background(Color(red: 0.35, green: 0.22, blue: 0.96))
                                .clipShape(RoundedRectangle(cornerRadius: 13))
                        }

                        Button {
                            authMode = .login
                        } label: {
                            Text("تسجيل الدخول")
                                .font(.headline)
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity)
                                .frame(height: 54)
                                .background(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 13))
                        }

                        Button("متابعة كضيف") {
                            hasEnteredApp = true
                        }
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.82))
                        .padding(.top, 2)
                    }
                    .padding(.horizontal, 28)
                    .padding(.bottom, max(geometry.safeAreaInsets.bottom, 20) + 18)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .background(.black)
        }
        .preferredColorScheme(.dark)
        .sheet(item: $authMode) { mode in
            AuthFormView(mode: mode) {
                showNotConnected = true
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .alert("تسجيل الدخول غير مفعّل بعد", isPresented: $showNotConnected) {
            Button("حسنًا", role: .cancel) { }
        } message: {
            Text("واجهة الحساب جاهزة. يلزم ربط خدمة حسابات قبل تفعيل إنشاء الحساب وتسجيل الدخول.")
        }
    }
}

private enum AuthMode: String, Identifiable {
    case signUp
    case login

    var id: String { rawValue }
    var title: String { self == .signUp ? "إنشاء حساب" : "تسجيل الدخول" }
}

private struct AuthFormView: View {
    let mode: AuthMode
    let onSubmit: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""

    private var isValid: Bool {
        let hasName = mode == .login || !name.trimmingCharacters(in: .whitespaces).isEmpty
        return hasName && email.contains("@") && password.count >= 6
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if mode == .signUp {
                        TextField("الاسم", text: $name)
                            .textContentType(.name)
                            .textInputAutocapitalization(.words)
                    }
                    TextField("البريد الإلكتروني", text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("كلمة المرور", text: $password)
                        .textContentType(mode == .login ? .password : .newPassword)
                } footer: {
                    Text("واجهة تجريبية. تسجيل الحسابات يحتاج ربط خدمة آمنة.")
                }

                Section {
                    Button(mode.title, action: onSubmit)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .disabled(!isValid)
                }
            }
            .navigationTitle(mode.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("إغلاق") { dismiss() }
                }
            }
        }
    }
}
