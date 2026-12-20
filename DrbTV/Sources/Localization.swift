import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case ar, en, es, fr, tr
    var id: String { rawValue }
    var name: String {
        switch self {
        case .ar: return "العربية"
        case .en: return "English"
        case .es: return "Español"
        case .fr: return "Français"
        case .tr: return "Türkçe"
        }
    }
}

enum L10n {
    static func t(_ english: String) -> String {
        let language = UserDefaults.standard.string(forKey: "drb.language") ?? "ar"
        let index: Int
        switch language {
        case "ar": index = 0
        case "es": index = 1
        case "fr": index = 2
        case "tr": index = 3
        default: return english
        }
        guard let values = translations[english], values.indices.contains(index) else { return english }
        return values[index]
    }

    static func error(_ message: String) -> String {
        switch message {
        case "تعذّر تحميل خطط الاشتراك. تأكد من اتصالك بالإنترنت.": return t("Plans unavailable")
        case "تعذّر التحقق من عملية الشراء.", "فشلت عملية الشراء. حاول مرة أخرى.": return t("Purchase failed")
        case "عملية الشراء قيد الموافقة (مثلاً موافقة ولي الأمر).": return t("Purchase pending")
        default: return message
        }
    }

    private static let translations: [String: [String]] = [
        "Welcome back": ["أهلًا بعودتك", "Te damos la bienvenida", "Bon retour", "Tekrar hoş geldiniz"],
        "Create your account": ["أنشئ حسابك", "Crea tu cuenta", "Créez votre compte", "Hesabınızı oluşturun"],
        "Show password": ["إظهار كلمة المرور", "Mostrar contraseña", "Afficher le mot de passe", "Şifreyi göster"],
        "Hide password": ["إخفاء كلمة المرور", "Ocultar contraseña", "Masquer le mot de passe", "Şifreyi gizle"],
        "Verify email": ["تأكيد البريد الإلكتروني", "Verificar correo", "Vérifier l’e-mail", "E-postayı doğrula"],
        "Verification email sent": ["تم إرسال رسالة التأكيد", "Correo de verificación enviado", "E-mail de vérification envoyé", "Doğrulama e-postası gönderildi"],
        "Sign out failed": ["تعذر تسجيل الخروج. حاول مجددًا.", "No se pudo cerrar sesión. Inténtalo de nuevo.", "Déconnexion impossible. Réessayez.", "Çıkış yapılamadı. Tekrar deneyin."],
        "Terms of use": ["شروط الاستخدام", "Términos de uso", "Conditions d’utilisation", "Kullanım koşulları"],
        "Privacy policy": ["سياسة الخصوصية", "Política de privacidad", "Confidentialité", "Gizlilik politikası"],
        "Subscriptions renew automatically unless canceled in Apple account settings.": ["تتجدد الاشتراكات تلقائيًا ما لم تُلغَ من إعدادات حساب Apple.", "Las suscripciones se renuevan automáticamente salvo cancelación en los ajustes de Apple.", "Les abonnements sont renouvelés automatiquement sauf annulation dans les réglages Apple.", "Apple hesap ayarlarından iptal edilmezse abonelikler otomatik yenilenir."],
        "Language": ["اللغة", "Idioma", "Langue", "Dil"],
        "Mirror iPhone": ["انعكاس iPhone", "Duplicar iPhone", "Recopie iPhone", "iPhone yansıtma"],
        "Start mirroring": ["ابدأ الانعكاس", "Iniciar duplicación", "Démarrer la recopie", "Yansıtmayı başlat"],
        "Subscription required": ["يتطلب اشتراكًا", "Requiere suscripción", "Abonnement requis", "Abonelik gerekli"],
        "Files": ["الملفات", "Archivos", "Fichiers", "Dosyalar"],
        "Web": ["الويب", "Web", "Web", "Web"],
        "Coming soon": ["قريبًا", "Próximamente", "Bientôt", "Yakında"],
        "Quality": ["الجودة", "Calidad", "Qualité", "Kalite"],
        "Fast": ["سريعة", "Rápida", "Rapide", "Hızlı"],
        "Balanced": ["متوازنة", "Equilibrada", "Équilibrée", "Dengeli"],
        "High": ["عالية", "Alta", "Élevée", "Yüksek"],
        "Lower delay and battery use": ["تأخير أقل واستهلاك بطارية أقل", "Menor demora y consumo de batería", "Moins de délai et de batterie", "Daha az gecikme ve pil tüketimi"],
        "Recommended for most use": ["الأنسب لأغلب الاستخدام", "Recomendada para la mayoría", "Recommandée pour la plupart des usages", "Çoğu kullanım için önerilir"],
        "Sharper image, higher usage": ["صورة أوضح واستهلاك أعلى", "Imagen más nítida, mayor consumo", "Image plus nette, consommation accrue", "Daha net görüntü, daha fazla tüketim"],
        "Show preview": ["إظهار المعاينة", "Mostrar vista previa", "Afficher l’aperçu", "Önizlemeyi göster"],
        "Preview": ["المعاينة", "Vista previa", "Aperçu", "Önizleme"],
        "Live": ["مباشر", "En vivo", "En direct", "Canlı"],
        "Waiting": ["بانتظار البث", "Esperando", "En attente", "Bekleniyor"],
        "Start mirroring to see the preview": ["ابدأ الانعكاس لعرض المعاينة", "Inicia la duplicación para ver la vista previa", "Démarrez la recopie pour voir l’aperçu", "Önizleme için yansıtmayı başlatın"],
        "Stop mirroring": ["إيقاف الانعكاس", "Detener duplicación", "Arrêter la recopie", "Yansıtmayı durdur"],
        "Frames/sec": ["إطار/ث", "Fotogramas/s", "Images/s", "Kare/sn"],
        "KB/sec": ["ك.ب/ث", "KB/s", "Ko/s", "KB/sn"],
        "Resolution": ["الدقة", "Resolución", "Résolution", "Çözünürlük"],
        "CarPlay connected": ["CarPlay متصل", "CarPlay conectado", "CarPlay connecté", "CarPlay bağlı"],
        "CarPlay disconnected": ["CarPlay غير متصل", "CarPlay desconectado", "CarPlay déconnecté", "CarPlay bağlı değil"],
        "Connect your car to use CarPlay": ["صل جوالك بالسيارة لاستخدام CarPlay", "Conecta el teléfono al auto para usar CarPlay", "Connectez le téléphone à la voiture pour CarPlay", "CarPlay için telefonu araca bağlayın"],
        "Your car is connected": ["السيارة متصلة", "Tu auto está conectado", "Votre voiture est connectée", "Araç bağlı"],
        "Car": ["السيارة", "Auto", "Voiture", "Araç"],
        "Audio": ["الصوت", "Audio", "Audio", "Ses"],
        "Account": ["حسابي", "Cuenta", "Compte", "Hesabım"],
        "Settings": ["الإعدادات", "Ajustes", "Réglages", "Ayarlar"],
        "Log out": ["تسجيل الخروج", "Cerrar sesión", "Déconnexion", "Çıkış yap"],
        "Log in": ["تسجيل الدخول", "Iniciar sesión", "Connexion", "Giriş yap"],
        "Create account": ["إنشاء حساب", "Crear cuenta", "Créer un compte", "Hesap oluştur"],
        "Continue as guest": ["متابعة كضيف", "Continuar como invitado", "Continuer en invité", "Misafir olarak devam et"],
        "Mirror your phone screen on your car display": ["اعرض شاشة جوالك على شاشة سيارتك", "Duplica la pantalla del móvil en tu auto", "Affichez l’écran du téléphone dans votre voiture", "Telefon ekranını araç ekranına yansıtın"],
        "Name": ["الاسم", "Nombre", "Nom", "Ad"],
        "Email": ["البريد الإلكتروني", "Correo electrónico", "E-mail", "E-posta"],
        "Password": ["كلمة المرور", "Contraseña", "Mot de passe", "Şifre"],
        "Password must have at least 6 characters": ["كلمة المرور 6 أحرف على الأقل", "La contraseña debe tener al menos 6 caracteres", "Le mot de passe doit contenir au moins 6 caractères", "Şifre en az 6 karakter olmalı"],
        "Forgot password?": ["نسيت كلمة المرور؟", "¿Olvidaste tu contraseña?", "Mot de passe oublié ?", "Şifremi unuttum"],
        "Close": ["إغلاق", "Cerrar", "Fermer", "Kapat"],
        "Request failed. Check your details and connection.": ["تعذر إكمال العملية. تحقق من البيانات والاتصال.", "No se pudo completar. Revisa los datos y la conexión.", "Échec de la demande. Vérifiez les données et la connexion.", "İşlem başarısız. Bilgileri ve bağlantıyı kontrol edin."],
        "If registered, you will receive a reset link.": ["إذا كان البريد مسجلاً فستصلك رسالة إعادة التعيين.", "Si está registrado, recibirás un enlace.", "Si le compte existe, vous recevrez un lien.", "Kayıtlıysa sıfırlama bağlantısı alırsınız."],
        "Not subscribed": ["غير مشترك", "Sin suscripción", "Sans abonnement", "Abone değil"],
        "Monthly subscription": ["اشتراك شهري", "Suscripción mensual", "Abonnement mensuel", "Aylık abonelik"],
        "Yearly subscription": ["اشتراك سنوي", "Suscripción anual", "Abonnement annuel", "Yıllık abonelik"],
        "Owner access": ["حساب المالك", "Acceso del propietario", "Accès propriétaire", "Sahip erişimi"],
        "View plans": ["عرض خطط الاشتراك", "Ver planes", "Voir les offres", "Planları gör"],
        "Restore purchases": ["استعادة المشتريات", "Restaurar compras", "Restaurer les achats", "Satın alımları geri yükle"],
        "Owner code": ["رمز المالك", "Código de propietario", "Code propriétaire", "Sahip kodu"],
        "Unlock": ["فتح", "Desbloquear", "Déverrouiller", "Kilidi aç"],
        "Cancel": ["إلغاء", "Cancelar", "Annuler", "İptal"],
        "Subscribe": ["اشترك", "Suscribirse", "S’abonner", "Abone ol"],
        "Plans unavailable": ["خطط الاشتراك غير متاحة حاليًا", "Planes no disponibles", "Offres indisponibles", "Planlar kullanılamıyor"],
        "Try again": ["حاول مجددًا", "Reintentar", "Réessayer", "Tekrar dene"],
        "Choose a plan": ["اختر خطة", "Elige un plan", "Choisissez une offre", "Bir plan seçin"],
        "Subscription": ["الاشتراك", "Suscripción", "Abonnement", "Abonelik"],
        "Purchase failed": ["فشلت عملية الشراء", "Compra fallida", "Échec de l’achat", "Satın alma başarısız"],
        "Purchase pending": ["الشراء قيد الموافقة", "Compra pendiente", "Achat en attente", "Satın alma beklemede"],
    ]
}

struct LanguageMenu: View {
    @AppStorage("drb.language") private var language = "ar"

    var body: some View {
        Menu {
            ForEach(AppLanguage.allCases) { item in
                Button {
                    language = item.rawValue
                } label: {
                    if language == item.rawValue {
                        Label(item.name, systemImage: "checkmark")
                    } else {
                        Text(item.name)
                    }
                }
            }
        } label: {
            Label(L10n.t("Language"), systemImage: "globe")
        }
    }
}
