-- ============================================================================
-- VetClinic CRM — Phase 0 Reference DDL (MySQL 8.0+ / MariaDB 10.4+)
-- Charset: utf8mb4 / utf8mb4_unicode_ci | Engine: InnoDB
-- Date policy: all DATETIME columns are UTC; all DATE columns are local
--              Gregorian dates in app.display_timezone (default Asia/Tehran).
--              Jalali (Shamsi) is a presentation-only format.
-- Foreign keys reference previously declared tables so the file is importable
-- in a single pass on cPanel phpMyAdmin without SSH.
-- ============================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 1;

-- ----------------------------------------------------------------------------
-- 1. RBAC & Users
-- ----------------------------------------------------------------------------
CREATE TABLE `roles` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name` VARCHAR(64) NOT NULL COMMENT 'admin, doctor, receptionist, customer',
  `label_fa` VARCHAR(100) NOT NULL,
  `guard_name` VARCHAR(64) NOT NULL DEFAULT 'web',
  `sort_order` TINYINT UNSIGNED NOT NULL DEFAULT 0,
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `created_at` DATETIME NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_roles_name_guard` (`name`, `guard_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `permissions` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name` VARCHAR(128) NOT NULL COMMENT 'dot notation, e.g. appointments.confirm',
  `module` VARCHAR(64) NOT NULL,
  `label_fa` VARCHAR(160) NOT NULL,
  `guard_name` VARCHAR(64) NOT NULL DEFAULT 'web',
  `created_at` DATETIME NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_permissions_name_guard` (`name`, `guard_name`),
  KEY `idx_permissions_module` (`module`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `role_permissions` (
  `role_id` BIGINT UNSIGNED NOT NULL,
  `permission_id` BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (`role_id`, `permission_id`),
  CONSTRAINT `fk_rp_role` FOREIGN KEY (`role_id`) REFERENCES `roles`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_rp_permission` FOREIGN KEY (`permission_id`) REFERENCES `permissions`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `users` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name` VARCHAR(120) NOT NULL,
  `email` VARCHAR(190) NULL,
  `mobile` VARCHAR(20) NOT NULL,
  `password` VARCHAR(255) NOT NULL COMMENT 'bcrypt/argon2id hash',
  `avatar_path` VARCHAR(255) NULL,
  `status` ENUM('active','inactive','suspended') NOT NULL DEFAULT 'active',
  `timezone` VARCHAR(64) NOT NULL DEFAULT 'Asia/Tehran',
  `locale` VARCHAR(10) NOT NULL DEFAULT 'fa',
  `last_login_at` DATETIME NULL COMMENT 'UTC',
  `password_changed_at` DATETIME NULL COMMENT 'UTC',
  `remember_token` VARCHAR(100) NULL,
  `created_at` DATETIME NULL,
  `updated_at` DATETIME NULL,
  `deleted_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_users_email` (`email`),
  UNIQUE KEY `uq_users_mobile` (`mobile`),
  KEY `idx_users_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `user_roles` (
  `user_id` BIGINT UNSIGNED NOT NULL,
  `role_id` BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (`user_id`, `role_id`),
  UNIQUE KEY `uq_user_roles_user` (`user_id`) COMMENT 'exactly one role per user',
  CONSTRAINT `fk_ur_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_ur_role` FOREIGN KEY (`role_id`) REFERENCES `roles`(`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `sessions` (
  `id` VARCHAR(128) NOT NULL,
  `user_id` BIGINT UNSIGNED NULL,
  `ip_address` VARCHAR(45) NULL,
  `user_agent` VARCHAR(255) NULL,
  `fingerprint_hash` CHAR(64) NULL COMMENT 'sha256(ip + user_agent) against hijacking',
  `payload` LONGTEXT NOT NULL,
  `last_activity` INT UNSIGNED NOT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_sessions_user` (`user_id`),
  KEY `idx_sessions_last_activity` (`last_activity`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `login_attempts` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `identifier` VARCHAR(190) NOT NULL COMMENT 'email or mobile',
  `ip_address` VARCHAR(45) NOT NULL,
  `attempt_at` DATETIME NOT NULL COMMENT 'UTC',
  `successful` TINYINT(1) NOT NULL DEFAULT 0,
  `lock_until` DATETIME NULL COMMENT 'UTC',
  PRIMARY KEY (`id`),
  KEY `idx_login_identifier_time` (`identifier`, `attempt_at`),
  KEY `idx_login_ip_time` (`ip_address`, `attempt_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 2. Central Settings & White Label
-- ----------------------------------------------------------------------------
CREATE TABLE `settings` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `group` VARCHAR(64) NOT NULL COMMENT 'clinic, booking, limits, security, whitelabel, backup, bots',
  `key` VARCHAR(128) NOT NULL,
  `value` TEXT NULL,
  `type` ENUM('string','boolean','integer','json','color','file') NOT NULL DEFAULT 'string',
  `label_fa` VARCHAR(160) NOT NULL,
  `is_visible_on_login` TINYINT(1) NOT NULL DEFAULT 0,
  `created_at` DATETIME NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_settings_group_key` (`group`, `key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 3. Customers, Animal Types & Animals
-- ----------------------------------------------------------------------------
CREATE TABLE `customers` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `code` VARCHAR(32) NOT NULL COMMENT 'human-readable customer code',
  `user_id` BIGINT UNSIGNED NULL COMMENT 'linked customer panel account',
  `full_name` VARCHAR(160) NOT NULL,
  `phone` VARCHAR(20) NOT NULL,
  `alt_phone` VARCHAR(20) NULL,
  `email` VARCHAR(190) NULL,
  `address` TEXT NULL,
  `assigned_doctor_id` BIGINT UNSIGNED NULL COMMENT 'assigned physician for this customer',
  `status` ENUM('active','inactive') NOT NULL DEFAULT 'active',
  `notes` TEXT NULL,
  `created_by` BIGINT UNSIGNED NULL,
  `created_at` DATETIME NULL,
  `updated_at` DATETIME NULL,
  `deleted_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_customers_code` (`code`),
  UNIQUE KEY `uq_customers_user` (`user_id`),
  KEY `idx_customers_doctor` (`assigned_doctor_id`),
  KEY `idx_customers_phone` (`phone`),
  KEY `idx_customers_name` (`full_name`),
  CONSTRAINT `fk_customers_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_customers_doctor` FOREIGN KEY (`assigned_doctor_id`) REFERENCES `users`(`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_customers_creator` FOREIGN KEY (`created_by`) REFERENCES `users`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `animal_types` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name` VARCHAR(80) NOT NULL COMMENT 'e.g. سگ، گربه، پرنده',
  `slug` VARCHAR(80) NOT NULL,
  `icon` VARCHAR(80) NULL,
  `sort_order` TINYINT UNSIGNED NOT NULL DEFAULT 0,
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `created_at` DATETIME NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_animal_types_slug` (`slug`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `breeds` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `animal_type_id` BIGINT UNSIGNED NOT NULL,
  `name` VARCHAR(100) NOT NULL,
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `created_at` DATETIME NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_breeds_type_name` (`animal_type_id`, `name`),
  CONSTRAINT `fk_breeds_type` FOREIGN KEY (`animal_type_id`) REFERENCES `animal_types`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `animals` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `customer_id` BIGINT UNSIGNED NOT NULL,
  `animal_type_id` BIGINT UNSIGNED NOT NULL,
  `breed_id` BIGINT UNSIGNED NULL,
  `breed_custom` VARCHAR(100) NULL,
  `name` VARCHAR(100) NOT NULL,
  `gender` ENUM('male','female','unknown') NOT NULL DEFAULT 'unknown',
  `birth_date` DATE NULL COMMENT 'local Gregorian date',
  `weight_kg` DECIMAL(6,2) NULL,
  `color` VARCHAR(60) NULL,
  `photo_path` VARCHAR(255) NULL COMMENT 'private storage path',
  `allergies` TEXT NULL,
  `microchip_no` VARCHAR(64) NULL UNIQUE,
  `notes` TEXT NULL,
  `visited_at` DATETIME NULL COMMENT 'UTC; NULL means ویزیت‌نشده',
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `created_by` BIGINT UNSIGNED NULL,
  `created_at` DATETIME NULL,
  `updated_at` DATETIME NULL,
  `deleted_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  KEY `idx_animals_customer` (`customer_id`),
  KEY `idx_animals_type` (`animal_type_id`),
  KEY `idx_animals_unvisited` (`customer_id`, `visited_at`),
  CONSTRAINT `fk_animals_customer` FOREIGN KEY (`customer_id`) REFERENCES `customers`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_animals_type` FOREIGN KEY (`animal_type_id`) REFERENCES `animal_types`(`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_animals_breed` FOREIGN KEY (`breed_id`) REFERENCES `breeds`(`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_animals_creator` FOREIGN KEY (`created_by`) REFERENCES `users`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `animal_documents` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `animal_id` BIGINT UNSIGNED NOT NULL,
  `doc_type` ENUM('insurance','pedigree','id_card') NOT NULL COMMENT 'بیمه / شناسنامه',
  `provider` VARCHAR(120) NULL,
  `document_no` VARCHAR(80) NULL,
  `start_date` DATE NULL COMMENT 'local Gregorian date',
  `end_date` DATE NULL COMMENT 'local Gregorian date',
  `file_path` VARCHAR(255) NULL COMMENT 'private storage path',
  `notes` TEXT NULL,
  `created_at` DATETIME NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  KEY `idx_animal_docs_animal_type` (`animal_id`, `doc_type`),
  CONSTRAINT `fk_animal_docs_animal` FOREIGN KEY (`animal_id`) REFERENCES `animals`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 4. Clinic Hours, Doctor Schedules, Holidays & Shifts
-- ----------------------------------------------------------------------------
CREATE TABLE `clinic_hours` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `day_of_week` TINYINT UNSIGNED NOT NULL COMMENT '0=Sunday ... 6=Saturday',
  `is_open` TINYINT(1) NOT NULL DEFAULT 1,
  `open_time` TIME NULL COMMENT 'local time in display_timezone',
  `close_time` TIME NULL,
  `break_start` TIME NULL,
  `break_end` TIME NULL,
  `created_at` DATETIME NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_clinic_hours_day` (`day_of_week`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `doctor_schedules` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `doctor_id` BIGINT UNSIGNED NOT NULL,
  `day_of_week` TINYINT UNSIGNED NOT NULL COMMENT '0=Sunday ... 6=Saturday',
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `start_time` TIME NOT NULL COMMENT 'local time',
  `end_time` TIME NOT NULL COMMENT 'local time',
  `break_start` TIME NULL,
  `break_end` TIME NULL,
  `visit_duration_min` SMALLINT UNSIGNED NOT NULL DEFAULT 30,
  `buffer_min` SMALLINT UNSIGNED NOT NULL DEFAULT 10 COMMENT 'rest between visits',
  `timezone` VARCHAR(64) NOT NULL DEFAULT 'Asia/Tehran',
  `effective_from` DATE NOT NULL DEFAULT '2020-01-01',
  `effective_to` DATE NULL,
  `created_at` DATETIME NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_doctor_schedule` (`doctor_id`, `day_of_week`, `effective_from`),
  KEY `idx_doctor_schedules_active` (`doctor_id`, `is_active`),
  CONSTRAINT `fk_doctor_schedules_doctor` FOREIGN KEY (`doctor_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `holidays` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `scope` ENUM('clinic','doctor') NOT NULL,
  `doctor_id` BIGINT UNSIGNED NULL,
  `date` DATE NOT NULL COMMENT 'local Gregorian date',
  `title` VARCHAR(160) NOT NULL,
  `is_recurring_yearly` TINYINT(1) NOT NULL DEFAULT 0,
  `created_by` BIGINT UNSIGNED NULL,
  `doctor_key` BIGINT UNSIGNED AS (COALESCE(`doctor_id`, 0)) STORED COMMENT 'enforces uniqueness with NULL doctor_id',
  `created_at` DATETIME NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_holiday_scope_doctor_date` (`scope`, `doctor_key`, `date`),
  KEY `idx_holidays_date` (`date`),
  CONSTRAINT `fk_holidays_doctor` FOREIGN KEY (`doctor_id`) REFERENCES `users`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_holidays_creator` FOREIGN KEY (`created_by`) REFERENCES `users`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `shifts` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `staff_id` BIGINT UNSIGNED NOT NULL,
  `shift_date` DATE NOT NULL COMMENT 'local Gregorian date',
  `start_at` DATETIME NOT NULL COMMENT 'UTC',
  `end_at` DATETIME NOT NULL COMMENT 'UTC',
  `status` ENUM('scheduled','present','absent','leave') NOT NULL DEFAULT 'scheduled',
  `notes` TEXT NULL,
  `created_by` BIGINT UNSIGNED NULL,
  `created_at` DATETIME NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_shift_staff_day` (`staff_id`, `shift_date`),
  KEY `idx_shifts_date` (`shift_date`),
  CONSTRAINT `fk_shifts_staff` FOREIGN KEY (`staff_id`) REFERENCES `users`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_shifts_creator` FOREIGN KEY (`created_by`) REFERENCES `users`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 5. Appointments & DB-level Concurrency Control
-- ----------------------------------------------------------------------------
CREATE TABLE `appointment_series` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `customer_id` BIGINT UNSIGNED NOT NULL,
  `animal_id` BIGINT UNSIGNED NOT NULL,
  `doctor_id` BIGINT UNSIGNED NOT NULL,
  `created_by` BIGINT UNSIGNED NULL,
  `start_date` DATE NOT NULL COMMENT 'local Gregorian date',
  `start_time` TIME NOT NULL COMMENT 'local time',
  `interval_unit` ENUM('day','week','month','year','custom') NOT NULL DEFAULT 'month',
  `interval_value` SMALLINT UNSIGNED NOT NULL DEFAULT 1,
  `occurrence_count` SMALLINT UNSIGNED NULL,
  `end_date` DATE NULL,
  `next_occurrence_date` DATE NULL,
  `vaccine_name` VARCHAR(120) NULL,
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `created_at` DATETIME NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  KEY `idx_series_next` (`is_active`, `next_occurrence_date`),
  CONSTRAINT `fk_series_customer` FOREIGN KEY (`customer_id`) REFERENCES `customers`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_series_animal` FOREIGN KEY (`animal_id`) REFERENCES `animals`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_series_doctor` FOREIGN KEY (`doctor_id`) REFERENCES `users`(`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_series_creator` FOREIGN KEY (`created_by`) REFERENCES `users`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `appointments` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `code` VARCHAR(32) NOT NULL,
  `customer_id` BIGINT UNSIGNED NOT NULL,
  `animal_id` BIGINT UNSIGNED NOT NULL,
  `doctor_id` BIGINT UNSIGNED NOT NULL,
  `created_by` BIGINT UNSIGNED NULL,
  `series_id` BIGINT UNSIGNED NULL,
  `booking_source` ENUM('customer','doctor','reception') NOT NULL DEFAULT 'reception',
  `start_at` DATETIME NOT NULL COMMENT 'UTC Gregorian',
  `end_at` DATETIME NOT NULL COMMENT 'UTC Gregorian',
  `duration_min` SMALLINT UNSIGNED NOT NULL DEFAULT 30,
  `buffer_min` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  `timezone` VARCHAR(64) NOT NULL DEFAULT 'Asia/Tehran',
  `status` ENUM('pending','confirmed','cancelled','completed','no_show') NOT NULL DEFAULT 'pending',
  `cancellation_reason` VARCHAR(255) NULL,
  `confirmed_at` DATETIME NULL COMMENT 'UTC',
  `cancelled_at` DATETIME NULL COMMENT 'UTC',
  `completed_at` DATETIME NULL COMMENT 'UTC',
  `notes` TEXT NULL,
  `reminder_sent_at` DATETIME NULL COMMENT 'UTC',
  `created_at` DATETIME NULL,
  `updated_at` DATETIME NULL,
  `deleted_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_appointments_code` (`code`),
  KEY `idx_appointments_doctor_start` (`doctor_id`, `start_at`),
  KEY `idx_appointments_customer_start` (`customer_id`, `start_at`),
  KEY `idx_appointments_animal_start` (`animal_id`, `start_at`),
  KEY `idx_appointments_status_start` (`status`, `start_at`),
  KEY `idx_appointments_series` (`series_id`),
  CONSTRAINT `fk_appointments_customer` FOREIGN KEY (`customer_id`) REFERENCES `customers`(`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_appointments_animal` FOREIGN KEY (`animal_id`) REFERENCES `animals`(`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_appointments_doctor` FOREIGN KEY (`doctor_id`) REFERENCES `users`(`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_appointments_creator` FOREIGN KEY (`created_by`) REFERENCES `users`(`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_appointments_series` FOREIGN KEY (`series_id`) REFERENCES `appointment_series`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `appointment_slot_locks` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `doctor_id` BIGINT UNSIGNED NOT NULL,
  `slot_start_at` DATETIME NOT NULL COMMENT 'UTC; 1-minute grid covering visit + buffer',
  `appointment_id` BIGINT UNSIGNED NOT NULL,
  `created_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_doctor_slot` (`doctor_id`, `slot_start_at`),
  KEY `idx_slot_appointment` (`appointment_id`),
  CONSTRAINT `fk_slot_doctor` FOREIGN KEY (`doctor_id`) REFERENCES `users`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_slot_appointment` FOREIGN KEY (`appointment_id`) REFERENCES `appointments`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `appointment_notifications` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `appointment_id` BIGINT UNSIGNED NOT NULL,
  `user_id` BIGINT UNSIGNED NOT NULL,
  `channel` ENUM('in_app','telegram','bale','sms','email') NOT NULL DEFAULT 'in_app',
  `status` ENUM('queued','sent','failed') NOT NULL DEFAULT 'queued',
  `payload` TEXT NULL,
  `sent_at` DATETIME NULL COMMENT 'UTC',
  `error_message` TEXT NULL,
  `created_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  KEY `idx_appt_notif_appt_channel` (`appointment_id`, `channel`),
  CONSTRAINT `fk_appt_notif_appointment` FOREIGN KEY (`appointment_id`) REFERENCES `appointments`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_appt_notif_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 6. Medical Records, Doctor-defined Diseases & Vaccinations
-- ----------------------------------------------------------------------------
CREATE TABLE `disease_types` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name` VARCHAR(120) NOT NULL,
  `created_by` BIGINT UNSIGNED NOT NULL COMMENT 'doctor who defined this disease type',
  `is_global` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1 = admin-defined global catalog',
  `description` TEXT NULL,
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `created_at` DATETIME NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_disease_type_owner_name` (`created_by`, `name`),
  KEY `idx_disease_types_global` (`is_global`),
  CONSTRAINT `fk_disease_types_creator` FOREIGN KEY (`created_by`) REFERENCES `users`(`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `diseases` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `animal_id` BIGINT UNSIGNED NOT NULL,
  `disease_type_id` BIGINT UNSIGNED NOT NULL,
  `doctor_id` BIGINT UNSIGNED NOT NULL,
  `diagnosed_at` DATETIME NOT NULL COMMENT 'UTC',
  `severity` ENUM('mild','moderate','severe','critical') NOT NULL DEFAULT 'mild',
  `status` ENUM('active','under_treatment','resolved','chronic') NOT NULL DEFAULT 'active',
  `description` TEXT NULL,
  `created_at` DATETIME NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  KEY `idx_diseases_animal_date` (`animal_id`, `diagnosed_at`),
  KEY `idx_diseases_doctor` (`doctor_id`),
  CONSTRAINT `fk_diseases_animal` FOREIGN KEY (`animal_id`) REFERENCES `animals`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_diseases_type` FOREIGN KEY (`disease_type_id`) REFERENCES `disease_types`(`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_diseases_doctor` FOREIGN KEY (`doctor_id`) REFERENCES `users`(`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `medical_records` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `animal_id` BIGINT UNSIGNED NOT NULL,
  `appointment_id` BIGINT UNSIGNED NULL,
  `doctor_id` BIGINT UNSIGNED NOT NULL,
  `disease_id` BIGINT UNSIGNED NULL,
  `record_type` ENUM('examination','treatment','vaccination','follow_up','surgery') NOT NULL DEFAULT 'examination',
  `diagnosis` TEXT NULL,
  `treatment` TEXT NULL,
  `prescription` TEXT NULL,
  `weight_kg` DECIMAL(6,2) NULL,
  `next_visit_date` DATE NULL COMMENT 'local Gregorian date',
  `visited_at` DATETIME NOT NULL COMMENT 'UTC',
  `attachments_json` TEXT NULL,
  `created_at` DATETIME NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  KEY `idx_medical_animal_visited` (`animal_id`, `visited_at`),
  KEY `idx_medical_doctor_visited` (`doctor_id`, `visited_at`),
  KEY `idx_medical_appointment` (`appointment_id`),
  CONSTRAINT `fk_medical_animal` FOREIGN KEY (`animal_id`) REFERENCES `animals`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_medical_appointment` FOREIGN KEY (`appointment_id`) REFERENCES `appointments`(`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_medical_doctor` FOREIGN KEY (`doctor_id`) REFERENCES `users`(`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_medical_disease` FOREIGN KEY (`disease_id`) REFERENCES `diseases`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `vaccinations` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `animal_id` BIGINT UNSIGNED NOT NULL,
  `medical_record_id` BIGINT UNSIGNED NULL,
  `doctor_id` BIGINT UNSIGNED NOT NULL,
  `vaccine_name` VARCHAR(120) NOT NULL,
  `dose_no` TINYINT UNSIGNED NULL,
  `batch_no` VARCHAR(60) NULL,
  `administered_at` DATETIME NOT NULL COMMENT 'UTC',
  `next_due_at` DATETIME NULL COMMENT 'UTC',
  `notes` TEXT NULL,
  `created_at` DATETIME NULL,
  `updated_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  KEY `idx_vaccinations_animal` (`animal_id`, `administered_at`),
  KEY `idx_vaccinations_due` (`next_due_at`),
  CONSTRAINT `fk_vaccinations_animal` FOREIGN KEY (`animal_id`) REFERENCES `animals`(`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_vaccinations_record` FOREIGN KEY (`medical_record_id`) REFERENCES `medical_records`(`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_vaccinations_doctor` FOREIGN KEY (`doctor_id`) REFERENCES `users`(`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 7. Notifications, Audit Trail, System Logs & Backups
-- ----------------------------------------------------------------------------
CREATE TABLE `notifications` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` BIGINT UNSIGNED NOT NULL,
  `title` VARCHAR(180) NOT NULL,
  `body` TEXT NOT NULL,
  `type` VARCHAR(64) NOT NULL DEFAULT 'appointment',
  `link` VARCHAR(255) NULL,
  `is_read` TINYINT(1) NOT NULL DEFAULT 0,
  `read_at` DATETIME NULL COMMENT 'UTC',
  `created_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  KEY `idx_notifications_user_read` (`user_id`, `is_read`, `created_at`),
  CONSTRAINT `fk_notifications_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `audit_logs` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `actor_id` BIGINT UNSIGNED NULL,
  `actor_role` VARCHAR(64) NULL,
  `action` VARCHAR(120) NOT NULL,
  `module` VARCHAR(64) NOT NULL,
  `target_type` VARCHAR(80) NULL,
  `target_id` BIGINT UNSIGNED NULL,
  `severity` ENUM('info','warning','error','critical') NOT NULL DEFAULT 'info',
  `status` ENUM('success','failure') NOT NULL DEFAULT 'success',
  `description` TEXT NULL,
  `before_json` TEXT NULL,
  `after_json` TEXT NULL,
  `ip_address` VARCHAR(45) NULL,
  `user_agent` VARCHAR(255) NULL,
  `created_at` DATETIME NOT NULL COMMENT 'UTC; append-only',
  PRIMARY KEY (`id`),
  KEY `idx_audit_created` (`created_at`),
  KEY `idx_audit_actor_created` (`actor_id`, `created_at`),
  KEY `idx_audit_role_created` (`actor_role`, `created_at`),
  KEY `idx_audit_severity_created` (`severity`, `created_at`),
  KEY `idx_audit_ip_created` (`ip_address`, `created_at`),
  KEY `idx_audit_action_created` (`action`, `created_at`),
  CONSTRAINT `fk_audit_actor` FOREIGN KEY (`actor_id`) REFERENCES `users`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `system_logs` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `level` ENUM('debug','info','warning','error','critical') NOT NULL DEFAULT 'error',
  `channel` VARCHAR(64) NOT NULL DEFAULT 'system',
  `message` TEXT NOT NULL,
  `context_json` TEXT NULL,
  `exception_hash` CHAR(64) NULL,
  `ip_address` VARCHAR(45) NULL,
  `created_at` DATETIME NOT NULL COMMENT 'UTC',
  PRIMARY KEY (`id`),
  KEY `idx_system_logs_level_time` (`level`, `created_at`),
  KEY `idx_system_logs_hash` (`exception_hash`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `backups` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `filename` VARCHAR(255) NOT NULL,
  `file_path` VARCHAR(255) NOT NULL COMMENT 'private storage path',
  `disk` VARCHAR(32) NOT NULL DEFAULT 'local',
  `size_bytes` BIGINT UNSIGNED NOT NULL DEFAULT 0,
  `backup_type` ENUM('manual','scheduled') NOT NULL DEFAULT 'manual',
  `includes_uploads` TINYINT(1) NOT NULL DEFAULT 0,
  `status` ENUM('pending','running','success','failed') NOT NULL DEFAULT 'pending',
  `channel` ENUM('none','telegram','bale') NOT NULL DEFAULT 'none',
  `sent_at` DATETIME NULL COMMENT 'UTC',
  `created_by` BIGINT UNSIGNED NULL,
  `error_message` TEXT NULL,
  `created_at` DATETIME NULL,
  PRIMARY KEY (`id`),
  KEY `idx_backups_created` (`created_at`),
  KEY `idx_backups_status` (`status`),
  CONSTRAINT `fk_backups_creator` FOREIGN KEY (`created_by`) REFERENCES `users`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 8. Laravel Queue Tables (database driver — no supervisor/daemon needed)
-- ----------------------------------------------------------------------------
CREATE TABLE `jobs` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `queue` VARCHAR(255) NOT NULL,
  `payload` LONGTEXT NOT NULL,
  `attempts` TINYINT UNSIGNED NOT NULL,
  `reserved_at` INT UNSIGNED NULL,
  `available_at` INT UNSIGNED NOT NULL,
  `created_at` INT UNSIGNED NOT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_jobs_queue` (`queue`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `failed_jobs` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `uuid` VARCHAR(255) NOT NULL,
  `connection` TEXT NOT NULL,
  `queue` TEXT NOT NULL,
  `payload` LONGTEXT NOT NULL,
  `exception` LONGTEXT NOT NULL,
  `failed_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_failed_jobs_uuid` (`uuid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- End of Phase 0 reference DDL.
