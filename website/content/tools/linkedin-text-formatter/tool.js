// LinkedIn text formatter: Unicode styling on the selected text, a feed preview with the "see more" fold,
// and checks for length, hook, hashtags and accessibility.
(function () {
  'use strict';
  var LIMIT = 3000;              // LinkedIn post limit (characters)
  var FOLD = { mobile: 140, desktop: 210 }; // approximate characters shown before "...see more"
  var FOLD_LINES = 3;            // the feed also cuts after about three lines

  // ---- Unicode style tables (Mathematical Alphanumeric Symbols) ----
  var STYLES = {
    bold: { A: 0x1D5D4, a: 0x1D5EE, d: 0x1D7EC },       // sans-serif bold
    italic: { A: 0x1D608, a: 0x1D622 },                 // sans-serif italic
    bolditalic: { A: 0x1D63C, a: 0x1D656 },             // sans-serif bold italic
    serif: { A: 0x1D400, a: 0x1D41A, d: 0x1D7CE },      // serif bold
    mono: { A: 0x1D670, a: 0x1D68A, d: 0x1D7F6 },       // monospace
  };
  // reverse map: styled code point -> plain char
  var REVERSE = {};
  Object.keys(STYLES).forEach(function (k) {
    var s = STYLES[k];
    for (var i = 0; i < 26; i++) {
      REVERSE[s.A + i] = String.fromCharCode(65 + i);
      REVERSE[s.a + i] = String.fromCharCode(97 + i);
    }
    if (s.d) for (var j = 0; j < 10; j++) REVERSE[s.d + j] = String.fromCharCode(48 + j);
  });
  var COMBINING = /[̶̲]/g;

  function toPlain(str) {
    var out = '';
    for (var ch of str.replace(COMBINING, '')) {
      var cp = ch.codePointAt(0);
      out += REVERSE[cp] || ch;
    }
    return out;
  }
  function styleText(str, style) {
    var plain = toPlain(str);
    if (style === 'plain') return plain;
    if (style === 'underline' || style === 'strike') {
      var mark = style === 'underline' ? '̲' : '̶';
      var o = '';
      for (var c of plain) o += c === '\n' || c === ' ' ? c : c + mark;
      return o;
    }
    var s = STYLES[style];
    var r = '';
    for (var ch of plain) {
      var code = ch.charCodeAt(0);
      if (code >= 65 && code <= 90) r += String.fromCodePoint(s.A + code - 65);
      else if (code >= 97 && code <= 122) r += String.fromCodePoint(s.a + code - 97);
      else if (code >= 48 && code <= 57 && s.d) r += String.fromCodePoint(s.d + code - 48);
      else r += ch;
    }
    return r;
  }
  function bulletize(str) {
    return str.split('\n').map(function (l) {
      if (!l.trim()) return l;
      return /^\s*[•▪︎◦\-–]\s/.test(l) ? l : '• ' + l.replace(/^\s+/, '');
    }).join('\n');
  }

  // ---- counting ----
  function graphemes(str) { return Array.from(str).length; }
  function styledCount(str) {
    var n = 0;
    for (var ch of str) if (REVERSE[ch.codePointAt(0)]) n++;
    n += (str.match(COMBINING) || []).length;
    return n;
  }
  function foldIndex(text, device) {
    // cut at the character limit or after FOLD_LINES lines, whichever comes first
    var chars = Array.from(text);
    var limit = FOLD[device];
    var lines = 0, i = 0;
    for (; i < chars.length && i < limit; i++) {
      if (chars[i] === '\n') { lines++; if (lines >= FOLD_LINES) break; }
    }
    return i;
  }

  function compute(v) {
    var text = v.text || '';
    var device = v.device || 'mobile';
    var len = graphemes(text);
    var words = (toPlain(text).match(/[\p{L}\p{N}][\p{L}\p{N}'’-]*/gu) || []).length;
    var hashtags = (text.match(/(^|\s)#[\p{L}\p{N}_]+/gu) || []).length;
    var firstLine = text.split('\n')[0] || '';
    var cut = foldIndex(text, device);
    var shown = Array.from(text).slice(0, cut).join('');
    var hidden = Math.max(0, len - cut);
    var emojis = (text.match(/\p{Extended_Pictographic}/gu) || []).length;
    var styled = styledCount(text);
    return {
      text: text, device: device, len: len, words: words, hashtags: hashtags, hook: graphemes(firstLine),
      cut: cut, shown: shown, hidden: hidden, emojis: emojis, styled: styled,
      readSec: Math.max(1, Math.round(words / 238 * 60)),
      lines: text ? text.split('\n').length : 0,
    };
  }

  function render(r) {
    var p = document.getElementById('preview');
    p.textContent = '';
    if (!r.text.trim()) {
      p.appendChild(KK.el('span', { class: 'muted', text: 'Your post preview appears here.' }));
    } else if (r.hidden > 0) {
      p.appendChild(document.createTextNode(r.shown.replace(/\s+$/, '') + '…'));
      p.appendChild(KK.el('span', { class: 'muted', text: 'see more', style: { fontWeight: '600', marginLeft: '4px' } }));
    } else {
      p.appendChild(document.createTextNode(r.text));
    }
    KK.stats('#stats', [
      { label: 'Characters', value: KK.num(r.len) + ' / 3,000', sub: r.len > LIMIT ? 'Over the limit by ' + KK.num(r.len - LIMIT) : KK.num(LIMIT - r.len) + ' left', tone: r.len > LIMIT ? 'bad' : '' },
      { label: 'Words', value: KK.num(r.words), sub: 'about ' + (r.readSec < 60 ? r.readSec + ' sec' : Math.round(r.readSec / 60) + ' min') + ' to read' },
      { label: 'First line (hook)', value: KK.num(r.hook) + ' chars', sub: r.hook <= 70 ? 'Short and punchy' : 'Consider trimming' },
      { label: 'Hashtags', value: String(r.hashtags), sub: r.hashtags > 5 ? 'Most creators use 3 to 5' : 'Fine' },
    ]);
    KKChart.segbar('#chart-fold', {
      title: 'How much of your post shows before "see more"',
      subtitle: r.device === 'mobile' ? 'Phone feed, about 140 characters or 3 lines' : 'Desktop feed, about 210 characters or 3 lines',
      parts: [{ name: 'Visible in the feed', value: Math.min(r.cut, r.len) }, { name: 'Behind "see more"', value: r.hidden }],
      format: function (n) { return KK.num(n) + ' chars'; },
    });
    var checks = [];
    if (r.len > LIMIT) checks.push(['bad', 'Your post is longer than the 3,000-character limit. LinkedIn will not let you publish it.']);
    if (r.hook > (r.device === 'mobile' ? 140 : 210)) checks.push(['warn', 'Your first line runs past the fold. Readers decide to click "see more" from the first line, so make it fit.']);
    if (r.styled > 0 && r.styled / Math.max(1, r.len) > 0.3) checks.push(['warn', 'A lot of the post is styled. Screen readers read styled Unicode letters one by one or skip them, so keep bold for a few key words.']);
    if (r.hashtags > 5) checks.push(['warn', 'More than five hashtags can look spammy. Pick the three to five your audience follows.']);
    if (r.text.trim() && !checks.length) checks.push(['good', 'Looks good: within the limit, a hook that fits above the fold, and light formatting.']);
    var box = document.getElementById('checks');
    box.textContent = '';
    checks.forEach(function (c) {
      box.appendChild(KK.el('div', { class: c[0] === 'good' ? 'callout' : c[0] === 'bad' ? 'error-box' : 'note', text: c[1], style: { marginBottom: '8px' } }));
    });
  }

  var app = KK.tool({ form: '#tool-form', compute: compute, render: render, debounce: 60 });
  var ta = document.getElementById('text');

  function applyStyle(style) {
    var s = ta.selectionStart, e = ta.selectionEnd;
    if (s === e) {
      // no selection: style the word under the cursor
      var left = ta.value.slice(0, s).search(/\S+$/);
      var rightMatch = ta.value.slice(s).match(/^\S+/);
      if (left < 0 && !rightMatch) return;
      s = left < 0 ? s : left;
      e = e + (rightMatch ? rightMatch[0].length : 0);
    }
    var sel = ta.value.slice(s, e);
    var out = style === 'bullets' ? bulletize(sel) : styleText(sel, style);
    ta.focus();
    ta.setRangeText(out, s, e, 'select');
    ta.dispatchEvent(new Event('input', { bubbles: true }));
  }
  KK.$$('[data-fmt]').forEach(function (b) {
    b.addEventListener('mousedown', function (ev) { ev.preventDefault(); }); // keep the selection
    b.addEventListener('click', function () { applyStyle(b.getAttribute('data-fmt')); });
  });
  ta.addEventListener('keydown', function (ev) {
    if (!(ev.ctrlKey || ev.metaKey)) return;
    var k = ev.key.toLowerCase();
    if (k === 'b' || k === 'i') { ev.preventDefault(); applyStyle(k === 'b' ? 'bold' : 'italic'); }
  });
  document.getElementById('clear-all').addEventListener('click', function () {
    ta.value = toPlain(ta.value);
    ta.dispatchEvent(new Event('input', { bubbles: true }));
  });
  document.getElementById('copy-btn').addEventListener('click', function () {
    KK.copy(ta.value).then(function () {
      var ok = document.getElementById('copy-ok');
      ok.hidden = false;
      setTimeout(function () { ok.hidden = true; }, 2500);
    });
  });
  // exposed for tests
  window.__liFormat = { styleText: styleText, toPlain: toPlain, compute: compute };
  void app;
})();
