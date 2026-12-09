// Renders every diagram to ../svg and ../png.
// Usage: node render.mjs [name-prefix]     (set CHROME if Chrome is installed elsewhere)
import { writeFileSync, mkdirSync, mkdtempSync, rmSync, readdirSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { join, dirname } from 'node:path';
import { tmpdir } from 'node:os';

const here = dirname(fileURLToPath(import.meta.url));
const root = join(here, '..');
const chrome = process.env.CHROME ?? 'C:/Program Files/Google/Chrome/Application/chrome.exe';
for (const d of ['svg', 'png']) mkdirSync(join(root, d), { recursive: true });
const profile = mkdtempSync(join(tmpdir(), 'diag-'));

for (const file of readdirSync(here).filter((f) => /^\d\d-.*\.mjs$/.test(f)).sort()) {
  const name = file.replace('.mjs', '');
  if (process.argv[2] && !name.startsWith(process.argv[2])) continue;
  const d = (await import(pathToFileURL(join(here, file)).href)).default();
  const svg = join(root, 'svg', `${name}.svg`), png = join(root, 'png', `${name}.png`);
  writeFileSync(svg, d.svg(), 'utf8');
  execFileSync(chrome, ['--headless=new', '--disable-gpu', '--hide-scrollbars', `--user-data-dir=${profile}`, '--force-device-scale-factor=2', `--window-size=${d.w},${d.h}`, `--screenshot=${png}`, pathToFileURL(svg).href], { stdio: 'ignore' });
  console.log(name, `${d.w * 2}x${d.h * 2}`);
  for (const w of d.check()) console.log('   !', w);
}
try { rmSync(profile, { recursive: true, force: true }); } catch { /* Chrome may still hold the folder */ }
