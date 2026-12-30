# ۰۲ — طراحی دیتابیس، ERD و روابط

## اصول طراحی

- **موتور:** InnoDB (Transaction + Foreign Key + Locking).
- **Collation:** `utf8mb4_unicode_ci` (پشتیبانی کامل از فارسی و ایموجی).
- **تاریخ:** همه ستون‌های زمانی به‌صورت **میلادی (Gregorian)** ذخیره می‌شوند؛ نمایش و ورودی کاربر به‌صورت **شمسی (جلالی)**. تبدیل در لایه برنامه انجام می‌شود.
- **Timezone پیش‌فرض:** `Asia/Tehran` (قابل تنظیم از تنظیمات).
- **Soft Delete:** جداول مشتری، حیوان، سوابق پزشکی و نوبت‌ها `deleted_at` دارند.
- **Audit:** هر جدول حساس `created_by` / `updated_by` دارد؛ تغییرات در `audit_logs` ثبت می‌شود.
- **کلید اصلی:** همه جداول `id` از نوع `BIGINT UNSIGNED AUTO_INCREMENT`.

## ERD (خلاصه روابط)

```mermaid
erDiagram
    USERS ||--o{ CUSTOMERS : "یک حساب می‌تواند مشتری باشد"
    USERS ||--o{ DOCTORS : "یک حساب می‌تواند پزشک باشد"
    USERS }o--|| ROLES : "نقش کاربر"
    ROLES }o--o{ PERMISSIONS : "مجوزهای نقش"
    CUSTOMERS ||--o{ PETS : "چند حیوان"
    PET_TYPES ||--o{ PETS : "نوع حیوان"
    CUSTOMERS }o--o{ DOCTORS : "اختصاص پزشک به مشتری"
    PETS ||--o{ MEDICAL_RECORDS : "پرونده پزشکی"
    DOCTORS ||--o{ MEDICAL_RECORDS : "پزشک ثبت‌کننده"
    DISEASES ||--o{ MEDICAL_RECORDS : "بیماری اختصاصی پزشک"
    PETS ||--o{ VACCINATIONS : "واکسیناسیون"
    PETS ||--o{ APPOINTMENTS : "نوبت"
    DOCTORS ||--o{ APPOINTMENTS : "نوبت پزشک"
    DOCTORS ||--o{ DOCTOR_WORK_HOURS : "ساعات کاری"
    DOCTORS ||--o{ DOCTOR_TIME_SETTINGS : "تنظیمات زمانی"
    APPOINTMENTS ||--o{ APPOINTMENT_SERIES : "رزرو دوره‌ای"
    CLINIC_WORK_HOURS ||--o{ SHIFTS : "شیفت‌ها"
    USERS ||--o{ AUDIT_LOGS : "فعالیت"
    USERS ||--o{ LOGIN_LOGS : "ورود و خروج"
    USERS ||--o{ NOTIFICATIONS : "اعلان"
    BACKUPS ||--o{ BACKUP_LOGS : "گزارش ارسال"
```

## جداول اصلی

### users
ستون‌ها: `id`, `name`, `email`, `phone`, `password`, `role_id`, `status` (active/inactive), `last_login_at`, `last_login_ip`, `created_at`, `updated_at`, `deleted_at`.

### roles / permissions / role_user / permission_role
- `roles`: admin, doctor, customer, reception.
- `permissions`: منابع دقیق مانند `customers.view`, `pets.edit`, `appointments.create`, `reports.export`, `settings.manage`.
- RBAC در `03-roles-permissions.md` تکمیل می‌شود.

### pet_types
`id`, `name` (سگ، گربه، پرنده، خزنده و...), `icon`, `is_active`, `sort_order`. قابل تعریف توسط مدیر.

### customers
`id`, `user_id`, `first_name`, `last_name`, `national_code`, `phone`, `mobile`, `email`, `address`, `city`, `postal_code`, `referral_source`, `notes`, `assigned_doctor_id`, `is_active`, `created_at`, `updated_at`, `deleted_at`.

### pets
`id`, `customer_id`, `pet_type_id`, `name`, `species`, `breed`, `gender` (male/female), `birth_date`, `weight`, `color`, `microchip_number`, `allergies`, `notes`, `photo_path`, `has_insurance`, `insurance_number`, `insurance_expire_at`, `has_passport`, `passport_number`, `is_active`, `created_at`, `updated_at`, `deleted_at`.

> **«ویزیت‌نشده»:** حیوانی که هیچ `medical_record` تکمیل‌شده‌ای ندارد. این وضعیت در پنل مشتری با استایل متمایز و سقف قابل تنظیم (پیش‌فرض ۳) مدیریت می‌شود.

### medical_records
`id`, `pet_id`, `doctor_id`, `visit_date`, `chief_complaint`, `diagnosis`, `treatment`, `prescription`, `weight_at_visit`, `temperature`, `next_visit_at`, `status` (visited/pending), `created_by`, `created_at`, `updated_at`, `deleted_at`.

### diseases (بیماری اختصاصی هر پزشک)
`id`, `doctor_id`, `name`, `description`, `is_active`, `created_at`, `updated_at`. هر پزشک فقط بیماری‌های خود را می‌بیند/تعریف می‌کند.

### vaccinations / treatments
`vaccinations`: `pet_id`, `vaccine_name`, `doctor_id`, `given_at`, `next_due_at`, `notes`.
`treatments`: `medical_record_id`, `title`, `description`, `performed_at`, `cost`.

### appointments
`id`, `doctor_id`, `pet_id`, `customer_id`, `booked_by` (customer/doctor/reception), `starts_at` (میلادی), `ends_at` (میلادی), `visit_type`, `status` (pending/confirmed/cancelled/completed/no_show), `cancel_reason`, `series_id`, `created_at`, `updated_at`, `deleted_at`.

**Unique Constraint کلیدی:** `UNIQUE(doctor_id, starts_at, deleted_at)` — جلوگیری در سطح دیتابیس از رزرو همزمان (حتی با درخواست‌های موازی). همراه با Transaction و قفل ردیفی روی اسلات‌های پزشک (فاز ۶).

### appointment_slots (اسلات‌های قابل رزرو)
`id`, `doctor_id`, `date` (میلادی), `starts_at`, `ends_at`, `is_booked`, `is_blocked`, `version`. اسلات‌ها از ساعات کاری پزشک تولید می‌شوند و با قفل به‌روز می‌شوند.

### appointment_series (رزروهای دوره‌ای)
`id`, `doctor_id`, `pet_id`, `interval_type` (monthly/yearly/custom), `interval_days`, `start_date`, `end_date`, `total_count`, `status`, `created_at`. برای واکسن‌های زمان‌بندی‌شده.

### clinic_work_hours / shifts / doctor_work_hours / doctor_time_settings
- `clinic_work_hours`: `day_of_week`, `opens_at`, `closes_at`, `is_open`, `break_start`, `break_end`.
- `shifts`: `user_id`, `date`, `start_time`, `end_time`, `label`.
- `doctor_work_hours`: `doctor_id`, `day_of_week`, `opens_at`, `closes_at`, `is_open`, `slot_duration_minutes`, `break_minutes`.
- `doctor_time_settings`: `doctor_id`, `timezone`, `visit_duration`, `break_between`, `max_daily_bookings`, `booking_lead_time_hours`, `allow_online_booking`.

### holidays
`id`, `scope` (clinic/doctor), `doctor_id` (nullable), `date`, `reason`, `is_recurring`, `created_at`.

### customer_doctor_assignments
`id`, `customer_id`, `doctor_id`, `assigned_at`, `assigned_by`, `is_active`. امکان اختصاص پزشک مشخص به هر مشتری.

### settings / white_label
- `settings`: `key`, `group`, `value`, `type`. شامل timezone، سقف رزرو روزانه/هفتگی، سقف حیوانات ویزیت‌نشده، مدت ویزت، ساعات کاری و...
- `white_label`: `system_name`, `logo_path`, `favicon_path`, `primary_color`, `secondary_color`, `login_text`, `contact_phone`, `contact_email`, `address`, `login_logo`.

### audit_logs
`id`, `user_id`, `role`, `action`, `entity_type`, `entity_id`, `old_values` (JSON), `new_values` (JSON), `ip`, `user_agent`, `created_at`.

### login_logs
`id`, `user_id`, `ip`, `user_agent`, `status` (success/failed), `created_at`. پایه محدودسازی Brute-force.

### notifications
`id`, `user_id`, `type` (appointment_confirmed/cancelled/reminder), `title`, `body`, `is_read`, `sent_via` (panel/telegram/bale), `created_at`.

### backups / backup_logs
- `backups`: `id`, `type` (auto/manual), `file_path`, `size`, `status`, `created_at`.
- `backup_logs`: `id`, `backup_id`, `bot` (telegram/bale), `status`, `response`, `created_at`.

### bot_connections
`id`, `bot` (telegram/bale), `bot_token`, `chat_id`, `is_active`, `created_at`.

## ایندکس‌های کلیدی

- `pets(customer_id)`, `pets(pet_type_id)`, `pets(microchip_number)`
- `medical_records(pet_id)`, `medical_records(doctor_id)`, `medical_records(visit_date)`
- `appointments(doctor_id, starts_at)`, `appointments(customer_id, starts_at)`, `appointments(pet_id)`
- `appointment_slots(doctor_id, date, is_booked)`
- `audit_logs(user_id, entity_type, entity_id, created_at)`
- `login_logs(ip, user_id, created_at)`

## قواعد یکپارچگی

- حذف مشتری: حیوانات و نوبت‌هایش Soft Delete می‌شوند؛ سوابق پزشکی باقی می‌ماند.
- حذف پزشک: نوبت‌های آینده لغو می‌شوند (با اعلان)؛ سوابق گذشته حفظ می‌شوند.
- نوبت نمی‌تواند برای حیوان داشتن سوابق ناقص در روز قبل از ساعات کاری ثبت شود (اعتبارسنجی در Booking Engine).
