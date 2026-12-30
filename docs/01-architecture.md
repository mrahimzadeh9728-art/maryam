# 01 — معماری، انتخاب Stack و دلایل فنی

> **نسخه:** 1.0 | **وضعیت:** ✅ تصویب‌شده | **مستند مربوطه:** [00-overview.md](00-overview.md)

---

## 1. اصول حاکم بر معماری

1. **سازگاری مطلق با cPanel بدون SSH:** هر کاری که معمولاً با ترمینال انجام می‌شود (نصب وابستگی‌ها، Build، Migration، Seeder، پاک‌سازی Cache، اجرای Scheduler، اجرای Queue) باید از پیش در پکیج یا از طریق رابط وب / Cron Job cPanel انجام شود.
2. **خصوصیت پیش‌فرض (Default-Deny):** تمام مسیرها به‌جز صفحه ورود و نصب‌کننده قفل‌شده، پشت لایه احراز هویت و مجوز قرار دارند.
3. **صحت در سطح دیتابیس:** قوانین حیاتی (یکتایی اسلات رزرو، یکتایی میکروچیپ، جلوگیری از تداخل) در لایه دیتابیس نیز تضمین می‌شوند، نه صرفاً در فرم یا کنترلر.
4. **جداسازی لایه‌ها:** Controller (دریافت/اعتبارسنجی) → FormRequest → Service (قوانین کسب‌وکار و تراکنش) → Model/Repository → Database؛ Viewها تنها نمایش‌اند.
5. **قابلیت تست‌پذیری (TDD):** هر سرویس حیاتی دارای تست واحد و یکپارچگی است و سناریوهای موازی‌سازی با تست‌های Concurrency پوشش داده می‌شوند.

---

## 2. انتخاب Stack پیشنهادی

| لایه | فناوری | نسخه هدف | دلیل انتخاب |
|------|---------|----------|-------------|
| زبان | **PHP 8.1+** | 8.1 / 8.2 / 8.3 | پایین‌ترین نسخه پشتیبانی‌شده در هاست‌های اشتراکی cPanel؛ انواع اتحادیه، readonly و attributeها در دسترس است |
| فریم‌ورک | **Laravel 10.x** | 10.x (سازگار رسمی با PHP 8.1) | Auth، RBAC، Migration، Policy، CSRF، Validation، Queue، Scheduler، Artisan، Blade و اکوسیستم پایدار؛ امکان اجرای Migrationها درون Web Installer بدون SSH |
| دیتابیس | **MySQL 8.0 / MariaDB 10.4+** | InnoDB، utf8mb4 | تراکنش، `SELECT ... FOR UPDATE`، Foreign Key، Unique Index و پشتیبانی گسترده در cPanel |
| رابط تعاملی | **Livewire 3 + Alpine.js** | pre-built | تعاملات بدون نوشتن SPA جداگانه؛ بدون نیاز به Node در سرور؛ مناسب فرم‌های Modal، تقویم و فیلترهای زنده |
| استایل | **Tailwind CSS (Buildشده) + CSS متغیرهای وایت‌لیبل** | خروجی استاتیک | فقط فایل CSS کامپایل‌شده در پکیج آپلود می‌شود؛ رنگ‌بندی از تنظیمات به CSS Variables تزریق می‌شود |
| تقویم شمسی (PHP) | **morilog/jalali** | آخرین نسخه پایدار | تبدیل دقیق میلادی ↔ جلالی، بدون نیاز به extension `intl` |
| تقویم شمسی (JS) | **jalaali-js (بسته‌بندی‌شده محلی)** | محلی | تقویم DatePicker جلالی بدون وابستگی به CDN (حفظ خصوصیت و عملکرد آفلاین) |
| نمودارها | **Chart.js (فایل محلی)** | محلی | داشبورد تعاملی بدون CDN |
| خروجی‌ها | **maatwebsite/excel + dompdf/dompdf** | در `vendor` | Excel و PDF کاملاً در سمت سرور و بدون ابزار خارجی |
| آپلود و فایل‌ها | **Laravel Storage (private disk)** | local | فایل‌ها خارج از Document Root؛ سرو از طریق کنترلر احرازشده |

### ۲.۱ چرا Laravel و نه Stack جایگزین؟

**جایگزین ۱ — PHP خالص (Custom MVC بدون Composer):**
- *مزیت:* حجم پکیج کمتر، بدون وابستگی به `vendor` و بدون نیاز به تنظیم Document Root.
- *چرا انتخاب نشد:* پیاده‌سازی امن و صحیح RBAC، CSRF، Session Binding، Migration، Queue، Scheduler، Audit Trail، Excel/PDF و Web Installer از صفر هزینه بالا و ریسک نقص امنیتی دارد؛ استانداردسازی و نگهداری بلندمدت ضعیف‌تر است.

**جایگزین ۲ — Node.js / Next.js + Express:**
- *چرا رد شد:* اکثر هاست‌های cPanel اشتراکی اجرای فرآیند بلندمدت Node و اتصال به پورت دلخواه را ممنوع می‌کنند؛ الزام **«سازگاری کامل با cPanel بدون SSH» غیرقابل مذاکره** است.

**جایگزین ۳ — Django / Python:**
- *چرا رد شد:* نیاز به محیط مجازی و تنظیم WSGI/Passenger در cPanel دارد که در پلن‌های اشتراکی معمولاً در دسترس نیست.

> **نتیجه:** Laravel 10 + Livewire 3 + MySQL/MariaDB بهترین تعادل میان امنیت، سرعت توسعه و استقرار بدون SSH را فراهم می‌کند. نسخه ۱۱ Laravel به PHP 8.2 نیاز دارد، بنابراین **نسخه ۱۰** برای پوشش حداکثری هاست‌های PHP 8.1 انتخاب شد.

### ۲.۲ بسته‌بندی وابستگی‌هاสำหรับ cPanel

- پوشه `vendor/` **کامل و از پیش نصب‌شده** در ZIP قرار می‌گیرد (`composer install --no-dev --optimize-autoloader` در محیط Build).
- پوشه `public/build/` شامل CSS/JS کامپایل‌شده (`npm run build`) از پیش آماده است؛ **سرور به Node.js نیاز ندارد**.
- فونت Vazirmatn (woff2)، Chart.js و jalaali-js به‌صورت فایل محلی در `public/assets/vendor/` قرار می‌گیرند؛ هیچ درخواست خارجی (CDN) در رابط کاربری انجام نشود.

---

## 3. ساختار پوشه‌ها در پکیج نهایی

```
vetclinic-cpanel-package.zip
├── app/                       # کد PHP (Http, Models, Services, Policies, Jobs, Console, Rules)
├── bootstrap/                 # app.php، cache/
├── config/                    # فایل‌های تنظیمات (حفاظت‌شده توسط .htaccess)
├── database/
│   ├── migrations/            # Migrationهای Laravel
│   ├── seeders/               # Seederهای نقش‌ها، مجوزها، تنظیمات پیش‌فرض، انواع حیوان
│   └── schema/phase00_schema.sql  # مرجع DDL طراحی فاز ۰
├── install/                   # Web Installer (پس از نصب قفل می‌شود)
├── public/                    # Document Root در cPanel
│   ├── index.php
│   ├── .htaccess              # HTTPS، امنیت، هدایت به index.php، مسدودسازی فایل‌های حساس
│   ├── build/                 # Assetهای Buildشده
│   └── assets/vendor/         # فونت‌ها و کتابخانه‌های محلی
├── resources/
│   ├── views/                 # Blade Templates (RTL)
│   └── css/js/                # منبع Build (برای توسعه‌دهنده)
├── routes/                    # web.php، api.php(?)، console.php
├── storage/                   # app/private، framework/{cache,sessions,views}, logs
│   └── installed.lock         # توسط Web Installer ایجاد می‌شود
├── vendor/                    # وابستگی‌های از پیش نصب‌شده
├── .env.example
├── artisan
└── README-INSTALL-FA.md       # راهنمای نصب تصویری و مرحله‌به‌مرحله
```

> Document Root باید به `public/` تنظیم شود تا `app/`، `config/`، `database/`، `storage/` و `.env` **خارج از دسترس HTTP** قرار گیرند (A10 در [00-overview.md](00-overview.md)).

---

## 4. مدل امنیتی (Defense in Depth)

### ۴.۱ احراز هویت و مسیرگذاری خصوصی
- `/` → همیشه به `/login` هدایت می‌شود مگر آنکه جلسه معتبر وجود داشته باشد؛ در آن صورت بر اساس نقش به داشبورد مربوط هدایت می‌شود.
- میان‌افزار `auth` بر روی **تمام** گروه‌های مسیر (`admin`, `doctor`, `customer`) اعمال می‌شود؛ میان‌افزار `verified` و `staff` برای پنل‌های کادر درمان.
- صفحه `/install` تنها تا زمانی که `storage/installed.lock` وجود نداشته باشد Active است و پس از نصب «خودکار مسدود» می‌شود (هم Middleware و هم `.htaccess` داخل `install/`).
- مسیر Cron (`/cron/run` در صورت نیاز) با توکن تصادفی ۶۴ کاراکتری و محدودیت IP محافظت می‌شود؛ مسیر اصلی اجرای زمان‌بندی، `php artisan schedule:run` از طریق Cron Job cPanel است (بدون باز کردن پورت HTTP).

### ۴.۲ محافظت در برابر حملات رایج

| تهدید | راهکار پیاده‌سازی‌شده |
|-------|------------------------|
| **CSRF** | میان‌افزار `VerifyCsrfToken` Laravel برای تمام درخواست‌های State-Changing؛ توکن در متای `<meta name="csrf-token">` برای Livewire/AJAX؛ Desktop Cookie `SameSite=Lax/Strict`، `HttpOnly`، `Secure` |
| **XSS** | خروجی‌گیری پیش‌فرض Blade `{{ }}`؛ پاک‌سازی HTML ورودی با `strip_tags`/HTMLPurifier برای توضیحات؛ هدر `Content-Security-Policy`، `X-Content-Type-Options: nosniff`، `X-Frame-Options: DENY`؛ ذخیره آپلودها خارج از Document Root |
| **SQL Injection** | تنها Eloquent Query Builder و Paginate با Binding پارامتری؛ ممنوعیت concatenation در SQL خام؛ بررسی استاتیک در بازبینی کد و تست‌ها |
| **Brute-force** | `RateLimiter` (۵ تلاش / دقیقه به ازای IP + شناسه ورود)، جدول `login_attempts` با قفل تدریجی (۵، ۱۵، ۶۰ دقیقه)، captcha اختیاری پس از ۳ شکست، ثبت رویداد در `audit_logs` |
| **Session Hijacking** | `session()->regenerate()` بلافاصله پس از ورود، ذخیره اثر انگشت نشست (`sha256(ip + user_agent)`) و بررسی در هر درخواست، Logout تمام نشست‌ها هنگام تغییر رمز، Idle Timeout ۳۰ دقیقه، کوکی `HttpOnly` + `Secure` + `SameSite=Strict`، الزام HTTPS (`ForceHttps`) |
| **دسترسی مستقیم به پوشه‌های حساس** | `.htaccess` در `public/`، `install/`، `storage/`، `config/`، `bootstrap/cache/`، `database/` با `Require all denied` / `Deny from all`، `Options -Indexes`، مسدودسازی (`\.env|\.sql|\.zip|\.log|\.bak|\.json`) و جلوگیری از اجرای PHP در `storage/app/private` |
| **RBAC و نقض مالکیت** | مجوز ریزدانه در دیتابیس (`permissions` + `role_permissions`) به‌علاوه Policy مالکیتی (مثلاً پزشک فقط به پرونده حیوانات ارجاع‌شده/نوبت‌های خود دسترسی دارد؛ مشتری فقط به حیوانات و نوبت‌های خود) |
| **آپلود فایل** | اعتبارسنجی MIME واقعی (`mimes:jpg,jpeg,png,pdf`) + محدودیت حجم + نام فایل تصادفی + ذخیره خارج از Web Root + سرو با هدر `X-Content-Type-Options: nosniff` |
| **Password Storage** | `Hash::make` (Bcrypt/Argon2id بسته به پیکربندی هاست)، حداقل ۱۲ کاراکتر در پنل مدیر، الزام تعویض رمز پیش‌فرض پس از نصب |

---

## 5. معماری موتور رزرواسیون (بخش بحرانی)

### ۵.۱ ذخیره تاریخ و منطقه زمانی
- تنظیمات `app.timezone` و `app.display_timezone` پیش‌فرض **`Asia/Tehran`** و قابل تغییر از پنل مدیریت است.
- ستون‌های `DATETIME` (`appointments.start_at/end_at`، `appointment_slot_locks.slot_start_at` و ...) همیشه **UTC** ذخیره می‌شوند.
- ستون‌های `DATE` (`holidays.date`، `shifts.shift_date`، `animals.birth_date`) **تاریخ محلی میلادی** در منطقه تنظیم‌شده‌اند.
- نمایش در تمام رابط‌ها توسط `morilog/jalali` به **تقویم شمسی (جلالی)** تبدیل می‌شود؛ ورودی کاربر در DatePicker جلالی به میلادی/UTC تبدیل و سپس ذخیره می‌شود.
- تعطیلات اگر «سالانه تکرارشونده» باشند، هر سال با تبدیل به میلادی محاسبه می‌شوند (استثنای سال کبیسه جلالی به‌درستی مدیریت می‌شود).

### ۵.۲ الگوریتم رزرو بدون تداخل (Transaction + Lock + Unique)

```
BookingService::reserve(doctor, customer, animal, requestedStart, duration, buffer):
  DB::transaction(() => {
      1. $schedule = DoctorSchedule::where('doctor_id', $doctor->id)
                        ->where('day_of_week', localDay(requestedStart))
                        ->lockForUpdate()->firstOrFail();   // سریال‌سازی نویسندگان هر پزشک
      2. $end = start + ($duration ?? schedule.visit_duration_min)
      3. اعتبارسنجی: ساعات کاری، بازه استراحت، تعطیلات کلینیک/پزشک، شیفت،
         سقف رزرو روزانه/هفتگی مشتری، سقف حیوانات ویزیت‌نشده (در صورت ثبت حیوان جدید)
      4. محاسبه دقایق اشغال‌شده [start, end + buffer) با گرید ۱ دقیقه‌ای
      5. درج دسته‌ای در appointment_slot_locks(doctor_id, slot_start_at, appointment_id)
         → UNIQUE KEY `uq_doctor_slot` (doctor_id, slot_start_at)
         → در صورت تداخل، QueryException(1062) → Rollback → پاسخ 409 «بازه اشغال است»
      6. درج appointments(status = ... , start_at(UTC), end_at(UTC))
      7. درج audit_logs و notification مربوطه
  });
```

**چرا گرید ۱ دقیقه‌ای؟** یک `UNIQUE(doctor_id, start_at)` تنها از تکرار دقیقاً همان ساعت شروع جلوگیری می‌کند و وقتی مدت ویزیت یا بافر پزشکان متفاوت است، هم‌پوشانی رخ می‌دهد. با ماتریالیزه‌کردن هر دقیقه از بازه اشغالی در `appointment_slot_locks` و وجود `UNIQUE(doctor_id, slot_start_at)`، **هر نوع هم‌پوشانی در سطح Query Engine رد می‌شود**، حتی اگر دو درخواست از دو فرآیند PHP موازی بیایند. قفل `FOR UPDATE` روی ردیف `doctor_schedules` ترتیب نوشتن را تضمین می‌کند و Deadlock را کاهش می‌دهد.

**هزینه و محدودیت:** حداکثر ~۴۸۰ ردیف لاک در روز برای هر پزشک (با ویزیت ۳۰ دقیقه + ۱۰ دقیقه بافر تنها ~۴۰ ردیف در ساعت کاری) که بار کاملاً قابل قبولی برای InnoDB است. ردیف‌های لاک نوبت‌های لغوشده با `ON DELETE CASCADE` یا به‌روزرسانی وضعیت آزادسازی می‌شوند (در طراحی: حذف فیزیکی لاک هنگام لغو در همان تراکنش).

### ۵.۳ رزروهای دوره‌ای
- `appointment_series` الگو را نگه می‌دارد (بازه، تعداد دفعات، تاریخ پایان، نوع واکسن).
- Job زمان‌بندی‌شده هر شب «تکرار بعدی» را طبق منطقه زمانی محاسبه و با همان `BookingService` ایجاد می‌کند؛ بنابراین قوانین تداخل و سقف برای رزرو دوره‌ای نیز اعمال می‌شوند.

### ۵.۴ تأیید، لغو و اطلاع‌رسانی
- لغو توسط پزشک/مدیر: در تراکنش، وضعیت نوبت به `cancelled`، حذف ردیف‌های `appointment_slot_locks`، ثبت `appointment_notifications` و اعلان درون‌برنامه‌ای برای مشتری (`notifications`).
- تأیید: تغییر وضعیت `pending → confirmed` + اعلان. ارسال تلگرام/بله/پیامک از طریق Job صف قرار می‌گیرد.

---

## 6. استراتژی تست (TDD)

| سطح | ابزار | دامنه پوشش |
|------|-------|---------------|
| واحد | PHPUnit | BookingService، Jalali Converter، Limits Policy، Backup Archiver، Bot Notifier |
| یکپارچگی | PHPUnit + Database Transactions + SQLite/MySQL | کامل‌بودن تراکنش، Unique Constraints، Audit Logging، RBAC Policies |
| Concurrency | تست موازی با ۲۰–۵۰ فرآیند/رشته همزمان | اثبات عدم امکان رزرو همزمان (G4) |
| امنیتی | Feature Tests | مسیرهای بدون Auth، CSRF، Brute-force Lockout، Session Fingerprint، `.htaccess` |
| مستندات/طراحی | `tests/phase00/test_phase00.py` | یکپارچگی DDL، ERD، RBAC، فهرست تسک‌ها و مستندات فاز ۰ |

> **محدودیت محیط توسعه فعلی:** در فضای کاری فعلی PHP/MySQL نصب نیست؛ تست‌های اجرایی فاز ۰ با Python(stdlib) برای اعتبارسنجی استاتیک مستندات و DDL نوشته و اجرا می‌شوند. تست‌های PHPUnit از فاز ۱ به همراه کد نوشته می‌شوند و در محیطی با PHP 8.1+ / MariaDB (یا روی هاست مقصد) اجرا خواهند شد.

---

## 7. مانیتورینگ، لاگ و بکاپ (نمای معماری)

- **Audit Trail:** سرویس `AuditService::record(action, target, before, after)` در هر عملیات حساس؛ جدول `audit_logs` با فیلترهای کاربر/نقش/عملیات/IP/سطح/بازه.
- **System Logs:** کانال جداگانه `system` با سطوح `error|critical|warning` به‌علاوه ثبت خطاهای PHP در `storage/logs`.
- **بکاپ:** `BackupService` با PDO Query Builder (بدون وابستگی به `mysqldump` در صورتی که روی هاست غیرفعال باشد) + فشرده‌سازی ZipArchive + ارسال `sendDocument` به Telegram (`api.telegram.org`) یا Bale (`api.bale.ai`) با ماژول مشترک `BotGateway`. اجرای روزانه توسط `schedule:run` در cPanel Cron.

---

## 8. فهرست مستندات معماری

- [طراحی دیتابیس و ERD](02-database-schema.md)
- [ماتریس نقش‌ها و دسترسی‌ها](03-roles-permissions.md)
- [راهنمای استقرار cPanel](05-deployment-cpanel.md)
