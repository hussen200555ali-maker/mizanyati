<div dir="rtl">

# ميزانيتي — Mizanyati 🌿

**تطبيق شخصي لإدارة المالية، عربي أولاً، يعمل دون اتصال بالكامل، ولا يُغادر بياناتك جهازك أبداً.**

> رصيدك الحقيقي، ميزانيتك الشهرية، أهدافك الشرائية، وفواتيرك المتكررة — كلها في تطبيق واحد سريع، بلا حسابات وبلا إنترنت وبلا إعلانات.

---

## ✨ المزايا

| الميزة | التفاصيل |
|---|---|
| 💰 **«المتبقي» أولاً** | البطاقة الرئيسية تجيب فوراً على السؤال الأهم: كم بقي معي فعلياً هذا الشهر؟ (دخل مستلم − مصروف فعلي، حتى اللحظة الحالية فقط) |
| ⚡ **إضافة عملية في أقل من 5 ثوانٍ** | لوحة أرقام كبيرة تعمل بإبهام واحد + فئات ملونة + وسم «ضروري / غير ضروري» |
| 📊 **ميزانية شهرية** | سقف إجمالي + سقف لكل فئة، بأشرطة ملوّنة بعتبات موحّدة (أخضر < 70%، أصفر 70–90%، برتقالي 90–100%، أحمر تجاوز)، مع نسخ ميزانية الشهر السابق بضغطة |
| 🎯 **أهداف ادخارية** | نسبة الإنجاز، المتبقي، وكم يلزم ادخاره شهرياً للوصول في الموعد — مع احتفال عند الإكمال |
| 🔁 **عمليات متكررة** | فواتير ورواتب يومية/أسبوعية/شهرية/سنوية (أو كل X فترات)، بتسجيل تلقائي يعوّض المواعيد الفائتة، أو بتذكير «مستحق الآن» يقرره المستخدم |
| 👛 **حسابات ومحافظ متعددة** | نقدي / بنكي / محفظة إلكترونية / بطاقة — أرصدة محسوبة دائماً من العمليات (لا أرصدة مخزنة تتعارض)، وتحويل بين الحسابات |
| 📈 **مصادر دخل متوقعة** | راتب، عمل حر، بدلات… بدوريات مختلفة، مع فصل صريح بين الدخل «المتوقع» والدخل «المستلم فعلاً»، وزر «سجّل الاستلام» |
| 📉 **تقارير ورؤى** | نسبة الادخار، متوسط الصرف اليومي، توزيع الفئات، الصرف الجانبي (غير الضروري)، مقارنة بالشهر السابق، وتصدير CSV |
| 🌐 **عربي / إنجليزي + RTL كامل** | واجهة عربية أصيلة باتجاه من اليمين لليسار، مع تبديل فوري للغة |
| 🎨 **فاتح / داكن / حسب النظام** | ثيم Material 3 بهوية خضراء مزرقة هادئة |
| 💾 **نسخ احتياطي تملكه وحدك** | تصدير/استيراد ملف JSON كامل عبر مشاركة الملفات — لا سحابة، لا حسابات |
| 🔒 **خصوصية مطلقة** | لا أذونات، لا إنترنت، لا تتبع — بياناتك على جهازك فقط |

---

## 🚀 التشغيل

### المتطلبات
- Flutter SDK `>= 3.4` (قناة stable)
- Android Studio أو أدوات Android SDK (للأندرويد)

### الخطوات

```bash
git clone https://github.com/hussen200555ali-maker/mizanyati.git
cd mizanyati
flutter pub get
flutter run              # على جهاز/محاكي متصل
```

> **ملاحظة**: إن كانت ملفات gradle wrapper الثنائية غير موجودة (تُولّد محلياً ولا تُرفع للمستودع)، نفّذ مرة واحدة:
> ```bash
> flutter create --platforms=android .
> ```
> ثم تابع بشكل طبيعي — ملفات الإعداد المخصصة (SDK 36، الأذونات، الأيقونة) محفوظة ولن تُستبدل.

### البناء

```bash
flutter build apk --release          # APK
flutter build appbundle --release    # AAB للنشر على Google Play
```

> **ملاحظة**: بناء الإصدار حالياً موقّع بمفتاح التصحيح. قبل النشر على Google Play أنشئ مفتاح توقيع خاصاً بك واتبع [دليل التوقيع](https://docs.flutter.dev/deployment/android#signing-the-app)، ثم ضع `key.properties` خارج نظام التحكم (مستثنى في `.gitignore` مسبقاً).

### الاختبارات

```bash
flutter test
```

تشمل الاختبارات رحلة مستخدم كاملة على قاعدة بيانات SQLite حقيقية (عبر `sqflite_common_ffi`): التهيئة، العمليات، قاعدة «المتبقي»، التحويلات، الميزانيات، الأهداف، المتكررات، مصادر الدخل، والنسخ الاحتياطي.

---

## 🏗️ البنية

```
lib/
├── main.dart                  # نقطة الدخول + المزوّدات
├── app.dart                   # جذر التطبيق (ثيم/لغة/اتجاه)
├── core/
│   ├── app_theme.dart         # Material 3 + ألوان العتبات الموحدة
│   ├── category_presets.dart  # 16 فئة افتراضية + خريطة الأيقونات
│   ├── currency_data.dart     # 12 عملة (خليجية + دولية)
│   └── format.dart            # تنسيق مبالغ/تواريخ عربي-إنجليزي
├── models/                    # نماذج بيانات نقية (PODOs)
│   ├── account.dart, budget.dart, category.dart, goal.dart,
│   ├── income_source.dart, recurring.dart, transaction.dart
├── data/                      # طبقة التخزين
│   ├── app_db.dart            # SQLite: مخطط v1 + فهارس
│   ├── account_repo.dart      # حسابات + فئات (حذف محمي بالاستخدام)
│   ├── transaction_repo.dart  # عمليات + مصادر دخل + متكررات
│   ├── plan_repo.dart         # ميزانيات + أهداف ومساهمات
│   └── backup_service.dart    # تصدير/استيراد JSON كامل
├── providers/
│   ├── app_data.dart          # مصدر الحقيقة: كل المشتقات تُحسب هنا
│   └── settings_provider.dart # لغة/عملة/ثيم عبر SharedPreferences
├── l10n/
│   └── app_text.dart          # كل النصوص عربي/إنجليزي (لا نصوص في الكود)
├── screens/
│   ├── onboarding_screen.dart # ترحيب: لغة → عملة → تقدير الدخل
│   ├── home_shell.dart        # تنقل سفلي 5 تبويبات + زر إضافة عائم
│   ├── dashboard_screen.dart  # الرئيسية: المتبقي + لافتة المستحق + إجراءات
│   ├── transactions_screen.dart # سجل كامل: بحث/فلاتر/حذف بالسحب
│   ├── transaction_sheet.dart # نموذج الإضافة السريع (لوحة أرقام)
│   ├── budget_screen.dart, goals_screen.dart, reports_screen.dart
│   ├── accounts_screen.dart   # الحسابات والمحافظ
│   ├── income_sources_screen.dart
│   ├── recurring_screen.dart  # العمليات المتكررة
│   ├── categories_screen.dart # إدارة الفئات (إضافة مخصصة)
│   └── settings_screen.dart   # عام/إدارة/نسخ احتياطي/منطقة خطر
└── widgets/                   # مكونات مشتركة + رسوم بيانية CustomPaint
```

### قرارات معمارية أساسية

- **المبالغ بالسنت (int)** في كل مكان — لا أخطاء فاصلة عائمة في الماليات أبداً.
- **لا أعمدة أرصدة/توفير مخزنة** — كل رصيد ومقدار موفَّر يُحسب من العمليات والمساهمات لحظياً؛ مصدر حقيقة واحد لا يتعارض.
- **تعريف «المتبقي» موحّد في التطبيق كله**: `Σ دخل مستلم − Σ مصروف فعلي` حتى اللحظة الحالية؛ العمليات المؤرخة مستقبلاً لا تُحسب إلا عند حلول تاريخها، والتحويلات ليست دخلاً ولا مصروفاً.
- **المتكررات مثبّتة على تاريخ البداية** (`addMonthsClamped`): فاتورة يوم 31 تُنفَّذ في 28/29 فبراير ثم تعود إلى 31 مارس — بلا انجراف.
- **سقف الميزانية الإجمالية = `categoryId: 0`** بدل NULL حتى يعمل القيد الفريد في SQLite.
- **متجر حالة بسيط** (Provider + ChangeNotifier): حجم بيانات شخصي صغير، كل القوائم في الذاكرة والمشتقات تُحسب عند الطلب — بلا تعقيد لا تبرره الحاجة.

### إعدادات أندرويد

- `compileSdk`/`targetSdk` **36** (متطلب Google Play للتطبيقات الجديدة اعتباراً من 2026-08-31)، `minSdk 21`.
- **صفر أذونات** في بناء الإصدار — كل شيء محلي (إذن INTERNET لوضع التطوير فقط).
- `supportsRtl="true"` + أيقونة Vector مضمّنة (ميزان أخضر) — لا صور ثنائية في المستودع.

---

## 📄 الترخيص

هذا المشروع متاح للاستخدام الشخصي والتعليمي.

## 🗺️ خارطة الطريق (مقترحة)

- [ ] إشعارات محلية للمتكررات (flutter_local_notifications)
- [ ] تأمين التطبيق ببصمة/PIN
- [ ] ميزانيات مشتركة للأسرة (نسخ احتياطي موحّد)
- [ ] استيراد كشوف حساب CSV من البنوك

</div>

---

<div dir="ltr">

## Mizanyati (English Summary)

A fully offline, privacy-first personal finance app for Arabic-speaking users (RTL by default, English supported).

- **Money math in integer cents** — no floating-point errors; balances are always derived from transactions (single source of truth).
- **Unified "remaining" formula**: received income − actual expenses up to this moment; future-dated entries count only when due; transfers are neither income nor expense.
- **Monthly budgets** (total + per-category) with unified 70/90/100% color thresholds, **saving goals** with monthly-required math, **recurring bills** anchored to their start date (no month-end drift), **multi-account wallets**, **expected vs. received income**, reports + CSV export, and full JSON backup/restore.
- **Tech**: Flutter, Provider, SQLite (sqflite), Material 3, zero permissions, Android 5.0+ (API 21), target/compile SDK 36.

Run: `flutter pub get && flutter run` · Test: `flutter test` · Build: `flutter build apk --release`

</div>
