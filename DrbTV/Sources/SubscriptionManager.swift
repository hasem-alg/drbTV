import Foundation
import StoreKit
import CryptoKit
import Security
import FirebaseAuth

/// معرّفات منتجات الاشتراك (لازم تطابق بالضبط المنتجات اللي تنشئها
/// لاحقاً في App Store Connect داخل مجموعة اشتراك واحدة).
enum ProductID {
    static let monthly = "com.hasem.waslah.pro.monthly"
    static let yearly = "com.hasem.waslah.pro.yearly"
    static let all = [monthly, yearly]
}

/// يدير حالة الاشتراك عبر StoreKit 2، ويضيف طبقة "فتح دائم للمالك"
/// مستقلة تماماً عن المتجر — مبنية على Keychain + كود سرّي مُجزّأ (SHA-256)
/// حتى لا يظهر الكود الحقيقي داخل الشيفرة أو الريبو العام.
@MainActor
final class SubscriptionManager: ObservableObject {
    static let shared = SubscriptionManager()

    /// true إذا كان فيه اشتراك فعّال (شهري/سنوي) أو إذا كان المالك فاتح القفل.
    @Published private(set) var isPro: Bool = false
    @Published private(set) var isOwnerUnlocked: Bool = false
    @Published private(set) var products: [Product] = []
    @Published private(set) var activeProductID: String?
    @Published var isLoading: Bool = false
    @Published var lastErrorMessage: String?

    @Published private(set) var isOwnerAccount = false
    private var authListener: NSObjectProtocol?
    private var updatesTask: Task<Void, Never>?

    private init() {
        isOwnerUnlocked = OwnerUnlock.isUnlocked()
        recomputeIsPro()
        authListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in self?.updateOwnerAccount(user) }
        }
        updatesTask = listenForTransactionUpdates()
        Task { await loadProducts() }
        Task { await refreshEntitlements() }
    }

    deinit {
        updatesTask?.cancel()
    }

    // MARK: - تحميل المنتجات

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let fetched = try await Product.products(for: ProductID.all)
            // رتّب: شهري ثم سنوي
            products = fetched.sorted { lhs, rhs in
                if lhs.id == ProductID.monthly { return true }
                if rhs.id == ProductID.monthly { return false }
                return lhs.id < rhs.id
            }
        } catch {
            lastErrorMessage = "تعذّر تحميل خطط الاشتراك. تأكد من اتصالك بالإنترنت."
        }
    }

    // MARK: - الشراء

    func purchase(_ product: Product) async {
        isLoading = true
        defer { isLoading = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    await refreshEntitlements()
                } else {
                    lastErrorMessage = "تعذّر التحقق من عملية الشراء."
                }
            case .userCancelled:
                break
            case .pending:
                lastErrorMessage = "عملية الشراء قيد الموافقة (مثلاً موافقة ولي الأمر)."
            @unknown default:
                break
            }
        } catch {
            lastErrorMessage = "فشلت عملية الشراء. حاول مرة أخرى."
        }
    }

    func restorePurchases() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await AppStore.sync()
        } catch {
            // حتى لو فشلت المزامنة الصريحة، نكمل ونتحقق من الاستحقاقات المحلية
        }
        await refreshEntitlements()
    }

    // MARK: - الاستحقاقات الحالية

    func refreshEntitlements() async {
        var active: String?
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            if ProductID.all.contains(transaction.productID), transaction.revocationDate == nil {
                active = transaction.productID
            }
        }
        activeProductID = active
        recomputeIsPro()
    }

    private func listenForTransactionUpdates() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await update in Transaction.updates {
                guard case .verified(let transaction) = update else { continue }
                await transaction.finish()
                await self?.refreshEntitlements()
            }
        }
    }

    private func recomputeIsPro() {
        isPro = isOwnerUnlocked || isOwnerAccount || activeProductID != nil
    }

    // Owner access is limited to the verified Firebase email address.
    private func updateOwnerAccount(_ user: User?) {
        guard let user, user.isEmailVerified, let email = user.email else {
            isOwnerAccount = false
            recomputeIsPro()
            return
        }
        let normalized = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let digest = SHA256.hash(data: Data(normalized.utf8))
        let hash = digest.map { String(format: "%02x", $0) }.joined()
        isOwnerAccount = hash == "ab318e1b04cad320b34f301b9be90b4b5702231709153ad32ddd252d38109826"
        recomputeIsPro()
    }

    func refreshOwnerAccount() async {
        guard let user = Auth.auth().currentUser else {
            updateOwnerAccount(nil)
            return
        }
        do {
            try await user.reload()
            updateOwnerAccount(Auth.auth().currentUser)
        } catch {
            // Keep the last known authenticated state during network outages.
        }
    }

    // MARK: - فتح القفل الدائم للمالك

    /// يحاول فتح القفل الدائم باستخدام كود سرّي. يرجع true عند النجاح.
    @discardableResult
    func unlockForOwner(code: String) -> Bool {
        let ok = OwnerUnlock.unlock(withCode: code)
        if ok {
            isOwnerUnlocked = true
            recomputeIsPro()
        }
        return ok
    }

    var subscriptionStatusText: String {
        if isOwnerUnlocked {
            return "مفعّل مدى الحياة (حساب المالك)"
        }
        switch activeProductID {
        case ProductID.monthly: return "مشترك — الخطة الشهرية"
        case ProductID.yearly: return "مشترك — الخطة السنوية"
        default: return "غير مشترك"
        }
    }
}

/// آلية فتح دائم ومستقل عن المتجر، مخصصة لصاحب التطبيق فقط.
/// يُخزَّن علم "مفتوح" في Keychain (يبقى حتى بعد حذف التطبيق وإعادة تثبيته)،
/// ولا يُخزَّن الكود السرّي نفسه في الشيفرة إطلاقاً — فقط بصمة SHA-256 له.
enum OwnerUnlock {
    private static let service = "com.hasem.waslah.owner"
    private static let account = "lifetime-unlock"

    /// بصمة SHA-256 لكود الفتح السرّي (بالأحرف الصغيرة بصيغة hex).
    /// لمعرفة الكود الفعلي راجع رسالة التسليم في المحادثة — لا تتم مشاركته هنا.
    private static let secretCodeHashHex =
        "3b276e067706f168d59a3d867340d5639da2c7dabfbc3ccf1a27cb706ce15ce2"

    static func isUnlocked() -> Bool {
        keychainRead() == "1"
    }

    @discardableResult
    static func unlock(withCode code: String) -> Bool {
        let normalized = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return false }
        let digest = SHA256.hash(data: Data(normalized.utf8))
        let hex = digest.map { String(format: "%02x", $0) }.joined()
        guard hex == secretCodeHashHex else { return false }
        keychainWrite("1")
        return true
    }

    // MARK: - Keychain

    private static func keychainQuery() -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }

    private static func keychainRead() -> String? {
        var query = keychainQuery()
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private static func keychainWrite(_ value: String) {
        let data = Data(value.utf8)
        var query = keychainQuery()
        if keychainRead() != nil {
            let attributes: [String: Any] = [kSecValueData as String: data]
            SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        } else {
            query[kSecValueData as String] = data
            query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            SecItemAdd(query as CFDictionary, nil)
        }
    }
}
