#!/usr/bin/env node
// Load a page in Chromium at desktop and phone width, report console errors, page errors, failed requests,
// horizontal overflow and chart count, and save screenshots.
// Usage: node scripts/check-page.mjs <url> [screenshotPrefix] [--dark]
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const url = process.argv[2];
const prefix = process.argv[3] && !process.argv[3].startsWith('--') ? process.argv[3] : null;
const dark = process.argv.includes('--dark');
if (!url) { console.error('usage: check-page.mjs <url> [prefix] [--dark]'); process.exit(2); }
const browser = await chromium.launch();
const report = { url, views: [] };
for (const vp of [{ name: 'desktop', width: 1280, height: 900 }, { name: 'phone', width: 390, height: 844 }]) {
  const ctx = await browser.newContext({ viewport: { width: vp.width, height: vp.height }, deviceScaleFactor: 1, colorScheme: dark ? 'dark' : 'light' });
  const page = await ctx.newPage();
  const errors = [], failed = [];
  page.on('console', (m) => { if (m.type() === 'error') errors.push(m.text()); });
  page.on('pageerror', (e) => errors.push('pageerror: ' + e.message));
  page.on('requestfailed', (r) => { const u = r.url(); if (!/googlesyndication|googletagmanager|google-analytics/.test(u)) failed.push(u + ' ' + (r.failure() && r.failure().errorText)); });
  await page.goto(url, { waitUntil: 'networkidle' });
  await page.waitForTimeout(400);
  const info = await page.evaluate(() => ({
    title: document.title,
    overflowX: document.documentElement.scrollWidth - window.innerWidth,
    charts: document.querySelectorAll('.kk-chart svg').length,
    errorBoxVisible: !!Array.from(document.querySelectorAll('.error-box')).find((e) => !e.hidden && e.textContent.trim()),
    h1: (document.querySelector('h1') || {}).textContent,
    wideEls: Array.from(document.querySelectorAll('body *')).filter((e) => e.getBoundingClientRect().right > window.innerWidth + 1 && getComputedStyle(e).position !== 'fixed' && !e.closest('.table-wrap,pre,.kk-plot,.nav')).slice(0, 5).map((e) => e.tagName.toLowerCase() + (e.className && typeof e.className === 'string' ? '.' + e.className.split(' ').join('.') : '')),
  }));
  if (prefix) await page.screenshot({ path: `${prefix}-${vp.name}${dark ? '-dark' : ''}.png`, fullPage: true });
  report.views.push({ viewport: vp.name, ...info, consoleErrors: errors, failedRequests: failed });
  await ctx.close();
}
await browser.close();
console.log(JSON.stringify(report, null, 2));
