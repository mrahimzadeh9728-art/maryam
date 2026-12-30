# 05 — راهنمای استقرار و نصب روی هاست cPanel (بدون SSH)

> **نسخه:** 1.0 | **مخاطب:** مدیر کلینیک / نصب‌کننده با دسترسی پنل cPanel
> **پیش‌نیاز پلن:** PHP 8.1+، MySQL/MariaDB، امکان ویرایش Document Root از پنل Domains (یا استفاده از هدایت‌کننده `public_html/.htaccess`)، Cron Jobs، File Manager، SSL رایگان (AutoSSL). **نیازی به SSH، ترمینال، Composer یا Node.js در سرور نیست.**

---

## 1. محتویات پکیج ZIP نهایی

فایل `vetclinic-cpanel-package.zip` شامل تمام وابستگی‌هاست و پس از استخراج در پوشه اصلی سامانه، ساختار زیر را دارد:

```
/home/<cpanel_user>/
├── vetclinic/                  ← پوشه اصلی پروژه (خارج از public_html)
│   ├── app/  bootstrap/  config/  database/
│   ├── install/                ← Web Installer
│   ├── public/                 ← Document Root باید به این پوشه تنظیم شود
│   │   ├── index.php
│   │   ├── .htaccess
│   │   └── build/  assets/vendor/
│   ├── resources/  routes/  storage/  vendor/  artisan
│   └── .env.example
└── public_html/
    └── .htaccess               ← هدایت‌کننده اختیاری به vetclinic/public (راه حل جایگزین)
```

> **توصیه امنیتی (A10):** قرار دادن کد برنامه و `.env` **خارج از `public_html`** و تنظیم Document Root به `vetclinic/public` بهترین حالت است. چنانچه پلن اجازه تغییر Document Root را نمی‌دهد، از لایه هدایت‌کننده `public_html/.htaccess` (بخش ۳.۲) استفاده شود و تمام پوشه‌های حساس با `.htaccess` مسدود بمانند.

---

## 2. پیش‌نیازهای سرور (بررسی خودکار توسط Web Installer)

| پیش‌نیاز | حداقل | توضیح |
|----------|-------|-------|
| PHP | **8.1** | توصیه‌شده 8.2 |
| اکستنشن‌ها | `pdo_mysql`, `mbstring`, `openssl`, `tokenizer`, `xml`, `curl`, `gd`, `zip`, `fileinfo`, `json` |gd برای پردازش عکس حیوانات، zip برای بکاپ |
| دیتابیس | MySQL 5.7+/8.0 یا MariaDB 10.4+ | InnoDB و utf8mb4 الزامی |
| دسترسی نوشتن | `storage/`, `bootstrap/cache/`, `public/` | 755 پوشه‌ها و 644 فایل‌ها |
| امنیت | SSL فعال (HTTPS) | الزامی برای کوکی Secure و ورود امن |
| Cron | حداقل هر دقیقه | اجرای Scheduler، بکاپ و صف |

---

## 3. مراحل نصب تصویری (مرحله‌به‌مرحله در cPanel)

### مرحله ۱ — آپلود و استخراج ZIP
1. وارد **cPanel → File Manager** شوید و به پوشه خانه (`/home/<username>`) بروید.
2. دکمه **Upload** → فایل `vetclinic-cpanel-package.zip` را انتخاب و آپلود کنید.
3. روی فایل راست‌کلیک → **Extract** → مسیر مقصد `/home/<username>/vetclinic` (یا ریشه خانه).
4. اطمینان حاصل کنید پوشه `vendor/` و `public/build/` کامل استخراج شده‌اند (حجم معمولاً ۲۰–۴۰ مگابایت).

### مرحله ۲ — ساخت دیتابیس
1. **cPanel → MySQL Databases**: نام دیتابیس (مثلاً `user_vetclinic`)، نام کاربری و رمز قوی بسازید.
2. کاربر را با **All Privileges** به دیتابیس اضافه کنید.
3. اطلاعات `DB_HOST` (معمولاً `localhost`)، `DB_DATABASE`، `DB_USERNAME`، `DB_PASSWORD` را یادداشت کنید.

### مرحله ۳ — تنظیم Document Root
**روش الف (توصیه‌شده):**
1. **cPanel → Domains → Document Root** (یا رابط مشابه در پلن شما) → دامنه مورد نظر → Change Document Root → `/home/<username>/vetclinic/public` را ثبت کنید.

**روش ب (جایگزین بدون تغییر Document Root):**
1. مطمئن شوید پوشه `vetclinic/` خارج از `public_html` است و محتوای `vetclinic/public/` به‌صورت کامل در `public_html/` کپی شده است.
2. فایل `public_html/.htaccess` از پیش آماده، تمام درخواست‌ها را به مسیر داخلی پروژه هدایت می‌کند و دسترسی به پوشه‌های حساس را مسدود می‌سازد (بخش ۳.۲).

### مرحله ۴ — مجوزهای فایل‌ها
در **File Manager** روی پوشه `storage` و `bootstrap/cache` راست‌کلیک → **Change Permissions** → `755`.سایر فایل‌ها `644` و پوشه‌ها `755` هستند و نیازی به تغییر ندارند. **هرگز 777 نگذارید.**

### مرحله ۵ — اجرای Web Installer
1. مرورگر را باز کرده و به `https://your-domain.com/install` بروید.
2. **گام ۱ — بررسی پیش‌نیازها:** نسخه PHP، اکستنشن‌ها، قابلیت نوشتن پوشه‌ها و اتصال PDO به دیتابیس نمایش داده می‌شود؛ در صورت نقص، پیام حل آن ارائه می‌شود.
3. **گام ۲ — اطلاعات دیتابیس:** مقادیر مرحله ۲ را وارد و «تست اتصال» بزنید؛ Installer فایل `.env` را با `APP_KEY` تصادفی می‌سازد.
4. **گام ۳ — اجرای خودکار Migration و Seeder:** دکمه «نصب»، معادل `php artisan migrate --seed` را درون سرور و بدون ترمینال اجرا می‌کند و تمام ۳۱ جدول، نقش‌ها، مجوزها، انواع حیوان، ساعات کاری و تنظیمات پیش‌فرض را می‌سازد.
5. **گام ۴ — ساخت حساب مدیر اصلی:** نام، موبایل، ایمیل و رمز قوی (حداقل ۱۲ کاراکتر) وارد شود.
6. **گام ۵ — قفل‌شدن خودکار:** Installer فایل `storage/installed.lock` را ایجاد می‌کند، مسیر `/install` را با Middleware و `.htaccess` مسدود می‌نماید و کاربر را به `/login` هدایت می‌کند. **پس از نصب، پوشه `install/` قابل حذف است.**

### مرحله ۶ — ورود و اولین اقدامات
1. با حساب مدیر وارد `/login` شوید → به «پنل مدیریت» هدایت می‌شوید.
2. از **تنظیمات → وایت‌لیبل** لوگو، نام کلینیک، رنگ‌ها و اطلاعات تماس را تنظیم کنید.
3. از **تنظیمات → پزشکان** حساب پزشکان و ساعات کاری آن‌ها را بسازید.
4. SSL (AutoSSL) را فعال و در تنظیمات «الزام HTTPS» را روشن کنید.

---

## 4. تنظیم Cron Job (برای بکاپ، صف و رزروهای دوره‌ای)

1. **cPanel → Cron Jobs** → «Add New Cron Job».
2. **Common Settings:** `Once Per Minute (* * * * *)` را انتخاب کنید.
3. در فیلد **Command** دقیقاً این خط را وارد کنید (مسیر را با نام کاربری خود جایگزین کنید):

```bash
cd /home/<username>/vetclinic && /usr/bin/php artisan schedule:run >> /dev/null 2>&1
```

4. **Add New Cron Job** را بزنید. هیچ دسترسی SSH لازم نیست؛ این تنظیم از رابط گرافیکی cPanel انجام می‌شود.

**وظایفی که توسط Scheduler اجرا می‌شوند:**
- پردازش صف اعلان‌ها و ایمیل/ربات (`queue:work --stop-when-empty` درونschedule، بدون Daemon دائمی).
- ایجاد تکرار بعدی رزروهای دوره‌ای واکسن.
- ارسال یادآوری نوبت‌ها.
- **بکاپ خودکار روزانه** در ساعت تنظیم‌شده (پیش‌فرض ۰۲:۰۰ به وقت `Asia/Tehran`) و ارسال به تلگرام/بله.
- پاک‌سازی نشست‌ها و لاگ‌های منقضی طبق سیاست نگهداری.

---

## 5. پیکربندی `.htaccess` و مسدودسازی پوشه‌های حساس

نمونه محافظت در `public/.htaccess`:

```apache
Options -Indexes
<IfModule mod_rewrite.c>
    RewriteEngine On
    RewriteCond %{HTTPS} off
    RewriteRule ^(.*)$ https://%{HTTP_HOST}%{REQUEST_URI} [L,R=301]
    RewriteCond %{REQUEST_FILENAME} !-f
    RewriteCond %{REQUEST_FILENAME} !-d
    RewriteRule ^ index.php [L]
</IfModule>

<FilesMatch "^\.">
    Require all denied
</FilesMatch>
<FilesMatch "\.(env|sql|zip|bak|log|json|md|php\.bak)$">
    Require all denied
</FilesMatch>
<IfModule mod_headers.c>
    Header always set X-Content-Type-Options "nosniff"
    Header always set X-Frame-Options "DENY"
    Header always set Referrer-Policy "strict-origin-when-cross-origin"
    Header always set Content-Security-Policy "default-src 'self'; img-src 'self' data: blob:; style-src 'self' 'unsafe-inline'; script-src 'self' 'unsafe-inline'; font-src 'self' data:"
</IfModule>
```

نمونه محافظت برای پوشه‌های `install/`، `storage/`، `config/`، `database/`، `bootstrap/cache/`:

```apache
Require all denied
Options -Indexes
```

> در Apache 2.2 برخی هاست‌ها به‌جای `Require all denied` از `Deny from all` استفاده می‌کنند؛ Installer نسخه سازگار را تشخیص و درج می‌کند. فایل‌های آپلودی در `storage/app/private` خارج از Document Root نگهداری و تنها از طریق کنترلر احرازشده سرو می‌شوند.

---

## 6. بکاپ خودکار، ربات تلگرام/بله و بازیابی

### ۶.۱ اتصال ربات
1. در **تلگرام:** با [@BotFather](https://t.me/BotFather) ربات بسازید و توکن را بگیرید؛ سپس پیامی به ربات بدهید تا `chat_id` شما ثبت شود (یا از `/getUpdates` استفاده کنید).
2. در **بله:** از طریق پنل ربات بله توکن و `chat_id` را دریافت کنید (API مشابه `sendDocument` است: `https://api.bale.ai/bot<TOKEN>/sendDocument`).
3. در پنل **تنظیمات → بکاپ و ربات**: کانال (`تلگرام` / `بله` / `غیرفعال`)، توکن، `chat_id`، ساعت اجرا و گزینه «شامل‌کردن فایل‌های آپلودی» را ذخیره کنید.

### ۶.۲ بکاپ دستی و Restore
- **بکاپ دستی:** «تنظیمات → بکاپ → ایجاد بکاپ»؛ فایل `.sql` (و اختیاری `.zip` از آپلودها) در `storage/app/private/backups` ذخیره و در جدول `backups` ثبت می‌شود و در صورت تنظیم ربات، ارسال می‌گردد.
- **بازیابی (Restore):** از فهرست بکاپ‌ها، «بازیابی» را انتخاب کنید یا فایل `.sql` معتبر آپلود نمایید. سرویس پیش از بازیابی **بکاپ ایمنی فوری** می‌گیرد، کدهای SQL را اعتبارسنجی می‌کند و عملیات را در تراکنش اجرا می‌نماید؛ پس از اتمام، Cache را خودکار پاک می‌کند.
- **محدودیت ربات‌ها:** حداکثر حجم فایل ارسالی تلگرام ۵۰ مگابایت است؛ در صورت بزرگ‌تر بودن، آرشیو به بخش‌های کوچک‌تر تقسیم و به‌صورت چند پیام ارسال می‌شود.

---

## 7. جایگزین‌های تحت وب برای عملیات ترمینالی

| عملیات معمولاً نیازمند ترمینال | جایگزین بدون SSH در سامانه |
|--------------------------------|----------------------------|
| `composer install` | `vendor/` از پیش در ZIP |
| `npm run build` | `public/build/` از پیش Buildشده |
| `php artisan migrate --seed` | گام ۳ Web Installer |
| `php artisan key:generate` | Web Installer هنگام ساخت `.env` |
| `php artisan config:cache / cache:clear` | دکمه «پاک‌سازی Cache» در تنظیمات + پاک‌سازی خودکار پس از Restore |
| `storage:link` | آپلودها خصوصی‌اند و از طریق کنترلر احرازشده سرو می‌شوند (نیازی به Symlink) |
| `queue:work` (Daemon) | `schedule:run` هر دقیقه با `queue:work --stop-when-empty` |
| `backup:run` | Cron Job cPanel + بکاپ دستی از پنل |
| `php artisan down` (حالت تعمیر) |کلید «حالت تعمیرات» در تنظیمات امنیتی |

---

## 8. عیب‌یابی رایج

| نشانه | علت و راه حل |
|-------|--------------|
| صفحه سفید / خطای ۵۰۰ | مجوز `storage` و `bootstrap/cache` را `755` کنید؛ `.env` و `APP_KEY` را در Installer بررسی کنید؛ `storage/logs/laravel.log` را در File Manager مطالعه کنید |
| «پیش‌نیازها برآورده نشده» | اکستنشن مورد نیاز را از قسمت **Select PHP Version** در cPanel فعال کنید |
| خطای اتصال دیتابیس | نام میزبان را `localhost` بگذارید؛ کاربر را با All Privileges به دیتابیس اضافه کنید |
| CSS/JS بارگذاری نمی‌شود | Document Root به `public/` تنظیم شده باشد؛ وجود `public/build/` را بررسی کنید |
| بکاپ به ربات ارسال نشود | توکن و `chat_id` را در تنظیمات بررسی کنید؛ حداقل یک پیام به ربات ارسال کرده باشید؛ اجرای Cron را در cPanel چک کنید |
| رزرو همزمان رد نشد | بررسی کنید Migrationها شامل `appointment_slot_locks` و `UNIQUE(doctor_id, slot_start_at)` اجرا شده باشند |

---

## 9. چک‌لیست امنیتی پس از نصب

- [ ] `/` به `/login` هدایت می‌شود و `/install` در دسترس نیست.
- [ ] HTTPS الزامی و کوکی‌ها `Secure` و `HttpOnly`اند.
- [ ] رمز پیش‌فرض مدیر تغییر یافته و حساب‌های آزمایشی حذف شده‌اند.
- [ ] `.htaccess` پوشه‌های حساس فعال و Directory Listing غیرفعال است.
- [ ] Cron Job `schedule:run` ثبت و بکاپ آزمایشی به ربات ارسال شده است.
- [ ] وایت‌لیبل، منطقه زمانی `Asia/Tehran` و سقف ۳ حیوان ویزیت‌نشده تنظیم شده‌اند.

---

## 10. مستندات مرتبط

- [معماری و امنیت](01-architecture.md)
- [طراحی دیتابیس](02-database-schema.md)
- [برنامه فازها و تسک‌ها](progress.md)
