import SwiftUI
import StoreKit

/// ���� �韬���� ? ��� ��� ���� �����? ���� ���㟧� ��ꬢ�.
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
                                ProgressView().tint(Color.drbAccent).padding(.top, 40)
                        } else {
                            VStack(spacing: 10) {
                                Image(systemName: "hourglass")
                                    .font(.largeTitle)
                                    .foregroundStyle(.secondary)
                                Text("��� �韬���� �� ꢟ�� ��")
                                    .font(.headline)
                                    .foregroundStyle(Color.drbText)
                                Text("�� ���瑱 �� ������ �� ꢤ� ���? �� ��꥟�� 韥��.")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                                Button("�㟧� ��꥟��") {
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

                    Button("���㟧� ��ꬢ�") {
                        Task { await sub.restorePurchases() }
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)

                    Text("�� �韬���� ��矞�� � �� ������ �� ��� ��墩� �饟�� �� �㧟��� ���� Apple �馟� ��.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .padding()
            }
            .background(Color.white.ignoresSafeArea())
            .navigationTitle("��� Pro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("����") { dismiss() }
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
            Text("���蟫 ���� �� ����")
                .font(.title3.bold())
                .foregroundStyle(Color.drbText)
            Text("����� �韫�ꢟ� ����蟫 �鬟�� ��� ���� ��� ����� ����")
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
                    Text(isYearly ? "��� �����" : "��� ����")
                        .font(.headline)
                        .foregroundStyle(Color.drbText)
                    Text(product.displayPrice + (isYearly ? " / �����" : " / ����"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if isYearly {
                    Text("����")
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
                ProgressView().tint(Color.white).frame(maxWidth: .infinity).padding()
            } else {
                Text("����� ���")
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

