# 🔐 نقش‌ها، دسترسی‌ها و ماتریس مجوزها

## ۱. اصول

- کنترل دسترسی **مبتنی بر نقش (RBAC)** با سطح‌بندی دقیق مجوزها.
- مجوزها در جدول `permissions` و اتصال آن‌ها به نقش‌ها در `role_permissions`.
- هر مسیر/اکشن در سمت سرور با نام مجوز مربوطه محافظت می‌شود (نه فقط مخفی‌سازی در منو).
- نقش `admin` به‌صورت سیستمی همهٔ مجوزها را دارد و قابل حذف نیست.
- پنل مشتری فقط به داده‌های **خودش** دسترسی دارد (محدودیت ردیفی — Row Level Security).

---

## ۲. نقش‌ها

| نقش | name | توضیح |
|---|---|---|
| مدیر کلینیک | `admin` | دسترسی نامحدود به همهٔ ماژول‌ها |
| پزشک | `doctor` | مدیریت پرونده‌های پزشکی و نوبت‌های خود |
| پذیرش | `reception` | مدیریت مشتری، حیوان و نوبت‌دهی |
| مشتری | `customer` | پنل شخصی و رزرو |

---

## ۳. فهرست مجوزها (Permission Catalog)

| گروه | مجوز (name) | عنوان فارسی |
|---|---|---|
| داشبورد | `dashboard.view` | مشاهدهٔ داشبورد |
| کاربران | `users.view` | مشاهدهٔ کاربران |
| | `users.create` | ایجاد کاربر |
| | `users.edit` | ویرایش کاربر |
| | `users.delete` | حذف کاربر |
| نقش‌ها | `roles.manage` | مدیریت نقش‌ها و مجوزها |
| مشتریان | `customers.view` | مشاهدهٔ مشتریان |
| | `customers.create` | ایجاد مشتری |
| | `customers.edit` | ویرایش مشتری |
| | `customers.delete` | حذف مشتری |
| | `customers.assign_doctor` | اختصاص پزشک |
| انواع حیوان | `animal_types.manage` | مدیریت انواع حیوان و نژادها |
| حیوانات | `animals.view` | مشاهدهٔ حیوانات |
| | `animals.create` | ایجاد حیوان |
| | `animals.edit` | ویرایش حیوان |
| | `animals.delete` | حذف حیوان |
| پروندهٔ پزشکی | `medical_records.view` | مشاهدهٔ پروندهٔ پزشکی |
| | `medical_records.create` | ثبت معاینه/درمان |
| | `medical_records.edit` | ویرایش پروندهٔ پزشکی |
| | `medical_records.delete` | حذف پروندهٔ پزشکی |
| بیماری‌ها | `diseases.manage` | مدیریت بیماری‌های اختصاصی (فقط خود) |
| واکسن‌ها | `vaccines.manage` | مدیریت واکسن‌ها |
| واکسیناسیون | `vaccinations.manage` | ثبت و مدیریت واکسیناسیون |
| بیمه/شناسنامه | `insurances.manage` | مدیریت بیمه و شناسنامه |
| ساعات کاری | `schedules.manage` | مدیریت ساعات کاری کلینیک و پزشکان |
| | `schedules.own` | مدیریت ساعات کاری خود |
| شیفت‌ها | `shifts.manage` | مدیریت شیفت‌های کارکنان |
| تعطیلات | `holidays.manage` | مدیریت تعطیلات عمومی |
| | `timeoffs.own` | مدیریت تعطیلات اختصاصی خود |
| نوبت‌ها | `appointments.view` | مشاهدهٔ نوبت‌ها |
| | `appointments.create` | ایجاد نوبت |
| | `appointments.edit` | ویرایش نوبت |
| | `appointments.cancel` | لغو نوبت |
| | `appointments.confirm` | تأیید نوبت |
| | `appointments.own` | مشاهده/مدیریت نوبت‌های خود |
| گزارش‌ها | `reports.view` | مشاهدهٔ گزارش‌ها |
| مانیتورینگ | `monitoring.view` | مشاهدهٔ لاگ‌ها و Audit Trail |
| تنظیمات | `settings.manage` | مدیریت تنظیمات |
| وایت‌لیبل | `white_label.manage` | مدیریت برند و ظاهر |
| بکاپ | `backup.manage` | مدیریت بکاپ و بازیابی |
| پنل مشتری | `portal.access` | دسترسی به پنل مشتری |

---

## ۴. ماتریس دسترسی

رمزشده: ● دسترسی کامل، ◐ دسترسی محدود/خودی، — بدون دسترسی.

| مجوز | admin | doctor | reception | customer |
|---|:---:|:---:|:---:|:---:|
| dashboard.view | ● | ● | ● | ● (شخصی) |
| users.* | ● | — | — | — |
| roles.manage | ● | — | — | — |
| customers.view | ● | ◐ (موارد خود) | ● | ● (خود) |
| customers.create | ● | — | ● | — |
| customers.edit | ● | — | ● | ● (خود) |
| customers.delete | ● | — | — | — |
| customers.assign_doctor | ● | — | ● | — |
| animal_types.manage | ● | — | ◐ (مشاهده) | — |
| animals.view | ● | ◐ (موارد خود) | ● | ● (خود) |
| animals.create | ● | — | ● | ● (خود، از پنل) |
| animals.edit | ● | ◐ (خود) | ● | ● (خود) |
| animals.delete | ● | — | — | — |
| medical_records.view | ● | ◐ (خود) | ◐ | ● (خود) |
| medical_records.create | ● | ● (خود) | — | — |
| medical_records.edit | ● | ◐ (خود) | — | — |
| medical_records.delete | ● | — | — | — |
| diseases.manage | ● | ◐ (خود) | — | — |
| vaccines.manage | ● | — | ◐ | — |
| vaccinations.manage | ● | ● (خود) | ◐ | — |
| insurances.manage | ● | ◐ | ● | ● (خود) |
| schedules.manage | ● | — | ● | — |
| schedules.own | ● | ● | — | — |
| shifts.manage | ● | — | ● | — |
| holidays.manage | ● | — | ● | — |
| timeoffs.own | ● | ● | — | — |
| appointments.view | ● | ◐ (خود) | ● | ● (خود) |
| appointments.create | ● | ◐ (خود) | ● | ● (خود) |
| appointments.edit | ● | ◐ (خود) | ● | — |
| appointments.cancel | ● | ◐ (خود) | ● | ● (خود) |
| appointments.confirm | ● | ● (خود) | ● | — |
| appointments.own | ● | ● | ● | ● |
| reports.view | ● | ◐ (خود) | ◐ | — |
| monitoring.view | ● | — | — | — |
| settings.manage | ● | — | — | — |
| white_label.manage | ● | — | — | — |
| backup.manage | ● | — | — | — |
| portal.access | — | — | — | ● |

> «خود» یعنی فقط رکوردهای متعلق به همان کاربر/مشتری (Row-Level)؛ این محدودیت در Repositoryها اعمال می‌شود، نه فقط در منو.

---

## ۵. نگاشت مسیرها به مجوزها (نمونه)

| مسیر | مجوز لازم |
|---|---|
| `POST /login` | بدون (Guest) |
| `GET /admin/dashboard` | `dashboard.view` |
| `GET /admin/customers` | `customers.view` |
| `POST /admin/customers` | `customers.create` |
| `POST /admin/customers/{id}/doctor` | `customers.assign_doctor` |
| `POST /admin/animals` | `animals.create` |
| `GET /doctor/appointments` | `appointments.view` + `appointments.own` |
| `POST /doctor/appointments/{id}/confirm` | `appointments.confirm` |
| `POST /doctor/records` | `medical_records.create` |
| `GET /customer/pets` | `portal.access` |
| `POST /customer/booking` | `portal.access` + BookingPolicy |
| `GET /admin/reports` | `reports.view` |
| `GET /admin/monitoring` | `monitoring.view` |
| `POST /admin/settings` | `settings.manage` |
| `POST /admin/backup` | `backup.manage` |

---

## ۶. نحوهٔ اعمال در کد

1. `Core\Rbac` لیست مجوزهای کاربر را از روی `role_permissions` می‌خواند و در Session/کش نگه می‌دارد.
2. Middleware `Rbac` نام مجوز را از تعریف مسیر می‌گیرد و چک می‌کند.
3. در کنترلرها برای عملیات حساس، مجوز دوباره بررسی می‌شود (دفاع در عمق).
4. محدودیت «خود» با scope در Repositoryها: `->where('customer_id', current_customer_id)` یا `->where('doctor_id', current_user_id)`.
5. نقش `admin` با شرط ویژه همه‌چیز را می‌بیند (بدون نیاز به ثبت ۵۰ مجوز).

---

## ۷. قواعد امنیتی تکمیلی

- کاربر با نقش `doctor` نباید بتواند کاربر دیگری با نقش `admin` بسازد (سیاست «حداکثر نقش قابل ایجاد»).
- مدیر نمی‌تواند خودش را حذف کند یا نقشش را تغییر دهد (حداقل یک مدیر فعال).
- تغییر نقش/مجوز فقط توسط `admin` و با ثبت Audit.
- حساب مشتری با نقش `customer` نمی‌تواند به مسیرهای مدیریتی دسترسی داشته باشد، حتی با دستکاری URL.
