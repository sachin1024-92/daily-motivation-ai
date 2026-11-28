/* KaamKit core helpers: formatting, tool wiring with URL-synced inputs, stat tiles, tables, share bar, ads, theme.
 * Every tool page loads this first (deferred), then charts.js, then its own tool.js.
 * All text that comes from user input is inserted with textContent, never innerHTML.
 */
(function () {
  'use strict';
  var KK = (window.KK = window.KK || {});

  /* ---------------- formatting ---------------- */
  function fixed(x, d) {
    // 12.50 -> "12.5", 3.0 -> "3"
    return String(parseFloat(Number(x).toFixed(d)));
  }
  var cacheFmt = {};
  function nf(min, max) {
    var k = min + ':' + max;
    if (!cacheFmt[k]) cacheFmt[k] = new Intl.NumberFormat('en-IN', { minimumFractionDigits: min, maximumFractionDigits: max });
    return cacheFmt[k];
  }

  /** Indian rupees. KK.inr(1234567) -> "₹12,34,567"; {compact:true} -> "₹12.35 L"; {decimals:2}; {symbol:false} */
  KK.inr = function (n, opts) {
    opts = opts || {};
    if (n === null || n === undefined || !isFinite(n)) return '—';
    var neg = n < 0;
    var a = Math.abs(n);
    var s;
    if (opts.compact) {
      var d = opts.digits === undefined ? 2 : opts.digits;
      if (a >= 1e7) s = fixed(a / 1e7, d) + ' Cr';
      else if (a >= 1e5) s = fixed(a / 1e5, d) + ' L';
      else if (a >= 1e3) s = fixed(a / 1e3, 1) + 'K';
      else s = nf(0, 0).format(Math.round(a));
    } else {
      var dec = opts.decimals || 0;
      s = nf(dec, dec).format(a);
    }
    return (neg ? '−' : '') + (opts.symbol === false ? '' : '₹') + s;
  };
  /** Plain number with Indian grouping. KK.num(1234567.8, 1) -> "12,34,567.8" */
  KK.num = function (n, d) {
    if (n === null || n === undefined || !isFinite(n)) return '—';
    return nf(0, d || 0).format(n);
  };
  /** Percent. KK.pct(12.345) -> "12.3%" */
  KK.pct = function (n, d) {
    if (n === null || n === undefined || !isFinite(n)) return '—';
    return fixed(n, d === undefined ? 1 : d) + '%';
  };
  /** Words for an amount: 1250000 -> "12.5 lakh" */
  KK.words = function (n) {
    if (!isFinite(n)) return '';
    var a = Math.abs(n);
    if (a >= 1e7) return fixed(n / 1e7, 2) + ' crore';
    if (a >= 1e5) return fixed(n / 1e5, 2) + ' lakh';
    if (a >= 1e3) return fixed(n / 1e3, 1) + ' thousand';
    return String(Math.round(n));
  };
  KK.round = function (n, d) {
    var f = Math.pow(10, d || 0);
    return Math.round((n + (n >= 0 ? Number.EPSILON : -Number.EPSILON)) * f) / f;
  };
  KK.clamp = function (n, lo, hi) { return Math.min(hi, Math.max(lo, n)); };
  KK.sum = function (arr) { return arr.reduce(function (a, b) { return a + (Number(b) || 0); }, 0); };
  /** Parse "12,00,000", "12 L", "1.2cr", "50k" -> number. Returns NaN when empty/invalid. */
  KK.parseAmount = function (v) {
    if (typeof v === 'number') return v;
    if (v === null || v === undefined) return NaN;
    var s = String(v).trim().toLowerCase().replace(/[₹,\s]/g, '').replace(/rs\.?/, '');
    if (!s) return NaN;
    var m = s.match(/^(-?\d*\.?\d+)(cr|crore|crores|l|lac|lakh|lakhs|lpa|k|thousand)?$/);
    if (!m) return NaN;
    var x = parseFloat(m[1]);
    var u = m[2] || '';
    if (u === 'cr' || u.indexOf('crore') === 0) x *= 1e7;
    else if (u === 'l' || u === 'lac' || u.indexOf('lakh') === 0 || u === 'lpa') x *= 1e5;
    else if (u === 'k' || u === 'thousand') x *= 1e3;
    return x;
  };

  /* ---------------- DOM helpers ---------------- */
  /** KK.el('div', {class:'x', text:'hi', attrs:{...}}, [children]) */
  KK.el = function (tag, props, children) {
    var e = document.createElement(tag);
    props = props || {};
    if (props.class) e.className = props.class;
    if (props.text !== undefined) e.textContent = props.text;
    if (props.html !== undefined) e.innerHTML = props.html; // only for trusted, static markup
    if (props.attrs) for (var k in props.attrs) if (props.attrs[k] !== undefined && props.attrs[k] !== null) e.setAttribute(k, props.attrs[k]);
    if (props.style) for (var s in props.style) e.style[s] = props.style[s];
    if (props.on) for (var ev in props.on) e.addEventListener(ev, props.on[ev]);
    (children || []).forEach(function (c) { if (c !== null && c !== undefined) e.appendChild(typeof c === 'string' ? document.createTextNode(c) : c); });
    return e;
  };
  KK.$ = function (sel, root) { return (root || document).querySelector(sel); };
  KK.$$ = function (sel, root) { return Array.prototype.slice.call((root || document).querySelectorAll(sel)); };
  function resolve(t) { return typeof t === 'string' ? document.querySelector(t) : t; }

  /** Stat tiles. items: [{label, value, sub, tone:'hero'|'good'|'bad'}] */
  KK.stats = function (target, items) {
    var el = resolve(target);
    if (!el) return;
    el.classList.add('stats');
    el.textContent = '';
    items.forEach(function (it) {
      if (!it) return;
      el.appendChild(KK.el('div', { class: 'stat' + (it.tone ? ' ' + it.tone : '') }, [
        KK.el('div', { class: 'stat-label', text: it.label }),
        KK.el('div', { class: 'stat-value', text: it.value }),
        it.sub ? KK.el('div', { class: 'stat-sub', text: it.sub }) : null,
      ]));
    });
  };

  /** Table. spec: {columns:[{key,label,num:true,format:fn}], rows:[{...}], totalRow:{...}, caption} */
  KK.table = function (target, spec) {
    var el = resolve(target);
    if (!el) return;
    el.textContent = '';
    var table = KK.el('table');
    if (spec.caption) table.appendChild(KK.el('caption', { class: 'sr-only', text: spec.caption }));
    var thead = KK.el('thead');
    var hr = KK.el('tr');
    spec.columns.forEach(function (c) { hr.appendChild(KK.el('th', { class: c.num ? 'num' : '', text: c.label, attrs: { scope: 'col' } })); });
    thead.appendChild(hr);
    table.appendChild(thead);
    var tb = KK.el('tbody');
    function addRow(r, cls) {
      var tr = KK.el('tr', { class: cls || '' });
      spec.columns.forEach(function (c) {
        var v = r[c.key];
        var txt = c.format ? c.format(v, r) : (v === undefined || v === null ? '' : String(v));
        tr.appendChild(KK.el('td', { class: c.num ? 'num' : '', text: txt }));
      });
      tb.appendChild(tr);
    }
    spec.rows.forEach(function (r) { addRow(r); });
    if (spec.totalRow) addRow(spec.totalRow, 'total');
    table.appendChild(tb);
    var wrap = KK.el('div', { class: 'table-wrap' }, [table]);
    el.appendChild(wrap);
  };

  /* ---------------- tool wiring ---------------- */
  /**
   * KK.tool({
   *   form: '#tool-form',            // form element holding named inputs
   *   compute: function (v) {...},    // pure: values -> result (throw Error('message') for invalid input)
   *   render: function (result, v) {...},
   *   error: '#tool-error',           // optional element to show thrown messages
   *   debounce: 120,
   * })
   * Inputs: every element with a name attribute. Values are read as:
   *   type=number|range, or data-type="number" (select/radio) -> Number;  data-type="amount" (text) -> KK.parseAmount
   *   checkbox -> boolean;  everything else -> string.
   * The URL query string is the input state: ?ctc=1200000&city=metro opens the tool with those values,
   * and edits update the URL (only values that differ from defaults), so "Copy link" shares the exact result.
   * Inputs with data-echo show a live rupee echo ("= ₹12 L") in a sibling .echo element.
   * Returns {recalc, values, set(name, value)}.
   */
  KK.tool = function (cfg) {
    var form = resolve(cfg.form || '#tool-form');
    if (!form) throw new Error('KK.tool: form not found');
    var errEl = resolve(cfg.error || '#tool-error');
    var wait = cfg.debounce === undefined ? 120 : cfg.debounce;

    function fields() {
      return Array.prototype.filter.call(form.elements, function (e) {
        return e.name && !e.disabled && e.type !== 'button' && e.type !== 'submit' && e.type !== 'reset' && !e.hasAttribute('data-no-url');
      });
    }
    function rawValue(e) {
      if (e.type === 'checkbox') return e.checked ? '1' : '0';
      return e.value;
    }
    // defaults = initial HTML values
    var defaults = {};
    fields().forEach(function (e) {
      if (e.type === 'radio') { if (e.defaultChecked) defaults[e.name] = e.value; return; }
      if (e.type === 'checkbox') { defaults[e.name] = e.defaultChecked ? '1' : '0'; return; }
      if (e.tagName === 'SELECT') {
        var opt = Array.prototype.find.call(e.options, function (o) { return o.defaultSelected; }) || e.options[0];
        defaults[e.name] = opt ? opt.value : '';
        return;
      }
      defaults[e.name] = e.defaultValue;
    });

    // prefill from URL
    var params = new URLSearchParams(location.search);
    var prefilled = [];
    fields().forEach(function (e) {
      if (!params.has(e.name)) return;
      var val = params.get(e.name);
      if (val.length > 5000) val = val.slice(0, 5000);
      if (e.type === 'checkbox') e.checked = val === '1' || val === 'true' || val === 'yes';
      else if (e.type === 'radio') { if (e.value === val) e.checked = true; else return; }
      else if (e.tagName === 'SELECT') { if (Array.prototype.some.call(e.options, function (o) { return o.value === val; })) e.value = val; else return; }
      else e.value = val;
      if (prefilled.indexOf(e.name) < 0) prefilled.push(e.name);
    });
    if (prefilled.length) showPrefillNote();

    function read() {
      var v = {};
      fields().forEach(function (e) {
        var t = e.getAttribute('data-type');
        if (e.type === 'radio') {
          if (e.checked) v[e.name] = t === 'number' ? Number(e.value) : e.value;
          else if (!(e.name in v)) v[e.name] = undefined;
          return;
        }
        if (e.type === 'checkbox') { v[e.name] = e.checked; return; }
        if (e.type === 'number' || e.type === 'range' || t === 'number') {
          var n = parseFloat(String(e.value).replace(/,/g, ''));
          v[e.name] = isFinite(n) ? n : NaN;
          return;
        }
        if (t === 'amount') { v[e.name] = KK.parseAmount(e.value); return; }
        v[e.name] = e.value;
      });
      return v;
    }
    function syncUrl() {
      var p = new URLSearchParams();
      fields().forEach(function (e) {
        if (e.type === 'radio' && !e.checked) return;
        var raw = rawValue(e);
        if (raw !== defaults[e.name] && raw !== '' && String(raw).length <= 600) p.set(e.name, raw);
      });
      var qs = p.toString();
      var url = location.pathname + (qs ? '?' + qs : '') + location.hash;
      try { history.replaceState(null, '', url); } catch (err) { /* sandboxed */ }
    }
    function echo() {
      KK.$$('[data-echo]', form).forEach(function (e) {
        var out = e.closest('.field') && e.closest('.field').querySelector('.echo');
        if (!out) return;
        var n = e.getAttribute('data-type') === 'amount' ? KK.parseAmount(e.value) : parseFloat(e.value);
        out.textContent = isFinite(n) && n !== 0 ? '= ' + KK.inr(n) + (Math.abs(n) >= 1e5 ? ' (' + KK.words(n) + ')' : '') : '';
      });
    }
    var last = null;
    function recalc() {
      echo();
      var v = read();
      try {
        var r = cfg.compute(v);
        if (errEl) { errEl.hidden = true; errEl.textContent = ''; }
        cfg.render(r, v);
        last = r;
      } catch (err) {
        if (errEl) { errEl.textContent = err && err.message ? err.message : 'Please check the inputs.'; errEl.hidden = false; }
        else if (window.console) console.warn(err);
      }
      return last;
    }
    var timer = null;
    var userTouched = false;
    function onInput() {
      userTouched = true;
      clearTimeout(timer);
      timer = setTimeout(function () { recalc(); syncUrl(); }, wait);
    }
    form.addEventListener('input', onInput);
    form.addEventListener('change', onInput);
    form.addEventListener('submit', function (e) { e.preventDefault(); recalc(); syncUrl(); });
    form.addEventListener('reset', function () {
      setTimeout(function () { recalc(); syncUrl(); }, 0);
    });
    recalc();
    return {
      recalc: recalc,
      values: read,
      touched: function () { return userTouched; },
      set: function (name, value) {
        var e = form.elements[name];
        if (!e) return;
        if (e.type === 'checkbox') e.checked = !!value; else e.value = value;
        onInput();
      },
    };
  };

  function showPrefillNote() {
    var note = document.getElementById('prefill-note');
    if (!note) return;
    note.hidden = false;
    var btn = note.querySelector('button');
    if (btn) btn.addEventListener('click', function () { note.hidden = true; });
  }

  /* ---------------- share bar ---------------- */
  function shareUrl(extra) {
    var u = new URL(location.href);
    ['utm_source', 'utm_medium', 'utm_campaign', 'utm_content', 'fbclid', 'gclid', 'li_fat_id'].forEach(function (k) { u.searchParams.delete(k); });
    if (extra) for (var k in extra) u.searchParams.set(k, extra[k]);
    return u.toString();
  }
  KK.shareUrl = shareUrl;
  function copyText(text) {
    if (navigator.clipboard && window.isSecureContext) return navigator.clipboard.writeText(text);
    return new Promise(function (resolveP, rejectP) {
      var ta = document.createElement('textarea');
      ta.value = text; ta.style.position = 'fixed'; ta.style.opacity = '0';
      document.body.appendChild(ta); ta.select();
      try { document.execCommand('copy') ? resolveP() : rejectP(); } catch (e) { rejectP(e); }
      document.body.removeChild(ta);
    });
  }
  KK.copy = copyText;
  function initShare() {
    KK.$$('[data-share]').forEach(function (b) {
      b.addEventListener('click', function (ev) {
        var kind = b.getAttribute('data-share');
        var title = document.title;
        if (kind === 'copy') {
          ev.preventDefault();
          copyText(shareUrl({ utm_source: 'share', utm_medium: 'copy' })).then(function () {
            var c = b.parentNode.querySelector('.copied');
            if (c) { c.hidden = false; setTimeout(function () { c.hidden = true; }, 2200); }
          });
          return;
        }
        var url;
        if (kind === 'linkedin') url = 'https://www.linkedin.com/sharing/share-offsite/?url=' + encodeURIComponent(shareUrl({ utm_source: 'linkedin', utm_medium: 'share' }));
        else if (kind === 'whatsapp') url = 'https://wa.me/?text=' + encodeURIComponent(title + ' ' + shareUrl({ utm_source: 'whatsapp', utm_medium: 'share' }));
        else if (kind === 'x') url = 'https://twitter.com/intent/tweet?text=' + encodeURIComponent(title) + '&url=' + encodeURIComponent(shareUrl({ utm_source: 'x', utm_medium: 'share' }));
        else if (kind === 'native' && navigator.share) { ev.preventDefault(); navigator.share({ title: title, url: shareUrl({ utm_source: 'share', utm_medium: 'native' }) }).catch(function () {}); return; }
        if (url) { ev.preventDefault(); window.open(url, '_blank', 'noopener,noreferrer,width=620,height=640'); }
      });
    });
    var nat = KK.$('[data-share="native"]');
    if (nat && !navigator.share) nat.hidden = true;
  }

  /* ---------------- theme & nav ---------------- */
  function initTheme() {
    var btn = KK.$('.theme-toggle');
    if (!btn) return;
    btn.addEventListener('click', function () {
      var root = document.documentElement;
      var cur = root.getAttribute('data-theme');
      var dark = cur ? cur === 'dark' : window.matchMedia('(prefers-color-scheme: dark)').matches;
      var next = dark ? 'light' : 'dark';
      root.setAttribute('data-theme', next);
      try { localStorage.setItem('kk-theme', next); } catch (e) { /* storage blocked */ }
    });
  }
  function initNav() {
    var t = KK.$('.menu-toggle');
    var nav = KK.$('.nav');
    if (!t || !nav) return;
    t.addEventListener('click', function () {
      var open = nav.classList.toggle('open');
      t.setAttribute('aria-expanded', open ? 'true' : 'false');
    });
  }

  /* ---------------- ads ---------------- */
  function initAds() {
    var units = KK.$$('ins.adsbygoogle');
    if (!units.length) return;
    units.forEach(function (u) {
      if (u.getAttribute('data-adsbygoogle-status')) return;
      // skip hidden units (e.g. sidebar on mobile) so no empty requests are made
      if (u.offsetParent === null) return;
      try { (window.adsbygoogle = window.adsbygoogle || []).push({}); } catch (e) { /* blocked */ }
    });
  }

  /* ---------------- home search ---------------- */
  function initSearch() {
    var input = KK.$('#tool-search');
    if (!input) return;
    var cards = KK.$$('[data-search]');
    var empty = KK.$('#search-empty');
    var sections = KK.$$('[data-section]');
    input.addEventListener('input', function () {
      var q = input.value.trim().toLowerCase();
      var shown = 0;
      cards.forEach(function (c) {
        var hit = !q || c.getAttribute('data-search').indexOf(q) >= 0;
        c.hidden = !hit;
        if (hit) shown++;
      });
      sections.forEach(function (s) {
        var any = KK.$$('[data-search]', s).some(function (c) { return !c.hidden; });
        s.hidden = !any;
      });
      if (empty) empty.hidden = shown > 0;
    });
  }

  function ready(fn) { if (document.readyState !== 'loading') fn(); else document.addEventListener('DOMContentLoaded', fn); }
  ready(function () {
    initTheme();
    initNav();
    initShare();
    initSearch();
    initAds();
  });
})();
