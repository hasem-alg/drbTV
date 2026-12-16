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
                            .init(color: .black.opacity(0.04), location: 0),
                            .init(color: .black.opacity(0.06), location: 0.48),
                            .init(color: .black.opacity(0.38), location: 0.72),
                            .init(color: .black.opacity(0.78), location: 1)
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
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 28)
                    .padding(.top, 18)

                    Spacer()

                    VStack(spacing: 18) {
                        Text("��� �����")
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.white)
                            .multilineTextAlignment(.center)

                        Button {
                            authMode = .signUp
                        } label: {
                            Text("�묟� ����")
                                .font(.headline)
                                .foregroundStyle(Color.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 54)
                                .background(Color(red: 0.35, green: 0.22, blue: 0.96))
                                .clipShape(RoundedRectangle(cornerRadius: 13))
                        }

                        Button {
                            authMode = .login
                        } label: {
                            Text("����� �駦��")
                                .font(.headline)
                                .foregroundStyle(Color.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 54)
                                .background(Color.black.opacity(0.28))
                                .clipShape(RoundedRectangle(cornerRadius: 13))
                        }
                        .overlay(RoundedRectangle(cornerRadius: 13).stroke(Color.white.opacity(0.85), lineWidth: 1))

                        Button("ꢟ�� ����") {
                            hasEnteredApp = true
                        }
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color.white.opacity(0.95))
                        .padding(.top, 2)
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
            AuthFormView(mode: mode) {
                showNotConnected = true
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .alert("����� �駦�� �� ���� ��", isPresented: $showNotConnected) {
            Button("����", role: .cancel) { }
        } message: {
            Text("ퟤ� �饫�� ��쪡. ��� ��� ��� ������ �� ����� �묟� �饫�� ������ �駦��.")
        }
    }
}

private enum AuthMode: String, Identifiable {
    case signUp
    case login

    var id: String { rawValue }
    var title: String { self == .signUp ? "�묟� ����" : "����� �駦��" }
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
                        TextField("�韫�", text: $name)
                            .textContentType(.name)
                            .textInputAutocapitalization(.words)
                    }
                    TextField("�頩� ���袩���", text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("��� �����", text: $password)
                        .textContentType(mode == .login ? .password : .newPassword)
                } footer: {
                    Text("ퟤ� �����. ����� �饫���� 異�� ��� ��� ���.")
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
                    Button("����") { dismiss() }
                }
            }
        }
    }
}

