# ۰۳ — نقش‌ها، دسترسی‌ها و ماتریس مجوزها

## نقش‌ها

| نقش | شناسه | شرح |
|-----|-------|-----|
| مدیر کلینیک | `admin` | دسترسی کامل به همه بخش‌ها، تنظیمات، گزارش‌ها، تقویم تجمیعی |
| پذیرش | `reception` | زیرمجموعه Admin: مدیریت مشتری/حیوان/رزرو، بدون دسترسی به تنظیمات و گزارش‌های مالی |
| پزشک | `doctor` | فقط پرونده‌های خود، نوبت‌های خود، تعریف بیماری اختصاصی |
| مشتری | `customer` | فقط داشبورد، حیوانات خود و رزرو نوبت |

> **اصل:** هر کاربر فقط داده‌های خود را می‌بیند. پزشک فقط نوبت‌ها و پرونده‌های پزشکی خود؛ مشتری فقط حیوانات خود.

## ماتریس دسترسی

| منبع / عملیات | admin | reception | doctor | customer |
|---------------|:-----:|:---------:|:------:|:--------:|
| داشبورد مدیریت | ✅ | ❌ | ❌ | ❌ |
| مدیریت کاربران و نقش‌ها | ✅ | ❌ | ❌ | ❌ |
| مشتریان (مشاهده) | ✅ | ✅ | فقط اختصاص‌داده‌شده | فقط خود |
| مشتریان (ایجاد/ویرایش/حذف) | ✅ | ✅ | ❌ | ❌ |
| اختصاص پزشک به مشتری | ✅ | ✅ | ❌ | ❌ |
| انواع حیوان (CRUD) | ✅ | ❌ | ❌ | ❌ |
| حیوانات (مشاهده) | ✅ | ✅ | ✅ | فقط خود |
| حیوانات (ایجاد/ویرایش/حذف) | ✅ | ✅ | ❌ | ✅ (Modal خود) |
| پرونده پزشکی (ثبت) | ✅ | ❌ | ✅ فقط خود | ❌ |
| بیماری اختصاصی (تعریف) | ✅ | ❌ | ✅ فقط خود | ❌ |
| واکسیناسیون / درمان | ✅ | ❌ | ✅ فقط خود | ❌ |
| بیمه / شناسنامه | ✅ | ✅ | ❌ | ❌ |
| ساعات کاری کلینیک | ✅ | ❌ | ❌ | ❌ |
| شیفت‌ها | ✅ | ❌ | ❌ | ❌ |
| ساعات کاری پزشک | ✅ | ❌ | ✅ فقط خود | ❌ |
| تعطیلات عمومی | ✅ | ❌ | ❌ | ❌ |
| تعطیلات اختصاصی پزشک | ✅ | ❌ | ✅ فقط خود | ❌ |
| رزرو (ایجاد) | ✅ | ✅ | ✅ فقط خود | ✅ فقط خود |
| تأیید/لغو نوبت | ✅ | ✅ (با مجوز) | ✅ فقط خود | ❌ |
| رزرو دوره‌ای | ✅ | ✅ | ✅ | ✅ فقط خود |
| تقویم تجمیعی همه پزشکان | ✅ | ✅ | ❌ | ❌ |
| گزارش‌ها و Excel/PDF/چاپ | ✅ | ❌ | فقط خود | ❌ |
| مانیتورینگ / Audit Trail | ✅ | ❌ | ❌ | ❌ |
| تنظیمات و White Label | ✅ | ❌ | ❌ | ❌ |
| بکاپ و ربات‌ها | ✅ | ❌ | ❌ | ❌ |
| پنل مشتری | ✅ | ❌ | ❌ | ✅ |

## منابع مجوز (Permission Slugs)

```
users.view, users.create, users.edit, users.delete, users.manage_roles,
customers.view, customers.create, customers.edit, customers.delete, customers.assign_doctor,
pet_types.manage,
pets.view, pets.create, pets.edit, pets.delete, pets.manage_insurance,
medical_records.view, medical_records.create, medical_records.edit,
diseases.manage, vaccinations.manage, treatments.manage,
clinic_hours.manage, shifts.manage, doctor_hours.manage, doctor_time.manage,
holidays.manage_clinic, holidays.manage_own,
appointments.view, appointments.create, appointments.confirm, appointments.cancel, appointments.series,
reports.view, reports.export,
audit.view, settings.manage, whitelabel.manage,
backups.manage, bots.manage, installer.lock
```

## الزامات پیاده‌سازی

- Middleware اختصاصی برای هر پنل: `role:admin`, `role:doctor`, `role:customer` و چک `permission` در Controllerها.
- هیچ Routeای بدون احراز هویت (`auth`) تعریف نمی‌شود؛ ریشه `/` → `/login`.
- در Livewire Components، مجوز در `mount()` چک می‌شود و در صورت عدم دسترسی `abort(403)`.
- عملیات حساس (حذف، لغو نوبت، تنظیمات) در `audit_logs` با IP ثبت می‌شوند.
- Throttle ورود در `LoginController` (۵ تلاش/۱۵ دقیقه به ازای IP+نام کاربری).
