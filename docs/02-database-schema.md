# 02 — طراحی دیتابیس، ERD و روابط

> **مستند مرجع DDL:** [phase00_schema.sql](../database/schema/phase00_schema.sql)
> **مستندات مرتبط:** [معماری](01-architecture.md) · [نقش‌ها و مجوزها](03-roles-permissions.md)

---

## 1. اصول کلی طراحی

| مورد | تصمیم |
|------|-------|
| موتور | **InnoDB** برای تمام جداول (پشتیبانی از تراکنش، Foreign Key و Row Lock) |
| کاراکترست | `utf8mb4` با Collation `utf8mb4_unicode_ci` (پشتیبانی کامل فارسی، ایموجی و نمادها) |
| کلیدها | `BIGINT UNSIGNED AUTO_INCREMENT`؛ کلیدهای خارجی با `ON DELETE RESTRICT/CASCADE/SET NULL` مناسب |
| **پایایی تاریخچه** | تمام جدول‌های عملیاتی دارای `created_at` / `updated_at`؛ `audit_logs` و `system_logs` **Append-Only** (بدون ویرایش/حذف از طریق اپلیکیشن) |
| حذف نرم | `customers`، `animals`، `appointments`، `users` دارای `deleted_at`؛ سایر جداول حذف فیزیکی یا_history ندارند |
| تاریخ | **ذخیره میلادی (Gregorian)**: `DATETIME`ها همیشه **UTC**، `DATE`ها **تاریخ محلی میلادی** در `Asia/Tehran` (قابل تنظیم)؛ تقویم **جلالی** تنها در لایه نمایش (`morilog/jalali`) |
| ترتیب DDL | جدول‌های مرجع‌شده پیش از جدول‌های ارجاع‌دهنده تعریف شده‌اند تا فایل SQL بتواند یک‌مرحله‌ای در phpMyAdmin cPanel اجرا شود |

### ۱.۱ قرارداد ستون‌های تاریخی

| ستون نمونه | نوع | معنا |
|------------|-----|------|
| `appointments.start_at`, `end_at` | `DATETIME` | UTC میلادی؛ هنگام نمایش به `Asia/Tehran` و سپس جلالی تبدیل می‌شود |
| `appointment_slot_locks.slot_start_at` | `DATETIME` | UTC میلادی روی گرید ۱ دقیقه‌ای |
| `holidays.date`, `shifts.shift_date`, `animals.birth_date` | `DATE` | تاریخ محلی میلادی (بدون ساعت، تبدیل منطقه زمانی ندارد) |
| `doctor_schedules.start_time`, `end_time` | `TIME` | ساعت محلی در منطقه زمانی پزشک |
| `audit_logs.created_at`, `login_attempts.attempt_at` | `DATETIME` | UTC میلادی |

---

## 2. نمودار ERD (Mermaid)

```mermaid
erDiagram
    roles ||--o{ role_permissions : "has"
    permissions ||--o{ role_permissions : "granted_to"
    users ||--o| user_roles : "assigned"
    roles ||--o| user_roles : "assigned_to"
    users ||--o{ sessions : "opens"
    users ||--o{ login_attempts : "attempts"
    users ||--o{ doctor_schedules : "works"
    users ||--o{ shifts : "shifted"
    users ||--o| customers : "panel_account"
    users ||--o{ customers : "assigned_as_doctor"
    customers ||--o{ animals : "owns"
    animal_types ||--o{ breeds : "has"
    animal_types ||--o{ animals : "classifies"
    breeds ||--o{ animals : "optional_breed"
    animals ||--o{ animal_documents : "has_insurance_or_pedigree"
    animals ||--o{ appointments : "books"
    customers ||--o{ appointments : "books"
    users ||--o{ appointments : "doctor_or_creator"
    appointment_series ||--o{ appointments : "generates"
    appointments ||--o{ appointment_slot_locks : "occupies"
    appointments ||--o{ appointment_notifications : "notifies"
    users ||--o{ disease_types : "defines"
    disease_types ||--o{ diseases : "classifies"
    animals ||--o{ diseases : "diagnosed_with"
    users ||--o{ diseases : "diagnoses"
    animals ||--o{ medical_records : "has"
    appointments ||--o{ medical_records : "produces"
    diseases ||--o{ medical_records : "referenced_by"
    animals ||--o{ vaccinations : "receives"
    medical_records ||--o{ vaccinations : "records"
    users ||--o{ notifications : "receives"
    users ||--o{ audit_logs : "acts"
    users ||--o{ backups : "triggers"
    users ||--o{ holidays : "personal_holiday"

    roles {
        BIGINT id PK
        VARCHAR name UK
        VARCHAR label_fa
        TINYINT is_active
    }
    permissions {
        BIGINT id PK
        VARCHAR name UK
        VARCHAR module
    }
    role_permissions {
        BIGINT role_id PK,FK
        BIGINT permission_id PK,FK
    }
    users {
        BIGINT id PK
        VARCHAR name
        VARCHAR mobile UK
        VARCHAR email UK
        VARCHAR password
        ENUM status
        VARCHAR timezone
    }
    user_roles {
        BIGINT user_id PK,FK,UK
        BIGINT role_id FK
    }
    sessions {
        VARCHAR id PK
        BIGINT user_id FK
        CHAR fingerprint_hash
        INT last_activity
    }
    login_attempts {
        BIGINT id PK
        VARCHAR identifier
        VARCHAR ip_address
        DATETIME attempt_at
        DATETIME lock_until
    }
    settings {
        BIGINT id PK
        VARCHAR group
        VARCHAR key
        TEXT value
        ENUM type
    }
    customers {
        BIGINT id PK
        VARCHAR code UK
        BIGINT user_id FK,UK
        VARCHAR full_name
        VARCHAR phone
        BIGINT assigned_doctor_id FK
    }
    animal_types {
        BIGINT id PK
        VARCHAR name
        VARCHAR slug UK
        TINYINT is_active
    }
    breeds {
        BIGINT id PK
        BIGINT animal_type_id FK
        VARCHAR name
    }
    animals {
        BIGINT id PK
        BIGINT customer_id FK
        BIGINT animal_type_id FK
        BIGINT breed_id FK
        VARCHAR name
        VARCHAR microchip_no UK
        DATETIME visited_at
    }
    animal_documents {
        BIGINT id PK
        BIGINT animal_id FK
        ENUM doc_type
        DATE start_date
        DATE end_date
    }
    clinic_hours {
        BIGINT id PK
        TINYINT day_of_week UK
        TIME open_time
        TIME close_time
    }
    doctor_schedules {
        BIGINT id PK
        BIGINT doctor_id FK
        TINYINT day_of_week
        TIME start_time
        SMALLINT visit_duration_min
        SMALLINT buffer_min
    }
    holidays {
        BIGINT id PK
        ENUM scope
        BIGINT doctor_id FK
        DATE date
        BIGINT doctor_key
    }
    shifts {
        BIGINT id PK
        BIGINT staff_id FK
        DATE shift_date
        DATETIME start_at
        DATETIME end_at
    }
    appointment_series {
        BIGINT id PK
        BIGINT customer_id FK
        BIGINT animal_id FK
        BIGINT doctor_id FK
        ENUM interval_unit
        DATE next_occurrence_date
    }
    appointments {
        BIGINT id PK
        VARCHAR code UK
        BIGINT customer_id FK
        BIGINT animal_id FK
        BIGINT doctor_id FK
        DATETIME start_at
        DATETIME end_at
        ENUM status
    }
    appointment_slot_locks {
        BIGINT id PK
        BIGINT doctor_id FK
        DATETIME slot_start_at UK
        BIGINT appointment_id FK
    }
    appointment_notifications {
        BIGINT id PK
        BIGINT appointment_id FK
        BIGINT user_id FK
        ENUM channel
        ENUM status
    }
    disease_types {
        BIGINT id PK
        VARCHAR name
        BIGINT created_by FK
        TINYINT is_global
    }
    diseases {
        BIGINT id PK
        BIGINT animal_id FK
        BIGINT disease_type_id FK
        BIGINT doctor_id FK
        ENUM severity
        ENUM status
    }
    medical_records {
        BIGINT id PK
        BIGINT animal_id FK
        BIGINT appointment_id FK
        BIGINT doctor_id FK
        ENUM record_type
        DATETIME visited_at
    }
    vaccinations {
        BIGINT id PK
        BIGINT animal_id FK
        VARCHAR vaccine_name
        DATETIME administered_at
        DATETIME next_due_at
    }
    notifications {
        BIGINT id PK
        BIGINT user_id FK
        VARCHAR title
        TINYINT is_read
    }
    audit_logs {
        BIGINT id PK
        BIGINT actor_id FK
        VARCHAR action
        ENUM severity
        VARCHAR ip_address
        DATETIME created_at
    }
    system_logs {
        BIGINT id PK
        ENUM level
        TEXT message
        DATETIME created_at
    }
    backups {
        BIGINT id PK
        VARCHAR filename
        BIGINT size_bytes
        ENUM backup_type
        ENUM channel
    }
    jobs {
        BIGINT id PK
        VARCHAR queue
        INT available_at
    }
    failed_jobs {
        BIGINT id PK
        VARCHAR uuid UK
        LONGTEXT exception
    }
```

---

## 3. شرح گروه‌های جدول و قیود کلیدی

### ۳.۱ احراز هویت و RBAC (`roles`, `permissions`, `role_permissions`, `users`, `user_roles`, `sessions`, `login_attempts`)
- `user_roles` با `UNIQUE(user_id)` **دقیقاً یک نقش** را برای هر کاربر تضمین می‌کند؛ مجوزها از طریق `role_permissions` به نقش‌ها متصل‌اند.
- `sessions.fingerprint_hash` حاصل `sha256(ip_address + user_agent)` است و در هر درخواست با مقدار فعلی مقایسه می‌شود (محافظت در برابر Session Hijacking).
- `login_attempts.lock_until` مبنای قفل تدریجی در برابر Brute-force است.

### ۳.۲ تنظیمات (`settings`)
- کلیدها به‌صورت `(group, key)` یکتا هستند؛ گروه‌های پیش‌فرض: `clinic`، `booking`، `limits`، `security`، `whitelabel`، `backup`، `bots`، `notifications`.
- تنظیمات مهم پیش‌فرض: `limits.unvisited_animals_max = 3`، `booking.daily_limit_per_user = 3`، `booking.weekly_limit_per_user = 10`، `app.display_timezone = Asia/Tehran`، `whitelabel.login_text`.
- `is_visible_on_login = 1` فقط برای فیلدهای وایت‌لیبل مجاز به نمایش در صفحه ورود است (بدون نیاز به احراز هویت، بدون افشای اطلاعات حساس).

### ۳.۳ مشتریان و حیوانات (`customers`, `animal_types`, `breeds`, `animals`, `animal_documents`)
- `customers.assigned_doctor_id` پزشک اختصاصی مشتری را تعیین می‌کند و هنگام رزرو، پیش‌فرض انتخاب پزشک است.
- `animals.microchip_no UNIQUE` (چندین `NULL` مجاز است) از ثبت یک میکروچیپ برای دو حیوان جلوگیری می‌کند.
- `animals.visited_at IS NULL` معنای **«ویزیت‌نشده»** است؛ ایندکس ترکیبی `(customer_id, visited_at)` شمارش و فهرست‌سازی را سریع می‌کند. به‌روزرسانی این ستون تنها توسط `AppointmentCompletionService` و `MedicalRecordService` درون تراکنش انجام می‌شود.
- `animal_documents.doc_type` مقادیر `insurance` (بیمه)، `pedigree` (شناسنامه/پدیگره) و `id_card` را پوشش می‌دهد.

### ۳.۴ برنامه کاری (`clinic_hours`, `doctor_schedules`, `holidays`, `shifts`)
- `doctor_schedules`: `visit_duration_min` (مدت معمول ویزیت) و `buffer_min` (استراحت بین ویزیت‌ها) به تفکیک پزشک و روز هفته، با امکان بازه اعتبار (`effective_from/to`).
- `holidays.scope` تعیین می‌کند تعطیلی **عمومی کلینیک** است یا **اختصاصی پزشک**؛ ستون محاسبه‌شده `doctor_key = COALESCE(doctor_id, 0)` امکان تعریف `UNIQUE(scope, doctor_key, date)` را حتی وقتی `doctor_id` تهی است فراهم می‌کند.
- `shifts` با `UNIQUE(staff_id, shift_date)` از ثبت دو شیفت همزمان برای یک کارمند در یک روز جلوگیری می‌کند.

### ۳.۵ رزرواسیون و تضمین عدم تداخل (`appointment_series`, `appointments`, `appointment_slot_locks`, `appointment_notifications`)
- **قانون حیاتی:** قبل از درج `appointments`، سرویس رزرو تمام دقایق بازه `[start_at, end_at + buffer_min)` را در `appointment_slot_locks` با گرید **۱ دقیقه** درج می‌کند.
- `UNIQUE KEY uq_doctor_slot (doctor_id, slot_start_at)` مانع هرگونه هم‌پوشانی حتی با مدت‌های متفاوت و حتی در درخواست‌های موازی می‌شود؛ در صورت برخورد، خطای `1062` به معنای «بازه اشغال است» (HTTP 409) تفسیر می‌شود.
- تراکنش با `SELECT ... FROM doctor_schedules ... FOR UPDATE` آغاز می‌شود تا نویسندگان همزمان برای یک پزشک سریال شوند.
- لغو نوبت در همان تراکنش، ردیف‌های `appointment_slot_locks` مربوط به آن نوبت را حذف می‌کند (`ON DELETE CASCADE`).
- `appointment_series` الگوی رزرو دوره‌ای (ماهانه/سالانه/بازه دلخواه) را نگه می‌دارد؛ Job شبانه تکرار بعدی را از طریق همان `BookingService` ایجاد می‌کند.

### ۳.۶ پرونده پزشکی (`disease_types`, `diseases`, `medical_records`, `vaccinations`)
- **نوع بیماری اختصاصی پزشک:** `disease_types.created_by` به پزشک تعریف‌کننده اشاره می‌کند و `UNIQUE(created_by, name)` از تکرار نام در فهرست همان پزشک جلوگیری می‌کند؛ `is_global=1` برای انواع سراسری تعریف‌شده توسط مدیر است.
- `diseases` تشخیص‌های واقعی هر حیوان را با شدت و وضعیت ثبت می‌کند.
- `medical_records` انواع `examination`، `treatment`، `vaccination`، `follow_up`، `surgery` را پوشش می‌دهد؛ تکمیل آن، `animals.visited_at` را پر می‌کند.
- `vaccinations.next_due_at` مبنای پیشنهاد رزرو دوره‌ای واکسن است.

### ۳.۷ مانیتورینگ، اعلان و بکاپ (`notifications`, `audit_logs`, `system_logs`, `backups`, `jobs`, `failed_jobs`)
- `audit_logs` با فیلترهای `(actor_id, created_at)`، `(actor_role, created_at)`، `(severity, created_at)`، `(ip_address, created_at)` و `(action, created_at)`، نیازمندی «روند فعالیت مشتریان و پزشکان به‌صورت تفکیک‌شده» را پشتیبانی می‌کند؛ `before_json`/`after_json` جزئیات تغییرات حساس را نگه می‌دارند.
- `system_logs` خطاهای اجرایی و استثناءها را با `exception_hash` برای گروه‌بندی ثبت می‌کند.
- `backups` وضعیت، حجم، کانال ارسال (تلگرام/بله) و نتیجه بکاپ‌های دستی و خودکار را ردیابی می‌کند.
- `jobs`/`failed_jobs` صف مبتنی بر دیتابیس را بدون نیاز به Daemon و با Cron Job cPanel اجرا می‌کنند.

---

## 4. نمایه‌سازی و عملکرد

| جدول | ایندکس کلیدی | هدف کوئری |
|------|---------------|-----------|
| `appointments` | `(doctor_id, start_at)`, `(customer_id, start_at)`, `(animal_id, start_at)`, `(status, start_at)` | تقویم پزشک، محدودیت‌های روزانه/هفتگی، پرونده حیوان، گزارش وضعیت |
| `appointment_slot_locks` | `UNIQUE(doctor_id, slot_start_at)` | جلوگیری از تداخل در O(log n) |
| `animals` | `(customer_id, visited_at)` | فهرست و شمارش حیوانات ویزیت‌نشده |
| `medical_records` | `(animal_id, visited_at)`, `(doctor_id, visited_at)` | پرونده پزشکی و کارکرد پزشک |
| `audit_logs` | `(actor_id, created_at)`, `(actor_role, created_at)`, `(ip_address, created_at)` | فیلترهای پیشرفته مانیتورینگ |
| `holidays` | `UNIQUE(scope, doctor_key, date)` | بررسی تعطیلی پیش از رزرو |

> **توصیه مقیاس‌پذیری:** پس از عبور `audit_logs` از ۵ میلیون ردیف، می‌توان پارتیشن‌بندی ماهانه بر اساس `created_at` اضافه کرد (در فاز ۱۲ ارزیابی می‌شود).

---

## 5. Seederهای پیش‌فرض (فاز ۱ و ۲)

1. **نقش‌ها:** `admin`، `doctor`، `receptionist`، `customer`.
2. **مجوزها:** مطابق [ماتریس نقش‌ها و دسترسی‌ها](03-roles-permissions.md).
3. **انواع حیوان:** سگ، گربه، پرنده، خرگوش، خزنده، سایر.
4. **ساعات کاری پیش‌فرض کلینیک:** شنبه تا چهارشنبه ۰۹:۰۰–۱۸:۰۰ (استراحت ۱۳:۰۰–۱۴:۰۰)، پنجشنبه ۰۹:۰۰–۱۳:۰۰، جمعه تعطیل (قابل ویرایش توسط مدیر).
5. **تنظیمات پیش‌فرض:** منطقه زمانی `Asia/Tehran`، سقف حیوانات ویزیت‌نشده `3`، سقف رزرو روزانه `3` و هفتگی `10`، مدت ویزیت پیش‌فرض `30` دقیقه و بافر `10` دقیقه، وایت‌لیبل با نام «کلینیک دامپزشکی».

---

## 6. یکپارچگی با Migrationهای Laravel

فایل `phase00_schema.sql` **مرجع طراحی** است؛ در فاز ۱ معادل آن به‌صورت Migrationهای Laravel (`database/migrations/`) تبدیل می‌شود تا Web Installer بتواند بدون SSH و با `php artisan migrate` تمام جداول را بسازد. تمام نام جداول، ستون‌ها و قیود `UNIQUE` / `FOREIGN KEY` باید دقیقاً با این سند مطابقت داشته باشند و با تست یکپارچگی DDL تأیید شوند.
