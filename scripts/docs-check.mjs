// Docs structure checker for all phases — run: node scripts/docs-check.mjs
// Validates that every phase folder has README.md, tests.md and task files
// following the mandatory task template, and that progress.md lists all phases.
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';

const root = new URL('..', import.meta.url).pathname;
const failures = [];
const ok = [];

function check(name, cond) {
  (cond ? ok : failures).push(name);
}
function read(p) {
  const f = join(root, p);
  return existsSync(f) ? readFileSync(f, 'utf8') : '';
}
function hasHeadings(content, headings) {
  return headings.every((h) => content.includes(h));
}

const MANDATORY_TASK_HEADINGS = [
  '## هدف',
  '## پیش‌نیازها',
  '## ورودی‌ها / خروجی‌ها',
  '## تست‌ها (پیش از پیاده‌سازی نوشته شوند)',
  '## مراحل اجرا (اتمیک و شفاف)',
  '## معیارهای پذیرش (Definition of Done)',
  '## بازبینی و نتیجه (پس از اجرا تکمیل شود)',
];

// Phase definitions: slug -> minimum number of task files
const phases = [
  ['phase-00-analysis-design', 6],
  ['phase-01-infra-auth', 5],
  ['phase-02-roles-panels', 5],
  ['phase-03-customers-pets', 4],
  ['phase-04-medical-records', 3],
  ['phase-05-working-hours', 4],
  ['phase-06-booking-engine', 7],
  ['phase-07-customer-panel', 3],
  ['phase-08-admin-dashboard-reports', 3],
  ['phase-09-monitoring-audit', 3],
  ['phase-10-settings-whitelabel', 2],
  ['phase-11-backup-bots', 3],
  ['phase-12-security-final-tests', 3],
  ['phase-13-installer-package', 3],
];

for (const [slug, minTasks] of phases) {
  const dir = join(root, 'docs/phases', slug);
  check(`${slug} dir exists`, existsSync(dir));
  if (!existsSync(dir)) continue;

  const readme = read(`docs/phases/${slug}/README.md`);
  check(`${slug} README exists & >=800 chars`, readme.length >= 800);
  check(`${slug} README headings`, hasHeadings(readme, ['## هدف فاز', '## معیار اتمام']));

  const tests = read(`docs/phases/${slug}/tests.md`);
  check(`${slug} tests.md exists & >=600 chars`, tests.length >= 600);
  check(`${slug} tests.md headings`, hasHeadings(tests, ['## تست‌ها']));

  const files = readdirSync(dir).filter((f) => /^task-\d{2}-\d{2}\.md$/.test(f));
  check(`${slug} >= ${minTasks} task files (found ${files.length})`, files.length >= minTasks);

  for (const t of files) {
    const c = read(`docs/phases/${slug}/${t}`);
    check(`${slug}/${t} >= 700 chars`, c.length >= 700);
    check(`${slug}/${t} mandatory headings`, hasHeadings(c, MANDATORY_TASK_HEADINGS));
    check(`${slug}/${t} review status`, /وضعیت نهایی:\s*(✅|⚠️|❌|⏳)/.test(c));
  }
}

const progress = read('docs/progress.md');
check('progress.md exists & >=1500 chars', progress.length >= 1500);
for (const [slug] of phases) {
  check(`progress mentions ${slug}`, progress.includes(slug));
}

console.log(`PASS ${ok.length} / FAIL ${failures.length}`);
for (const f of failures) console.log('  FAIL:', f);
process.exit(failures.length ? 1 : 0);
