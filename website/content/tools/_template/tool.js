// Reference tool: shows the KK.tool contract. compute() is pure, render() only touches the DOM.
(function () {
  'use strict';
  function compute(v) {
    if (!(v.amount > 0)) throw new Error('Enter a monthly amount above zero.');
    if (!(v.years >= 1)) throw new Error('Pick at least one year.');
    var r = (v.rate || 0) / 100 / 12;
    var bal = 0, invested = 0, sip = v.amount, rows = [];
    for (var y = 1; y <= v.years; y++) {
      for (var m = 0; m < 12; m++) { bal = (bal + sip) * (1 + r); invested += sip; }
      var defl = v.inflation ? Math.pow(1.06, y) : 1;
      rows.push({ year: y, invested: invested / defl, value: bal / defl });
      sip = sip * (1 + (v.step || 0) / 100);
    }
    var last = rows[rows.length - 1];
    return { rows: rows, invested: last.invested, value: last.value, gain: last.value - last.invested };
  }
  function render(res, v) {
    document.getElementById('years-out').textContent = v.years;
    KK.stats('#stats', [
      { label: 'Value after ' + v.years + ' years', value: KK.inr(res.value), sub: KK.words(res.value), tone: 'hero' },
      { label: 'You put in', value: KK.inr(res.invested, { compact: true }) },
      { label: 'Growth', value: KK.inr(res.gain, { compact: true }), tone: 'good' },
    ]);
    var fmt = function (n) { return KK.inr(n, { compact: true }); };
    KKChart.line('#chart-growth', {
      title: 'How the money grows', subtitle: 'Value vs amount invested',
      x: res.rows.map(function (r) { return r.year; }), xFormat: function (y) { return 'Yr ' + y; }, xLabel: 'Year',
      series: [{ name: 'Value', values: res.rows.map(function (r) { return r.value; }), area: true }, { name: 'Invested', values: res.rows.map(function (r) { return r.invested; }) }],
      yFormat: fmt,
    });
    KKChart.donut('#chart-split', { title: 'What the final amount is made of', parts: [{ name: 'Invested', value: res.invested }, { name: 'Growth', value: res.gain }], format: fmt, center: { value: fmt(res.value), label: 'total' } });
    var five = res.rows.filter(function (r) { return r.year % 5 === 0 || r.year === v.years; });
    KKChart.bar('#chart-bars', { title: 'Every five years', categories: five.map(function (r) { return 'Yr ' + r.year; }), series: [{ name: 'Invested', values: five.map(function (r) { return r.invested; }) }, { name: 'Growth', values: five.map(function (r) { return r.value - r.invested; }) }], stacked: true, yFormat: fmt });
    KK.table('#table', { caption: 'Year by year', columns: [{ key: 'year', label: 'Year' }, { key: 'invested', label: 'Invested', num: true, format: KK.inr }, { key: 'value', label: 'Value', num: true, format: KK.inr }], rows: res.rows });
  }
  KK.tool({ form: '#tool-form', compute: compute, render: render });
})();
