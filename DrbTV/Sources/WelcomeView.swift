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
                            .init(color: .black.opacity(0.02), location: 0),
                            .init(color: .black.opacity(0.04), location: 0.52),
                            .init(color: .black.opacity(0.34), location: 0.74),
                            .init(color: .black.opacity(0.76), location: 1)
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
                        Button(isArabic ? "English" : "��㩠�") {
                            language = isArabic ? "en" : "ar"
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.black.opacity(0.28))
                        .clipShape(Capsule())

                        Spacer()
                    }
                    .padding(.horizontal, 28)
                    .padding(.top, 18)

                    Spacer()

                    VStack(spacing: 18) {
                        Text(isArabic ? "��� ���� ���� ��� ���� ���" : "Mirror your phone screen on your car display")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.8)

                        Button { authMode = .signUp } label: {
                            Text(isArabic ? "�묟� ����" : "Create account")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 54)
                                .background(Color(red: 0.35, green: 0.22, blue: 0.96))
                                .clipShape(RoundedRectangle(cornerRadius: 13))
                        }

                        Button { authMode = .login } label: {
                            Text(isArabic ? "����� �駦��" : "Log in")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 54)
                                .background(Color.black.opacity(0.28))
                                .clipShape(RoundedRectangle(cornerRadius: 13))
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: 13)
                                .stroke(.white.opacity(0.85), lineWidth: 1)
                        )

                        Button(isArabic ? "ꢟ�� ����" : "Continue as guest") {
                            hasEnteredApp = true
                        }
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.95))
                    }
                    .padding(.horizontal, 28)
                    .padding(.bottom, max(geometry.safeAreaInsets.bottom, 20) + 18)
                }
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
        .alert(isArabic ? "�㨩 �韢���" : "Connection unavailable", isPresented: $showNotConnected) {
            Button(isArabic ? "����" : "OK", role: .cancel) {}
        } message: {
            Text(isArabic ? "����� ��ꢟ�� ���� �����." : "You can continue as a guest for now.")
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

    private var title: String {
        isArabic
            ? (mode == .signUp ? "�묟� ����" : "����� �駦��")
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
                        TextField(isArabic ? "�韫�" : "Name", text: $name)
                            .textContentType(.name)
                    }
                    TextField(isArabic ? "�頩� ���袩���" : "Email", text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField(isArabic ? "��� �����" : "Password", text: $password)
                        .textContentType(mode == .login ? .password : .newPassword)
                } footer: {
                    Text(isArabic ? "���� ��럢� ��ꢟ��." : "Enter your details to continue.")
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
                    Button(isArabic ? "����" : "Close") { dismiss() }
                }
            }
        }
    }
}


