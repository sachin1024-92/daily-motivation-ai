# Writing a KaamKit tool page

Each page is one folder: `content/tools/<slug>/`. Start by copying `content/tools/_template/` and renaming it. The build turns the folder into `/tools/<slug>/` with the header, share bar, ad slots, table of contents, FAQ, sources, related tools, structured data and a short link at `/s/<code>`.

```
content/tools/<slug>/
  meta.json      metadata (required)
  tool.html      the interactive part, inside the white tool card (required)
  tool.js        logic, runs after kit.js and charts.js (required for interactive tools)
  article.html   the explainer under the tool (required; 900-1,600 words)
  *.json etc.    any extra files are copied next to the page (fetch them with a relative URL)
```

Build and check one page while working:

```
node build.mjs --only <slug> --out /path/to/scratch/out      # builds shared assets + that page
node scripts/serve.mjs /path/to/scratch/out 8xxx &            # pick a free port
node scripts/check-page.mjs "http://localhost:8xxx/tools/<slug>/" /path/to/scratch/shot
node scripts/check-page.mjs "http://localhost:8xxx/tools/<slug>/?<prefill>" /path/to/scratch/shot-prefill --dark
```

`check-page.mjs` must report no console errors, no page errors, `overflowX: 0` on phone and desktop, the expected chart count, and `errorBoxVisible: false` for the defaults. Look at the screenshots.

## meta.json

| key | notes |
|---|---|
| `slug` | equals the folder name; kebab-case, keyword-rich |
| `priority` | integer; lower shows first on the home page |
| `kind` | calculator, generator, formatter, checker, playground, interactive-guide, directory |
| `category` | salary-tax, money, career, linkedin, learning, business |
| `title` | the `<title>`, max 60 characters, includes the primary keyword |
| `short` | short name for cards and menus (2-5 words) |
| `h1` | the page heading |
| `subtitle` | one sentence under the H1 that says what you get |
| `description` | meta description, 140-160 characters |
| `cardText` | optional shorter card blurb (under 110 characters) |
| `primary_keyword`, `keywords` | used for site search |
| `badge` | e.g. "Updated for FY 2026-27", "New Labour Code ready", "Runs in your browser" |
| `updated` | `2026-11-28` |
| `featured` | true for the six "most needed" cards on the home page |
| `faqs` | `[{q, a}]`, 5-6 items; `a` may contain simple inline HTML |
| `sources` | `[{title, url, note}]` official sources for every rule or rate the tool uses |
| `related` | slugs of other pages |
| `prefill_example` | query string a LinkedIn link can carry, e.g. `ctc=1200000&city=metro` |
| `share` | `{code, linkedin_post, comment_reply, where_to_share}`; `{{LINK}}` marks where the link goes; `code` is 2-16 chars a-z0-9- |
| `evidence` | `[{url, snippet}]` the LinkedIn/Reddit threads where people asked for this (only real URLs) |
| `scripts` | optional extra script URLs loaded before tool.js (e.g. cdnjs sql.js) |
| `reviewNote` | optional line shown beside "Last reviewed" (e.g. which rule awaits confirmation) |

## tool.html

Wrap everything in `<form id="tool-form" class="tool-grid" novalidate>` with two children: `.tool-inputs` and `.tool-results`. Use `class="tool-grid single"` for a one-column tool (formatters, playgrounds) or `wide-inputs` for equal columns.

Inputs: every control needs a short lowercase `name`; that name is the URL query key, so a link like `?ctc=1800000` opens with that value. Available controls (see `_template/tool.html`):

- `.field` > `label` + control (+ optional `.help` text, + `.echo` span when the input has `data-echo`, which shows "= ₹12,00,000 (12 lakh)")
- rupee inputs: `<div class="input-affix"><span class="prefix">₹</span><input type="number" ... data-echo></div>`
- `type="text" data-type="amount"` accepts "12 L", "1.2 cr", "50k"
- percent: `.input-affix` with `<span class="suffix">%</span>`
- choice chips: `.segmented` radio group (add `data-type="number"` for numeric values)
- `select`, `textarea`, `.check` checkbox, `range` (pair with an `<output>` you update in render)
- `.field-row` puts small fields side by side
- `<div class="error-box" id="tool-error" hidden></div>` at the top of `.tool-results`
- results: `<div id="stats"></div>`, chart holders inside `.chart-card`, optional `.chart-grid.two` for two charts side by side, tables, `.note` (warning tone) and `.callout` (info tone)
- buttons: `.btn.btn-primary`, `.btn.btn-ghost`, `.btn-sm`; `.btn-row` lays them out
- learning widgets: `.code-editor` (textarea), `.output-box`, `.pill-list` > `button.pill[aria-pressed]`, `.progress > span`
- a control that should not go into the URL gets `data-no-url`

Never put an ad, or anything that looks like an ad, inside the tool. The build places ads.

## tool.js

```js
(function () {
  'use strict';
  function compute(v) { /* pure: values in, result out; throw new Error('Plain message') on bad input */ }
  function render(res, v) { /* only DOM updates: KK.stats, KKChart.*, KK.table, textContent */ }
  KK.tool({ form: '#tool-form', compute: compute, render: render });
})();
```

`v` holds every named input: numbers for `number`/`range`/`data-type="number"`, numbers for `data-type="amount"`, booleans for checkboxes, strings otherwise. Recalculation is live on every input; the URL keeps the state.

Helpers (window.KK): `inr(n, {compact, decimals, symbol})`, `num(n, d)`, `pct(n, d)`, `words(n)`, `round(n, d)`, `clamp`, `sum`, `parseAmount`, `el(tag, props, children)`, `$`, `$$`, `stats(target, [{label, value, sub, tone:'hero'|'good'|'bad'}])`, `table(target, {columns:[{key,label,num,format}], rows, totalRow, caption})`, `copy(text)` (returns a promise), `shareUrl()`.

Charts (window.KKChart), all take a target selector/element and redraw in place:

- `line(el, {title, subtitle, x, series:[{name, values, area}], yFormat, xFormat, xLabel, height})` for change over time
- `bar(el, {title, subtitle, categories, series:[{name, values}], stacked, horizontal, yFormat, categoryLabel})` for comparing amounts (use `horizontal` for long category names, e.g. "Old regime" vs "New regime")
- `segbar(el, {title, parts:[{name, value}], format})` for one whole split into parts (salary split); preferred over a donut when parts are close in size
- `donut(el, {title, parts, format, center:{value, label}})` for a part-to-whole with 2-6 parts

Every chart gets a legend (2+ series), a hover/keyboard tooltip and a "Show as table" view automatically. Colours follow series order; never pass custom colours unless the colour means something (pass `color: 'var(--s-muted)'` for a de-emphasised series). One y axis only.

Insert user-provided text with `textContent` (KK.el `text:`), never `innerHTML`.

## article.html

The "basics" explainer. Plain semantic HTML, no `<h1>` (the build adds it): a 2-3 sentence answer first, then 5-8 `<h2>` sections (the build adds ids, a table of contents and an in-article ad before the third `<h2>`), short paragraphs, lists, a worked example inside `<div class="example">`, tables where they help (the build wraps them for phone scrolling). Link to related tools with `/tools/<slug>/`. Write original, specific, India-first content in clear English: real numbers, real rules with the year, common mistakes. No filler, no keyword stuffing, no "click the ads", no claims we cannot back with a source.
