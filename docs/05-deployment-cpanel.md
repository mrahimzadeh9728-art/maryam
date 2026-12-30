# ۰۵ — راهنمای استقرار و نصب روی cPanel

## پیش‌نیازهای سرور (که Web Installer بررسی می‌کند)

- PHP **8.2 یا بالاتر** (حداقل 8.1).
- اکستنشن‌های اجباری: `pdo_mysql`, `mysqli`, `mbstring`, `openssl`, `curl`, `fileinfo`, `gd`, `zip`, `intl`.
- اکستنشن‌های اختیاری: `bcmath`, `exif`.
- MySQL/MariaDB **10.6+** (یا MySQL 8).
- دسترسی نوشتن به پوشه‌های: `storage`, `bootstrap/cache`, `public/install-tmp`.
- بدون نیاز به SSH، Composer، Node.js یا npm.

## مراحل نصب (تصویری)

1. فایل **ZIP** را در **File Manager** هاست آپلود و Extract کنید.
2. آدرس دامنه را باز کنید → به صورت خودکار به `/install` هدایت می‌شوید.
3. **گام ۱ — بررسی پیش‌نیازها:** نسخه PHP، اکستنشن‌ها، دسترسی پوشه‌ها. در صورت نبود، راهنمای رفع نمایش داده می‌شود.
4. **گام ۲ — اطلاعات دیتابیس:** هاست، نام دیتابیس، کاربر، رمز عبور. فایل `.env` به صورت خودکار ساخته می‌شود.
5. **گام ۳ — Migration و Seeder:** اجرای خودکار Migrationها، ساخت نقش‌ها/مجوزها/تنظیمات پیش‌فرض.
6. **گام ۴ — حساب مدیر اصلی:** ایمیل و رمز عبور مدیر.
7. **گام ۵ — قفل نصب:** پوشه `install` به صورت خودکار غیرفعال/قفل می‌شود (فایل قفل `storage/install.lock` ساخته و Route نصب بسته می‌شود).
8. هدایت به `/login`.

## پس از نصب

- **Cron Job در cPanel:**
  - `schedule:run` → هر ۵ دقیقه (یا هر ساعت): `* * * * *` / `*/5 * * * *` → `php /path/to/artisan schedule:run`.
  - بکاپ روزانه → `0 3 * * *` → `php /path/to/artisan backup:run --send`.
- **Queue:** درایور `database` (به جای Redis) — Jobهای ارسال اعلان/بکاپ در جدول `jobs`.
- **Storage:** نیازی به `storage:link` نیست؛ آپلودها در `storage/app/uploads` و از طریق Controller با مجوز سرو می‌شوند.
- **Cache:** دستور پاک‌سازی از طریق پنل (دکمه «پاک‌سازی کش» در تنظیمات) به جای `artisan` در ترمینال.

## امنیت فایل‌ها در cPanel

`.htaccess` در ریشه پروژه:

```apache
<Files .env>
  Order allow,deny
  Deny from all
</Files>
<FilesMatch "^(composer\.(json|lock)|artisan|.*\.log)$">
  Order allow,deny
  Deny from all
</FilesMatch>
```

و در پوشه‌های حساس (`storage`, `install`, `backups`):

```apache
Order allow,deny
Deny from all
```

پوشه `install` پس از نصب با فایل `storage/install.lock` کنترل می‌شود؛ در صورت نصب مجدد، ابتدا قفل را حذف کنید.

## بکاپ و Restore

- بکاپ خودکار روزانه ساعت ۳ بامداد (قابل تنظیم) → فایل ZIP در `storage/app/backups` + ارسال به ربات تلگرام/بله.
- بکاپ دستی از پنل: «بکاپ → ایجاد بکاپ دستی».
- Restore از پنل: انتخاب فایل بکاپ + تأیید (فقط برای `admin`).

## تغییر دامنه / جابه‌جایی

اگر دامنه تغییر کرد، مقادیر `APP_URL` و `ASSET_URL` در `.env` (یا از طریق پنل) به روز شوند. نیازی به دستور ترمینالی نیست.

## عیب‌یابی

| مشکل | راه‌حل |
|------|--------|
| خطای 500 | بررسی `storage/logs/laravel.log` + دسترسی‌ها + `APP_DEBUG=false` |
| صفحه نصب دوباره باز شد | فایل `storage/install.lock` وجود دارد؟ |
| بکاپ ارسال نشد | توکن و chat_id ربات + Cron |
| تاریخ اشتباه | `APP_TIMEZONE=Asia/Tehran` |
| آپلود عکس کار نکرد | اکستنشن `gd`/`fileinfo` + محدودیت حجم در `.user.ini` |

## فایل `.user.ini` (اختیاری، در ریشه)

```ini
memory_limit = 256M
upload_max_filesize = 32M
post_max_size = 32M
max_execution_time = 300
```
