#!/usr/bin/env node
// KaamKit static site build. Zero dependencies: node build.mjs [--out dist] [--only slug[,slug]] [--drafts] [--ad-preview]
//
// Content model (one folder per page):
//   content/tools/<slug>/meta.json     page metadata (title, description, faqs, sources, share kit...)
//   content/tools/<slug>/tool.html     the interactive tool markup (inside the tool card)
//   content/tools/<slug>/article.html  the explainer under the tool (h2 sections)
//   content/tools/<slug>/tool.js       the tool logic (uses window.KK and window.KKChart)
//   any other file in the folder is copied next to the page (data.json, images...)
// Folders starting with "_" are drafts/templates and only build with --drafts.

import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { fileURLToPath } from 'node:url';

const ROOT = path.dirname(fileURLToPath(import.meta.url));
const args = process.argv.slice(2);
const flag = (name) => args.includes(name);
const opt = (name, dflt) => { const i = args.indexOf(name); return i >= 0 && args[i + 1] ? args[i + 1] : dflt; };

const OUT = path.resolve(ROOT, opt('--out', 'dist'));
const ONLY = opt('--only', '') ? opt('--only', '').split(',').map((s) => s.trim()).filter(Boolean) : null;
const DRAFTS = flag('--drafts');
const AD_PREVIEW = flag('--ad-preview');
const config = JSON.parse(fs.readFileSync(path.join(ROOT, 'site.config.json'), 'utf8'));
if (process.env.SITE_URL) config.url = process.env.SITE_URL;
const SITE = config.url.replace(/\/$/, '');
const CATS = Object.fromEntries(config.categories.map((c) => [c.id, c]));

/* ---------------- helpers ---------------- */
const esc = (s) => String(s ?? '').replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
const slugify = (s) => String(s).toLowerCase().replace(/<[^>]+>/g, '').replace(/&[a-z]+;/g, '').replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '').slice(0, 60);
const read = (p) => fs.readFileSync(p, 'utf8');
const exists = (p) => fs.existsSync(p);
function write(rel, content) {
  const p = path.join(OUT, rel);
  fs.mkdirSync(path.dirname(p), { recursive: true });
  fs.writeFileSync(p, content);
}
function copyDir(src, dst, filter = () => true) {
  if (!exists(src)) return;
  for (const ent of fs.readdirSync(src, { withFileTypes: true })) {
    const s = path.join(src, ent.name);
    const d = path.join(dst, ent.name);
    if (ent.isDirectory()) copyDir(s, d, filter);
    else if (filter(ent.name, s)) { fs.mkdirSync(path.dirname(d), { recursive: true }); fs.copyFileSync(s, d); }
  }
}
const hash = (s) => crypto.createHash('sha1').update(s).digest('hex').slice(0, 8);
const fail = (msg) => { console.error('BUILD ERROR: ' + msg); process.exitCode = 1; };
const warn = (msg) => console.warn('warn: ' + msg);

/* ---------------- icons ---------------- */
const ICONS = {
  rupee: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M6 4h12M6 9h12M14 20 7 13h3a4 4 0 0 0 0-8"/></svg>',
  growth: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M3 17l6-6 4 4 8-8"/><path d="M14 7h7v7"/></svg>',
  briefcase: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3" y="7" width="18" height="13" rx="2"/><path d="M8 7V5a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2M3 13h18"/></svg>',
  megaphone: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M3 11v2a1 1 0 0 0 1 1h3l6 4V6L7 10H4a1 1 0 0 0-1 1z"/><path d="M16 9a3 3 0 0 1 0 6M19 6a7 7 0 0 1 0 12"/></svg>',
  book: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 19V5a2 2 0 0 1 2-2h13v16H6a2 2 0 0 0-2 2z"/><path d="M4 19a2 2 0 0 0 2 2h13M8 7h7M8 11h5"/></svg>',
  store: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 9l1.5-5h13L20 9M4 9h16v2a3 3 0 0 1-6 0 3 3 0 0 1-4 0 3 3 0 0 1-6 0z"/><path d="M5 13v7h14v-7M10 20v-4h4v4"/></svg>',
  search: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><circle cx="11" cy="11" r="7"/><path d="M20 20l-4-4"/></svg>',
  sun: '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/></svg>',
  menu: '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M4 7h16M4 12h16M4 17h16"/></svg>',
};

/* ---------------- load tools ---------------- */
const TOOLS_DIR = path.join(ROOT, 'content', 'tools');
const REQUIRED = ['slug', 'title', 'h1', 'description', 'category', 'kind'];
function loadTools() {
  const out = [];
  if (!exists(TOOLS_DIR)) return out;
  for (const dir of fs.readdirSync(TOOLS_DIR).sort()) {
    const full = path.join(TOOLS_DIR, dir);
    if (!fs.statSync(full).isDirectory()) continue;
    if (dir.startsWith('_') && !DRAFTS) continue;
    const metaPath = path.join(full, 'meta.json');
    if (!exists(metaPath)) { warn(`${dir}: no meta.json, skipped`); continue; }
    let meta;
    try { meta = JSON.parse(read(metaPath)); } catch (e) { fail(`${dir}/meta.json is not valid JSON: ${e.message}`); continue; }
    for (const k of REQUIRED) if (!meta[k]) fail(`${dir}/meta.json is missing "${k}"`);
    if (meta.slug !== dir) fail(`${dir}/meta.json slug "${meta.slug}" must equal its folder name`);
    if (!CATS[meta.category]) fail(`${dir}: unknown category "${meta.category}"`);
    if (meta.draft && !DRAFTS) continue;
    meta._dir = full;
    meta._tool = exists(path.join(full, 'tool.html')) ? read(path.join(full, 'tool.html')) : '';
    meta._article = exists(path.join(full, 'article.html')) ? read(path.join(full, 'article.html')) : '';
    meta._hasJs = exists(path.join(full, 'tool.js'));
    if (!meta._tool) warn(`${dir}: tool.html is empty`);
    if (meta.title.length > 65) warn(`${dir}: title is ${meta.title.length} chars (aim for <= 60)`);
    if (meta.description.length > 170) warn(`${dir}: description is ${meta.description.length} chars (aim for 140-160)`);
    out.push(meta);
  }
  // priority order (lower first), then title
  out.sort((a, b) => (a.priority ?? 99) - (b.priority ?? 99) || a.title.localeCompare(b.title));
  return out;
}

/* ---------------- assets with cache-busting ---------------- */
const ASSET_SRC = path.join(ROOT, 'src', 'assets');
const assetVer = {};
function assetUrl(rel) {
  if (!assetVer[rel]) {
    const p = path.join(ASSET_SRC, rel);
    assetVer[rel] = exists(p) ? hash(read(p)) : 'x';
  }
  return `/assets/${rel}?v=${assetVer[rel]}`;
}

/* ---------------- ads ---------------- */
const AD = config.adsense || {};
const adsOn = !!(AD.client && /^ca-pub-\d{10,20}$/.test(AD.client));
if (AD.client && !adsOn) warn(`adsense.client "${AD.client}" does not look like ca-pub-XXXXXXXXXXXXXXXX; ads disabled`);
function adSlot(pos) {
  if (AD_PREVIEW && !adsOn) return `<div class="ad-slot ad-${pos} preview" aria-hidden="true"><span>Ad slot: ${pos}</span></div>`;
  if (!adsOn) return '';
  const slot = AD.slots && AD.slots[pos];
  if (!slot) return ''; // Auto ads (enabled in the AdSense dashboard) place ads by themselves
  return `<div class="ad-slot ad-${pos}"><span class="ad-label">Advertisement</span><ins class="adsbygoogle" style="display:block" data-ad-client="${esc(AD.client)}" data-ad-slot="${esc(slot)}" data-ad-format="${pos === 'sidebar' ? 'vertical' : 'auto'}" data-full-width-responsive="true"></ins></div>`;
}

/* ---------------- layout ---------------- */
function head({ title, description, canonical, ogImage, ogType = 'website', jsonld = [], noindex = false, extraHead = '' }) {
  const fullTitle = title.includes(config.name) || title.length + config.name.length + 3 > 66 ? title : `${title} | ${config.name}`;
  const img = ogImage ? (ogImage.startsWith('http') ? ogImage : SITE + ogImage) : `${SITE}/og/default.png`;
  return `<!doctype html>
<html lang="${esc(config.language || 'en')}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${esc(fullTitle)}</title>
<meta name="description" content="${esc(description)}">
<link rel="canonical" href="${esc(canonical)}">
${noindex ? '<meta name="robots" content="noindex, follow">' : '<meta name="robots" content="index, follow, max-image-preview:large">'}
<meta property="og:type" content="${ogType}">
<meta property="og:site_name" content="${esc(config.name)}">
<meta property="og:title" content="${esc(title)}">
<meta property="og:description" content="${esc(description)}">
<meta property="og:url" content="${esc(canonical)}">
<meta property="og:image" content="${esc(img)}">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="627">
<meta property="og:locale" content="en_IN">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="${esc(title)}">
<meta name="twitter:description" content="${esc(description)}">
<meta name="twitter:image" content="${esc(img)}">
<meta name="theme-color" content="#1b64be">
<link rel="icon" href="/favicon.svg" type="image/svg+xml">
<link rel="stylesheet" href="${assetUrl('css/site.css')}">
<script>try{var t=localStorage.getItem('kk-theme');if(t)document.documentElement.setAttribute('data-theme',t)}catch(e){}</script>
${adsOn ? `<script async src="https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=${esc(AD.client)}" crossorigin="anonymous"></script>` : ''}
${config.ga4 ? `<script async src="https://www.googletagmanager.com/gtag/js?id=${esc(config.ga4)}"></script><script>window.dataLayer=window.dataLayer||[];function gtag(){dataLayer.push(arguments)}gtag('js',new Date());gtag('config','${esc(config.ga4)}');</script>` : ''}
${jsonld.map((j) => `<script type="application/ld+json">${JSON.stringify(j).replace(/</g, '\\u003c')}</script>`).join('\n')}
${extraHead}
</head>
<body>`;
}

function header(activeCat) {
  const links = config.categories.map((c) => `<a href="/category/${c.id}/"${activeCat === c.id ? ' aria-current="page"' : ''}>${esc(c.name)}</a>`).join('');
  return `<a class="sr-only" href="#main">Skip to content</a>
<header class="site-header"><div class="wrap">
<a class="brand" href="/" aria-label="${esc(config.name)} home"><span class="brand-mark" aria-hidden="true">${esc(config.name[0])}</span>${esc(config.name)}</a>
<button class="menu-toggle" aria-label="Menu" aria-expanded="false">${ICONS.menu}</button>
<nav class="nav" aria-label="Categories">${links}</nav>
<button class="theme-toggle" type="button" aria-label="Switch light or dark theme">${ICONS.sun}</button>
</div></header>`;
}

function footer(tools) {
  const byCat = config.categories.map((c) => {
    const list = tools.filter((t) => t.category === c.id).slice(0, 5);
    if (!list.length) return '';
    return `<div><h4>${esc(c.name)}</h4><ul>${list.map((t) => `<li><a href="/tools/${t.slug}/">${esc(t.short || t.h1)}</a></li>`).join('')}</ul></div>`;
  }).join('');
  const year = (config.updated || '2026').slice(0, 4);
  return `<footer class="site-footer"><div class="wrap">
<div class="footer-grid">${byCat}
<div><h4>${esc(config.name)}</h4><ul>
<li><a href="/about/">About</a></li><li><a href="/contact/">Contact</a></li><li><a href="/privacy-policy/">Privacy policy</a></li><li><a href="/terms/">Terms of use</a></li><li><a href="/disclaimer/">Disclaimer</a></li></ul></div>
</div>
<div class="footer-base"><span>© ${year} ${esc(config.name)}. Free tools, no sign-up.</span><span>Calculators are for estimates. Check important decisions with a qualified professional.</span></div>
</div></footer>`;
}

function scripts(extra = []) {
  return [assetUrl('js/kit.js'), assetUrl('js/charts.js'), ...extra].map((s) => `<script src="${esc(s)}" defer></script>`).join('\n');
}

/* ---------------- article processing ---------------- */
function processArticle(html) {
  // give every h2 an id, collect a table of contents, wrap bare tables, insert in-article ads
  const toc = [];
  let h2count = 0;
  let out = html.replace(/<h2(\s[^>]*)?>([\s\S]*?)<\/h2>/g, (m, attrs = '', inner) => {
    h2count++;
    let id = (attrs.match(/id="([^"]+)"/) || [])[1];
    if (!id) id = slugify(inner);
    toc.push({ id, text: inner.replace(/<[^>]+>/g, '') });
    const cleanAttrs = attrs.replace(/\sid="[^"]*"/, '');
    const ad = (h2count === 3) ? adSlot('inArticle') : '';
    return `${ad}<h2 id="${id}"${cleanAttrs}>${inner}</h2>`;
  });
  out = out.replace(/(<table[\s\S]*?<\/table>)/g, (m) => (m.includes('table-wrap') ? m : `<div class="table-wrap">${m}</div>`));
  out = out.replace(/<div class="table-wrap"><div class="table-wrap">([\s\S]*?)<\/div><\/div>/g, '<div class="table-wrap">$1</div>');
  return { html: out, toc };
}

/* ---------------- pages ---------------- */
function toolPage(t, tools) {
  const cat = CATS[t.category];
  const url = `${SITE}/tools/${t.slug}/`;
  const art = processArticle(t._article || '');
  const related = (t.related || []).map((s) => tools.find((x) => x.slug === s)).filter(Boolean);
  const moreSame = tools.filter((x) => x.slug !== t.slug && !related.includes(x) && x.category === t.category);
  const relatedAll = [...related, ...moreSame].slice(0, 6);
  for (const s of t.related || []) if (!tools.find((x) => x.slug === s) && !ONLY) warn(`${t.slug}: related slug "${s}" not found`);
  const faqs = t.faqs || [];
  const sources = t.sources || [];
  const jsonld = [
    {
      '@context': 'https://schema.org',
      '@type': 'WebApplication',
      name: t.h1,
      url,
      description: t.description,
      applicationCategory: t.kind === 'playground' || t.category === 'learning' ? 'EducationalApplication' : t.category === 'money' || t.category === 'salary-tax' ? 'FinanceApplication' : 'BusinessApplication',
      operatingSystem: 'Any',
      inLanguage: config.language,
      isAccessibleForFree: true,
      offers: { '@type': 'Offer', price: '0', priceCurrency: 'INR' },
      dateModified: t.updated || config.updated,
      publisher: { '@type': 'Organization', name: config.name, url: SITE + '/' },
    },
    {
      '@context': 'https://schema.org',
      '@type': 'BreadcrumbList',
      itemListElement: [
        { '@type': 'ListItem', position: 1, name: 'Home', item: SITE + '/' },
        { '@type': 'ListItem', position: 2, name: cat.name, item: `${SITE}/category/${cat.id}/` },
        { '@type': 'ListItem', position: 3, name: t.short || t.h1, item: url },
      ],
    },
  ];
  if (faqs.length) jsonld.push({
    '@context': 'https://schema.org',
    '@type': 'FAQPage',
    mainEntity: faqs.map((f) => ({ '@type': 'Question', name: f.q, acceptedAnswer: { '@type': 'Answer', text: f.a.replace(/<[^>]+>/g, '') } })),
  });
  const extraScripts = [...(t.scripts || []), ...(t._hasJs ? [`/tools/${t.slug}/tool.js?v=${hash(read(path.join(t._dir, 'tool.js')))}`] : [])];
  const badge = t.badge ? `<span class="badge${t.badgeTone ? ' ' + esc(t.badgeTone) : ''}">${esc(t.badge)}</span>` : '';
  return head({ title: t.title, description: t.description, canonical: url, ogImage: exists(path.join(ROOT, 'static', 'og', `${t.slug}.png`)) ? `/og/${t.slug}.png` : null, ogType: 'article', jsonld, extraHead: t.extraHead || '' }) +
    header(t.category) +
    `<main id="main" class="wrap tool-page">
<nav class="crumbs" aria-label="Breadcrumb"><a href="/">Home</a><span aria-hidden="true">›</span><a href="/category/${cat.id}/">${esc(cat.name)}</a><span aria-hidden="true">›</span><span>${esc(t.short || t.h1)}</span></nav>
<div class="tool-head">${badge}<h1>${esc(t.h1)}</h1>${t.subtitle ? `<p class="lede">${esc(t.subtitle)}</p>` : ''}</div>
<div class="prefill-note" id="prefill-note" hidden role="status"><span>This page opened with the numbers from the link you followed. Change them to match yours and everything updates.</span><button type="button" class="btn btn-ghost btn-sm">OK</button></div>
<section class="tool-card" id="tool" aria-label="${esc(t.h1)}">
${t._tool}
</section>
<div class="share-bar" aria-label="Share this tool"><span class="label">Share your result</span>
<button class="btn btn-ghost" type="button" data-share="copy">Copy link</button>
<a class="btn btn-ghost" href="https://www.linkedin.com/sharing/share-offsite/?url=${encodeURIComponent(url)}" data-share="linkedin" rel="noopener" target="_blank">LinkedIn</a>
<a class="btn btn-ghost" href="https://wa.me/?text=${encodeURIComponent(t.h1 + ' ' + url)}" data-share="whatsapp" rel="noopener" target="_blank">WhatsApp</a>
<a class="btn btn-ghost" href="https://twitter.com/intent/tweet?url=${encodeURIComponent(url)}" data-share="x" rel="noopener" target="_blank">X</a>
<button class="btn btn-ghost" type="button" data-share="native">More…</button>
<span class="copied" hidden>Link copied, with your numbers in it.</span></div>
${adSlot('afterTool')}
<div class="content-grid">
<article class="article">
${art.toc.length >= 3 ? `<nav class="toc" aria-label="On this page"><strong>On this page</strong><ol>${art.toc.map((x) => `<li><a href="#${x.id}">${x.text}</a></li>`).join('')}${faqs.length ? '<li><a href="#faq">Frequently asked questions</a></li>' : ''}</ol></nav>` : ''}
${art.html}
${faqs.length ? `<section class="faq"><h2 id="faq">Frequently asked questions</h2>${faqs.map((f) => `<details><summary>${esc(f.q)}</summary><div class="faq-a"><p>${f.a}</p></div></details>`).join('')}</section>` : ''}
${adSlot('endOfArticle')}
${sources.length ? `<section class="sources"><h2 id="sources">Sources and rules used</h2><ul>${sources.map((s) => `<li><a href="${esc(s.url)}" rel="nofollow noopener" target="_blank">${esc(s.title)}</a>${s.note ? ` — ${esc(s.note)}` : ''}</li>`).join('')}</ul></section>` : ''}
<p class="reviewed">Last reviewed: ${esc(t.updated || config.updated)}.${t.reviewNote ? ' ' + esc(t.reviewNote) : ''}</p>
<p class="disclaimer">${esc(t.disclaimer || 'This tool gives an estimate from the inputs you enter and the rules listed above. It is not financial, tax or legal advice. Rules and rates change, so check important decisions with your employer, the official source or a qualified professional.')}</p>
</article>
<aside class="sidebar" aria-label="Related tools">
<div class="side-box"><h3>Related tools</h3><ul>${relatedAll.map((r) => `<li><a href="/tools/${r.slug}/">${esc(r.short || r.h1)}</a></li>`).join('')}</ul></div>
${adSlot('sidebar').replace('class="ad-slot ad-sidebar', 'class="ad-slot ad-sidebar')}
</aside>
</div>
${relatedAll.length ? `<section class="home-section"><div class="home-section-head"><h2>Try next</h2></div><div class="cards">${relatedAll.slice(0, 3).map(card).join('')}</div></section>` : ''}
</main>` + footer(tools) + scripts(extraScripts) + '\n</body></html>\n';
}

function card(t) {
  const cat = CATS[t.category];
  const search = [t.h1, t.short, t.description, t.primary_keyword, ...(t.keywords || []), cat.name].join(' ').toLowerCase();
  return `<a class="card" href="/tools/${t.slug}/" data-search="${esc(search)}">
<span class="card-cat">${esc(cat.name)}</span>
<span class="card-title">${esc(t.short || t.h1)}</span>
<span class="card-desc">${esc(t.cardText || t.description)}</span>
${t.badge ? `<span class="card-foot"><span class="badge${t.badgeTone ? ' ' + esc(t.badgeTone) : ''}">${esc(t.badge)}</span></span>` : ''}
</a>`;
}

function homePage(tools) {
  const featured = tools.filter((t) => t.featured).slice(0, 6);
  const top = featured.length ? featured : tools.slice(0, 6);
  const jsonld = [{
    '@context': 'https://schema.org', '@type': 'WebSite', name: config.name, url: SITE + '/', description: config.tagline, inLanguage: config.language,
  }, {
    '@context': 'https://schema.org', '@type': 'ItemList', itemListElement: tools.map((t, i) => ({ '@type': 'ListItem', position: i + 1, url: `${SITE}/tools/${t.slug}/`, name: t.h1 })),
  }];
  const sections = config.categories.map((c) => {
    const list = tools.filter((t) => t.category === c.id);
    if (!list.length) return '';
    return `<section class="home-section" data-section="${c.id}">
<div class="home-section-head"><span class="cat-icon">${ICONS[c.icon] || ''}</span><div><h2>${esc(c.name)}</h2><p>${esc(c.blurb)}</p></div><a class="more" href="/category/${c.id}/">All ${list.length} →</a></div>
<div class="cards">${list.map(card).join('')}</div></section>`;
  }).join('');
  return head({ title: `${config.name}: free salary, money, career and LinkedIn tools`, description: `${config.tagline}. CTC to in-hand, income tax, SIP, LinkedIn post tools and hands-on basics for Excel, SQL and AI. Free, fast, no sign-up.`, canonical: SITE + '/', jsonld }) +
    header() +
    `<main id="main" class="wrap">
<section class="hero">
<h1>The questions people keep asking on LinkedIn, answered with free tools</h1>
<p>${esc(config.tagline)}. Every tool runs in your browser, shows the working, and gives you a link you can share with your numbers in it.</p>
<div class="search-box">${ICONS.search}<input id="tool-search" type="search" placeholder="Search tools: in-hand salary, SIP, bold text, SQL…" aria-label="Search tools" autocomplete="off"></div>
<div class="trust-row"><span>✓ Updated for FY 2026-27</span><span>✓ No sign-up</span><span>✓ Your numbers never leave your device</span></div>
</section>
${tools.length > 6 ? `<section class="home-section" data-section="top"><div class="home-section-head"><div><h2>Most needed right now</h2><p>Picked from the questions that keep coming up in LinkedIn posts and comments.</p></div></div><div class="cards">${top.map(card).join('')}</div></section>` : ''}
${adSlot('afterTool')}
${sections}
<p class="empty-search" id="search-empty" hidden>No tool matches that yet. <a href="/contact/">Tell us what you need</a> and we will build it.</p>
</main>` + footer(tools) + scripts() + '\n</body></html>\n';
}

function categoryPage(c, tools) {
  const list = tools.filter((t) => t.category === c.id);
  const url = `${SITE}/category/${c.id}/`;
  return head({ title: `${c.name} tools`, description: `${c.blurb} Free ${c.name.toLowerCase()} tools from ${config.name}.`.slice(0, 160), canonical: url, jsonld: [{ '@context': 'https://schema.org', '@type': 'CollectionPage', name: `${c.name} tools`, url }] }) +
    header(c.id) +
    `<main id="main" class="wrap">
<nav class="crumbs" aria-label="Breadcrumb"><a href="/">Home</a><span aria-hidden="true">›</span><span>${esc(c.name)}</span></nav>
<section class="hero" style="padding-top:12px"><h1>${esc(c.name)} tools</h1><p>${esc(c.blurb)}</p></section>
<div class="cards">${list.map(card).join('') || '<p class="muted">Tools for this topic are on the way.</p>'}</div>
${adSlot('endOfArticle')}
</main>` + footer(tools) + scripts() + '\n</body></html>\n';
}

function staticPage(file, tools) {
  const raw = read(file);
  const m = raw.match(/^<!--\s*(\{[\s\S]*?\})\s*-->/);
  const fm = m ? JSON.parse(m[1]) : {};
  const body = (m ? raw.slice(m[0].length) : raw).replace(/\{\{name\}\}/g, esc(config.name)).replace(/\{\{email\}\}/g, esc(config.contactEmail)).replace(/\{\{url\}\}/g, esc(SITE)).replace(/\{\{updated\}\}/g, esc(config.updated));
  const slug = path.basename(file, '.html');
  const url = `${SITE}/${slug}/`;
  return {
    slug,
    html: head({ title: fm.title || slug, description: fm.description || config.tagline, canonical: url, noindex: !!fm.noindex }) + header() +
      `<main id="main" class="wrap"><div class="page article">${body}</div></main>` + footer(tools) + scripts() + '\n</body></html>\n',
  };
}

function shortLinkPage(code, t) {
  const dest = `/tools/${t.slug}/`;
  const utm = config.shareUtm || {};
  return `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="robots" content="noindex">
<title>${esc(t.h1)}</title><link rel="canonical" href="${SITE}${dest}">
<meta property="og:title" content="${esc(t.title)}"><meta property="og:description" content="${esc(t.description)}">
<meta property="og:image" content="${SITE}/og/${exists(path.join(ROOT, 'static', 'og', `${t.slug}.png`)) ? t.slug : 'default'}.png"><meta property="og:url" content="${SITE}${dest}">
<meta name="twitter:card" content="summary_large_image">
<script>(function(){var q=new URLSearchParams(location.search);var d=${JSON.stringify({ source: utm.source || 'linkedin', medium: utm.medium || 'social' })};if(!q.has('utm_source'))q.set('utm_source',d.source);if(!q.has('utm_medium'))q.set('utm_medium',d.medium);if(!q.has('utm_campaign'))q.set('utm_campaign',${JSON.stringify(code)});location.replace(${JSON.stringify(dest)}+'?'+q.toString()+location.hash);})();</script>
<meta http-equiv="refresh" content="0; url=${dest}?utm_source=${encodeURIComponent(utm.source || 'linkedin')}&amp;utm_medium=${encodeURIComponent(utm.medium || 'social')}&amp;utm_campaign=${encodeURIComponent(code)}">
</head><body><p><a href="${dest}">Open ${esc(t.h1)}</a></p></body></html>\n`;
}

/* ---------------- share kit (for the site owner, not published) ---------------- */
function shareKit(tools) {
  const lines = [`# ${config.name} share kit`, '', `Generated by build.mjs from each tool's meta.json. Site: ${SITE}`, '',
    'How to use: open the LinkedIn threads listed under each tool (that is where the need was found), answer the question in your own words first, and add the link only where it genuinely helps. Do not paste the same comment into many threads; LinkedIn treats that as spam.', ''];
  for (const t of tools) {
    const sh = t.share || {};
    const short = sh.code ? `${SITE}/s/${sh.code}` : `${SITE}/tools/${t.slug}/`;
    const deep = t.prefill_example ? `${SITE}/tools/${t.slug}/?${t.prefill_example}&utm_source=linkedin&utm_medium=social&utm_campaign=${sh.code || t.slug}` : null;
    lines.push(`## ${t.h1}`, '', `- Page: ${SITE}/tools/${t.slug}/`, `- Short link: ${short}`);
    if (deep) lines.push(`- Deep link with example numbers: ${deep}`);
    if (sh.where_to_share) lines.push(`- Where to share: ${sh.where_to_share}`);
    if ((t.evidence || []).length) {
      lines.push('- Threads where people asked for this:');
      for (const e of t.evidence) lines.push(`  - ${e.url}${e.snippet ? ` — ${e.snippet}` : ''}`);
    }
    if (sh.linkedin_post) lines.push('', '**LinkedIn post**', '', '```', sh.linkedin_post.replace(/\{\{LINK\}\}/g, short), '```');
    if (sh.comment_reply) lines.push('', '**Reply for a thread**', '', '```', sh.comment_reply.replace(/\{\{LINK\}\}/g, short), '```');
    lines.push('');
  }
  return lines.join('\n');
}

/* ---------------- run ---------------- */
let tools = loadTools();
const allTools = tools;
if (ONLY) {
  tools = tools.filter((t) => ONLY.includes(t.slug));
  if (!tools.length) fail(`--only ${ONLY.join(',')} matched no tool (drafts need --drafts)`);
}
// uniqueness checks
const codes = new Map();
for (const t of allTools) {
  const c = t.share && t.share.code;
  if (!c) continue;
  if (!/^[a-z0-9-]{2,16}$/.test(c)) fail(`${t.slug}: share.code "${c}" must be 2-16 chars a-z 0-9 -`);
  if (codes.has(c)) fail(`share.code "${c}" used by ${codes.get(c)} and ${t.slug}`);
  codes.set(c, t.slug);
}

if (!ONLY) fs.rmSync(OUT, { recursive: true, force: true });
fs.mkdirSync(OUT, { recursive: true });
copyDir(ASSET_SRC, path.join(OUT, 'assets'));
copyDir(path.join(ROOT, 'static'), OUT);

for (const t of tools) {
  write(`tools/${t.slug}/index.html`, toolPage(t, allTools));
  copyDir(t._dir, path.join(OUT, 'tools', t.slug), (name) => !['meta.json', 'tool.html', 'article.html'].includes(name) && !name.endsWith('.md'));
  if (t.share && t.share.code) write(`s/${t.share.code}/index.html`, shortLinkPage(t.share.code, t));
}

if (!ONLY) {
  write('index.html', homePage(allTools));
  for (const c of config.categories) write(`category/${c.id}/index.html`, categoryPage(c, allTools));
  const pagesDir = path.join(ROOT, 'src', 'pages');
  const statics = exists(pagesDir) ? fs.readdirSync(pagesDir).filter((f) => f.endsWith('.html')) : [];
  const staticSlugs = [];
  for (const f of statics) {
    const p = staticPage(path.join(pagesDir, f), allTools);
    if (p.slug === '404') write('404.html', p.html);
    else { write(`${p.slug}/index.html`, p.html); staticSlugs.push(p.slug); }
  }
  // sitemap, robots, ads.txt, search index
  const today = config.updated;
  const urls = [
    { loc: SITE + '/', lastmod: today, pr: '1.0' },
    ...config.categories.filter((c) => allTools.some((t) => t.category === c.id)).map((c) => ({ loc: `${SITE}/category/${c.id}/`, lastmod: today, pr: '0.6' })),
    ...allTools.map((t) => ({ loc: `${SITE}/tools/${t.slug}/`, lastmod: t.updated || today, pr: '0.9' })),
    ...staticSlugs.map((s) => ({ loc: `${SITE}/${s}/`, lastmod: today, pr: '0.3' })),
  ];
  write('sitemap.xml', `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${urls.map((u) => `  <url><loc>${esc(u.loc)}</loc><lastmod>${u.lastmod}</lastmod><priority>${u.pr}</priority></url>`).join('\n')}\n</urlset>\n`);
  write('robots.txt', `User-agent: *\nAllow: /\nDisallow: /s/\n\nSitemap: ${SITE}/sitemap.xml\n`);
  if (adsOn) write('ads.txt', `google.com, ${AD.client.replace(/^ca-/, '')}, DIRECT, f08c47fec0942fa0\n`);
  write('tools.json', JSON.stringify(allTools.map((t) => ({ slug: t.slug, title: t.h1, category: t.category, url: `/tools/${t.slug}/`, short: t.share && t.share.code ? `/s/${t.share.code}` : null })), null, 1));
  fs.mkdirSync(path.join(ROOT, 'share-kit'), { recursive: true });
  fs.writeFileSync(path.join(ROOT, 'share-kit', 'SHARE_KIT.md'), shareKit(allTools));
}

console.log(`built ${tools.length} tool page(s)${ONLY ? ' (--only)' : ''} into ${path.relative(process.cwd(), OUT) || OUT}${adsOn ? ' with AdSense' : ' (ads off: set adsense.client in site.config.json)'}`);
