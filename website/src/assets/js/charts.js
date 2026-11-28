/* KaamKit charts: small, dependency-free SVG charts that follow one visual system.
 *
 *   KKChart.line(el, {title, subtitle, x:[labels], series:[{name, values:[...], area:true}], yFormat, xFormat, height})
 *   KKChart.bar(el, {title, subtitle, categories:[...], series:[{name, values:[...]}], stacked, horizontal, yFormat, height})
 *   KKChart.segbar(el, {title, subtitle, parts:[{name, value}], format})          // one whole split into parts (preferred over donut)
 *   KKChart.donut(el, {title, subtitle, parts:[{name, value}], format, center:{value, label}})
 *
 * Rules baked in: fixed series colour order (--s1..--s8), thin marks (bars <= 24px, 2px lines), 4px rounded data ends,
 * 2px surface gaps, hairline solid grid, legend for 2+ series, hover/focus tooltip, a "Show as table" view on every chart,
 * one y axis only. Colours come from CSS variables so light/dark switch without re-rendering.
 * Re-call the same function on the same element to update it; charts re-layout on resize.
 */
(function () {
  'use strict';
  var NS = 'http://www.w3.org/2000/svg';
  var KKChart = (window.KKChart = window.KKChart || {});
  var FONT = '12px system-ui, -apple-system, "Segoe UI", Roboto, sans-serif';

  function seriesColor(i) { return 'var(--s' + (Math.min(i, 7) + 1) + ')'; }
  function svgEl(tag, attrs, style) {
    var e = document.createElementNS(NS, tag);
    if (attrs) for (var k in attrs) e.setAttribute(k, attrs[k]);
    if (style) for (var s in style) e.style[s] = style[s];
    return e;
  }
  function h(tag, cls, text) {
    var e = document.createElement(tag);
    if (cls) e.className = cls;
    if (text !== undefined) e.textContent = text;
    return e;
  }
  var measureCtx = null;
  function textW(t, font) {
    if (!measureCtx) measureCtx = document.createElement('canvas').getContext('2d');
    measureCtx.font = font || FONT;
    return measureCtx.measureText(String(t)).width;
  }
  function defaultFmt(v) {
    if (window.KK && KK.num) return Math.abs(v) >= 1e5 ? KK.inr(v, { compact: true, symbol: false }) : KK.num(v, 2);
    return String(v);
  }
  function niceStep(range, count) {
    var raw = range / Math.max(1, count);
    var mag = Math.pow(10, Math.floor(Math.log10(raw)));
    var norm = raw / mag;
    var step = norm <= 1 ? 1 : norm <= 2 ? 2 : norm <= 2.5 ? 2.5 : norm <= 5 ? 5 : 10;
    return step * mag;
  }
  function niceTicks(min, max, count) {
    if (!isFinite(min) || !isFinite(max)) { min = 0; max = 1; }
    if (max === min) { if (max === 0) max = 1; else if (max > 0) min = 0; else max = 0; }
    var step = niceStep(max - min, count || 4);
    var lo = Math.floor(min / step + 1e-9) * step;
    var hi = Math.ceil(max / step - 1e-9) * step;
    var out = [];
    for (var v = lo; v <= hi + step / 2; v += step) out.push(Math.abs(v) < step / 1e6 ? 0 : +v.toPrecision(12));
    return out;
  }

  /* Rect with only the data end rounded. end: 'top' | 'bottom' | 'right' | 'left' | 'all' | 'none' */
  function barPath(x, y, w, hgt, end, r) {
    r = Math.max(0, Math.min(r, w / 2, hgt / 2));
    if (w <= 0 || hgt <= 0) return '';
    if (end === 'none' || r === 0) return 'M' + x + ',' + y + 'h' + w + 'v' + hgt + 'h' + -w + 'Z';
    var x2 = x + w, y2 = y + hgt;
    if (end === 'top') return 'M' + x + ',' + y2 + 'V' + (y + r) + 'Q' + x + ',' + y + ' ' + (x + r) + ',' + y + 'H' + (x2 - r) + 'Q' + x2 + ',' + y + ' ' + x2 + ',' + (y + r) + 'V' + y2 + 'Z';
    if (end === 'bottom') return 'M' + x + ',' + y + 'V' + (y2 - r) + 'Q' + x + ',' + y2 + ' ' + (x + r) + ',' + y2 + 'H' + (x2 - r) + 'Q' + x2 + ',' + y2 + ' ' + x2 + ',' + (y2 - r) + 'V' + y + 'Z';
    if (end === 'right') return 'M' + x + ',' + y + 'H' + (x2 - r) + 'Q' + x2 + ',' + y + ' ' + x2 + ',' + (y + r) + 'V' + (y2 - r) + 'Q' + x2 + ',' + y2 + ' ' + (x2 - r) + ',' + y2 + 'H' + x + 'Z';
    if (end === 'left') return 'M' + x2 + ',' + y + 'H' + (x + r) + 'Q' + x + ',' + y + ' ' + x + ',' + (y + r) + 'V' + (y2 - r) + 'Q' + x + ',' + y2 + ' ' + (x + r) + ',' + y2 + 'H' + x2 + 'Z';
    // all corners
    return 'M' + (x + r) + ',' + y + 'H' + (x2 - r) + 'Q' + x2 + ',' + y + ' ' + x2 + ',' + (y + r) + 'V' + (y2 - r) + 'Q' + x2 + ',' + y2 + ' ' + (x2 - r) + ',' + y2 + 'H' + (x + r) + 'Q' + x + ',' + y2 + ' ' + x + ',' + (y2 - r) + 'V' + (y + r) + 'Q' + x + ',' + y + ' ' + (x + r) + ',' + y + 'Z';
  }

  /* ---------- shell: title, legend, plot, tooltip, table ---------- */
  function shell(el, opts, legendItems, legendKind) {
    el.textContent = '';
    var fig = h('figure', 'kk-chart');
    if (opts.title || opts.subtitle) {
      var head = h('div', 'kk-chart-head');
      if (opts.title) head.appendChild(h('figcaption', 'kk-chart-title', opts.title));
      if (opts.subtitle) head.appendChild(h('div', 'kk-chart-sub', opts.subtitle));
      fig.appendChild(head);
    }
    if (legendItems && legendItems.length) {
      var ul = h('ul', 'kk-legend');
      legendItems.forEach(function (it) {
        var li = h('li');
        var key = h('span', 'kk-key' + (legendKind === 'line' ? ' line' : ''));
        key.style.background = it.color;
        li.appendChild(key);
        li.appendChild(document.createTextNode(it.name));
        if (it.value !== undefined) { li.appendChild(document.createTextNode(' ')); li.appendChild(h('span', 'lv', it.value)); }
        ul.appendChild(li);
      });
      fig.appendChild(ul);
    }
    var plot = h('div', 'kk-plot');
    var tip = h('div', 'kk-tip');
    tip.hidden = true;
    tip.setAttribute('role', 'status');
    plot.appendChild(tip);
    fig.appendChild(plot);
    el.appendChild(fig);
    return { fig: fig, plot: plot, tip: tip };
  }
  function addTable(fig, columns, rows) {
    var det = h('details', 'kk-table');
    det.appendChild(h('summary', '', 'Show as table'));
    var wrap = h('div', 'table-wrap');
    var t = h('table');
    var thead = h('thead');
    var tr = h('tr');
    columns.forEach(function (c, i) { var th = h('th', i ? 'num' : '', c); th.setAttribute('scope', 'col'); tr.appendChild(th); });
    thead.appendChild(tr);
    t.appendChild(thead);
    var tb = h('tbody');
    rows.forEach(function (r) {
      var row = h('tr');
      r.forEach(function (c, i) { row.appendChild(h('td', i ? 'num' : '', c)); });
      tb.appendChild(row);
    });
    t.appendChild(tb);
    wrap.appendChild(t);
    det.appendChild(wrap);
    fig.appendChild(det);
  }
  function showTip(s, x, y, head, rows) {
    var tip = s.tip;
    tip.textContent = '';
    if (head) tip.appendChild(h('div', 'tt-head', head));
    rows.forEach(function (r) {
      var row = h('div', 'tt-row');
      if (r.color) {
        var k = h('span', 'kk-key' + (r.line ? ' line' : ''));
        k.style.background = r.color;
        row.appendChild(k);
      }
      row.appendChild(h('strong', '', r.value));
      if (r.name) row.appendChild(h('span', 'n', r.name));
      tip.appendChild(row);
    });
    tip.hidden = false;
    var pw = s.plot.clientWidth, tw = tip.offsetWidth, th = tip.offsetHeight;
    var left = x + 14;
    if (left + tw > pw) left = x - tw - 14;
    if (left < 0) left = Math.max(0, Math.min(pw - tw, x - tw / 2));
    var top = y - th - 10;
    if (top < 0) top = y + 14;
    tip.style.left = left + 'px';
    tip.style.top = top + 'px';
  }
  function hideTip(s) { s.tip.hidden = true; }

  /* re-render on width change */
  function remember(el, type, opts) {
    el._kk = { type: type, opts: opts, w: el.clientWidth };
    if (el._kkRO || typeof ResizeObserver === 'undefined') return;
    var pending = null;
    el._kkRO = new ResizeObserver(function () {
      if (!el._kk) return;
      var w = el.clientWidth;
      if (Math.abs(w - el._kk.w) < 2) return;
      cancelAnimationFrame(pending);
      pending = requestAnimationFrame(function () { KKChart[el._kk.type](el, el._kk.opts); });
    });
    el._kkRO.observe(el);
  }
  function target(el) { return typeof el === 'string' ? document.querySelector(el) : el; }

  /* ================= LINE / AREA ================= */
  KKChart.line = function (elArg, opts) {
    var el = target(elArg);
    if (!el) return;
    var series = (opts.series || []).filter(function (s) { return s && s.values; });
    var x = opts.x || (series[0] ? series[0].values.map(function (_, i) { return i; }) : []);
    var yFmt = opts.yFormat || defaultFmt;
    var xFmt = opts.xFormat || function (v) { return String(v); };
    var legend = series.length > 1 ? series.map(function (s, i) { return { name: s.name, color: seriesColor(i) }; }) : null;
    var s = shell(el, opts, legend, 'line');
    var W = Math.max(260, el.clientWidth || 600);
    var H = opts.height || (W < 480 ? 220 : 260);
    var all = [];
    series.forEach(function (se) { se.values.forEach(function (v) { if (isFinite(v)) all.push(v); }); });
    var yMin = opts.yMin !== undefined ? opts.yMin : Math.min(0, Math.min.apply(null, all.length ? all : [0]));
    var yMax = Math.max.apply(null, all.length ? all : [1]);
    var ticks = niceTicks(yMin, yMax, H < 240 ? 3 : 4);
    var t0 = ticks[0], t1 = ticks[ticks.length - 1];
    var tickW = Math.max.apply(null, ticks.map(function (t) { return textW(yFmt(t)); }));
    var endLabels = opts.endLabels !== false && series.length <= 4;
    var endW = 0;
    if (endLabels) series.forEach(function (se) { var lv = se.values[se.values.length - 1]; endW = Math.max(endW, textW(yFmt(lv), '600 12px system-ui')); });
    endW = Math.min(endW, W * 0.28);
    var pad = { l: tickW + 12, r: (endLabels ? endW + 12 : 10), t: 10, b: 28 };
    var pw = W - pad.l - pad.r, ph = H - pad.t - pad.b;
    var n = x.length;
    function X(i) { return pad.l + (n <= 1 ? pw / 2 : (i * pw) / (n - 1)); }
    function Y(v) { return pad.t + ph - ((v - t0) / (t1 - t0 || 1)) * ph; }
    var svg = svgEl('svg', { viewBox: '0 0 ' + W + ' ' + H, width: W, height: H, role: 'img', 'aria-label': (opts.title || 'Line chart') });
    // grid + y ticks
    ticks.forEach(function (t) {
      var y = Math.round(Y(t)) + 0.5;
      svg.appendChild(svgEl('line', { x1: pad.l, x2: W - pad.r, y1: y, y2: y, 'stroke-width': 1 }, { stroke: t === 0 ? 'var(--c-axis)' : 'var(--c-grid)' }));
      var tx = svgEl('text', { x: pad.l - 8, y: y + 4, 'text-anchor': 'end', 'font-size': 12 }, { fill: 'var(--c-ink-2)', fontVariantNumeric: 'tabular-nums' });
      tx.textContent = yFmt(t);
      svg.appendChild(tx);
    });
    // x ticks
    var maxLabels = Math.max(2, Math.floor(pw / 70));
    var step = Math.max(1, Math.ceil(n / maxLabels));
    for (var i = 0; i < n; i += step) {
      var lx = svgEl('text', { x: X(i), y: H - 8, 'text-anchor': n === 1 ? 'middle' : i === 0 ? 'start' : 'middle', 'font-size': 12 }, { fill: 'var(--c-ink-2)' });
      lx.textContent = xFmt(x[i], i);
      svg.appendChild(lx);
    }
    if ((n - 1) % step !== 0 && n > 1) {
      var lastX = svgEl('text', { x: X(n - 1), y: H - 8, 'text-anchor': 'end', 'font-size': 12 }, { fill: 'var(--c-ink-2)' });
      lastX.textContent = xFmt(x[n - 1], n - 1);
      // avoid overlap with previous label
      var prevI = Math.floor((n - 1) / step) * step;
      if (X(n - 1) - X(prevI) > 60) svg.appendChild(lastX);
    }
    // series
    series.forEach(function (se, si) {
      var pts = [];
      se.values.forEach(function (v, i) { if (isFinite(v)) pts.push([X(i), Y(v)]); });
      if (!pts.length) return;
      var d = pts.map(function (p, i) { return (i ? 'L' : 'M') + p[0].toFixed(1) + ',' + p[1].toFixed(1); }).join('');
      if (se.area || opts.area) {
        var base = Y(Math.max(t0, Math.min(0, t1)));
        var ad = d + 'L' + pts[pts.length - 1][0].toFixed(1) + ',' + base + 'L' + pts[0][0].toFixed(1) + ',' + base + 'Z';
        svg.appendChild(svgEl('path', { d: ad }, { fill: seriesColor(si), opacity: series.length > 1 ? 0.08 : 0.1 }));
      }
      svg.appendChild(svgEl('path', { d: d, fill: 'none', 'stroke-width': 2, 'stroke-linejoin': 'round', 'stroke-linecap': 'round' }, { stroke: seriesColor(si) }));
      var lp = pts[pts.length - 1];
      svg.appendChild(svgEl('circle', { cx: lp[0], cy: lp[1], r: 4, 'stroke-width': 2 }, { fill: seriesColor(si), stroke: 'var(--c-surface)' }));
    });
    // end labels (skip when they would collide)
    if (endLabels && series.length) {
      var labs = series.map(function (se, si) {
        var vi = se.values.length - 1;
        return { y: Y(se.values[vi]), text: yFmt(se.values[vi]), si: si };
      }).sort(function (a, b) { return a.y - b.y; });
      var collide = labs.some(function (l, i) { return i && l.y - labs[i - 1].y < 14; });
      if (!collide) labs.forEach(function (l) {
        var t = svgEl('text', { x: X(n - 1) + 9, y: l.y + 4, 'font-size': 12, 'font-weight': 600 }, { fill: 'var(--c-ink)', fontVariantNumeric: 'tabular-nums' });
        t.textContent = l.text;
        svg.appendChild(t);
      });
    }
    // crosshair layer
    var cross = svgEl('line', { y1: pad.t, y2: pad.t + ph, 'stroke-width': 1, visibility: 'hidden' }, { stroke: 'var(--c-axis)' });
    svg.appendChild(cross);
    var dots = series.map(function (se, si) {
      var c = svgEl('circle', { r: 4, 'stroke-width': 2, visibility: 'hidden' }, { fill: seriesColor(si), stroke: 'var(--c-surface)' });
      svg.appendChild(c);
      return c;
    });
    var hit = svgEl('rect', { x: pad.l - 6, y: 0, width: pw + 12, height: H, fill: 'transparent', tabindex: 0, class: 'kk-hit', 'aria-label': 'Chart data. Use arrow keys to read values.' });
    svg.appendChild(hit);
    var cur = -1;
    function showAt(i) {
      if (i < 0 || i >= n) return;
      cur = i;
      var cx = X(i);
      cross.setAttribute('x1', cx); cross.setAttribute('x2', cx); cross.setAttribute('visibility', 'visible');
      var rows = [];
      series.forEach(function (se, si) {
        var v = se.values[i];
        if (!isFinite(v)) { dots[si].setAttribute('visibility', 'hidden'); return; }
        dots[si].setAttribute('cx', cx); dots[si].setAttribute('cy', Y(v)); dots[si].setAttribute('visibility', 'visible');
        rows.push({ color: seriesColor(si), line: true, value: yFmt(v), name: se.name });
      });
      var scale = s.plot.clientWidth / W;
      var topY = Math.min.apply(null, series.map(function (se) { return isFinite(se.values[i]) ? Y(se.values[i]) : H; }));
      showTip(s, cx * scale, topY * scale, (opts.xLabel ? opts.xLabel + ' ' : '') + xFmt(x[i], i), rows);
    }
    function clear() { cur = -1; cross.setAttribute('visibility', 'hidden'); dots.forEach(function (d) { d.setAttribute('visibility', 'hidden'); }); hideTip(s); }
    function fromEvent(ev) {
      var r = svg.getBoundingClientRect();
      var px = ((ev.clientX - r.left) / r.width) * W;
      return Math.round(((px - pad.l) / (pw || 1)) * (n - 1));
    }
    hit.addEventListener('pointermove', function (ev) { showAt(Math.max(0, Math.min(n - 1, fromEvent(ev)))); });
    hit.addEventListener('pointerdown', function (ev) { showAt(Math.max(0, Math.min(n - 1, fromEvent(ev)))); });
    hit.addEventListener('pointerleave', clear);
    hit.addEventListener('blur', clear);
    hit.addEventListener('focus', function () { showAt(cur < 0 ? n - 1 : cur); });
    hit.addEventListener('keydown', function (ev) {
      if (ev.key === 'ArrowRight') { ev.preventDefault(); showAt(Math.min(n - 1, (cur < 0 ? -1 : cur) + 1)); }
      else if (ev.key === 'ArrowLeft') { ev.preventDefault(); showAt(Math.max(0, (cur < 0 ? n : cur) - 1)); }
      else if (ev.key === 'Escape') clear();
    });
    s.plot.insertBefore(svg, s.tip);
    addTable(s.fig, [opts.xLabel || ''].concat(series.map(function (se) { return se.name; })), x.map(function (xv, i) {
      return [xFmt(xv, i)].concat(series.map(function (se) { return isFinite(se.values[i]) ? yFmt(se.values[i]) : '—'; }));
    }));
    remember(el, 'line', opts);
  };

  /* ================= BAR (vertical or horizontal; grouped or stacked) ================= */
  KKChart.bar = function (elArg, opts) {
    var el = target(elArg);
    if (!el) return;
    var cats = opts.categories || [];
    var series = (opts.series || []).filter(Boolean);
    var yFmt = opts.yFormat || defaultFmt;
    var stacked = !!opts.stacked && series.length > 1;
    var horiz = !!opts.horizontal;
    var legend = series.length > 1 ? series.map(function (se, i) { return { name: se.name, color: se.color || seriesColor(i) }; }) : null;
    var s = shell(el, opts, legend, 'bar');
    var W = Math.max(260, el.clientWidth || 600);
    var nC = cats.length, nS = series.length;
    // value extent
    var lo = 0, hi = 0;
    cats.forEach(function (_, ci) {
      if (stacked) {
        var pos = 0, neg = 0;
        series.forEach(function (se) { var v = +se.values[ci] || 0; if (v >= 0) pos += v; else neg += v; });
        hi = Math.max(hi, pos); lo = Math.min(lo, neg);
      } else series.forEach(function (se) { var v = +se.values[ci] || 0; hi = Math.max(hi, v); lo = Math.min(lo, v); });
    });
    var ticks = niceTicks(lo, hi, 4);
    var t0 = ticks[0], t1 = ticks[ticks.length - 1];
    var bw = opts.barWidth || 24;
    var gap = 2;
    var groupW = stacked ? bw : nS * bw + (nS - 1) * gap;
    var singleLabels = nS === 1 && opts.valueLabels !== false;
    var svg, H, i, ci;
    var hitRects = [];

    if (!horiz) {
      H = opts.height || (W < 480 ? 230 : 260);
      var tickW = Math.max.apply(null, ticks.map(function (t) { return textW(yFmt(t)); }));
      var pad = { l: tickW + 12, r: 10, t: singleLabels ? 22 : 10, b: 30 };
      var pw = W - pad.l - pad.r, ph = H - pad.t - pad.b;
      var band = pw / Math.max(1, nC);
      var bwEff = bw;
      if (groupW > band * 0.8) { bwEff = Math.max(4, (band * 0.8 - (stacked ? 0 : (nS - 1) * gap)) / (stacked ? 1 : nS)); }
      var gW = stacked ? bwEff : nS * bwEff + (nS - 1) * gap;
      var Y = function (v) { return pad.t + ph - ((v - t0) / (t1 - t0 || 1)) * ph; };
      svg = svgEl('svg', { viewBox: '0 0 ' + W + ' ' + H, width: W, height: H, role: 'img', 'aria-label': opts.title || 'Bar chart' });
      ticks.forEach(function (t) {
        var y = Math.round(Y(t)) + 0.5;
        svg.appendChild(svgEl('line', { x1: pad.l, x2: W - pad.r, y1: y, y2: y, 'stroke-width': 1 }, { stroke: t === 0 ? 'var(--c-axis)' : 'var(--c-grid)' }));
        var tx = svgEl('text', { x: pad.l - 8, y: y + 4, 'text-anchor': 'end', 'font-size': 12 }, { fill: 'var(--c-ink-2)', fontVariantNumeric: 'tabular-nums' });
        tx.textContent = yFmt(t);
        svg.appendChild(tx);
      });
      // category labels, thinned to fit
      var maxCatW = Math.max.apply(null, cats.map(function (c) { return textW(c); }).concat([1]));
      var every = Math.max(1, Math.ceil((maxCatW + 10) / band));
      cats.forEach(function (c, ci2) {
        if (ci2 % every !== 0) return;
        var t = svgEl('text', { x: pad.l + band * ci2 + band / 2, y: H - 9, 'text-anchor': 'middle', 'font-size': 12 }, { fill: 'var(--c-ink-2)' });
        t.textContent = c;
        svg.appendChild(t);
      });
      var y0 = Y(0);
      for (ci = 0; ci < nC; ci++) {
        var gx = pad.l + band * ci + (band - gW) / 2;
        var accPos = 0, accNeg = 0;
        var topMost = null;
        if (stacked) {
          // find last non-zero positive segment for rounding
          var lastPos = -1, lastNeg = -1;
          series.forEach(function (se, si) { var v = +se.values[ci] || 0; if (v > 0) lastPos = si; if (v < 0) lastNeg = si; });
        }
        for (i = 0; i < nS; i++) {
          var v = +series[i].values[ci] || 0;
          if (v === 0) continue;
          var x0, ya, yb, end;
          if (stacked) {
            x0 = gx;
            if (v > 0) { ya = Y(accPos + v); yb = Y(accPos); accPos += v; end = i === lastPos ? 'top' : 'none'; }
            else { ya = Y(accNeg); yb = Y(accNeg + v); accNeg += v; end = i === lastNeg ? 'bottom' : 'none'; }
            // 2px surface gap between stacked segments
            if (v > 0 && accPos - v > 0) yb -= gap;
            if (v < 0 && accNeg - v < 0) ya += gap;
          } else {
            x0 = gx + i * (bwEff + gap);
            if (v > 0) { ya = Y(v); yb = y0; end = 'top'; } else { ya = y0; yb = Y(v); end = 'bottom'; }
          }
          var hh = Math.max(0, yb - ya);
          var p = svgEl('path', { d: barPath(x0, ya, bwEff, hh, end, 4) }, { fill: series[i].color || seriesColor(i) });
          svg.appendChild(p);
          if (topMost === null || ya < topMost) topMost = ya;
          if (singleLabels && !stacked) {
            var lbl = yFmt(v);
            if (textW(lbl) <= band + 4) {
              var lt = svgEl('text', { x: x0 + bwEff / 2, y: v >= 0 ? ya - 6 : yb + 14, 'text-anchor': 'middle', 'font-size': 12, 'font-weight': 600 }, { fill: 'var(--c-ink)', fontVariantNumeric: 'tabular-nums' });
              lt.textContent = lbl;
              svg.appendChild(lt);
            }
          }
        }
        hitRects.push({ ci: ci, x: pad.l + band * ci, y: pad.t, w: band, h: ph, cx: gx + gW / 2, cy: topMost === null ? y0 : topMost });
      }
    } else {
      // horizontal bars: categories down the side
      var labW = Math.min(W * 0.38, Math.max.apply(null, cats.map(function (c) { return textW(c); }).concat([20])));
      var rowH = Math.max(stacked ? bw + 14 : groupW + 14, 30);
      H = opts.height || (rowH * nC + 34);
      var maxValW = Math.max.apply(null, ticks.map(function (t) { return textW(yFmt(t)); }));
      var padH = { l: labW + 12, r: singleLabels ? Math.max(maxValW, 40) + 12 : 14, t: 6, b: 26 };
      var pwH = W - padH.l - padH.r, phH = H - padH.t - padH.b;
      var bandH = phH / Math.max(1, nC);
      var X = function (v) { return padH.l + ((v - t0) / (t1 - t0 || 1)) * pwH; };
      svg = svgEl('svg', { viewBox: '0 0 ' + W + ' ' + H, width: W, height: H, role: 'img', 'aria-label': opts.title || 'Bar chart' });
      ticks.forEach(function (t) {
        var x = Math.round(X(t)) + 0.5;
        svg.appendChild(svgEl('line', { y1: padH.t, y2: H - padH.b, x1: x, x2: x, 'stroke-width': 1 }, { stroke: t === 0 ? 'var(--c-axis)' : 'var(--c-grid)' }));
      });
      // tick labels, thinned to fit
      var tickEvery = Math.max(1, Math.ceil((maxValW + 14) / (pwH / Math.max(1, ticks.length - 1))));
      ticks.forEach(function (t, ti) {
        if (ti % tickEvery !== 0 && ti !== ticks.length - 1) return;
        var tx = svgEl('text', { x: X(t), y: H - 8, 'text-anchor': ti === 0 ? 'start' : ti === ticks.length - 1 ? 'end' : 'middle', 'font-size': 12 }, { fill: 'var(--c-ink-2)', fontVariantNumeric: 'tabular-nums' });
        tx.textContent = yFmt(t);
        svg.appendChild(tx);
      });
      var x0v = X(0);
      for (ci = 0; ci < nC; ci++) {
        var gy = padH.t + bandH * ci + (bandH - (stacked ? bw : groupW)) / 2;
        var ct = svgEl('text', { x: padH.l - 10, y: padH.t + bandH * ci + bandH / 2 + 4, 'text-anchor': 'end', 'font-size': 12 }, { fill: 'var(--c-ink)' });
        ct.textContent = cats[ci];
        svg.appendChild(ct);
        var accP = 0, accN = 0, rightMost = x0v;
        var lp2 = -1, ln2 = -1;
        if (stacked) series.forEach(function (se, si) { var v = +se.values[ci] || 0; if (v > 0) lp2 = si; if (v < 0) ln2 = si; });
        for (i = 0; i < nS; i++) {
          var vv = +series[i].values[ci] || 0;
          if (vv === 0) continue;
          var y0b, xa, xb, endH;
          if (stacked) {
            y0b = gy;
            if (vv > 0) { xa = X(accP); xb = X(accP + vv); accP += vv; endH = i === lp2 ? 'right' : 'none'; if (accP - vv > 0) xa += gap; }
            else { xa = X(accN + vv); xb = X(accN); accN += vv; endH = i === ln2 ? 'left' : 'none'; if (accN - vv < 0) xb -= gap; }
          } else {
            y0b = gy + i * (bw + gap);
            if (vv > 0) { xa = x0v; xb = X(vv); endH = 'right'; } else { xa = X(vv); xb = x0v; endH = 'left'; }
          }
          svg.appendChild(svgEl('path', { d: barPath(xa, y0b, Math.max(0, xb - xa), bw, endH, 4) }, { fill: series[i].color || seriesColor(i) }));
          rightMost = Math.max(rightMost, xb);
          if (singleLabels && !stacked) {
            var vt = svgEl('text', { x: vv >= 0 ? xb + 6 : xa - 6, y: y0b + bw / 2 + 4, 'text-anchor': vv >= 0 ? 'start' : 'end', 'font-size': 12, 'font-weight': 600 }, { fill: 'var(--c-ink)', fontVariantNumeric: 'tabular-nums' });
            vt.textContent = yFmt(vv);
            svg.appendChild(vt);
          }
        }
        hitRects.push({ ci: ci, x: 0, y: padH.t + bandH * ci, w: W, h: bandH, cx: rightMost, cy: padH.t + bandH * ci + bandH / 2 - 8 });
      }
    }
    // hover/focus per category
    hitRects.forEach(function (r) {
      var rect = svgEl('rect', { x: r.x, y: r.y, width: r.w, height: r.h, fill: 'transparent', tabindex: 0, class: 'kk-hit', 'aria-label': cats[r.ci] + ': ' + series.map(function (se) { return se.name + ' ' + yFmt(+se.values[r.ci] || 0); }).join(', ') });
      function show() {
        var scale = s.plot.clientWidth / W;
        var rows = series.map(function (se, si) { return { color: se.color || seriesColor(si), value: yFmt(+se.values[r.ci] || 0), name: nS > 1 ? se.name : '' }; });
        if (stacked && opts.showTotal !== false) rows.push({ value: yFmt(series.reduce(function (a, se) { return a + (+se.values[r.ci] || 0); }, 0)), name: 'Total' });
        showTip(s, r.cx * scale, r.cy * scale, cats[r.ci], rows);
        rect.style.fill = 'rgba(127,127,127,0.06)';
      }
      function hide() { hideTip(s); rect.style.fill = 'transparent'; }
      rect.addEventListener('pointerenter', show);
      rect.addEventListener('pointerdown', show);
      rect.addEventListener('pointerleave', hide);
      rect.addEventListener('focus', show);
      rect.addEventListener('blur', hide);
      svg.appendChild(rect);
    });
    s.plot.insertBefore(svg, s.tip);
    var cols = [opts.categoryLabel || ''].concat(series.map(function (se) { return se.name || 'Value'; }));
    if (stacked) cols.push('Total');
    addTable(s.fig, cols, cats.map(function (c, ci3) {
      var row = [c].concat(series.map(function (se) { return yFmt(+se.values[ci3] || 0); }));
      if (stacked) row.push(yFmt(series.reduce(function (a, se) { return a + (+se.values[ci3] || 0); }, 0)));
      return row;
    }));
    remember(el, 'bar', opts);
  };

  function partsPrep(opts) {
    var fmt = opts.format || defaultFmt;
    var parts = (opts.parts || []).filter(function (p) { return p && isFinite(p.value) && p.value > 0; });
    if (parts.length > 8) {
      var head = parts.slice(0, 7);
      var rest = parts.slice(7).reduce(function (a, p) { return a + p.value; }, 0);
      head.push({ name: 'Other', value: rest, color: 'var(--s-muted)' });
      parts = head;
    }
    var total = parts.reduce(function (a, p) { return a + p.value; }, 0);
    return { fmt: fmt, parts: parts, total: total };
  }
  function pctText(v, total) { if (!total) return '0%'; var p = (v / total) * 100; return (p >= 10 || p === 0 ? Math.round(p) : p.toFixed(1)) + '%'; }

  /* ================= SEGMENTED BAR (part-to-whole) ================= */
  KKChart.segbar = function (elArg, opts) {
    var el = target(elArg);
    if (!el) return;
    var P = partsPrep(opts);
    var legend = P.parts.map(function (p, i) { return { name: p.name, color: p.color || seriesColor(i), value: P.fmt(p.value) }; });
    var s = shell(el, opts, legend, 'bar');
    var W = Math.max(260, el.clientWidth || 600);
    var H = 28, gap = 2;
    var svg = svgEl('svg', { viewBox: '0 0 ' + W + ' ' + H, width: W, height: H, role: 'img', 'aria-label': (opts.title || 'Breakdown') + ': ' + P.parts.map(function (p) { return p.name + ' ' + P.fmt(p.value) + ' (' + pctText(p.value, P.total) + ')'; }).join(', ') });
    var usable = W - gap * Math.max(0, P.parts.length - 1);
    var xx = 0;
    P.parts.forEach(function (p, i) {
      var w = P.total ? (p.value / P.total) * usable : 0;
      if (w <= 0) return;
      var col = p.color || seriesColor(i);
      var path = svgEl('path', { d: barPath(xx, 0, Math.max(1, w), H, 'all', 4), tabindex: 0, class: 'kk-hit', 'aria-label': p.name + ' ' + P.fmt(p.value) + ' ' + pctText(p.value, P.total) }, { fill: col });
      svg.appendChild(path);
      var label = pctText(p.value, P.total);
      if (textW(label, '600 12px system-ui') + 14 <= w) {
        var lightFill = /--s4\b/.test(col) || /--s3\b/.test(col);
        var t = svgEl('text', { x: xx + 7, y: H / 2 + 4, 'font-size': 12, 'font-weight': 600, 'pointer-events': 'none' }, { fill: lightFill ? '#0b0b0b' : '#ffffff' });
        t.textContent = label;
        svg.appendChild(t);
      }
      var cx = xx + w / 2;
      function show() { var sc = s.plot.clientWidth / W; showTip(s, cx * sc, 0, p.name, [{ color: col, value: P.fmt(p.value), name: pctText(p.value, P.total) }]); }
      path.addEventListener('pointerenter', show);
      path.addEventListener('pointerdown', show);
      path.addEventListener('focus', show);
      path.addEventListener('pointerleave', function () { hideTip(s); });
      path.addEventListener('blur', function () { hideTip(s); });
      xx += w + gap;
    });
    s.plot.insertBefore(svg, s.tip);
    addTable(s.fig, ['Part', 'Amount', 'Share'], P.parts.map(function (p) { return [p.name, P.fmt(p.value), pctText(p.value, P.total)]; }).concat([['Total', P.fmt(P.total), '100%']]));
    remember(el, 'segbar', opts);
  };

  /* ================= DONUT ================= */
  KKChart.donut = function (elArg, opts) {
    var el = target(elArg);
    if (!el) return;
    var P = partsPrep(opts);
    var legend = P.parts.map(function (p, i) { return { name: p.name, color: p.color || seriesColor(i), value: P.fmt(p.value) + ' · ' + pctText(p.value, P.total) }; });
    var s = shell(el, opts, null);
    var W = Math.max(220, el.clientWidth || 400);
    var size = Math.min(opts.size || 220, W);
    var R = size / 2, thick = Math.max(18, Math.min(30, R * 0.26)), r = R - thick;
    var svg = svgEl('svg', { viewBox: '0 0 ' + size + ' ' + size, width: size, height: size, role: 'img', 'aria-label': (opts.title || 'Breakdown') + ': ' + P.parts.map(function (p) { return p.name + ' ' + pctText(p.value, P.total); }).join(', ') }, { margin: '0 auto', maxWidth: size + 'px' });
    var cx = R, cy = R;
    var a0 = -Math.PI / 2;
    var gapA = P.parts.length > 1 ? 2 / R : 0; // ~2px surface gap
    P.parts.forEach(function (p, i) {
      var frac = P.total ? p.value / P.total : 0;
      if (frac <= 0) return;
      var a1 = a0 + frac * Math.PI * 2;
      var s0 = a0 + gapA / 2, s1 = Math.max(s0 + 0.001, a1 - gapA / 2);
      if (frac >= 0.9999) { s0 = -Math.PI / 2; s1 = s0 + Math.PI * 2 - 0.0001; }
      var large = s1 - s0 > Math.PI ? 1 : 0;
      var d = 'M' + (cx + R * Math.cos(s0)) + ',' + (cy + R * Math.sin(s0)) +
        'A' + R + ',' + R + ' 0 ' + large + ' 1 ' + (cx + R * Math.cos(s1)) + ',' + (cy + R * Math.sin(s1)) +
        'L' + (cx + r * Math.cos(s1)) + ',' + (cy + r * Math.sin(s1)) +
        'A' + r + ',' + r + ' 0 ' + large + ' 0 ' + (cx + r * Math.cos(s0)) + ',' + (cy + r * Math.sin(s0)) + 'Z';
      var col = p.color || seriesColor(i);
      var path = svgEl('path', { d: d, tabindex: 0, class: 'kk-hit', 'aria-label': p.name + ' ' + P.fmt(p.value) + ' ' + pctText(p.value, P.total) }, { fill: col });
      var mid = (s0 + s1) / 2;
      function show() {
        var sc = (svg.getBoundingClientRect().width || size) / size;
        var offX = (s.plot.clientWidth - (svg.getBoundingClientRect().width || size)) / 2;
        showTip(s, offX + (cx + (R - thick / 2) * Math.cos(mid)) * sc, (cy + (R - thick / 2) * Math.sin(mid)) * sc, p.name, [{ color: col, value: P.fmt(p.value), name: pctText(p.value, P.total) }]);
        path.style.opacity = '0.85';
      }
      function hide() { hideTip(s); path.style.opacity = ''; }
      path.addEventListener('pointerenter', show);
      path.addEventListener('pointerdown', show);
      path.addEventListener('focus', show);
      path.addEventListener('pointerleave', hide);
      path.addEventListener('blur', hide);
      svg.appendChild(path);
      a0 = a1;
    });
    if (opts.center) {
      var cv = svgEl('text', { x: cx, y: cy + (opts.center.label ? 2 : 7), 'text-anchor': 'middle', 'font-size': Math.max(16, Math.min(24, r * 0.32)), 'font-weight': 700 }, { fill: 'var(--c-ink)' });
      cv.textContent = opts.center.value;
      svg.appendChild(cv);
      if (opts.center.label) {
        var cl = svgEl('text', { x: cx, y: cy + 22, 'text-anchor': 'middle', 'font-size': 12 }, { fill: 'var(--c-ink-2)' });
        cl.textContent = opts.center.label;
        svg.appendChild(cl);
      }
    }
    var wrap = h('div');
    wrap.style.display = 'grid';
    wrap.style.gap = '14px';
    wrap.style.alignItems = 'center';
    wrap.style.gridTemplateColumns = W >= 460 ? size + 'px 1fr' : '1fr';
    wrap.appendChild(svg);
    var ul = h('ul', 'kk-legend');
    ul.style.flexDirection = 'column';
    ul.style.flexWrap = 'nowrap';
    ul.style.gap = '8px';
    legend.forEach(function (it) {
      var li = h('li');
      var key = h('span', 'kk-key');
      key.style.background = it.color;
      li.appendChild(key);
      li.appendChild(document.createTextNode(it.name));
      li.appendChild(document.createTextNode(' '));
      li.appendChild(h('span', 'lv', it.value));
      ul.appendChild(li);
    });
    wrap.appendChild(ul);
    s.plot.insertBefore(wrap, s.tip);
    addTable(s.fig, ['Part', 'Amount', 'Share'], P.parts.map(function (p) { return [p.name, P.fmt(p.value), pctText(p.value, P.total)]; }).concat([['Total', P.fmt(P.total), '100%']]));
    remember(el, 'donut', opts);
  };

  KKChart._niceTicks = niceTicks;
})();
