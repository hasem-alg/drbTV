import SwiftUI
import StoreKit

struct PaywallView: View {
    @ObservedObject private var sub = SubscriptionManager.shared
    @Environment(\.dismiss) private var dismiss
    @State private var selected: Product?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Image(systemName: "car.side.fill")
                        .font(.system(size: 44)).foregroundStyle(Color.drbAccent)
                    Text(L10n.t("Choose a plan")).font(.title3.bold())
                    if sub.products.isEmpty {
                        if sub.isLoading { ProgressView() }
                        else {
                            Text(L10n.t("Plans unavailable")).foregroundStyle(.secondary)
                            Button(L10n.t("Try again")) { Task { await sub.loadProducts() } }
                        }
                    } else {
                        ForEach(sub.products, id: \.id) { product in
                            Button { selected = product } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(L10n.t(product.id == ProductID.yearly ? "Yearly subscription" : "Monthly subscription"))
                                            .font(.headline)
                                        Text(product.displayPrice).font(.subheadline)
                                    }
                                    Spacer()
                                    Image(systemName: selected?.id == product.id ? "checkmark.circle.fill" : "circle")
                                }
                                .padding()
                                .background(Color.drbCard, in: RoundedRectangle(cornerRadius: 16))
                            }.buttonStyle(.plain)
                        }
                    }
                    if let error = sub.lastErrorMessage {
                        Text(L10n.error(error)).font(.footnote).foregroundStyle(.red)
                    }
                    Button {
                        guard let product = selected else { return }
                        Task {
                            await sub.purchase(product)
                            if sub.isPro { dismiss() }
                        }
                    } label: {
                        Text(L10n.t("Subscribe")).font(.headline)
                            .frame(maxWidth: .infinity).padding()
                            .foregroundStyle(.white)
                            .background(Color.drbAccent, in: RoundedRectangle(cornerRadius: 14))
                    }.disabled(selected == nil || sub.isLoading)
                    Button(L10n.t("Restore purchases")) { Task { await sub.restorePurchases() } }
                    Text(L10n.t("Subscriptions renew automatically unless canceled in Apple account settings."))
                        .font(.caption).foregroundStyle(.secondary)
                    Link(L10n.t("Terms of use"), destination: URL(string: "https://hasem-alg.github.io/drbTV/terms.html")!)
                    Link(L10n.t("Privacy policy"), destination: URL(string: "https://hasem-alg.github.io/drbTV/privacy.html")!)
                }.padding()
            }
            .navigationTitle(L10n.t("Subscription")).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(L10n.t("Close")) { dismiss() }
                }
            }
            .onAppear { if selected == nil { selected = sub.products.first } }
            .onChange(of: sub.products.map(\.id)) { _ in
                if selected == nil { selected = sub.products.first }
            }
        }
    }
}
