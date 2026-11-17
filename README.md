# درب (drbTV)

تطبيق آيفون لعكس شاشة الجوال على شاشة السيارة عبر CarPlay.

## المرحلة الأولى (الحالية)
- انعكاس شاشة الآيفون (امتداد بث ReplayKit).
- معاينة الانعكاس داخل التطبيق.
- واجهة CarPlay جاهزة (تحتاج صلاحية أبل لتظهر في السيارة).

## البناء
لا يحتاج ماك: كل دفع (push) إلى `main` يبني التطبيق تلقائياً على GitHub Actions.
افتح تبويب **Actions** ← آخر تشغيل ← نزّل `DrbTV-ipa`.

## التثبيت على الآيفون (من ويندوز)
1. ثبّت **iTunes** و **iCloud** من موقع أبل (ليس من Microsoft Store).
2. ثبّت **Sideloadly** من sideloadly.io.
3. وصّل الآيفون بالكيبل، واسحب ملف `DrbTV.ipa` إلى Sideloadly، وادخل Apple ID، واضغط Start.
4. في الآيفون: الإعدادات ← عام ← إدارة VPN والجهاز ← وثّق حسابك.
5. فعّل **وضع المطوّر**: الإعدادات ← الخصوصية والأمان ← وضع المطوّر، ثم أعد التشغيل.

> الحساب المجاني: التطبيق يشتغل 7 أيام ثم أعد تثبيته من Sideloadly.

## تفعيل CarPlay لاحقاً
1. اشتراك Apple Developer Program.
2. طلب صلاحية CarPlay (فئة Navigation) من developer.apple.com/contact/carplay
3. بعد الموافقة: فعّل السطر `CODE_SIGN_ENTITLEMENTS` في `project.yml`.

## الهيكل
- `DrbTV/` التطبيق (SwiftUI + CarPlay)
- `DrbBroadcast/` امتداد البث (يلتقط الشاشة ويرسلها محلياً)
- `Shared/` إعدادات الاتصال المشتركة
- `project.yml` تعريف المشروع (XcodeGen)
