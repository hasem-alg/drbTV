import SwiftUI
import StoreKit

/// شاشة الاشتراك — تعرض الخطة الشهرية والسنوية، وتتيح استعادة المشتريات.
struct PaywallView: View {
    @ObservedObject private var sub = SubscriptionManager.shared
    @Environment(\.dismiss) private var dismiss
    @State private var selected: Product?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    header

                    if sub.products.isEmpty {
                        if sub.isLoading {
                            ProgressView().tint(.white).padding(.top, 40)
                        } else {
                            VStack(spacing: 10) {
                                Image(systemName: "hourglass")
                                    .font(.largeTitle)
                                    .foregroundStyle(.secondary)
                                Text("خطط الاشتراك غير متاحة بعد")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                Text("هذه الميزة قيد التفعيل من متجر آبل، أعد المحاولة لاحقاً.")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                                Button("إعادة المحاولة") {
                                    Task { await sub.loadProducts() }
                                }
                                .font(.footnote.bold())
                                .padding(.top, 4)
                            }
                            .padding(.top, 24)
                        }
                    } else {
                        VStack(spacing: 12) {
                            ForEach(sub.products, id: \.id) { product in
                                planCard(product)
                            }
                        }
                    }

                    if let error = sub.lastErrorMessage {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                    }

                    purchaseButton

                    Button("استعادة المشتريات") {
                        Task { await sub.restorePurchases() }
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)

                    Text("يتجدد الاشتراك تلقائياً ما لم تُلغِه قبل نهاية الفترة الحالية من إعدادات حساب Apple الخاص بك.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .padding()
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("وصلة Pro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("إغلاق") { dismiss() }
                }
            }
            .onAppear {
                if selected == nil { selected = sub.products.first }
            }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Image(systemName: "car.top.radiowaves.rear.right")
                .font(.system(size: 44))
                .foregroundStyle(Color.drbAccent)
            Text("انعكاس شاشة بلا حدود")
                .font(.title3.bold())
                .foregroundStyle(.white)
            Text("اشترك للاستمتاع بانعكاس الشاشة على شاشة سيارتك بأفضل جودة")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 8)
    }

    private func planCard(_ product: Product) -> some View {
        let isYearly = product.id == ProductID.yearly
        let isSelected = selected?.id == product.id
        return Button {
            selected = product
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(isYearly ? "الخطة السنوية" : "الخطة الشهرية")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text(product.displayPrice + (isYearly ? " / سنوياً" : " / شهرياً"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if isYearly {
                    Text("الأوفر")
                        .font(.caption2.bold())
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Color.drbAccent.opacity(0.25))
                        .foregroundStyle(Color.drbAccent)
                        .clipShape(Capsule())
                }
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? Color.drbAccent : .secondary)
            }
            .padding()
            .background(Color.drbCard)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? Color.drbAccent : .clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }

    private var purchaseButton: some View {
        Button {
            guard let product = selected else { return }
            Task {
                await sub.purchase(product)
                if sub.isPro { dismiss() }
            }
        } label: {
            if sub.isLoading {
                ProgressView().tint(.white).frame(maxWidth: .infinity).padding()
            } else {
                Text("اشترك الآن")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
            }
        }
        .background(Color.drbAccent)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .disabled(selected == nil || sub.isLoading)
    }
}

#Preview {
    PaywallView()
}
