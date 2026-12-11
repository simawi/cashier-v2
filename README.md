# CASHIER v2 — تطبيق كاشير لإدارة المتاجر

تطبيق كاشير عربي (RTL) لأصحاب المتاجر في السودان — يعمل **بدون إنترنت**،
وجميع البيانات محفوظة على جهازك فقط (SQLite).

## ما الذي يفعله التطبيق؟

- **تسجيل دخول** برمز PIN: مدير وموظف، مع صلاحيات مختلفة.
  - المدير: كل الشاشات (التقارير، المصروفات، الإعدادات).
  - الموظف: لوحة التحكم، نقطة البيع، المنتجات، المخزون، العملاء.
- **لوحة التحكم**: مبيعات اليوم، ربح اليوم، عدد الفواتير، الديون، تنبيهات المخزون المنخفض.
- **نقطة البيع (POS)**: شبكة منتجات وبحث، سلة، كميات، خصم، دفع نقدي مع حساب الباقي، أو بيع بالدين لعميل، وحفظ البيع مع إيصال.
- **المنتجات**: إضافة / تعديل / حذف (الاسم، سعر البيع، التكلفة، المخزون، باركود اختياري، حد التنبيه).
- **المخزون**: قائمة المخزون، إضافة كميات، تنبيه عند انخفاض المخزون.
- **العملاء والديون**: إضافة عملاء، تسجيل دين، تسديد دين.
- **المصروفات**: إضافة وعرض وحذف المصروفات (مدير فقط).
- **التقارير**: المبيعات حسب اليوم، الربح (هامش البيع − المصروفات)، أكثر المنتجات مبيعاً (مدير فقط).
- **الإعدادات**: اسم المتجر، العملة (SDG افتراضياً، وأيضاً USD وEGP)، الهاتف، تغيير رمز PIN للمدير، حذف بيانات العرض.

## رموز PIN الافتراضية

| الدور | الرمز الافتراضي |
|---|---|
| مدير | `1234` |
| موظف | `1111` |

الرموز محفوظة كـ SHA-256 hash فقط، وليست كنص صريح.
**غيّر رمز المدير من الإعدادات بعد أول دخول.**

## بيانات العرض (Demo)

عند أول تشغيل، يضيف التطبيق بيانات تجريبية واضحة:
8 منتجات (أسعار بالجنيه السوداني — أسعار عرض فقط)، عميل تجريبي، وبيع تجريبي واحد اليوم،
حتى لا تكون الشاشات فارغة. يمكنك حذفها كلها من **الإعدادات ← حذف بيانات العرض التجريبية**.

## التشغيل

```bash
flutter pub get
flutter run
```

لبناء APK:

```bash
flutter build apk --release
```

أو من GitHub Actions: أي دفع (push) إلى `main` يبني APK و AAB تلقائياً
(انظر `.github/workflows/android.yml`)، ويُرفعان كملف `CASHIER-V2-ANDROID-RELEASE`.

## ملاحظات

- البيانات محلية بالكامل — لا يوجد خادم ولا مزامنة سحابية في هذه النسخة.
- لا توجد مفاتيح API أو أسرار في المشروع.
- هذه نسخة بداية عملية، وليست بديلاً عن محاسب: راجع الأرقام قبل الاعتماد عليها في الضرائب.

---

# CASHIER v2 — Cashier app for shop owners (short English)

Arabic RTL point-of-sale app for Sudanese shops. Works fully offline;
all data is stored locally on the device (SQLite).

Features: PIN login (manager / employee roles), dashboard, POS with cart,
discount and change calculation, products, inventory with low-stock alerts,
customers & debts, expenses, reports (sales by day, profit, top products),
and settings (shop name, currency SDG/USD/EGP, phone, manager PIN change,
delete demo data).

Default PINs: manager `1234`, employee `1111` (change the manager PIN in
Settings after first login). First run seeds clearly-marked demo data
(8 products, one demo customer, one demo sale) that can be deleted from
Settings. Run with `flutter pub get` then `flutter run`;
`flutter build apk --release` builds the APK. GitHub Actions builds APK
and AAB on every push to `main`.
