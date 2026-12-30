# ۰۱ — معماری، Stack و دلایل انتخاب

## Stack

| لایه | انتخاب | دلیل |
|------|--------|------|
| زبان | PHP 8.2+ | سازگار با هاست اشتراکی cPanel (حداقل 8.1) |
| فریم‌ورک | Laravel 11 | اکوسیستم کامل، امنیت داخلی، Migration/Seeder، Queue، Scheduler |
| دیتابیس | MySQL 8 / MariaDB 10.6+ | استاندارد cPanel، پشتیبانی از Transaction و Unique Constraint |
| Front-End | Livewire 3 + Alpine.js + Tailwind CSS (Build‌شده) | بدون نیاز به Node.js در سرور؛ کامپوننت‌های تعاملی سمت سرور |
| تقویم شمسی | `morilog/jalali` (پکیج `mdagha`/`verta` به‌عنوان جایگزین) | تبدیل جلالی↔میلادی، نمایش تقویم شمسی |
| فونت | وزیرمتن (خودمیزبان) | بدون وابستگی به CDN خارجی |
| احراز هویت | Session داخلی Laravel + RBAC اختصاصی (Role/Permission در دیتابیس) | کنترل کامل روی Session، بدون وابستگی خارجی |
| گزارش خروجی | PhpSpreadsheet (Excel)، Dompdf (PDF)، نمای چاپ | همه سمت سرور، بدون نیاز به سرویس خارجی |
| بکاپ | ماژول اختصاصی (دامپ PHP + فشرده‌سازی ZIP) | سازگار با نبود `mysqldump` در هاست اشتراکی |
| پیام‌رسان | ماژول مشترک تلگرام/بله (Bot API) | API بله مشابه تلگرام است |

> **چرا Laravel و نه Stack دیگر؟** سازگاری کامل با cPanel بدون SSH غیرقابل مذاکره است. Laravel با پوشه `vendor` از پیش ساخته‌شده و assetهای Build‌شده، روی هاست اشتراکی بدون Composer/Node کار می‌کند. Queue با درایور Database و Scheduler با Cron Job جایگزین می‌شوند. Stackهای Node.js (Next/Nest) به دلیل نیاز به Node در سرور و نبود SSH حذف شدند.

## معماری

```
┌─────────────────────────────────────────────────────────┐
│  Browser (RTL, Persian)                                   │
│  Livewire + Alpine.js + Tailwind (pre-built assets)       │
└──────────────────────────┬──────────────────────────────┘
                           │ HTTPS
┌──────────────────────────▼──────────────────────────────┐
│  Laravel 11 (PHP 8.2+)                                    │
│  ┌─────────────┐  ┌──────────────┐  ┌─────────────────┐  │
│  │ Auth + RBAC │  │ Middleware:  │  │ Audit/Log       │  │
│  │ (Session)   │  │ CSRF, Throttle│  │ Middleware      │  │
│  └─────────────┘  └──────────────┘  └─────────────────┘  │
│  ┌─────────────────────────────────────────────────────┐  │
│  │ Modules: Customers, Pets, Medical, Booking, Reports, │  │
│  │ Settings/WhiteLabel, Backup/Bots                     │  │
│  └─────────────────────────────────────────────────────┘  │
│  ┌─────────────┐  ┌──────────────┐  ┌─────────────────┐  │
│  │ Jalali      │  │ Booking      │  │ Backup Service  │  │
│  │ Converter   │  │ Engine       │  │ (DB + Uploads)  │  │
│  └─────────────┘  └──────────────┘  └─────────────────┘  │
└──────────────────────────┬──────────────────────────────┘
                           │
┌──────────────────────────▼──────────────────────────────┐
│  MySQL / MariaDB  (همه تاریخ‌ها: میلادی)                  │
│  Cron (cPanel): schedule:run + backup:run (روزانه)       │
└─────────────────────────────────────────────────────────┘
```

### اصول معماری

- **Monolith ماژولار:** یک اپلیکیشن Laravel با ماژول‌های مجزا (Customers, Pets, Medical, Booking, Reports, Settings, Backup). بدون Microservice — مناسب هاست اشتراکی.
- **لایه‌بندی:** Controller نازک → Service → Model/Eloquent. منطق رزرواسیون فقط در Booking Engine.
- **تاریخ‌ها:** ستون‌های `DATE/DATETIME` میلادی در دیتابیس؛ تبدیل شمسی فقط در لایه Presentation (Livewire Component / Helper).
- **جلوگیری از تداخل رزرو:** Unique Constraint روی `(doctor_id, starts_at)` + Transaction + `SELECT ... FOR UPDATE` روی اسلات. جزئیات در فاز ۶.
- **Soft Delete:** برای مشتری، حیوان و سوابق پزشکی.
- **Audit Trail:** هر تغییر حساس در جدول `audit_logs` با کاربر، نقش، IP و قبل/بعد ثبت می‌شود.

## محدودیت cPanel

| محدودیت | راهکار |
|---------|--------|
| بدون SSH/ترمینال | Web Installer + Cron Job در cPanel + درایور Database برای Queue |
| بدون Node.js در سرور | همه assetها از پیش Build شده‌اند؛ فقط فایل‌های استاتیک سرو می‌شوند |
| بدون Composer در سرور | پوشه `vendor` از پیش داخل پکیج ZIP |
| محدودیت Cron (دقیقه‌ای/ساعتی) | `schedule:run` هر ۵ دقیقه یا ساعتی؛ بکاپ روزانه با Cron جداگانه |
| ممکن است `mysqldump` نباشد | دامپ PHP جدولی + ZIP؛ تست در فاز ۱۱ |
| محدودیت حافظه PHP | تنظیم `memory_limit` در `.user.ini` داخل پکیج |
| دسترسی به پوشه‌های حساس | `.htaccess` در ریشه و پوشه‌های حساس (جزئیات در بخش امنیت) |

## امنیت

- **احراز هویت اجباری:** هیچ مسیر، API یا فایلی بدون ورود در دسترس نیست؛ ریشه دامنه → redirect به `/login`.
- **RBAC:** نقش‌های Admin / Doctor / Customer (+ پذیرش به‌عنوان مجوز محدود Admin). Middleware اختصاصی برای هر پنل.
- **CSRF:** توکن CSRF در همه فرم‌ها (داخلی Laravel) + SameSite=Lax برای کوکی Session.
- **XSS:** Escape خروجی در Blade/Livewire به‌صورت پیش‌فرض؛ ورودی کاربر هرگز با `{!! !!}` رندر نمی‌شود.
- **SQL Injection:** فقط Eloquent/Query Builder با Parameter Binding؛ هیچ کوئری خام با الحاق ورودی کاربر.
- **Brute-force:** Throttle روی `/login` (مثلاً ۵ تلاش در ۱۵ دقیقه برای هر IP+نام کاربری) + قفل موقت حساب.
- **Session Hijacking:** Session ID چرخشی پس از ورود، `HttpOnly` + `Secure` (در HTTPS) + انقضای Session پس از بی‌فعالیتی.
- **فایل‌های حساس:** `.htaccess` برای مسدود کردن دسترسی مستقیم به `.env`، `storage/logs`، `storage/backups`، `storage/uploads` و پوشه `install`.
- **آپلود:** اعتبارسنجی نوع/حجم فایل، ذخیره با نام تصادفی، خارج از `public` با سرو از طریق Controller کنترل‌شده.
- **رمز عبور:** Hash با `bcrypt` (الگوریتم پیش‌فرض Laravel)؛ سیاست حداقل طول در فاز ۱.

## ساختار پوشه (خلاصه)

```
/app            # کد Laravel (Models, Services, Livewire Components)
/config         # تنظیمات Laravel + تنظیمات سامانه (White Label)
/database       # Migrationها و Seederها
/resources      # Blade Views (سه پنل) + assetهای Front-End
/routes         # web.php (سه پنل مجزا)
/storage        # uploads, backups, logs (مسدود از دسترسی مستقیم)
/install        # Web Installer (قفل‌شونده پس از نصب)
/docs           # مستندات پروژه
/vendor         # از پیش ساخته‌شده داخل پکیج نهایی
/public         # index.php + assetهای Build‌شده
```
