# تطبيق طقس (TaqsApp) لنظام iOS — جاهز لبناء ملف IPA

تطبيق طقس عربي بالكامل (دعم `RTL` أصلي) مبني بلغة **SwiftUI** للآيفون (iOS 16+) بدون أي مكتبات خارجية أو مفاتيح API مطلوبة.

## المميزات

- واجهة عربية عصرية مستوحاة من تطبيق الطقس مع خلفيات متدرجة تتغير تلقائياً حسب حالة الجو (مشمس، غائم، ممطر، عاصفة، ثلج، ليل).
- جلب بيانات الطقس مباشرة من خدمة **Open-Meteo** المجانية (بدون الحاجة لمفتاح API).
- دعم تحديد **الموقع الحالي (GPS)** مع جلب اسم المدينة بالعربية تلقائياً.
- بحث فوري عن المدن بالعربية أو الإنجليزية وحفظ قائمة المدن المفضلة محلياً.
- مدينة افتراضية (طرابلس) ومدن عربية مقترحة (بنغازي، مصراتة، سبها، القاهرة، الرياض، دبي، تونس).
- توقعات **24 ساعة قادمة** مع نسبة احتمال هطول الأمطار.
- توقعات **7 أيام** مع شريط تدرج حراري يوضح المدى اليومي مقارنة بالأسبوع.
- بطاقات تفصيلية: الإحساس الفعلي، الرطوبة، سرعة واتجاه الرياح، الأشعة فوق البنفسجية (UV)، الضغط الجوي، مدى الرؤية، الشروق والغروب.
- التبديل الفوري بين الدرجة المئوية (`°C`) والفهرنهايت (`°F`).
- سحب الشاشة للأسفل للتحديث (`Pull to Refresh`).

---

## طريقة بناء ملف `.ipa` تلقائياً (بدون جهاز Mac)

يحتوي المشروع على ملف **GitHub Actions** جاهز في `.github/workflows/build-ipa.yml` يقوم بـ:
1. تشغيل بيئة `macos-15` السحابية.
2. تثبيت **XcodeGen** وتوليد مشروع `TaqsApp.xcodeproj` من `project.yml`.
3. تجميع التطبيق وبناء أرشيف غير موقّع (`Unsigned Release`).
4. ضغطه وإنتاج ملف `TaqsApp.ipa` ورفعه في قسم **Artifacts**.

### الخطوات:
1. أنشئ مستودعاً (Repository) جديداً على حسابك في **GitHub**.
2. ارفع محتويات مجلد `TaqsApp` بالكامل إلى الفرع `main`:
   ```bash
   git init
   git add .
   git commit -m "Initial TaqsApp weather iOS project"
   git branch -M main
   git remote add origin https://github.com/USERNAME/TaqsApp.git
   git push -u origin main
   ```
3. افتح تبويب **Actions** في المستودع على GitHub.
4. انتظر انتهاء مهمة **Build iOS IPA** (عادةً 3–5 دقائق).
5. افتح نتيجة التشغيل، وانزل لقسم **Artifacts** وحمّل **`TaqsApp-unsigned-ipa`**.
6. فك الضغط وستجد بداخله ملف **`TaqsApp.ipa`**.

> ملاحظة: يمكنك أيضاً تشغيل البناء يدوياً في أي وقت من تبويب Actions ← `Build iOS IPA` ← `Run workflow`.

---

## طريقة تثبيت ملف `TaqsApp.ipa` على الآيفون

بما أن الملف **غير موقّع (Unsigned)**، يمكنك تثبيته مجاناً باستخدام أي من الأدوات التالية:

- **Sideloadly** (Windows / macOS): وصل الآيفون، اسحب ملف `TaqsApp.ipa` وأدخل Apple ID ثم اضغط Start.
- **AltStore** أو **SideStore**: شارك الملف إلى التطبيق على الآيفون ليتم توقيعه وتثبيته.
- **TrollStore** (للأجهزة الداعمة): تثبيت مباشر ودائم بدون إعادة توقيع.
- **ESign / Scarlet / Feather**: إذا كانت لديك شهادة توقيع جاهزة على الجهاز.

بعد التثبيت بحساب Apple ID مجاني، اذهب إلى:
**الإعدادات ← عام ← إدارة الأجهزة و VPN** وثبّت الثقة بشهادة المطوّر الخاصة بك.

---

## هيكل المشروع

```text
TaqsApp/
├── project.yml                        # إعداد XcodeGen لتوليد مشروع Xcode
├── .github/workflows/build-ipa.yml    # بناء ملف IPA تلقائياً على macOS
└── TaqsApp/
    ├── App/TaqsApp.swift              # نقطة البداية وإعداد RTL
    ├── Models/WeatherModels.swift     # نماذج البيانات وترجمة رموز الطقس WMO
    ├── Services/
    │   ├── WeatherService.swift       # الاتصال بـ Open-Meteo (الطقس + البحث)
    │   └── LocationService.swift      # تحديد الموقع عبر CoreLocation
    ├── ViewModels/WeatherViewModel.swift
    ├── Views/
    │   ├── ContentView.swift
    │   ├── CurrentWeatherHeader.swift
    │   ├── HourlyForecastCard.swift
    │   ├── DailyForecastCard.swift
    │   ├── WeatherDetailsGrid.swift
    │   └── CitySearchSheet.swift
    └── Resources/
        ├── Info.plist
        └── Assets.xcassets/
```

## التخصيص

- **تغيير اسم التطبيق الظاهر على الشاشة:** عدّل `CFBundleDisplayName` في `TaqsApp/Resources/Info.plist`.
- **تغيير معرف الحزمة (Bundle ID):** عدّل `PRODUCT_BUNDLE_IDENTIFIER` في `project.yml`.
- **تغيير المدينة الافتراضية:** عدّل `SavedCity.defaultCity` في `TaqsApp/Models/WeatherModels.swift`.
- **تغيير الأيقونة:** استبدل `TaqsApp/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png` بصورة مربعة `1024×1024` بدون شفافية (RGB).
