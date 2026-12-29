<div align="center">

<img src="assets/icon/icon.png" alt="لوگوی فیلم آرا" width="110" />

# فیلم آرا (Filmara)

**اپلیکیشن چندپلتفرمهٔ مرور، مدیریت دانلود و پیگیری تماشای فیلم و سریال**

![Version](https://img.shields.io/badge/version-3.1.0%2B5-E5A93C?style=flat-square)
![Flutter](https://img.shields.io/badge/Flutter-Material%203-02569B?style=flat-square&logo=flutter&logoColor=white)
![Platforms](https://img.shields.io/badge/platforms-Android%20%7C%20Android%20TV%20%7C%20Quest%203%2F3S%20%7C%20Windows%20%7C%20iOS-34C77B?style=flat-square)

**فارسی** | [English](README.en.md)

</div>

---

<div dir="rtl">

## معرفی

**فیلم آرا** یک اپلیکیشن ساخته‌شده با **Flutter** برای کشف، جستجو، دانلود و پیگیری تماشای فیلم‌ها و سریال‌ها با رابط کاربری کاملاً فارسی (RTL) و طراحی تاریک **Obsidian Cinema** است. تمام تاریخچه، لیست تماشا، علاقه‌مندی‌ها و تنظیمات کاربر به‌صورت محلی و آفلاین روی دستگاه ذخیره می‌شوند و بدون نیاز به حساب کاربری قابل انتقال بین دستگاه‌ها هستند.

## امکانات کلیدی

- **طراحی Obsidian Cinema:** تم تاریک مبتنی بر Material 3 با پشتیبانی کامل از راست‌به‌چپ (RTL)، ناوبری شناور در موبایل و `NavigationRail` واکنش‌گرا در نمایشگرهای عریض (نقطه شکست 840 پیکسل).
- **کشف و مرور عناوین:** صفحهٔ خانه با بخش‌های متنوع، صفحهٔ مرور (`Browse`) با فیلتر بر اساس نوع (فیلم/سریال)، ژانر، دوبله، سال ساخت و مرتب‌سازی (بالاترین امتیاز، جدیدترین، سال ساخت).
- **جستجوی پیشرفته:** جستجوی سریع با ذخیرهٔ خودکار جستجوهای اخیر (تا 10 مورد)، فیلتر و مرتب‌سازی نتایج.
- **صفحهٔ جزئیات کامل:** نمایش توضیحات، ژانرها، بازیگران و عوامل، آثار مشابه، وضعیت کیفیت/زیرنویس/دوبله و لینک‌های دانلود تفکیک‌شده بر اساس فصل و کیفیت.
- **پخش تریلر درون‌برنامه‌ای:** پشتیبانی از پخش پیش‌نمایش و تمام‌صفحهٔ تریلر با تنظیمات پخش خودکار و شروع بی‌صدا.
- **صفحهٔ اختصاصی بازیگران و عوامل:** مشاهدهٔ جزئیات و آثار مرتبط با هر شخص.
- **مدیریت دانلود و پخش خارجی هوشمند:** دانلود فایل‌ها با نمایش پیشرفت، توقف، ادامه و حذف فایل؛ شناسایی خودکار پخش‌کننده‌های نصب‌شده در اندروید و ویندوز (`VLC`، `MPC-HC`، `MPC-BE`، `PotPlayer`، `KMPlayer`، `mpv` و `Windows Media Player (Legacy)`)، انتخاب حالت پیش‌فرض پخش/دانلود، دکمهٔ پخش قسمت بعدی و انتخاب هوشمند کیفیت ترجیحی (با اولویت‌بندی خودکار نسخهٔ 10-bit).
- **پیگیری آفلاین و آمار تماشا:** ثبت فیلم‌ها و قسمت‌های دیده‌شده همراه با نوار پیشرفت سریال‌ها، لیست تماشا، علاقه‌مندی‌ها و بخش **آمار تماشا** (زمان تقریبی تماشا، ژانرهای محبوب، فعالیت ماهانه و میانگین تکمیل سریال‌ها).
- **هاب انتقال آفلاین (QR، Wi-Fi و فایل):**
  - انتقال فشردهٔ **`FMR3`** بدون پوستر با **Base45 + zlib** و استاندارد **QR نسخه 40 سطح L (Alphanumeric)** با ظرفیت چند صد عنوان یا چند هزار قسمت در یک کد QR (و پشتیبانی از پخش چندفریمی خودکار برای حجم‌های بزرگ‌تر).
  - **اسکن QR با وب‌کم در ویندوز** (بررسی سازگاری وب‌کم، درخواست مجوز و جابه‌جایی بین چند وب‌کم) در کنار اسکن دوربین موبایل.
  - انتقال مستقیم از طریق **Wi-Fi (شبکهٔ محلی)** و فایل پشتیبان **`.filmara`** یا متن؛ موارد تکراری هنگام ورود بازنویسی نمی‌شوند و فقط موارد جدید ادغام می‌شوند.
- **به‌روزرسانی درون‌برنامه‌ای:** بررسی خودکار و دستی نسخهٔ جدید از GitHub Releases، انتخاب خودکار فایل مناسب پلتفرم و معماری (ARMv8a / Universal / Windows)، بررسی یکپارچگی **SHA-256** و نصب مستقیم در اندروید و ویندوز.
- **کش محلی:** استفاده از Hive برای نگهداری کش محلی و بارگذاری سریع‌تر صفحات.
- **میانبرهای صفحه‌کلید (دسکتاپ):**
  - `Ctrl+K` یا `/`: باز کردن جستجو
  - `Esc`: بازگشت به صفحهٔ قبل
  - `F5` یا `Ctrl+R`: تازه‌سازی صفحهٔ خانه

## منبع محتوا

تمام اطلاعات، جزئیات و لینک‌های دانلود فیلم‌ها و سریال‌ها در فیلم آرا مستقیماً از وب‌سایت **Film2Movie** (`https://www.f2mx.top`) دریافت می‌شوند. این برنامه صرفاً یک رابط کاربری و ابزار مدیریت محلی است و هیچ فایل رسانه‌ای را میزبانی یا ذخیره نمی‌کند.

## پلتفرم‌های پشتیبانی‌شده

- **اندروید** (حداقل SDK 24)
- **اندروید تی‌وی (Android TV)** (با پشتیبانی از `LEANBACK_LAUNCHER` و ناوبری با کنترل)
- **متا کوئست 3 / 3S (Meta Quest 3/3S)** (نصب جانبی / Sideload به‌صورت پنجرهٔ دوبعدی قابل تغییر اندازه)
- **ویندوز** (پنجرهٔ دسکتاپ واکنش‌گرا)
- **iOS** (نسخهٔ بدون امضا / Unsigned `.ipa` قابل نصب با ابزارهای Sideload)

## فناوری‌ها و کتابخانه‌های اصلی

| بخش | فناوری / پکیج |
| --- | --- |
| فریم‌ورک و زبان | Flutter / Dart `^3.11.3` |
| مدیریت وضعیت | `provider` |
| مسیریابی | `go_router` |
| شبکه و تجزیه HTML | `dio`، `html` |
| ذخیره‌سازی محلی و کش | `hive`، `hive_flutter`، `cached_network_image` |
| پخش ویدئو و پخش‌کننده خارجی | `video_player`، `video_player_win`، `url_launcher`، `android_intent_plus` |
| انتقال آفلاین (QR / LAN / فایل) | `qr_flutter`، `mobile_scanner`، `camera_windows`، `zxing2`، `image`، `archive` |
| دسکتاپ و رابط کاربری | `window_manager`، `shimmer` |

## معماری پروژه

پروژه از الگوی لایه‌ای **MVVM / Presenter + Repository** استفاده می‌کند:

</div>

```text
lib/
├── core/
│   ├── constants/        # ثابت‌های برنامه و دسته‌بندی‌ها
│   ├── exceptions/       # مدیریت خطاهای سفارشی
│   ├── network/          # کلاینت HTTP مبتنی بر Dio
│   ├── platform/         # پل ارتباطی بومی (اندروید و ویندوز)
│   ├── routes/           # پیکربندی GoRouter
│   ├── services/         # سرویس‌های کش، تنظیمات، دانلود، انتقال QR و پارسرها
│   ├── theme/            # تم تاریک Obsidian Cinema
│   └── utils/            # توابع کمکی (آمار، کیفیت، قسمت‌ها، اشتراک‌گذاری)
├── data/
│   ├── models/           # مدل‌های داده (رسانه، خانه، دانلود، کاربر)
│   └── repositories/     # رابط و پیاده‌سازی Repository
├── presenters/           # منطق تجاری (Home، Search، Detail)
├── providers/            # مدیریت وضعیت و تزریق وابستگی (Provider)
├── presentation/
│   ├── screens/          # صفحات (خانه، مرور، جستجو، جزئیات، شخص، دانلودها، پروفایل، تنظیمات)
│   └── widgets/          # ویجت‌های قابل استفادهٔ مجدد
└── main.dart             # نقطهٔ ورود برنامه و تنظیمات ویندوز
```

<div dir="rtl">

## نصب و دانلود

آخرین نسخهٔ **فیلم آرا** را می‌توانید از جدول زیر برای سیستم‌عامل خود دانلود کنید:

</div>

| System | Download |
| :--- | :--- |
| **Android** | [![APK Universal](https://img.shields.io/badge/APK-Universal-2E7D32?style=flat-square&logo=android&logoColor=white)](https://github.com/John-6670/Filmara/releases/download/v3.1.0/Filmara-v3.1.0-Universal.apk) <br> [![APK ARMv8](https://img.shields.io/badge/APK-ARMv8-2E7D32?style=flat-square&logo=android&logoColor=white)](https://github.com/John-6670/Filmara/releases/download/v3.1.0/Filmara-v3.1.0-Armv8a.apk) |
| **Android TV** | [![APK Universal](https://img.shields.io/badge/APK-Universal-2E7D32?style=flat-square&logo=android&logoColor=white)](https://github.com/John-6670/Filmara/releases/download/v3.1.0/Filmara-v3.1.0-Universal.apk) |
| **Quest 3/3S** | [![APK ARMv8](https://img.shields.io/badge/APK-ARMv8-0467DF?style=flat-square&logo=meta&logoColor=white)](https://github.com/John-6670/Filmara/releases/download/v3.1.0/Filmara-v3.1.0-Armv8a.apk) |
| **Windows** | [![Setup x64](https://img.shields.io/badge/Setup-x64-0078D4?style=flat-square&logo=windows&logoColor=white)](https://github.com/John-6670/Filmara/releases/download/v3.1.0/Filmara-v3.1.0-windows-x64-setup.exe) <br> [![Portable x64](https://img.shields.io/badge/Portable-x64-0078D4?style=flat-square&logo=windows&logoColor=white)](https://github.com/John-6670/Filmara/releases/download/v3.1.0/Filmara-v3.1.0-windows-x64-portable.zip) |
| **iOS** | [![IPA Unsigned](https://img.shields.io/badge/IPA-Unsigned-333333?style=flat-square&logo=apple&logoColor=white)](https://github.com/John-6670/Filmara/releases/download/v3.1.0/Filmara-v3.1.0-iOS-unsigned.ipa) |

<div dir="rtl">

> **نکتهٔ امنیتی و نصب نسخهٔ iOS:** فایل `.ipa` بدون امضا (Unsigned) است و برای نصب آن باید از ابزارهای Sideload مانند **AltStore** یا **SideStore** استفاده کنید. هرچند بروز مشکل برای Apple ID پس از sideload بسیار نادر است، اما مسئولیت هرگونه مشکل احتمالی در آینده برای حساب Apple ID کاملاً بر عهدهٔ خود کاربر است و توسعه‌دهنده هیچ مسئولیتی در این قبال ندارد.

### ساخت برنامه از سورس (اختیاری)

اگر می‌خواهید برنامه را خودتان از سورس بیلد بگیرید، مراحل زیر را دنبال کنید:

#### پیش‌نیازها

- نصب بودن **Flutter SDK** سازگار با Dart `^3.11.3`
- ابزارهای بیلد پلتفرم مورد نظر (Android SDK / Visual Studio برای Windows)

#### مراحل نصب و اجرا

</div>

```bash
# دریافت مخزن
git clone https://github.com/John-6670/Filmara.git
cd Filmara

# نصب وابستگی‌ها
flutter pub get

# اجرای برنامه
flutter run              # دستگاه پیش‌فرض
flutter run -d windows   # ویندوز
```

<div dir="rtl">

### ساخت نسخهٔ نهایی (Release)

</div>

```bash
# اندروید
flutter build apk --release
flutter build appbundle --release

# ویندوز
flutter build windows --release
```

<div dir="rtl">

### تحلیل کد و اجرای تست‌ها

</div>

```bash
flutter analyze
flutter test
dart format .
```

<div dir="rtl">

### تولید مجدد آیکون‌ها و اسپلش‌اسکرین

</div>

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

<div dir="rtl">

## حریم خصوصی و داده‌های کاربر

فیلم آرا هیچ سرور اختصاصی یا سیستم احراز هویت ابری ندارد. تمام فعالیت‌های کاربر (تاریخچهٔ تماشا، پیشرفت سریال‌ها، لیست تماشا، علاقه‌مندی‌ها، جستجوهای اخیر و تنظیمات) به‌صورت آفلاین روی دستگاه نگهداری می‌شوند و هر زمان می‌توانید از بخش **تنظیمات** آن‌ها را پاک کرده یا با کد QR به دستگاه دیگری منتقل کنید.

</div>
