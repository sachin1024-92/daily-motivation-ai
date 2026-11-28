#!/usr/bin/env node
// Render LinkedIn/Twitter preview images (1200x627 PNG) for every tool into static/og/.
// LinkedIn shows og:image as the big card above a shared link, so a clear card lifts clicks.
// Usage: node scripts/og.mjs [--only slug,slug]
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const config = JSON.parse(fs.readFileSync(path.join(ROOT, 'site.config.json'), 'utf8'));
const cats = Object.fromEntries(config.categories.map((c) => [c.id, c]));
const onlyArg = process.argv.indexOf('--only');
const only = onlyArg > 0 ? process.argv[onlyArg + 1].split(',') : null;
const outDir = path.join(ROOT, 'static', 'og');
fs.mkdirSync(outDir, { recursive: true });
const esc = (s) => String(s ?? '').replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');

const items = [];
const dir = path.join(ROOT, 'content', 'tools');
for (const d of fs.readdirSync(dir)) {
  if (d.startsWith('_')) continue;
  const m = path.join(dir, d, 'meta.json');
  if (!fs.existsSync(m)) continue;
  const meta = JSON.parse(fs.readFileSync(m, 'utf8'));
  if (only && !only.includes(meta.slug)) continue;
  items.push({ file: `${meta.slug}.png`, kicker: cats[meta.category] ? cats[meta.category].name : '', title: meta.og_title || meta.h1, sub: meta.og_sub || meta.subtitle || '', badge: meta.badge || 'Free · No sign-up' });
}
if (!only) items.push({ file: 'default.png', kicker: 'Free tools', title: 'Salary, money, career and LinkedIn tools for working India', sub: config.tagline, badge: 'Updated for FY 2026-27' });

// a quiet decorative chart (bars rising) so every card reads as "a tool with numbers"
const bars = [38, 52, 46, 64, 58, 78, 92].map((h, i) => `<div style="height:${h}%;background:${i === 6 ? '#257de0' : '#b6d5f8'}"></div>`).join('');
const html = (it) => `<!doctype html><html><head><meta charset="utf-8"><style>
*{box-sizing:border-box;margin:0}body{width:1200px;height:627px;font-family:system-ui,-apple-system,"Segoe UI",Roboto,sans-serif;background:#f6f7f9;color:#191919;display:flex}
.card{margin:36px;flex:1;background:#fff;border-radius:28px;box-shadow:0 8px 40px rgba(16,24,40,.08);padding:56px 60px;display:flex;flex-direction:column;position:relative;overflow:hidden}
.brand{display:flex;align-items:center;gap:14px;font-weight:800;font-size:30px;letter-spacing:-.02em}
.mark{width:46px;height:46px;border-radius:13px;background:#1b64be;color:#fff;display:grid;place-items:center;font-size:26px}
.kicker{margin-top:42px;font-size:24px;font-weight:700;color:#1b64be;text-transform:uppercase;letter-spacing:.08em}
h1{margin-top:12px;font-size:${it.title.length > 48 ? 54 : 64}px;line-height:1.08;letter-spacing:-.03em;max-width:760px;font-weight:800}
p{margin-top:18px;font-size:26px;line-height:1.35;color:#5b6270;max-width:700px}
.badge{position:absolute;left:60px;bottom:50px;background:#e9f2fd;color:#1b64be;font-weight:700;font-size:22px;padding:10px 20px;border-radius:999px}
.chart{position:absolute;right:56px;bottom:50px;width:260px;height:230px;display:flex;align-items:flex-end;gap:12px;border-bottom:3px solid #c2c2c2;padding:0 6px}
.chart div{flex:1;border-radius:8px 8px 0 0}
</style></head><body><div class="card"><div class="brand"><span class="mark">${esc(config.name[0])}</span>${esc(config.name)}</div>
<div class="kicker">${esc(it.kicker)}</div><h1>${esc(it.title)}</h1>${it.sub ? `<p>${esc(it.sub.length > 110 ? it.sub.slice(0, 107) + '…' : it.sub)}</p>` : ''}
<div class="badge">${esc(it.badge)}</div><div class="chart">${bars}</div></div></body></html>`;

const browser = await chromium.launch();
const page = await browser.newPage({ viewport: { width: 1200, height: 627 }, deviceScaleFactor: 1 });
for (const it of items) {
  await page.setContent(html(it));
  await page.screenshot({ path: path.join(outDir, it.file), type: 'png' });
  console.log('og/' + it.file);
}
await browser.close();
