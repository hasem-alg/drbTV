import SwiftUI

/// شاشة "حسابي" — تعرض حالة الاشتراك، وتحتوي بوابة مخفية لفتح القفل
/// الدائم لحساب المالك (بالضغط عدة مرات على الشعار).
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
                    Text("حسابي")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                }
                .padding(.top, 16)

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: sub.isPro ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(sub.isPro ? .green : .orange)
                        Text(sub.subscriptionStatusText)
                            .foregroundStyle(.white)
                        Spacer()
                    }
                    .padding()
                    .background(Color.drbCard)
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    if !sub.isPro {
                        Button {
                            showPaywall = true
                        } label: {
                            Text("عرض خطط الاشتراك")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                        }
                        .background(Color.drbAccent)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    Button("استعادة المشتريات") {
                        Task { await sub.restorePurchases() }
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                    Button(role: .destructive) {
                        signOut()
                    } label: {
                        Label("تسجيل الخروج", systemImage: "rectangle.portrait.and.arrow.right")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.drbCard)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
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
        .alert("كود الفتح", isPresented: $showUnlockSheet) {
            OwnerUnlockAlertFields()
        } message: {
            Text("أدخل كود الفتح الخاص بالمالك")
        }
    }

    private func signOut() {
        UserDefaults.standard.set(false, forKey: "drb.hasEnteredApp")
        withAnimation(.easeInOut(duration: 0.2)) {
            hasEnteredApp = false
        }
    }
}

/// حقل إدخال الكود داخل alert (SwiftUI لا يدعم TextField مباشرة إلا هكذا).
private struct OwnerUnlockAlertFields: View {
    @State private var code = ""
    @ObservedObject private var sub = SubscriptionManager.shared

    var body: some View {
        TextField("الكود السري", text: $code)
            .textInputAutocapitalization(.characters)
        Button("فتح") {
            _ = sub.unlockForOwner(code: code)
            code = ""
        }
        Button("إلغاء", role: .cancel) { }
    }
}
