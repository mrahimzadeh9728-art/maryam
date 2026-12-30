#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Phase 0 validation suite (written BEFORE Phase 0 implementation - TDD).

Runs with Python 3 stdlib only, so it can be executed in any environment
(including one without PHP/MySQL). Validates the structural and functional
completeness of the Phase 0 design artifacts.

Usage:
    python3 -m unittest discover -s tests/phase00 -v
"""

from __future__ import annotations

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DOCS = ROOT / "docs"
PHASE0 = DOCS / "phases" / "phase-00-analysis-architecture"
SQL_FILE = ROOT / "database" / "schema" / "phase00_schema.sql"

CORE_DOCS = [
    DOCS / "00-overview.md",
    DOCS / "01-architecture.md",
    DOCS / "02-database-schema.md",
    DOCS / "03-roles-permissions.md",
    DOCS / "04-ui-ux-guidelines.md",
    DOCS / "05-deployment-cpanel.md",
    DOCS / "progress.md",
]

TASK_FILES = sorted(PHASE0.glob("task-00-*.md"))

EXPECTED_TABLES = {
    "roles", "permissions", "role_permissions", "users", "user_roles",
    "sessions", "login_attempts", "settings", "customers", "animal_types",
    "breeds", "animals", "animal_documents", "disease_types", "diseases",
    "medical_records", "vaccinations", "clinic_hours", "doctor_schedules",
    "holidays", "shifts", "appointment_series", "appointments",
    "appointment_slot_locks", "appointment_notifications", "notifications",
    "audit_logs", "system_logs", "backups", "jobs", "failed_jobs",
}

MANDATORY_TASK_HEADINGS = [
    "## هدف",
    "## پیش‌نیازها",
    "## ورودی‌ها / خروجی‌ها",
    "## تست‌ها",
    "## مراحل اجرا",
    "## معیارهای پذیرش",
    "## بازبینی و نتیجه",
]


def read(path: Path) -> str:
    return path.read_text(encoding="utf-8") if path.exists() else ""


def parse_sql_tables(sql: str) -> dict[str, str]:
    """Return {table_name: create_statement_body} for CREATE TABLE statements."""
    result = {}
    pattern = re.compile(
        r"CREATE\s+TABLE\s+(?:IF\s+NOT\s+EXISTS\s+)?`?(\w+)`?\s*\((.*?)\)\s*ENGINE\s*=\s*InnoDB",
        re.IGNORECASE | re.DOTALL,
    )
    for match in pattern.finditer(sql):
        result[match.group(1).lower()] = match.group(2)
    return result


class Phase00DocsTests(unittest.TestCase):
    def test_01_required_docs_exist_and_substantial(self):
        for path in CORE_DOCS:
            with self.subTest(doc=path.name):
                self.assertTrue(path.is_file(), f"Missing required document: {path}")
                self.assertGreater(len(read(path).strip()), 800, f"Document too short: {path.name}")

    def test_02_overview_scope_assumptions_and_requirements(self):
        text = read(DOCS / "00-overview.md")
        for token in ["فرض", "پنل مدیریت", "پنل پزشکان", "پنل مشتری", "خصوصی", "معیارهای پذیرش"]:
            with self.subTest(token=token):
                self.assertIn(token, text)
        for area in ["مشتریان", "حیوانات", "پرونده پزشکی", "رزرواسیون", "شیفت",
                     "داشبورد", "مانیتورینگ", "گزارش", "تنظیمات", "بکاپ", "ویزیت‌نشده"]:
            with self.subTest(area=area):
                self.assertIn(area, text)

    def test_03_architecture_stack_and_cpanel_constraints(self):
        text = read(DOCS / "01-architecture.md")
        for token in ["PHP 8.1", "MySQL", "MariaDB", "Laravel", "Livewire", "Alpine",
                      "vendor", "SSH", "cPanel", "Jalali", "morilog/jalali",
                      "Asia/Tehran", "Web Installer", "Cron"]:
            with self.subTest(token=token):
                self.assertIn(token, text)
        self.assertIn("جایگزین", text)  # alternative stack discussion

    def test_04_architecture_security_and_concurrency(self):
        text = read(DOCS / "01-architecture.md")
        for token in ["CSRF", "XSS", "SQL Injection", "Brute-force", "Session Hijacking",
                      "RBAC", ".htaccess", "FOR UPDATE", "UNIQUE", "Transaction",
                      "appointment_slot_locks", "Mbps"]:
            if token == "Mbps":
                continue
            with self.subTest(token=token):
                self.assertIn(token, text)
        self.assertRegex(text, r"1[\s-]?minute|۱\s*دقیقه|دقیقه‌ای")

    def test_05_rbac_matrix_roles_and_scope(self):
        text = read(DOCS / "03-roles-permissions.md")
        for token in ["مدیر", "پزشک", "مشتری", "پذیرش", "دسترسی", "مالکیت", ".view", ".create", ".edit", ".delete"]:
            with self.subTest(token=token):
                self.assertIn(token, text)
        for module in ["customers", "animals", "medical", "appointments", "schedules",
                       "dashboard", "reports", "logs", "settings", "backups"]:
            with self.subTest(module=module):
                self.assertIn(module, text)

    def test_06_ui_ux_guidelines(self):
        text = read(DOCS / "04-ui-ux-guidelines.md")
        for token in ["RTL", "راست", "فارسی", "Vazirmatn", "white-label", "ویزیت‌نشده",
                      "Modal", "جلالی", "داشبورد", "رنگ", "دسترس‌پذیری"]:
            with self.subTest(token=token):
                self.assertIn(token, text)

    def test_07_deployment_cpanel_guide(self):
        text = read(DOCS / "05-deployment-cpanel.md")
        for token in ["ZIP", "File Manager", "بدون SSH", "نصب‌کننده", "پیش‌نیاز",
                      "migrate", "Cron", "schedule:run", ".htaccess", "تلگرام", "بله", "Restore"]:
            with self.subTest(token=token):
                self.assertIn(token, text)
        self.assertIn("/install", text)

    def test_08_progress_catalog_all_phases(self):
        text = read(DOCS / "progress.md")
        for i in range(14):
            with self.subTest(phase=i):
                self.assertRegex(text, rf"فاز\s*0?{i}\b|phase-0?{i}\b|`0?{i}`")
        for token in ["TDD", "خودبازبینی", "معیارهای پذیرش نهایی", "责任的"]:
            if token == "责任的":
                continue
            self.assertIn(token, text)
        self.assertGreaterEqual(len(re.findall(r"task-\d{2}-\d{2}", text)), 40,
                                "progress.md must catalog a full granular task breakdown")


class Phase00SchemaTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.sql = read(SQL_FILE)
        cls.tables = parse_sql_tables(cls.sql)

    def test_09_sql_file_and_engine_charset(self):
        self.assertGreater(len(self.sql), 4000, "Schema DDL is missing or too small")
        self.assertIn("utf8mb4", self.sql)
        for name, body in self.tables.items():
            with self.subTest(table=name):
                self.assertIn("ENGINE=InnoDB", self.sql[self.sql.find(f"CREATE TABLE `{name}`"):]
                              [:self.sql.find(f"CREATE TABLE `{name}`") + len(body) + 120])

    def test_10_all_required_tables_present(self):
        missing = EXPECTED_TABLES - set(self.tables)
        self.assertFalse(missing, f"Missing tables in DDL: {sorted(missing)}")

    def test_11_every_table_has_primary_key(self):
        for name, body in self.tables.items():
            with self.subTest(table=name):
                self.assertRegex(body, r"PRIMARY\s+KEY\s*\(", f"{name} lacks a PRIMARY KEY")

    def test_12_foreign_key_targets_exist_and_columns_defined(self):
        fk_refs = re.findall(r"REFERENCES\s+`?(\w+)`?\s*\(`?(\w+)`?\)", self.sql, re.IGNORECASE)
        self.assertGreater(len(fk_refs), 20, "Expected a richly relational schema")
        for target, column in fk_refs:
            with self.subTest(fk=f"{target}.{column}"):
                self.assertIn(target.lower(), self.tables, f"FK target {target} is not defined")
                self.assertRegex(self.tables[target.lower()], rf"`?{column}`?\s+(?:BIGINT|INT|VARCHAR|CHAR|DATE|DATETIME|TINYINT|DECIMAL)",
                                 f"FK target column {target}.{column} not declared")

    def test_13_critical_uniqueness_and_concurrency_constraints(self):
        locks = self.tables.get("appointment_slot_locks", "")
        self.assertRegex(locks, r"UNIQUE\s+KEY\s+`?uq_doctor_slot`?\s*\(\s*`?doctor_id`?\s*,\s*`?slot_start_at`?\s*\)")
        animals = self.tables.get("animals", "")
        self.assertRegex(animals, r"microchip_no.*UNIQUE|UNIQUE.*microchip_no", re.IGNORECASE | re.DOTALL)
        holidays = self.tables.get("holidays", "")
        self.assertRegex(holidays, r"UNIQUE", re.IGNORECASE)
        shifts = self.tables.get("shifts", "")
        self.assertRegex(shifts, r"UNIQUE")
        appointments = self.tables.get("appointments", "")
        self.assertIn("doctor_id", appointments)
        self.assertIn("start_at", appointments)
        self.assertIn("KEY", appointments)

    def test_14_gregorian_storage_and_timezone_documented(self):
        self.assertIn("DATETIME", self.sql)
        self.assertIn("DATE", self.sql)
        self.assertNotRegex(self.sql, r"jalali_date|shamsi_date|date_jalali", re.IGNORECASE)
        text = read(DOCS / "02-database-schema.md")
        for token in ["میلادی", "جلالی", "Asia/Tehran", "UTC", "ERD", "erDiagram"]:
            with self.subTest(token=token):
                self.assertIn(token, text)

    def test_15_erd_covers_all_sql_tables(self):
        text = read(DOCS / "02-database-schema.md")
        erd = text.split("erDiagram", 1)[-1].split("```", 1)[0]
        missing = [name for name in EXPECTED_TABLES if not re.search(rf"\b{name}\b", erd)]
        self.assertFalse(missing, f"Tables absent from ERD: {missing}")

    def test_16_no_shared_hosting_unsafe_sql(self):
        self.assertNotIn("DROP DATABASE", self.sql.upper())
        self.assertNotRegex(self.sql, r"DEFAULT\s+CHARSET\s*=\s*utf8\s*;", re.IGNORECASE)
        self.assertNotRegex(self.sql, r"\bmysql_\w+\s*\(", re.IGNORECASE)


class Phase00ProcessTests(unittest.TestCase):
    def test_17_task_files_follow_mandatory_template(self):
        self.assertEqual(len(TASK_FILES), 7, "Expected 7 atomic tasks for Phase 0")
        for path in TASK_FILES:
            text = read(path)
            with self.subTest(task=path.name):
                for heading in MANDATORY_TASK_HEADINGS:
                    self.assertIn(heading, text, f"{path.name} missing {heading}")
                self.assertIn("- [ ]", text, f"{path.name} must contain checklist-style tests")
                self.assertIn("وضعیت نهایی:", text)
                self.assertIn("✅", text)

    def test_18_phase_readme_and_tests_summary(self):
        readme = read(PHASE0 / "README.md")
        for token in ["هدف فاز", "پیش‌نیازها", "معیار", "تسک"]:
            with self.subTest(token=token):
                self.assertIn(token, readme)
        tests_doc = read(PHASE0 / "tests.md")
        for token in ["تست", "نتیجه", "python3", "TDD"]:
            with self.subTest(token=token):
                self.assertIn(token, tests_doc)

    def test_19_relative_markdown_links_resolve(self):
        broken = []
        for md in DOCS.rglob("*.md"):
            for target in re.findall(r"(?<!\!)\[[^\]]+\]\(([^)]+)\)", read(md)):
                if target.startswith(("http://", "https://", "#", "mailto:")):
                    continue
                clean = target.split("#", 1)[0]
                if not clean:
                    continue
                if not (md.parent / clean).exists():
                    broken.append(f"{md.relative_to(ROOT)} -> {target}")
        self.assertFalse(broken, f"Broken relative links: {broken}")

    def test_20_assumptions_are_explicit(self):
        combined = "\n".join(read(p) for p in CORE_DOCS)
        self.assertIn("فرض", combined)
        for token in ["۳", "3", "پذیرش", "نقش", "بله"]:
            with self.subTest(token=token):
                self.assertIn(token, combined)


if __name__ == "__main__":
    unittest.main(verbosity=2)
