# 03 — ماتریس نقش‌ها و دسترسی‌ها (RBAC)

> **مستندات مرتبط:** [معرفی پروژه](00-overview.md) · [معماری و امنیت](01-architecture.md) · [طراحی دیتابیس](02-database-schema.md)

---

## 1. اصول کلی

1. **هیچ مسیری بدون ورود قابل دسترسی نیست.** تنها `/login`، `/install` (تا پیش از قفل‌شدن) و فرآیند Cron از طریق خط فرمان هاست درخواست می‌شوند.
2. **حداقل امتیاز (Least Privilege):** هر نقش تنها مجوزهای لازم برای وظیفه خود را دارد.
3. **دو لایه کنترل:**
   - **لایه نقش (Role):** مجوز ریزدانه در `permissions` و `role_permissions` (مثلاً `appointments.confirm`).
   - **لایه مالکیت (Ownership Scope):** Policyهای Laravel مشخص می‌کنند کاربر روی **کدام رکوردها** می‌تواند عمل کند؛ صرف داشتن مجوز `.view` به معنای دسترسی به همه رکوردها نیست.
4. **یک نقش برای هر کاربر:** `user_roles.user_id` یکتاست؛ انتقال نقش تنها توسط مدیر و همراه با ثبت Audit Log امکان‌پذیر است.
5. **تفکیک پنل‌ها:** مسیرهای `/admin/*`، `/doctor/*` و `/customer/*` علاوه بر `auth`، میان‌افزار `role:<role>` دارند و ورود به پنل نامجاز با `403` رد می‌شود.

---

## 2. نقش‌ها و پنل‌های متناظر

| نام نقش | عنوان فارسی | پنل | توضیح |
|---------|-------------|-----|-------|
| `admin` | مدیر کلینیک | Admin | دسترسی کامل به تمام بخش‌ها، تنظیمات، وایت‌لیبل، کاربران، بکاپ، تقویم تجمیعی و مانیتورینگ |
| `receptionist` | پذیرش کلینیک | Admin (محدود) | ثبت مشتری/حیوان، رزرو و لغو نوبت، مشاهده تقویم تجمیعی؛ **بدون** دسترسی به تنظیمات، بکاپ، لاگ‌ها، پرونده پزشکی محرمانه و حذف سوابق |
| `doctor` | پزشک | Doctor | تقویم و ساعات کاری اختصاصی، تأیید/لغو نوبت خود، پرونده پزشکی، تعریف نوع بیماری اختصاصی، مشاهده بیماران ارجاع‌شده |
| `customer` | مشتری | Customer | داشبورد شخصی، «حیوانات من» (افزودن از Modal با رعایت سقف)، تقویم رزرو نوبت، مشاهده سوابق و اعلان‌های خود |

---

## 3. فهرست مجوزها (Permission Catalog)

قالب: `<module>.<action>` — مجموعاً **۵۲ مجوز**.

### ۳.۱ مشتریان (`customers`)
`customers.view` · `customers.view_any` · `customers.create` · `customers.edit` · `customers.delete` · `customers.assign_doctor` · `customers.export`

### ۳.۲ انواع حیوان و نژادها (`animal_types`)
`animal_types.view` · `animal_types.create` · `animal_types.edit` · `animal_types.delete`

### ۳.۳ حیوانات و اسناد (`animals`)
`animals.view` · `animals.view_any` · `animals.create` · `animals.edit` · `animals.delete` · `animals.upload_photo` · `animals.manage_documents`

### ۳.۴ پرونده پزشکی و بیماری‌ها (`medical`)
`medical.view` · `medical.create` · `medical.edit` · `medical.delete` · `medical.export` · `disease_types.create_own` · `disease_types.view_global` · `diseases.create` · `vaccinations.create` · `vaccinations.view`

### ۳.۵ رزرواسیون (`appointments`)
`appointments.view` · `appointments.view_any` · `appointments.create` · `appointments.create_for_other` · `appointments.confirm` · `appointments.cancel` · `appointments.complete` · `appointments.reschedule` · `appointments.view_calendar_any` · `appointments.recurring.manage` · `appointments.export`

### ۳.۶ ساعات کاری، شیفت و تعطیلات (`schedules`)
`schedules.clinic_hours.manage` · `schedules.own.manage` · `schedules.holidays.manage` · `schedules.holidays.own.manage` · `schedules.shifts.manage`

### ۳.۷ داشبورد و گزارش‌گیری (`dashboard`, `reports`)
`dashboard.view` · `dashboard.view_any` · `reports.view` · `reports.excel` · `reports.pdf` · `reports.print`

### ۳.۸ مانیتورینگ (`logs`)
`logs.audit.view` · `logs.audit.view_own` · `logs.system.view` · `logs.export`

### ۳.۹ تنظیمات، کاربران، وایت‌لیبل و بکاپ (`settings`, `users`, `backups`)
`settings.view` · `settings.edit` · `settings.whitelabel.edit` · `settings.limits.edit` · `users.view` · `users.create` · `users.edit` · `users.delete` · `users.change_role` · `backups.view` · `backups.create` · `backups.restore` · `backups.bot_configure`

---

## 4. ماتریس دسترسی

**راهنمای علائم:**
- ✅ = دسترسی کامل در محدوده مجاز نقش
- 🟡 = دسترسی **محدود به مالکیت** (Scoped: فقط رکوردهای خود/بیماران ارجاع‌شده)
- — = بدون دسترسی

| ماژول / مجوز | admin | receptionist | doctor | customer |
|--------------|:-----:|:------------:|:------:|:--------:|
| `customers.view` | ✅ | ✅ | 🟡 (بیماران ارجاع‌شده) | — |
| `customers.view_any` | ✅ | ✅ | — | — |
| `customers.create` | ✅ | ✅ | — | — |
| `customers.edit` | ✅ | ✅ | — | 🟡 (پروفایل-self فقط) |
| `customers.delete` | ✅ | — | — | — |
| `customers.assign_doctor` | ✅ | ✅ | — | — |
| `customers.export` | ✅ | ✅ | — | — |
| `animal_types.*` | ✅ | 🟡 (مشاهده) | 🟡 (مشاهده) | 🟡 (مشاهده فعال) |
| `animals.view` | ✅ | ✅ | 🟡 (بیماران ارجاع‌شده/نوبت‌هایش) | 🟡 (حیوانات من) |
| `animals.view_any` | ✅ | ✅ | — | — |
| `animals.create` | ✅ | ✅ | ✅ (برای مشتری ارجاع‌شده) | 🟡 (با سقف ویزیت‌نشده) |
| `animals.edit` | ✅ | ✅ | 🟡 (پرونده بالینی) | 🟡 (حیوانات من) |
| `animals.delete` | ✅ | — | — | 🟡 (حیوان ویزیت‌نشده خود) |
| `animals.upload_photo` | ✅ | ✅ | ✅ | 🟡 (حیوانات من) |
| `animals.manage_documents` | ✅ | ✅ | 🟡 (مشاهده) | 🟡 (ثبت اسناد حیوان خود) |
| `medical.view` | ✅ | — | 🟡 (بیماران خود) | 🟡 (سوابق حیوانات من، بدون یادداشت داخلی پزشک) |
| `medical.create` / `edit` | ✅ | — | 🟡 (بیماران خود) | — |
| `medical.delete` | ✅ | — | — | — |
| `medical.export` | ✅ | — | 🟡 (بیماران خود) | — |
| `disease_types.create_own` | ✅ | — | ✅ (اختصاصی همان پزشک) | — |
| `disease_types.view_global` | ✅ | 🟡 (مشاهده) | ✅ | — |
| `diseases.create` | ✅ | — | 🟡 | — |
| `vaccinations.*` | ✅ | 🟡 (مشاهده) | 🟡 (ثبت/مشاهده) | 🟡 (مشاهده) |
| `appointments.view` | ✅ | ✅ | 🟡 (نوبت‌های خود) | 🟡 (نوبت‌های خود/حیوانات من) |
| `appointments.view_any` | ✅ | ✅ | — | — |
| `appointments.create` | ✅ | ✅ | ✅ | 🟡 (با سقف روزانه/هفتگی) |
| `appointments.create_for_other` | ✅ | ✅ | ✅ (برای بیماران خود) | — |
| `appointments.confirm` | ✅ | ✅ | 🟡 (نوبت‌های خود) | — |
| `appointments.cancel` | ✅ | ✅ | 🟡 (نوبت‌های خود) | 🟡 (نوبت آینده خود) |
| `appointments.complete` | ✅ | — | 🟡 (نوبت‌های خود) | — |
| `appointments.reschedule` | ✅ | ✅ | 🟡 (نوبت‌های خود) | 🟡 (نوبت آینده خود) |
| `appointments.view_calendar_any` | ✅ (نمای تجمیعی) | ✅ (نمای تجمیعی) | — (فقط تقویم خود) | — |
| `appointments.recurring.manage` | ✅ | ✅ | 🟡 | 🟡 (برای واکسن حیوانات خود) |
| `appointments.export` | ✅ | ✅ | 🟡 (نوبت‌های خود) | — |
| `schedules.clinic_hours.manage` | ✅ | — | — | — |
| `schedules.own.manage` | ✅ | — | ✅ (ساعات کاری/مدت ویزیت/استراحت خود) | — |
| `schedules.holidays.manage` | ✅ | — | — | — |
| `schedules.holidays.own.manage` | ✅ | — | ✅ (تعطیلات اختصاصی خود) | — |
| `schedules.shifts.manage` | ✅ | 🟡 (مشاهده) | 🟡 (مشاهده شیفت خود) | — |
| `dashboard.view` | ✅ | ✅ | ✅ (آمار خود) | ✅ (داشبورد شخصی) |
| `dashboard.view_any` | ✅ | ✅ | — | — |
| `reports.view` | ✅ | 🟡 (گزارش نوبت‌ها) | 🟡 (گزارش کارکرد خود) | — |
| `reports.excel` / `pdf` / `print` | ✅ | 🟡 (نوبت‌ها) | 🟡 (کارکرد خود) | 🟡 (سوابق خود) |
| `logs.audit.view` | ✅ | — | — | — |
| `logs.audit.view_own` | — | — | 🟡 (فعالیت‌های خود) | 🟡 (فعالیت‌های خود) |
| `logs.system.view` | ✅ | — | — | — |
| `logs.export` | ✅ | — | — | — |
| `settings.*` / `settings.whitelabel.edit` / `settings.limits.edit` | ✅ | — | — | — |
| `users.*` / `users.change_role` | ✅ | — | — | — |
| `backups.*` / `backups.restore` / `backups.bot_configure` | ✅ | — | — | — |

---

## 5. قوانین مالکیت (Ownership Scope)

| نقش | محدوده دسترسی به رکورد |
|-----|------------------------|
| `admin` | همه رکوردها بدون محدودیت |
| `receptionist` | همه مشتریان، حیوانات و نوبت‌ها؛ **بدون** دسترسی به تشخیص/درمان محرمانه و تنظیمات حساس |
| `doctor` | (الف) مشتریانی که `customers.assigned_doctor_id = doctor.id`، (ب) حیواناتی که حداقل یک نوبت با `appointments.doctor_id = doctor.id` یا یک `medical_records.doctor_id = doctor.id` دارند، (ج) تمام نوبت‌های با `doctor_id = doctor.id`، (د) انواع بیماری تعریف‌شده توسط خود (`disease_types.created_by = doctor.id`) و انواع جهانی |
| `customer` | فقط `customers.user_id = auth.id`، حیوانات با `animals.customer_id = customer.id`، نوبت‌ها و اعلان‌های مربوط به همان مشتری |

**تضمین پیاده‌سازی:** تمام کوئری‌های Scoped از طریق Scopeهای Eloquent (`OwnedByCustomer`, `AssignedToDoctor`) و Policyها اعمال می‌شوند؛ لغو چک Policy در یک مسیر به‌عنوان نقص امنیتی (Blocker) تلقی می‌شود و توسط Feature Test بررسی می‌شود.

---

## 6. محدودیت‌های کسب‌وکار وابسته به نقش

- **مشتری هنگام افزودن حیوان:** تعداد حیوانات با `visited_at IS NULL` برای مشتری باید کمتر از `settings.limits.unvisited_animals_max` (پیش‌فرض ۳) باشد؛ در غیر این صورت پیام «سقف حیوانات ویزیت‌نشده تکمیل شده است» نمایش داده می‌شود.
- **مشتری هنگام رزرو:** تعداد نوبت‌های فعال روزانه و هفتگی طبق `booking.daily_limit_per_user` و `booking.weekly_limit_per_user` بررسی می‌شود (قفل ردیف مشتری در تراکنش).
- **تأیید/لغو نوبت:** فقط پزشک مربوطه (یا پذیرش/مدیر) می‌تواند وضعیت را تغییر دهد؛ هر تغییر باید اعلان درون‌برنامه‌ای برای مشتری ثبت کند.
- **تعریف نوع بیماری:** پزشک تنها می‌تواند به فهرست اختصاصی خود (`created_by = self`) اضافه کند و قادر به ویرایش/حذف انواع جهانی یا انواع سایر پزشکان نیست.

---

## 7. روند elevate و حساب مدیر اصلی

- در Web Installer **فقط یک حساب `admin`** ساخته می‌شود؛ نام کاربری/موبایل و رمز قوی الزامی است و Blocker دیگری تا پیش از نصب وجود ندارد.
- اولین ورود مدیر، ثبت رویداد ورود در `audit_logs` با سطح `info` و IP را به همراه دارد.
- تغییر نقش کاربر یا اعطای مجوز جدید به نقش، نیاز به تأیید رمز فعلی مدیر (Password Confirmation) و ثبت `before_json`/`after_json` در `audit_logs` دارد.

---

## 8. تست‌های الزامی امنیتی RBAC

1. درخواست بدون نشست به ۱۲ مسیر کلیدی Admin/Doctor/Customer → `302 /login` یا `401`.
2. ورود با نقش `customer` به `/admin/settings` و `/doctor/appointments` → `403`.
3. مشتری A با آدرس مستقیم `/customer/animals/{id_of_customer_B}` → `403`.
4. پزشک A با آدرس مستقیم `/doctor/appointments/{id_of_doctor_B}` → `403`.
5. پذیرش به `/admin/settings`، `/admin/backups`، `/admin/logs` و `/admin/medical-records/*` → `403`.
6. تلاش پزشک برای ویرایش `disease_types` متعلق به پزشک دیگر → `403`.
7. ثبت ۴ حیوان ویزیت‌نشده توسط مشتری با سقف ۳ → رد شدن با `422`.

---

## 9. مستندات مرتبط

- [معماری و مدل امنیتی](01-architecture.md)
- [طراحی دیتابیس و جداول RBAC](02-database-schema.md)
- [اصول UI/UX و نمایش وضعیت‌ها](04-ui-ux-guidelines.md)
