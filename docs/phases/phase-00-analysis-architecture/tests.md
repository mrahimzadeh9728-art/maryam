# تست‌های فاز ۰ — نتایج و روند TDD

**فایل تست:** [`tests/phase00/test_phase00.py`](../../../tests/phase00/test_phase00.py)
**دستور اجرا:** `python3 -m unittest discover -s tests/phase00 -v`
**محیط:** Python 3.11 (stdlib) — اعتبارسنجی استاتیک مستندات، DDL، ERD و RBAC بدون نیاز به PHP/MySQL.

## ۱. چرخه TDD (پیش از پیاده‌سازی → پس از پیاده‌سازی)

| مرحله | تعداد تست | نتیجه | توضیح |
|-------|:---------:|:------:|--------|
| **Red** (پیش از نوشتن مستندات و DDL) | ۲۰ | ❌ ۱۲۶ Assertion Failure | تمام فایل‌های هدف وجود نداشتند؛ تست‌ها به‌عنوان مشخصه قابل اجرا نوشته شدند |
| **Green** (پس از پیاده‌سازی فاز ۰) | ۲۰ | ✅ ۲۰ Pass / 0 Fail | تمام مستندات، DDL و فهرست تسک‌ها مطابق تست‌ها تأیید شدند |
| **Self-Review + Improve** | ۲۰ | ✅ ۲۰ Pass | رفع نشانه‌های زبانی ناخواسته، بازبینی ترتیب Foreign Keyها و یکتایی تعطیلات |

## ۲. فهرست تست‌ها و آنچه تضمین می‌کنند

| # | نام تست | هدف و معیار |
|---|---------|-------------|
| 01 | `test_01_required_docs_exist_and_substantial` | وجود و حجم کافی ۷ مستند اجباری |
| 02 | `test_02_overview_covers_scope_and_assumptions` | پوشش ۳ پنل، خصوصیت، فرض‌ها، معیار پذیرش و ۱۱ حوزه عملکردی |
| 03 | `test_03_architecture_stack_and_cpanel_constraints` | PHP 8.1، MySQL/MariaDB، Laravel، Livewire/Alpine، vendor، بدون SSH، Jalaali، Asia/Tehran، Cron |
| 04 | `test_04_architecture_security_and_concurrency` | CSRF، XSS، SQL Injection، Brute-force، Session Hijacking، RBAC، .htaccess، تراکنش/FOR UPDATE/UNIQUE، Slot Locks |
| 05 | `test_05_rbac_matrix_roles_and_scope` | ۴ نقش، ۱۰ ماژول، مجوزهای `.view/.create/.edit/.delete` و قوانین مالکیت |
| 06 | `test_06_ui_ux_guidelines` | RTL، فارسی، Vazirmatn، وایت‌لیبل، وضعیت متمایز ویزیت‌نشده، Modal، DatePicker جلالی، دسترس‌پذیری |
| 07 | `test_07_deployment_cpanel_guide` | ZIP، File Manager، بدون SSH، `/install`، پیش‌نیاز، migrate، Cron، `.htaccess`، تلگرام/بله، Restore |
| 08 | `test_08_progress_catalog_all_phases` | فهرست تمام ۱۴ فاز (۰–۱۳)، چرخه TDD/خودبازبینی، ≥۴۰ تسک اتمیک |
| 09 | `test_09_sql_file_and_engine_charset` | وجود DDL،ENGINE=InnoDB و utf8mb4 در تمام جداول |
| 10 | `test_10_all_required_tables_present` | وجود ۳۱ جدول طراحی‌شده |
| 11 | `test_11_every_table_has_primary_key` | PRIMARY KEY برای تمام جداول |
| 12 | `test_12_foreign_key_targets_exist_and_columns_defined` | صحت تمام ارجاعات Foreign Key و ستون‌های مقصد (>۲۰ رابطه) |
| 13 | `test_13_critical_uniqueness_and_concurrency_constraints` | `UNIQUE(doctor_id, slot_start_at)`، میکروچیپ یکتا، تعطیلات، شیفت، ایندکس نوبت‌ها |
| 14 | `test_14_gregorian_storage_and_timezone_documented` | DATE/DATETIME میلادی، عدم وجود ستون تاریخ جلالی، مستندسازی UTC/Asia/Tehran/ERD |
| 15 | `test_15_erd_covers_all_sql_tables` | حضور تمام جداول SQL در نمودار Mermaid ERD |
| 16 | `test_16_no_shared_hosting_unsafe_sql` | عدم وجود `DROP DATABASE`، charset ۳-byte `utf8` و توابع `mysql_*` |
| 17 | `test_17_task_files_follow_mandatory_template` | ۷ فایل تسک با تمام بخش‌های اجباری، چک‌لیست و وضعیت نهایی ✅ |
| 18 | `test_18_phase_readme_and_tests_summary` | README فاز و سند تست با بخش‌های لازم |
| 19 | `test_19_relative_markdown_links_resolve` | صحت تمام لینک‌های نسبی بین مستندات |
| 20 | `test_20_assumptions_are_explicit` | مستندسازی صریح فرض‌ها (سقف ۳، پذیرش، نقش‌ها، بله) |

## ۳. نتیجه نهایی اجرا

```text
Ran 20 tests in 0.02s
OK
```

> **توضیح محیطی:** در فضای کاری فعلی PHP و MySQL نصب نیستند؛ به‌همین دلیل تست‌های اجرایی فاز ۰ بر اساس اعتبارسنجی ساختاری DDL و مستندات طراحی شده‌اند. از فاز ۱، تست‌های PHPUnit/Laravel همراه با کد نوشته می‌شوند و در محیط دارای PHP 8.1+ و MariaDB (یا روی هاست مقصد) اجرا می‌گردند.
