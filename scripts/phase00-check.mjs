// Phase 00 acceptance checks — run: node scripts/phase00-check.mjs
// Exit code 0 = all checks pass, 1 = failures (printed).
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

// 1) Base docs exist and are non-trivial
const baseDocs = [
  'docs/00-overview.md',
  'docs/01-architecture.md',
  'docs/02-database-schema.md',
  'docs/03-roles-permissions.md',
  'docs/04-ui-ux-guidelines.md',
  'docs/05-deployment-cpanel.md',
  'docs/progress.md',
];
for (const d of baseDocs) {
  const c = read(d);
  check(`${d} exists`, c.length > 0);
  check(`${d} >= 1500 chars`, c.length >= 1500);
}

// 2) Required headings per doc
check('overview: headings', hasHeadings(read('docs/00-overview.md'),
  ['## هدف', '## دامنه', '## فرض‌ها', '## ذی‌نفعان']));
check('architecture: headings', hasHeadings(read('docs/01-architecture.md'),
  ['## Stack', '## معماری', '## محدودیت cPanel', '## امنیت']));
check('architecture: stack mentions', /Laravel/.test(read('docs/01-architecture.md')) && /PHP 8/.test(read('docs/01-architecture.md')) && /MySQL|MariaDB/.test(read('docs/01-architecture.md')));
check('schema: ERD mermaid', read('docs/02-database-schema.md').includes('```mermaid'));
check('schema: core tables', ['users', 'customers', 'pets', 'appointments', 'settings'].every((t) => read('docs/02-database-schema.md').includes(t)));
check('schema: Jalali/Gregorian storage rule', /میلادی/.test(read('docs/02-database-schema.md')) && /شمسی|جلالی/.test(read('docs/02-database-schema.md')));
check('roles: matrix', hasHeadings(read('docs/03-roles-permissions.md'), ['## ماتریس دسترسی', '## نقش‌ها']));
check('roles: three roles', ['مدیر', 'پزشک', 'مشتری'].every((r) => read('docs/03-roles-permissions.md').includes(r)));
check('uiux: RTL', /RTL|راست‌چین/.test(read('docs/04-ui-ux-guidelines.md')));
check('uiux: headings', hasHeadings(read('docs/04-ui-ux-guidelines.md'), ['## رنگ‌ها', '## کامپوننت‌ها', '## فونت']));
check('deployment: installer steps', ['پیش‌نیاز', 'Migration', 'حساب مدیر', 'قفل'].every((s) => read('docs/05-deployment-cpanel.md').includes(s)));
check('deployment: no-SSH rule', /بدون SSH|بدون نیاز به SSH/.test(read('docs/05-deployment-cpanel.md')));

// 3) progress.md covers phases 0..13
const progress = read('docs/progress.md');
for (let i = 0; i <= 13; i++) {
  check(`progress covers phase ${i}`, progress.includes(`phase-${String(i).padStart(2, '0')}`) || progress.includes(`فاز ${i}`));
}

// 4) Phase-00 folder: README + tests + task files with template
const phaseDir = join(root, 'docs/phases/phase-00-analysis-design');
check('phase-00 dir exists', existsSync(phaseDir));
if (existsSync(phaseDir)) {
  const files = readdirSync(phaseDir);
  check('phase-00 README', files.includes('README.md'));
  check('phase-00 tests.md', files.includes('tests.md'));
  const tasks = files.filter((f) => /^task-00-\d+\.md$/.test(f));
  check('phase-00 >= 5 task files', tasks.length >= 5);
  const taskHeadings = ['## هدف', '## پیش‌نیازها', '## ورودی‌ها / خروجی‌ها', '## تست‌ها', '## مراحل اجرا', '## معیارهای پذیرش', '## بازبینی و نتیجه'];
  for (const t of tasks) {
    check(`task template: ${t}`, hasHeadings(read(`docs/phases/phase-00-analysis-design/${t}`), taskHeadings));
  }
}

console.log(`PASS ${ok.length} / FAIL ${failures.length}`);
for (const f of failures) console.log('  FAIL:', f);
process.exit(failures.length ? 1 : 0);
