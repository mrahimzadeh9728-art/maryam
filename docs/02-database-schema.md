# 🗄️ طراحی پایگاه‌دادهٔ «پت‌یار»

## ۱. قراردادها و اصول

- **موتور:** InnoDB (تراکنش، کلید خارجی، قفل سطری).
- **مرتب‌سازی:** `utf8mb4_unicode_ci` برای پشتیبانی کامل از فارسی.
- **نام‌گذاری:** `snake_case`، جداول جمع انگلیسی، کلیدها `table_id`.
- **تاریخ:** همهٔ ستون‌های زمانی **میلادی** (`DATE` / `DATETIME` / `TIME`). منطقهٔ زمانی در تنظیمات (`timezone`، پیش‌فرض `Asia/Tehran`).
- **کلید اصلی:** `id BIGINT UNSIGNED AUTO_INCREMENT`.
- **حذف:** در جداول حساس `deleted_at` (Soft Delete)؛ در جداول رابطه‌ای/منطقی حذف واقعی کنترل‌شده.
- **ویرایش‌پذیری:** `created_at`، `updated_at` در همهٔ جداول.
- **بدون ORM سنگین:** دسترسی با PDO + Query Builder سفارشی؛ تمام مقدارها پارامتربندی‌شده.

---

## ۲. نمودار روابط (ERD)

```mermaid
erDiagram
    USERS ||--o{ CUSTOMERS : "user_id (login اختیاری)"
    ROLES ||--o{ USERS : role_id
    ROLES }o--|| ROLE_PERMISSIONS : ""
    PERMISSIONS ||--o{ ROLE_PERMISSIONS : ""
    USERS ||--o{ CUSTOMERS : assigned_doctor_id
    CUSTOMERS ||--o{ ANIMALS : customer_id
    ANIMAL_TYPES ||--o{ ANIMALS : animal_type_id
    BREEDS ||--o{ ANIMALS : breed_id
    ANIMALS ||--o{ MEDICAL_RECORDS : animal_id
    ANIMALS ||--o{ VACCINATIONS : animal_id
    ANIMALS ||--o{ INSURANCES : animal_id
    ANIMALS ||--o{ ANIMAL_PASSPORTS : animal_id
    USERS ||--o{ MEDICAL_RECORDS : doctor_id
    USERS ||--o{ DOCTOR_DISEASES : doctor_id
    MEDICAL_RECORDS }o--|| MEDICAL_RECORD_DISEASES : ""
    DOCTOR_DISEASES ||--o{ MEDICAL_RECORD_DISEASES : ""
    VACCINES ||--o{ VACCINATIONS : vaccine_id
    USERS ||--o{ DOCTOR_SCHEDULES : doctor_id
    USERS ||--o{ DOCTOR_TIMEOFFS : doctor_id
    USERS ||--o{ SHIFTS : user_id
    ANIMALS ||--o{ APPOINTMENTS : animal_id
    CUSTOMERS ||--o{ APPOINTMENTS : customer_id
    USERS ||--o{ APPOINTMENTS : doctor_id
    APPOINTMENT_RECURRENCES ||--o{ APPOINTMENTS : recurrence_id
    USERS ||--o{ NOTIFICATIONS : user_id
    CUSTOMERS ||--o{ NOTIFICATIONS : customer_id
```

> نکته: رابطهٔ `USERS → CUSTOMERS` هم به‌صورت `users.id = customers.user_id` (برای ورود مشتری) و هم `users.id = customers.assigned_doctor_id` (برای اختصاص پزشک). در نمودار برای ساده‌سازی یک بار نمایش داده شده است.

---

## ۳. جداول

### ۳.۱. هویت، نقش و دسترسی

#### `users`
| ستون | نوع | توضیح |
|---|---|---|
| id | BIGINT UNSIGNED PK | |
| name | VARCHAR(100) | نام و نام خانوادگی |
| email | VARCHAR(190) UNIQUE | ایمیل (یکتا) |
| phone | VARCHAR(20) UNIQUE NULL | تلفن همراه (یکتا) |
| password_hash | VARCHAR(255) | `password_hash` با bcrypt/argon2id |
| role_id | BIGINT UNSIGNED FK→roles | نقش |
| status | ENUM('active','inactive') | پیش‌فرض `active` |
| avatar_path | VARCHAR(255) NULL | تصویر پروفایل |
| last_login_at | DATETIME NULL | آخرین ورود |
| last_login_ip | VARCHAR(45) NULL | IP آخرین ورود |
| failed_login_attempts | TINYINT UNSIGNED | شمارش تلاش ناموفق |
| locked_until | DATETIME NULL | پایان قفل موقت |
| must_change_password | TINYINT(1) | اجبار تغییر رمز |
| created_by | BIGINT UNSIGNED NULL | ایجادکننده |
| created_at / updated_at / deleted_at | TIMESTAMP | |

ایندکس‌ها: `email` (یکتا)، `phone` (یکتا)، `role_id`، `status`.

#### `roles`
`id`, `name` (یکتا: `admin`,`doctor`,`reception`,`customer`), `title` (فارسی), `description`, `is_system` (غیرقابل حذف), `created_at`, `updated_at`.

#### `permissions`
`id`, `name` (یکتا، مثل `customers.view`)، `title` (فارسی)، `group_name` (دسته‌بندی نمایشی)، `description`, `created_at`.

#### `role_permissions`
`role_id`, `permission_id` — PK مرکب؛ FKهای cascade.

#### `password_reset_tokens`
`id`, `user_id` FK، `token_hash`، `expires_at`, `used_at` NULL, `created_at`.

#### `login_attempts`
`id`, `identifier` (ایمیل/تلفن)، `ip` VARCHAR(45)، `is_success`، `created_at`.
ایندکس: `(identifier, created_at)`، `(ip, created_at)` — پشتیبان محدودسازی Brute-force و لاگ امنیتی.

---

### ۳.۲. مشتریان و حیوانات

#### `customers`
| ستون | نوع | توضیح |
|---|---|---|
| id | BIGINT UNSIGNED PK | |
| user_id | BIGINT UNSIGNED NULL UNIQUE | حساب ورود پنل مشتری |
| first_name | VARCHAR(100) | |
| last_name | VARCHAR(100) | |
| national_code | VARCHAR(10) NULL UNIQUE | کد ملی |
| phone | VARCHAR(20) NULL | تلفن ثابت |
| mobile | VARCHAR(20) NULL | موبایل |
| email | VARCHAR(190) NULL | |
| address | TEXT NULL | |
| city | VARCHAR(100) NULL | |
| postal_code | VARCHAR(20) NULL | |
| assigned_doctor_id | BIGINT UNSIGNED NULL FK→users | پزشک اختصاص‌یافته |
| status | ENUM('active','inactive') | |
| source | VARCHAR(50) NULL | منشأ جذب (مراجعه، وب‌سایت، ...) |
| notes | TEXT NULL | |
| created_by | BIGINT UNSIGNED NULL | |
| created_at / updated_at / deleted_at | TIMESTAMP | |

ایندکس‌ها: `user_id`، `assigned_doctor_id`، `mobile`، `national_code`، جستجوی `first_name`/`last_name` با `FULLTEXT` (اختیاری).

#### `animal_types`
`id`, `name` (یکتا: سگ، گربه، پرنده، ...)، `category` (پستاندار/پرنده/خزنده/ماهی/سایر)، `is_active`، `sort_order`, `created_at`, `updated_at`.

#### `breeds`
`id`, `animal_type_id` FK، `name`, `is_active`, UNIQUE(`animal_type_id`,`name`).

#### `animals`
| ستون | نوع | توضیح |
|---|---|---|
| id | BIGINT UNSIGNED PK | |
| customer_id | BIGINT UNSIGNED FK | صاحب |
| animal_type_id | BIGINT UNSIGNED FK | نوع حیوان |
| breed_id | BIGINT UNSIGNED NULL FK | نژاد |
| name | VARCHAR(100) | نام حیوان |
| gender | ENUM('male','female','unknown') | جنسیت |
| birth_date | DATE NULL | تاریخ تولد (میلادی) |
| weight | DECIMAL(6,2) NULL | وزن (کیلوگرم) |
| color | VARCHAR(50) NULL | رنگ |
| microchip | VARCHAR(50) NULL UNIQUE | شماره میکروچیپ |
| photo_path | VARCHAR(255) NULL | مسیر عکس (خارج از public) |
| allergies | TEXT NULL | حساسیت‌ها |
| notes | TEXT NULL | توضیحات |
| first_visit_at | DATETIME NULL | اولین ویزت ثبت‌شده (پروکسی «ویزیت‌نشده») |
| status | ENUM('active','deceased','inactive') | |
| created_at / updated_at / deleted_at | TIMESTAMP | |

ایندکس‌ها: `customer_id`, `animal_type_id`, `microchip` (یکتا), `first_visit_at`.

#### `insurances`
`id`, `animal_id` FK, `company_name`, `policy_number`, `start_date` DATE, `end_date` DATE NULL, `notes`, `file_path` NULL, `created_at`, `updated_at`.

#### `animal_passports`
`id`, `animal_id` FK, `passport_number`, `issue_date` DATE, `expiry_date` DATE NULL, `notes`, `file_path` NULL, `created_at`, `updated_at`.

---

### ۳.۳. پروندهٔ پزشکی و واکسن

#### `medical_records`
| ستون | نوع | توضیح |
|---|---|---|
| id | BIGINT UNSIGNED PK | |
| animal_id | BIGINT UNSIGNED FK | |
| customer_id | BIGINT UNSIGNED FK | دینورمال‌شده برای کوئری سریع |
| doctor_id | BIGINT UNSIGNED FK | پزشک معالج |
| visit_date | DATETIME | تاریخ ویزیت (میلادی) |
| reason | VARCHAR(255) | دلیل مراجعه |
| chief_complaint | TEXT | شکایت اصلی |
| examination | TEXT | معاینه |
| diagnosis | TEXT | تشخیص |
| treatment | TEXT | درمان |
| prescriptions | TEXT | تجویزها |
| notes | TEXT | یادداشت |
| weight | DECIMAL(6,2) NULL | وزن در ویزیت |
| temperature | DECIMAL(4,1) NULL | دما |
| next_visit_date | DATE NULL | مراجعهٔ بعدی |
| status | ENUM('draft','finalized') | پیش‌نویس/نهایی |
| created_by | BIGINT UNSIGNED | |
| created_at / updated_at / deleted_at | TIMESTAMP | |

ایندکس‌ها: `animal_id`، `doctor_id`، `visit_date`، `customer_id`.

#### `doctor_diseases` (بیماری‌های اختصاصی هر پزشک)
`id`, `doctor_id` FK, `name` VARCHAR(150), `description` TEXT, `is_active`, `created_at`, UNIQUE(`doctor_id`,`name`).

#### `medical_record_diseases`
`record_id` FK, `disease_id` FK — PK مرکب؛ پیوند سوابق به بیماری‌های اختصاصی.

#### `vaccines`
`id`, `name`, `description`, `default_interval_days` INT NULL, `is_active`, `created_at`, `updated_at`.

#### `vaccinations`
`id`, `animal_id` FK, `vaccine_id` FK, `doctor_id` FK NULL, `medical_record_id` FK NULL, `vaccination_date` DATE, `next_due_date` DATE NULL, `dose` VARCHAR(50), `notes`, `created_at`, `updated_at`.
ایندکس‌ها: `animal_id`, `next_due_date`.

---

### ۳.۴. زمان، شیفت و تعطیلات

#### `clinic_working_hours`
`id`, `day_of_week` TINYINT (۰=شنبه تا ۶=جمعه), `start_time` TIME, `end_time` TIME, `is_closed` TINYINT(1), `slot_duration_minutes` INT NULL, UNIQUE(`day_of_week`).

#### `doctor_schedules`
| ستون | نوع | توضیح |
|---|---|---|
| id | BIGINT UNSIGNED PK | |
| doctor_id | BIGINT UNSIGNED FK | |
| day_of_week | TINYINT | ۰=شنبه |
| start_time / end_time | TIME | بازهٔ کاری |
| visit_duration_minutes | INT | مدت هر ویزیت |
| break_minutes | INT | استراحت بین ویزیت‌ها |
| is_active | TINYINT(1) | |
| valid_from | DATE NULL | اعتبار از |
| valid_to | DATE NULL | اعتبار تا |
| created_at / updated_at | TIMESTAMP | |

UNIQUE(`doctor_id`,`day_of_week`,`valid_from`).

#### `shifts`
`id`, `user_id` FK, `shift_date` DATE, `start_time` TIME, `end_time` TIME, `type` VARCHAR(50), `notes`, `created_at`, `updated_at`. ایندکس (`user_id`,`shift_date`).

#### `holidays` (تعطیلات عمومی کلینیک)
`id`, `name`, `start_date` DATE, `end_date` DATE, `is_annual` TINYINT(1), `description`, `created_at`.

#### `doctor_timeoffs` (تعطیلات اختصاصی پزشک)
`id`, `doctor_id` FK, `start_datetime` DATETIME, `end_datetime` DATETIME, `reason`, `created_by`, `created_at`. ایندکس (`doctor_id`,`start_datetime`,`end_datetime`).

---

### ۳.۵. نوبت‌دهی

#### `appointments`
| ستون | نوع | توضیح |
|---|---|---|
| id | BIGINT UNSIGNED PK | |
| animal_id | BIGINT UNSIGNED FK | |
| customer_id | BIGINT UNSIGNED FK | |
| doctor_id | BIGINT UNSIGNED FK | |
| appointment_date | DATE | تاریخ نوبت (میلادی) |
| start_time / end_time | TIME | بازه |
| status | ENUM('pending','confirmed','cancelled','completed','no_show') | پیش‌فرض `pending` |
| source | ENUM('customer','doctor','reception') | ایجادکننده |
| reason | VARCHAR(255) | |
| notes | TEXT | |
| created_by_user_id | BIGINT UNSIGNED | |
| confirmed_by_user_id / confirmed_at | | تأیید |
| cancelled_by_user_id / cancelled_at / cancel_reason | | لغو |
| completed_by_user_id / completed_at | | انجام‌شده |
| reminder_sent_at | DATETIME NULL | |
| slot_active | TINYINT NULL | ۱ برای نوبت‌های فعال (pending/confirmed)؛ `NULL` برای غیرفعال |
| recurrence_id | BIGINT UNSIGNED NULL FK | در صورت رزرو دوره‌ای |
| created_at / updated_at / deleted_at | TIMESTAMP | |

**محدودیت یکتای ضدتداخل:**
```sql
UNIQUE KEY uq_active_slot (doctor_id, appointment_date, start_time, slot_active)
```
چون `slot_active` برای نوبت‌های لغوشده/کامل‌شده `NULL` است و ایندکس یکتای MySQL چندین `NULL` را می‌پذیرد، این constraint فقط نوبت‌های *فعال* روی یک اسلات را محدود می‌کند. در کنار آن، درج/به‌روزرسانی اسلات در یک تراکنش با `SELECT ... FOR UPDATE` روی بازهٔ زمانی پزشک انجام می‌شود.

ایندکس‌ها: (`doctor_id`,`appointment_date`), (`customer_id`,`appointment_date`), (`animal_id`), (`status`), (`slot_active`).

#### `appointment_recurrences` (رزروهای دوره‌ای واکسن)
`id`, `animal_id` FK, `vaccine_id` FK, `doctor_id` FK, `start_date` DATE, `interval_type` ENUM('monthly','yearly','custom'), `interval_value` INT, `total_doses` INT, `doses_done` INT DEFAULT 0, `status` ENUM('active','completed','cancelled'), `next_due_date` DATE, `created_by`, `created_at`, `updated_at`.

---

### ۳.۶. اعلان‌ها، لاگ و مانیتورینگ

#### `notifications`
`id`, `user_id` NULL FK, `customer_id` NULL FK, `type` VARCHAR(50), `title`, `body`, `action_url` VARCHAR(255), `is_read` TINYINT(1) DEFAULT 0, `read_at` DATETIME NULL, `created_at`.
ایندکس: (`user_id`,`is_read`), (`customer_id`,`is_read`).

#### `activity_logs` (Audit Trail)
`id`, `user_id` NULL, `customer_id` NULL, `role_name` VARCHAR(50), `action` VARCHAR(50) (create/update/delete/login/logout/...)، `entity_type` VARCHAR(50), `entity_id` BIGINT, `description`, `ip` VARCHAR(45), `user_agent`, `old_values` JSON NULL, `new_values` JSON NULL, `created_at`.
ایندکس‌ها: (`user_id`,`created_at`), (`entity_type`,`entity_id`), (`action`,`created_at`), (`created_at`).

#### `system_logs`
`id`, `level` ENUM('debug','info','notice','warning','error','critical'), `channel` VARCHAR(50), `message` TEXT, `context` JSON NULL, `ip` VARCHAR(45) NULL, `user_id` BIGINT NULL, `created_at`.
ایندکس‌ها: (`level`,`created_at`), (`created_at`).

---

### ۳.۷. تنظیمات، بکاپ و زیرساخت

#### `settings`
| ستون | نوع | توضیح |
|---|---|---|
| id | BIGINT UNSIGNED PK | |
| `key` | VARCHAR(100) UNIQUE | مثلاً `clinic.name` |
| value | TEXT NULL | مقدار |
| `group` | VARCHAR(50) | clinic/booking/notification/backup/white_label/... |
| type | ENUM('string','int','float','bool','json') | |
| is_encrypted | TINYINT(1) | برای توکن‌ها |
| updated_at | TIMESTAMP | |

کلیدهای کلیدی: `clinic.name`, `clinic.phone`, `clinic.address`, `timezone` (پیش‌فرض `Asia/Tehran`)، `week_start_day` (پیش‌فرض ۰=شنبه)، `booking.daily_limit_per_customer`, `booking.weekly_limit_per_customer`, `booking.max_unvisited_animals` (پیش‌فرض ۳)، `security.max_login_attempts`, `security.lockout_minutes`, `white_label.logo`, `white_label.primary_color`, `notification.telegram_bot_token`, `notification.telegram_chat_id`, `notification.bale_bot_token`, `backup.enabled`, `backup.keep_days`, ...

#### `backups`
`id`, `type` ENUM('auto','manual'), `file_name`, `file_path`, `size` BIGINT, `status` ENUM('success','failed'), `error` TEXT NULL, `created_by` BIGINT NULL, `created_at`.

#### `cron_logs`
`id`, `job` VARCHAR(50), `started_at`, `finished_at`, `status` ENUM('success','failed'), `message` TEXT, `created_at`.

#### `migrations`
`id`, `migration` VARCHAR(190) UNIQUE, `batch` INT, `ran_at` TIMESTAMP.

#### `uploads`
`id`, `entity_type` VARCHAR(50), `entity_id` BIGINT, `file_name`, `path`, `mime`, `size` BIGINT, `uploaded_by` BIGINT NULL, `created_at`.

---

## ۴. قواعد یکپارچگی و رفتار

| قاعده | پیاده‌سازی |
|---|---|
| یکتایی میکروچیپ | UNIQUE در DB + اعتبارسنجی در فرم |
| یکتایی اسلات نوبت | UNIQUE(doctor,date,start,slot_active) + تراکنش + FOR UPDATE |
| عدم رزرو در تعطیلات | کنترل در BookingPolicy و کوئری کاندیدایی اسلات |
| سقف رزرو روزانه/هفتگی | BookingPolicy (کوئری شمارش) + پیام خطای کاربرپسند |
| سقف حیوانات ویزیت‌نشده | BookingPolicy با `animals.first_visit_at IS NULL` |
| حذف مشتریی با داده | فقط Soft Delete؛ جلوگیری از حذف سخت در صورت وجود وابستگی |
| تغییر روزشده `first_visit_at` | زمان ثبت اولین `medical_record` برای حیوان |
| تغییر وضعیت نوبت | فقط از طریق اکشن‌های مجاز + ثبت Audit |
| حفظ توکن‌ها | رمزنگاری در `settings` با `is_encrypted=1` |

---

## ۵. نکات تقویم و زمان

- تمام محاسبات اسلات و تداخل با **DATETIME/TIME میلادی** انجام می‌شود.
- تبدیل شمسی فقط در لایهٔ نمایش (Helper `jdate()` / کلاس `Domain\Jalali`).
- ذخیرهٔ روزهای هفته با `day_of_week` عددی (۰=شنبه) تا مستقل از فرمت نمایش باشد.
- منطقهٔ زمانی برای محاسبات «امروز/فردا» از `settings.timezone` استفاده می‌شود و در DB به‌صورت تاریخ میلادی ذخیره می‌شود.

---

## ۶. داده‌های اولیه (Seederها)

1. نقش‌های پایه: `admin`, `doctor`, `reception`, `customer`.
2. مجوزهای استاندارد + اتصال به نقش‌ها (ماتریس فاز ۰).
3. انواع حیوان پیش‌فرض: سگ، گربه، پرنده، خزنده، جونده، سایر.
4. واکسن‌های پیش‌فرض (نمونه): بیماری ویروسی سگ (DHPP)، بیماری ویروسی گربه (FVRCP)، رابیز.
5. تنظیمات پیش‌فرض (`timezone`, سقف‌ها، ساعات کاری).
6. کاربر مدیر اولیه (ساخته توسط نصب‌کننده، نه Seeder).
