/* Momentum website: language toggle + quote sharing. No tracking, no cookies.
   Loaded in <head> (not deferred) so the language is applied before the page paints. */
(function () {
  'use strict';

  var PLAY_URL = 'https://play.google.com/store/apps/details?id=app.momentumcoach';
  var STORAGE_KEY = 'momentum-lang';
  var LANGS = { en: true, hi: true, both: true };
  var root = document.documentElement;

  root.classList.remove('no-js');
  root.classList.add('js');

  /* ---------- Language ---------- */
  function readPref() {
    try { return window.localStorage.getItem(STORAGE_KEY); } catch (e) { return null; }
  }
  function savePref(value) {
    try { window.localStorage.setItem(STORAGE_KEY, value); } catch (e) { /* storage blocked: ignore */ }
  }
  function detectLang() {
    var list = (navigator.languages && navigator.languages.length) ? navigator.languages : [navigator.language || ''];
    if (/^hi\b/i.test(list[0] || '')) return 'hi';
    for (var i = 1; i < list.length; i++) {
      if (/^hi\b/i.test(list[i] || '')) return 'both';
    }
    return 'en';
  }

  var lang = readPref();
  if (!LANGS[lang]) lang = detectLang();
  root.setAttribute('data-lang', lang);

  function syncLangButtons() {
    var buttons = document.querySelectorAll('[data-set-lang]');
    for (var i = 0; i < buttons.length; i++) {
      buttons[i].setAttribute('aria-pressed', buttons[i].getAttribute('data-set-lang') === lang ? 'true' : 'false');
    }
  }
  function setLang(value) {
    if (!LANGS[value]) return;
    lang = value;
    root.setAttribute('data-lang', value);
    savePref(value);
    syncLangButtons();
  }

  /* ---------- Quote sharing ---------- */
  function lineText(el) {
    var text = el.innerText || el.textContent || '';
    return text.replace(/\s*\n\s*/g, ' / ').replace(/\s+/g, ' ').trim();
  }
  function pageUrl() {
    var canonical = document.querySelector('link[rel="canonical"]');
    return canonical ? canonical.href : window.location.href.split('#')[0];
  }
  // Must match the format used for the static WhatsApp links in the HTML.
  function shareText(figure) {
    var parts = [];
    var lines = figure.querySelectorAll('.q-line p');
    for (var i = 0; i < lines.length; i++) parts.push('“' + lineText(lines[i]) + '”');
    var cite = figure.getAttribute('data-cite');
    if (cite) parts.push('— ' + cite);
    var url = pageUrl() + (figure.id ? '#' + figure.id : '');
    return parts.join('\n') + '\n\n' + url + '\nMomentum app: ' + PLAY_URL;
  }
  function whatsappHref(text) {
    return 'https://wa.me/?text=' + encodeURIComponent(text);
  }

  var toastEl = null;
  var toastTimer = null;
  function toast(en, hi) {
    if (!toastEl) {
      toastEl = document.createElement('div');
      toastEl.className = 'toast';
      toastEl.setAttribute('role', 'status');
      toastEl.setAttribute('aria-live', 'polite');
      document.body.appendChild(toastEl);
    }
    toastEl.textContent = '';
    var enSpan = document.createElement('span');
    enSpan.className = 'en';
    enSpan.textContent = en;
    var hiSpan = document.createElement('span');
    hiSpan.className = 'hi';
    hiSpan.lang = 'hi';
    hiSpan.textContent = (lang === 'both' ? ' · ' : '') + hi;
    toastEl.appendChild(enSpan);
    toastEl.appendChild(hiSpan);
    toastEl.classList.add('show');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(function () { toastEl.classList.remove('show'); }, 2800);
  }

  function legacyCopy(text) {
    var area = document.createElement('textarea');
    area.value = text;
    area.setAttribute('readonly', '');
    area.style.position = 'fixed';
    area.style.top = '-1000px';
    document.body.appendChild(area);
    area.select();
    var ok = false;
    try { ok = document.execCommand('copy'); } catch (e) { ok = false; }
    document.body.removeChild(area);
    return ok;
  }

  function copyText(text, figure) {
    function done(ok) {
      if (ok) {
        toast('Copied! Paste it anywhere.', 'कॉपी हो गया! कहीं भी पेस्ट करें।');
      } else {
        // Last resort: open the WhatsApp share link.
        var wa = figure.querySelector('a.q-wa');
        if (wa) window.open(wa.href, '_blank', 'noopener');
      }
    }
    if (navigator.clipboard && window.isSecureContext) {
      navigator.clipboard.writeText(text).then(function () { done(true); }, function () { done(legacyCopy(text)); });
    } else {
      done(legacyCopy(text));
    }
  }

  function onClick(event) {
    var target = event.target;
    if (!target || !target.closest) return;

    var langButton = target.closest('[data-set-lang]');
    if (langButton) {
      setLang(langButton.getAttribute('data-set-lang'));
      return;
    }

    var action = target.closest('[data-quote-action]');
    if (!action) return;
    var figure = action.closest('.quote');
    if (!figure) return;
    var text = shareText(figure);

    if (action.getAttribute('data-quote-action') === 'share' && typeof navigator.share === 'function') {
      navigator.share({ text: text }).catch(function (err) {
        if (!err || err.name !== 'AbortError') copyText(text, figure);
      });
    } else {
      copyText(text, figure);
    }
  }

  function init() {
    syncLangButtons();
    document.addEventListener('click', onClick);

    var canShare = typeof navigator.share === 'function';
    var figures = document.querySelectorAll('.quote');
    for (var i = 0; i < figures.length; i++) {
      var wa = figures[i].querySelector('a.q-wa');
      if (wa) wa.href = whatsappHref(shareText(figures[i]));
      if (!canShare) {
        var shareButton = figures[i].querySelector('[data-quote-action="share"]');
        if (shareButton) shareButton.hidden = true;
      }
    }
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
