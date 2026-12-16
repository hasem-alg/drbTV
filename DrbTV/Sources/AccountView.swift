import SwiftUI

/// ���� "�����" ? ��� ��� �韬����? ������ �ퟠ� ��� �墥 �����
/// �駟�� 饫�� ����� (������ 㧡 ꩟� ��� ��㟩).
struct AccountView: View {
    @Binding var hasEnteredApp: Bool
    @ObservedObject private var sub = SubscriptionManager.shared
    @State private var tapCount = 0
    @State private var showUnlockSheet = false
    @State private var showPaywall = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 10) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(Color.drbAccent)
                        .onTapGesture {
                            tapCount += 1
                            if tapCount >= 7 {
                                tapCount = 0
                                showUnlockSheet = true
                            }
                        }
                    Text("�����")
                        .font(.title3.bold())
                        .foregroundStyle(Color.drbText)
                }
                .padding(.top, 16)

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: sub.isPro ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(sub.isPro ? .green : .orange)
                        Text(sub.subscriptionStatusText)
                            .foregroundStyle(Color.drbText)
                        Spacer()
                    }
                    .padding()
                    .background(Color.drbCard)
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    if !sub.isPro {
                        Button {
                            showPaywall = true
                        } label: {
                            Text("�� ��� �韬����")
                                .font(.headline)
                                .foregroundStyle(Color.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                        }
                        .background(Color.drbAccent)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    Button("���㟧� ��ꬢ�") {
                        Task { await sub.restorePurchases() }
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                    Button(role: .destructive) {
                        signOut()
                    } label: {
                        Label("����� �馩��", systemImage: "rectangle.portrait.and.arrow.right")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.drbCard)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.red)
                    .contentShape(Rectangle())
                    .accessibilityIdentifier("signOutButton")
                }
                .padding(.horizontal)

                Spacer(minLength: 40)
            }
            .padding(.bottom, 24)
        }
        .scrollContentBackground(.hidden)
        .background(Color.clear)
        .sheet(isPresented: $showPaywall) { PaywallView() }
        .alert("��� ��墥", isPresented: $showUnlockSheet) {
            OwnerUnlockAlertFields()
        } message: {
            Text("���� ��� ��墥 �馟� ������")
        }
    }

    private func signOut() {
        UserDefaults.standard.set(false, forKey: "drb.hasEnteredApp")
        withAnimation(.easeInOut(duration: 0.2)) {
            hasEnteredApp = false
        }
    }
}

/// ��� ����� ����� ���� alert (SwiftUI � ��� TextField ꠟ��� �� �訟).
private struct OwnerUnlockAlertFields: View {
    @State private var code = ""
    @ObservedObject private var sub = SubscriptionManager.shared

    var body: some View {
        TextField("����� �髩�", text: $code)
            .textInputAutocapitalization(.characters)
        Button("墥") {
            _ = sub.unlockForOwner(code: code)
            code = ""
        }
        Button("��䟘", role: .cancel) { }
    }
}

