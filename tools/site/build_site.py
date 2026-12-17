# -*- coding: utf-8 -*-
"""Generates the Momentum static website (HTML pages, sitemap.xml, robots.txt).

Run from anywhere:  python3 -I tools/site/build_site.py [output dir]
The output dir defaults to website/ in this repository. See tools/site/README.md.
"""
import html
import json
import os
import sys
import urllib.parse

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from content_quotes import TOPICS  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))  # tools/site/ -> repository root
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(REPO, "website")
BASE = "https://sachin1024-92.github.io/momentum/"
PLAY = "https://play.google.com/store/apps/details?id=app.momentumcoach"
LASTMOD = "2026-11-28"
YEAR = "2026"

esc = html.escape


def attr(s):
    return html.escape(s, quote=True)


# ---------------------------------------------------------------- helpers
def bi(en, hi, tag="span", cls=""):
    """English + Hindi pair. Content is trusted HTML."""
    ce = ("en " + cls).strip()
    ch = ("hi " + cls).strip()
    return f'<{tag} class="{ce}">{en}</{tag}><{tag} class="{ch}" lang="hi">{hi}</{tag}>'


def pair(en, hi, cls=""):
    c = ("pair " + cls).strip()
    return f'<span class="{c}">{bi(en, hi)}</span>'


def stack(en, hi):
    return f'<span class="stack">{bi(en, hi)}</span>'


def P(en, hi, cls=""):
    return bi(en, hi, "p", cls)


def H(level, en, hi, id=None, cls=None):
    i = f' id="{id}"' if id else ""
    c = f' class="{cls}"' if cls else ""
    return f"<h{level}{i}{c}>{bi(en, hi)}</h{level}>"


def DIV(en_html, hi_html):
    return f'<div class="en">{en_html}</div>\n<div class="hi" lang="hi">{hi_html}</div>'


SVG_ATTR = 'viewBox="0 0 24 24" width="24" height="24" aria-hidden="true" focusable="false"'
STROKE = 'fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"'
ICONS = {
    "quote": f'<svg {SVG_ATTR}><path fill="currentColor" d="M9.6 6.2l.8 1.4C8.4 8.6 7.4 10 7.2 11.6c.3-.1.6-.1.9-.1 1.7 0 3 1.3 3 3.1s-1.4 3.2-3.2 3.2c-2.2 0-3.6-1.8-3.6-4.4 0-3.2 1.9-5.7 5.3-7.2zm9 0l.8 1.4c-2 1-3 2.4-3.2 4 .3-.1.6-.1.9-.1 1.7 0 3 1.3 3 3.1s-1.4 3.2-3.2 3.2c-2.2 0-3.6-1.8-3.6-4.4 0-3.2 1.9-5.7 5.3-7.2z"/></svg>',
    "streak": f'<svg {SVG_ATTR} {STROKE}><path d="M3 17l6-6 4 4 8-8"/><path d="M14 7h7v7"/></svg>',
    "timer": f'<svg {SVG_ATTR} {STROKE}><circle cx="12" cy="13" r="8"/><path d="M12 9v4l2.5 2.5M9.5 2.5h5M12 2.5V5"/></svg>',
    "chat": f'<svg {SVG_ATTR} {STROKE}><path d="M20 12a8 8 0 0 1-11.6 7.1L4 20l1-4.1A8 8 0 1 1 20 12z"/><path d="M8.5 12h.01M12 12h.01M15.5 12h.01" stroke-width="2.6"/></svg>',
    "bell": f'<svg {SVG_ATTR} {STROKE}><path d="M6 9a6 6 0 0 1 12 0c0 6 2.5 7.5 2.5 7.5h-17S6 15 6 9z"/><path d="M10 20a2.2 2.2 0 0 0 4 0"/></svg>',
    "lock": f'<svg {SVG_ATTR} {STROKE}><rect x="5" y="10.5" width="14" height="10" rx="2.5"/><path d="M8 10.5V7.5a4 4 0 0 1 8 0v3"/></svg>',
    "download": f'<svg {SVG_ATTR} {STROKE}><path d="M12 4v11m0 0l-4.5-4.5M12 15l4.5-4.5M5 20h14"/></svg>',
    "share": f'<svg {SVG_ATTR} {STROKE}><circle cx="18" cy="5" r="2.5"/><circle cx="6" cy="12" r="2.5"/><circle cx="18" cy="19" r="2.5"/><path d="M8.2 10.8l7.6-4.4M8.2 13.2l7.6 4.4"/></svg>',
    "copy": f'<svg {SVG_ATTR} {STROKE}><rect x="8.5" y="8.5" width="11" height="11" rx="2"/><path d="M15.5 8.5V6A1.5 1.5 0 0 0 14 4.5H6A1.5 1.5 0 0 0 4.5 6v8A1.5 1.5 0 0 0 6 15.5h2.5"/></svg>',
    "message": f'<svg {SVG_ATTR} {STROKE}><path d="M4 5.5h16v10H9l-5 4z"/></svg>',
    "check": f'<svg {SVG_ATTR} fill="none" stroke="currentColor" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12.5l4.5 4.5L19 7.5"/></svg>',
    "arrow": f'<svg {SVG_ATTR} {STROKE}><path d="M5 12h14M13 6l6 6-6 6"/></svg>',
}


class Ctx:
    """Link helper for one page."""

    def __init__(self, path, absolute=False):
        self.path = path
        self.absolute = absolute
        depth = path.count("/")
        self.root = BASE if absolute else "../" * depth

    def u(self, target):
        """target is site-relative: '' (home), 'quotes/', 'privacy.html', 'index.html#faq'."""
        if self.absolute:
            return BASE + target
        if target.startswith("index.html#"):
            if self.path == "index.html":
                return target[len("index.html"):]
            target = target[len("index.html"):]
            return (self.root or "./") + target
        if target == "":
            return self.root or "./"
        if target == "quotes/" and self.path.startswith("quotes/"):
            return "./"
        if self.path.startswith("quotes/") and target.startswith("quotes/"):
            return target[len("quotes/"):]
        return self.root + target


def canonical_for(path):
    if path == "index.html":
        return BASE
    if path.endswith("/index.html"):
        return BASE + path[: -len("index.html")]
    return BASE + path


# ---------------------------------------------------------------- shared blocks
def play_button(extra_cls=""):
    c = ("btn-play " + extra_cls).strip()
    return (
        f'<a class="{c}" href="{PLAY}">{ICONS["download"]}'
        f'{pair("Get it on Google Play", "Google Play पर पाएं")}</a>\n'
        "<!-- COMING-SOON: remove this note when the app is live on Google Play "
        "(or hide every note at once via .coming-soon in style.css) -->\n"
        f'<span class="coming-soon">{pair("Coming soon", "जल्द आ रहा है")}</span>'
    )


def lang_switch():
    return (
        '<div class="lang-switch" role="group" aria-label="Language · भाषा">'
        '<button type="button" data-set-lang="en" aria-pressed="false" aria-label="English">EN</button>'
        '<button type="button" data-set-lang="hi" aria-pressed="false" lang="hi" aria-label="हिन्दी">हिं</button>'
        '<button type="button" data-set-lang="both" aria-pressed="false" aria-label="English + हिन्दी">EN+<span lang="hi">हिं</span></button>'
        "</div>"
    )


def header(c, current=None):
    def nav_link(target, en, hi, key):
        cur = ' aria-current="page"' if current == key else ""
        return f'<a href="{c.u(target)}"{cur} class="stack">{bi(en, hi)}</a>'

    return f"""<a class="skip-link" href="#main">{pair("Skip to content", "सामग्री पर जाएँ")}</a>
<header class="site-header">
  <div class="wrap header-inner">
    <a class="brand" href="{c.u('')}"><img src="{c.root}logo.svg" alt="" width="34" height="34"><span>Momentum</span></a>
    <nav class="site-nav" aria-label="Main">
      {nav_link('index.html#features', 'Features', 'फ़ीचर', 'features')}
      {nav_link('quotes/', 'Quotes', 'सुविचार', 'quotes')}
      {nav_link('index.html#pro', 'Free vs Pro', 'फ़्री बनाम Pro', 'pro')}
      {nav_link('index.html#faq', 'FAQ', 'सवाल-जवाब', 'faq')}
    </nav>
    {lang_switch()}
  </div>
</header>"""


def footer(c):
    topic_links = "\n".join(
        f'        <li><a href="{c.u("quotes/" + t["slug"] + ".html")}">{pair(esc(t["name"]), t["name_hi"])}</a></li>'
        for t in TOPICS
    )
    return f"""<footer class="site-footer">
  <div class="wrap">
    <div class="footer-grid">
      <div>
        <a class="brand" href="{c.u('')}"><img src="{c.root}logo.svg" alt="" width="34" height="34"><span>Momentum</span></a>
        {P("Daily motivation, honest habit streaks and focus — an Android app.", "रोज़ की प्रेरणा, आदतों की सच्ची स्ट्रीक और एकाग्रता — एक Android ऐप।")}
      </div>
      <nav aria-label="Quote topics">
        <h2 class="footer-h">{pair("Quotes", "सुविचार")}</h2>
        <ul>
        <li><a href="{c.u('quotes/')}">{pair("All topics", "सभी विषय")}</a></li>
{topic_links}
        </ul>
      </nav>
      <nav aria-label="App and legal">
        <h2 class="footer-h">{pair("App", "ऐप")}</h2>
        <ul>
          <li><a href="{c.u('index.html#features')}">{pair("Features", "फ़ीचर")}</a></li>
          <li><a href="{c.u('index.html#pro')}">{pair("Free vs Pro", "फ़्री बनाम Pro")}</a></li>
          <li><a href="{c.u('privacy.html')}">{pair("Privacy policy", "गोपनीयता नीति")}</a></li>
          <li><a href="{c.u('terms.html')}">{pair("Terms of use", "उपयोग की शर्तें")}</a></li>
        </ul>
      </nav>
    </div>
    <p class="fine">© {YEAR} Momentum. {pair("Google Play is a trademark of Google LLC.", "Google Play, Google LLC का ट्रेडमार्क है।")} {pair("This site uses no cookies and no tracking.", "यह साइट कुकी या ट्रैकिंग का उपयोग नहीं करती।")}</p>
  </div>
</footer>"""


def page(path, title, desc, body, current=None, jsonld=None, og_title=None, og_desc=None,
         noindex=False, absolute=False):
    c = Ctx(path, absolute)
    canonical = canonical_for(path)
    og_title = og_title or title
    og_desc = og_desc or desc
    ld = ""
    if jsonld:
        ld = '\n<script type="application/ld+json">\n' + json.dumps(jsonld, ensure_ascii=False, indent=1) + "\n</script>"
    robots = '<meta name="robots" content="noindex">' if noindex else '<meta name="robots" content="index, follow">'
    canon = "" if noindex else f'\n<link rel="canonical" href="{canonical}">'
    og_url = "" if noindex else f'\n<meta property="og:url" content="{canonical}">'
    doc = f"""<!doctype html>
<html lang="en" class="no-js">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{esc(title)}</title>
<meta name="description" content="{attr(desc)}">
{robots}{canon}
<meta name="theme-color" content="#fff8f1" media="(prefers-color-scheme: light)">
<meta name="theme-color" content="#15110e" media="(prefers-color-scheme: dark)">
<link rel="icon" href="{c.root}logo.svg" type="image/svg+xml">
<link rel="apple-touch-icon" href="{c.root}apple-touch-icon.png">
<meta property="og:type" content="website">
<meta property="og:site_name" content="Momentum">
<meta property="og:title" content="{attr(og_title)}">
<meta property="og:description" content="{attr(og_desc)}">{og_url}
<meta property="og:image" content="{BASE}og-image.png">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta property="og:image:alt" content="Momentum app: daily quotes, habit streaks and a focus timer">
<meta property="og:locale" content="en_IN">
<meta property="og:locale:alternate" content="hi_IN">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="{attr(og_title)}">
<meta name="twitter:description" content="{attr(og_desc)}">
<meta name="twitter:image" content="{BASE}og-image.png">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Noto+Sans+Devanagari:wght@400;600;700&amp;display=swap">
<link rel="stylesheet" href="{c.root}style.css">
<script src="{c.root}script.js"></script>{ld}
</head>
<body>
{header(c, current)}
<main id="main">
{body(c)}
</main>
{footer(c)}
</body>
</html>
"""
    dest = os.path.join(OUT, path)
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    with open(dest, "w", encoding="utf-8") as f:
        f.write(doc)
    return path


# ---------------------------------------------------------------- home page
FEATURES = [
    ("quote", "Daily motivational quote", "रोज़ का प्रेरक सुविचार",
     "A new quote on your home screen every day, to set the tone before the noise starts.",
     "हर दिन होम स्क्रीन पर एक नया सुविचार — दिन की भागदौड़ से पहले सही शुरुआत।"),
    ("streak", "Habit tracker with real streaks", "सच्ची स्ट्रीक वाला हैबिट ट्रैकर",
     "Add the habits you care about and tick them off each day. Streaks count real consecutive days — miss one and it starts again.",
     "अपनी ज़रूरी आदतें जोड़िए और रोज़ टिक कीजिए। स्ट्रीक सिर्फ़ लगातार दिनों को गिनती है — एक दिन छूटा तो फिर से शुरू।"),
    ("timer", "Focus timer", "फ़ोकस टाइमर",
     "A Pomodoro-style timer for 15, 25 or 50 minute blocks of distraction-free study or work. The countdown stays in your notifications while you use other apps.",
     "पोमोडोरो शैली का टाइमर — 15, 25 या 50 मिनट के ब्लॉक में बिना भटके पढ़ाई या काम। दूसरे ऐप इस्तेमाल करते समय भी उलटी गिनती नोटिफ़िकेशन में दिखती रहती है।"),
    ("chat", "Motivation coach", "मोटिवेशन कोच",
     "Chat with a supportive coach when you're stuck. Built-in replies work offline, a few live AI replies a day are free, and Momentum Pro lifts that daily limit.",
     "जब अटकें, हौसला देने वाले कोच से बात कीजिए। बिल्ट-इन जवाब बिना इंटरनेट के भी चलते हैं, रोज़ कुछ लाइव AI जवाब मुफ़्त हैं, और Momentum Pro में यह रोज़ की सीमा नहीं रहती।"),
    ("bell", "Gentle reminders", "हल्की-सी याद",
     "Optional: a morning quote, and an evening check-in that only appears if you still have habits left for the day.",
     "आपकी मर्ज़ी से: सुबह एक सुविचार, और शाम को एक याद — सिर्फ़ तब, जब दिन की कुछ आदतें बाकी हों।"),
    ("lock", "Private and simple", "निजी और आसान",
     "No account, no sign-up. Your habits are stored only on your phone. Light and dark themes included.",
     "न अकाउंट, न साइन-अप। आपकी आदतें सिर्फ़ आपके फ़ोन में रहती हैं। लाइट और डार्क, दोनों थीम।"),
]

FAQ = [
    ("Is Momentum free?", "क्या Momentum मुफ़्त है?",
     "Yes. The daily quote, habit tracker, focus timer, reminders and the coach's built-in replies are all free, with a small banner ad, and so are a few live AI coach replies each day. Momentum Pro is an optional subscription through Google Play that removes ads and lifts the daily limit on the live AI coach.",
     "हाँ। रोज़ का सुविचार, हैबिट ट्रैकर, फ़ोकस टाइमर, रिमाइंडर और कोच के बिल्ट-इन जवाब — सब मुफ़्त हैं, साथ में एक छोटा बैनर विज्ञापन दिखता है; रोज़ कुछ लाइव AI कोच जवाब भी मुफ़्त हैं। Momentum Pro, Google Play के ज़रिए एक वैकल्पिक सब्सक्रिप्शन है, जो विज्ञापन हटाता है और लाइव AI कोच पर रोज़ की सीमा हटा देता है।"),
    ("Do I need to create an account?", "क्या अकाउंट बनाना ज़रूरी है?",
     "No. There's no sign-up and no login. Your habits and settings are saved only on your phone.",
     "नहीं। न साइन-अप, न लॉगिन। आपकी आदतें और सेटिंग्स सिर्फ़ आपके फ़ोन में सेव होती हैं।"),
    ("What happens to my streak if I miss a day?", "अगर एक दिन छूट जाए तो स्ट्रीक का क्या होगा?",
     "It resets. Streaks in Momentum count real consecutive days, so a missed day starts the count again. Your habit stays in your list — tick it the next day to begin a new streak.",
     "स्ट्रीक फिर से शुरू हो जाती है। Momentum में स्ट्रीक सिर्फ़ लगातार दिनों को गिनती है, इसलिए एक दिन छूटने पर गिनती दोबारा शुरू होती है। आपकी आदत सूची में बनी रहती है — अगले दिन टिक कीजिए और नई स्ट्रीक शुरू।"),
    ("Does the coach work without internet?", "क्या कोच बिना इंटरनेट के चलता है?",
     "Yes. The coach has built-in replies that work offline. On phones that have Google's on-device AI (Gemini Nano), the coach can also write replies on the phone itself, without sending your messages anywhere. The live AI coach needs an internet connection, and those messages are sent to our server to generate a reply; a few live replies a day are free, and Momentum Pro lifts that daily limit. See the {privacy} for details.",
     "हाँ। कोच के बिल्ट-इन जवाब बिना इंटरनेट के चलते हैं। जिन फ़ोन में Google का ऑन-डिवाइस AI (Gemini Nano) है, वहाँ कोच फ़ोन पर ही जवाब लिख सकता है और आपके मैसेज कहीं नहीं भेजे जाते। लाइव AI कोच के लिए इंटरनेट चाहिए, और जवाब बनाने के लिए वे मैसेज हमारे सर्वर पर भेजे जाते हैं; रोज़ कुछ लाइव जवाब मुफ़्त हैं और Momentum Pro में यह रोज़ की सीमा नहीं रहती। ज़्यादा जानकारी के लिए {privacy_hi} देखें।"),
    ("Will Momentum flood me with notifications?", "क्या Momentum बार-बार नोटिफ़िकेशन भेजेगा?",
     "No. Reminders are optional: a morning quote, and an evening check-in that only appears if you still have habits left that day. You can switch them on or off in the app.",
     "नहीं। रिमाइंडर आपकी मर्ज़ी पर हैं: सुबह एक सुविचार, और शाम को एक याद जो सिर्फ़ तब आती है जब उस दिन की कुछ आदतें बाकी हों। आप इन्हें ऐप में चालू या बंद कर सकते हैं।"),
    ("How do I cancel Momentum Pro?", "Momentum Pro कैसे रद्द करें?",
     "Pro is a Google Play subscription, so you manage it in Google Play: open the Play Store, tap your profile picture, then Payments &amp; subscriptions → Subscriptions. After you cancel, Pro stays active until the end of the period you've already paid for. Uninstalling the app does not cancel the subscription.",
     "Pro एक Google Play सब्सक्रिप्शन है, इसलिए इसे Google Play में ही संभाला जाता है: Play Store खोलिए, अपनी प्रोफ़ाइल फ़ोटो पर टैप कीजिए, फिर Payments &amp; subscriptions → Subscriptions पर जाइए। रद्द करने के बाद भी Pro उस अवधि के अंत तक चालू रहता है जिसका भुगतान आप कर चुके हैं। ऐप अनइंस्टॉल करने से सब्सक्रिप्शन रद्द नहीं होता।"),
    ("Is Momentum available on iPhone?", "क्या Momentum iPhone पर उपलब्ध है?",
     "Momentum is currently an Android app, distributed through Google Play.",
     "फ़िलहाल Momentum एक Android ऐप है, जो Google Play के ज़रिए मिलता है।"),
    ("Is the coach a replacement for professional help?", "क्या कोच किसी विशेषज्ञ की मदद का विकल्प है?",
     "No. The coach offers encouragement, not medical, mental-health, legal or financial advice. If you're struggling, please talk to someone you trust or a qualified professional. In India you can call the Tele-MANAS helpline on 14416, or 112 in an emergency.",
     "नहीं। कोच सिर्फ़ हौसला देता है; यह चिकित्सा, मानसिक स्वास्थ्य, क़ानूनी या आर्थिक सलाह नहीं है। अगर आप मुश्किल में हैं, तो किसी भरोसेमंद व्यक्ति या योग्य विशेषज्ञ से बात कीजिए। भारत में आप Tele-MANAS हेल्पलाइन 14416 पर, या आपात स्थिति में 112 पर कॉल कर सकते हैं।"),
]


def faq_text(c, s, hindi=False):
    link = f'<a href="{c.u("privacy.html")}">' + ("गोपनीयता नीति" if hindi else "privacy policy") + "</a>"
    return s.replace("{privacy}", link).replace("{privacy_hi}", link)


def strip_tags(s):
    import re
    s = re.sub(r"<[^>]+>", "", s)
    return html.unescape(s)


def home_body(c):
    feats = "\n".join(
        f"""      <li class="card">
        <div class="icon">{ICONS[icon]}</div>
        {H(3, en, hi)}
        {P(den, dhi)}
      </li>"""
        for icon, en, hi, den, dhi in FEATURES
    )

    week = [("Mon", "सोम", True, 1), ("Tue", "मंगल", True, 2), ("Wed", "बुध", True, 3),
            ("Thu", "गुरु", False, 0), ("Fri", "शुक्र", True, 1), ("Sat", "शनि", True, 2), ("Sun", "रवि", True, 3)]
    full = {"Mon": "Monday", "Tue": "Tuesday", "Wed": "Wednesday", "Thu": "Thursday", "Fri": "Friday",
            "Sat": "Saturday", "Sun": "Sunday"}
    week_items = "\n".join(
        f"""        <li class="day {'done' if done else 'miss'}">
          <span class="d" aria-hidden="true">{bi(en, hi)}</span>
          <span class="mark" aria-hidden="true">{'✓' if done else '✗'}</span>
          <span class="n" aria-hidden="true">{n}</span>
          <span class="sr-only">{full[en]}: {'done' if done else 'missed'}, streak {n}</span>
        </li>"""
        for en, hi, done, n in week
    )

    yes = f'<span class="yes" aria-hidden="true">✓</span><span class="sr-only">Included</span>'
    no = f'<span class="no" aria-hidden="true">—</span><span class="sr-only">Not included</span>'
    rows = [
        ("Daily quote", "रोज़ का सुविचार", yes, yes),
        ("Habit tracker with streaks", "स्ट्रीक के साथ हैबिट ट्रैकर", yes, yes),
        ("Focus timer (15, 25 or 50 minutes)", "फ़ोकस टाइमर (15, 25 या 50 मिनट)", yes, yes),
        ("English &amp; Hindi", "हिन्दी और अंग्रेज़ी", yes, yes),
        ("Home screen widget &amp; share cards", "होम स्क्रीन विजेट और शेयर कार्ड", yes, yes),
        ("Morning quote &amp; evening check-in reminders", "सुबह का सुविचार और शाम की याद", yes, yes),
        ("Light &amp; dark theme", "लाइट और डार्क थीम", yes, yes),
        ("Coach chat with built-in offline replies", "बिल्ट-इन ऑफ़लाइन जवाबों वाला कोच चैट", yes, yes),
        ("On-device AI coach (phones with Gemini Nano)", "ऑन-डिवाइस AI कोच (Gemini Nano वाले फ़ोन)", yes, yes),
        ("Live AI coach", "लाइव AI कोच",
         f'<span class="small">{stack("A few replies a day", "रोज़ कुछ जवाब")}</span>',
         f'<span class="small">{stack("Without the daily limit", "रोज़ की सीमा के बिना")}</span>'),
        ("Ads", "विज्ञापन", f'<span class="small">{stack("Small banner ad", "छोटा बैनर विज्ञापन")}</span>',
         f'<span class="small">{stack("No ads", "कोई विज्ञापन नहीं")}</span>'),
        ("Price", "कीमत", f'<span class="small">{stack("Free", "मुफ़्त")}</span>',
         f'<span class="small">{stack("Subscription via Google Play", "Google Play के ज़रिए सब्सक्रिप्शन")}</span>'),
    ]
    table_rows = "\n".join(
        f"""          <tr><th scope="row">{stack(en, hi)}</th><td>{free}</td><td class="pro-col">{pro}</td></tr>"""
        for en, hi, free, pro in rows
    )

    faq_items = "\n".join(
        f"""      <details>
        <summary>{stack(qen, qhi)}</summary>
        <div class="answer">{P(faq_text(c, aen), faq_text(c, ahi, True))}</div>
      </details>"""
        for qen, qhi, aen, ahi in FAQ
    )

    chips = "\n".join(
        f'        <li><a href="{c.u("quotes/" + t["slug"] + ".html")}">{pair(esc(t["name"]), t["name_hi"])}</a></li>'
        for t in TOPICS
    )

    return f"""<section class="hero" aria-labelledby="hero-title">
  <div class="wrap hero-grid">
    <div>
      <p class="eyebrow">{pair("Daily motivation · Habits · Focus", "रोज़ की प्रेरणा · आदतें · एकाग्रता")}</p>
      <h1 id="hero-title"><span class="en">Build <span class="gradient-text">momentum</span>, one day at a time.</span><span class="hi" lang="hi">हर दिन थोड़ा आगे — <span class="gradient-text">लगातार</span>।</span></h1>
      {P("Momentum gives you a new motivational quote every day, a habit tracker with honest streaks, a 25-minute focus timer and a friendly coach to keep you going. No account needed.",
         "Momentum आपको हर दिन एक नया प्रेरक सुविचार, सच्ची स्ट्रीक वाला हैबिट ट्रैकर, 25 मिनट का फ़ोकस टाइमर और हौसला बढ़ाने वाला कोच देता है। कोई अकाउंट नहीं चाहिए।", "lead")}
      <div class="cta-row">
        {play_button()}
      </div>
      <ul class="hero-points">
        <li>{pair("Free on Android", "Android पर मुफ़्त")}</li>
        <li>{pair("No account", "अकाउंट नहीं चाहिए")}</li>
        <li>{pair("Habits stay on your phone", "आदतें आपके फ़ोन में ही")}</li>
      </ul>
    </div>
    <div class="phone" role="img" aria-label="Illustration of the Momentum app: today's quote, three habits with their streaks, and a 25-minute focus timer.">
      <div class="phone-screen" aria-hidden="true">
        <div class="ph-top"><span>Momentum</span><span>Today</span></div>
        <div class="ph-card ph-quote">
          <small>Quote of the day</small>
          <p>“Well done is better than well said.”</p>
          <span>— Benjamin Franklin</span>
        </div>
        <div class="ph-card">
          <div class="ph-label">Habits</div>
          <div class="ph-row"><span class="ph-check on">{ICONS["check"]}</span><span>Read 10 pages</span><b>12-day streak</b></div>
          <div class="ph-row"><span class="ph-check on">{ICONS["check"]}</span><span>Morning walk</span><b>5-day streak</b></div>
          <div class="ph-row"><span class="ph-check"></span><span>Revise notes</span><b>3-day streak</b></div>
        </div>
        <div class="ph-card ph-timer"><strong>25:00</strong><span>Focus</span></div>
      </div>
    </div>
  </div>
</section>

<section id="features" aria-labelledby="features-title">
  <div class="wrap">
    <div class="section-head">
      <p class="eyebrow">{pair("Features", "फ़ीचर")}</p>
      {H(2, "Everything you need to keep going", "आगे बढ़ते रहने के लिए सब कुछ", id="features-title")}
      {P("Momentum keeps things simple: a reason to start, a way to track it, and a little push when you need it.",
         "Momentum सब कुछ आसान रखता है: शुरू करने की वजह, उसे ट्रैक करने का तरीका, और ज़रूरत पड़ने पर थोड़ा-सा हौसला।", "lead")}
    </div>
    <ul class="grid" style="list-style:none;padding:0;margin:0">
{feats}
    </ul>
  </div>
</section>

<section id="streaks" class="section-alt" aria-labelledby="streaks-title">
  <div class="wrap">
    <div class="section-head">
      <p class="eyebrow">{pair("How streaks work", "स्ट्रीक कैसे काम करती है")}</p>
      {H(2, "A streak means real days in a row", "स्ट्रीक यानी लगातार असली दिन", id="streaks-title")}
      {P("A streak in Momentum is the number of days in a row you've completed a habit. It's simple on purpose, so the number actually means something.",
         "Momentum में स्ट्रीक का मतलब है — आपने किसी आदत को लगातार कितने दिन पूरा किया। इसे जान-बूझकर सीधा रखा गया है, ताकि यह गिनती सच में कुछ मायने रखे।", "lead")}
    </div>
    <ol class="steps">
      <li class="card">{H(3, "Do it today, tick it today", "आज करें, आज टिक करें")}{P("Complete your habit and mark it done. Your streak grows by one.", "आदत पूरी कीजिए और उसे ‘हो गया’ पर टिक कीजिए। स्ट्रीक एक दिन बढ़ जाती है।")}</li>
      <li class="card">{H(3, "Keep the chain going", "सिलसिला बनाए रखें")}{P("Each consecutive day adds one more. Ten days in a row means a 10-day streak.", "हर लगातार दिन एक और जोड़ता है। लगातार दस दिन यानी 10 दिन की स्ट्रीक।")}</li>
      <li class="card">{H(3, "Miss a day, start fresh", "दिन छूटा? नई शुरुआत")}{P("If a whole day passes without a tick, the streak resets. No guilt, no penalties — your habit stays, and you begin again at day one.", "अगर पूरा एक दिन बिना टिक के निकल जाए, तो स्ट्रीक फिर से शुरू होती है। न अपराध-बोध, न सज़ा — आदत बनी रहती है और आप पहले दिन से दोबारा शुरू करते हैं।")}</li>
    </ol>
    <figure class="week-wrap" style="margin:0">
      <ol class="week" aria-label="Example week">
{week_items}
      </ol>
      <figcaption class="week-caption">{bi("Example: three days done, a missed Thursday resets the streak to 0, and Friday starts a new one.", "उदाहरण: तीन दिन पूरे, गुरुवार छूटा तो स्ट्रीक 0 हो गई, और शुक्रवार से नई स्ट्रीक शुरू।")}</figcaption>
    </figure>
    <div class="tip">
      {P("<strong>Tip:</strong> turn on the optional evening check-in. Momentum only reminds you on days when you still have habits left, so a busy day doesn't quietly break your streak.",
         "<strong>सुझाव:</strong> वैकल्पिक शाम वाली याद चालू कर दीजिए। Momentum सिर्फ़ उन्हीं दिनों याद दिलाता है जब कुछ आदतें बाकी हों, ताकि व्यस्त दिन में आपकी स्ट्रीक चुपचाप न टूटे।")}
    </div>
  </div>
</section>

<section id="pro" aria-labelledby="pro-title">
  <div class="wrap">
    <div class="section-head">
      <p class="eyebrow">{pair("Free vs Pro", "फ़्री बनाम Pro")}</p>
      {H(2, "Free to build habits. Pro if you want more.", "आदतें बनाना मुफ़्त। ज़्यादा चाहिए तो Pro।", id="pro-title")}
      {P("Everything you need to build habits is free. Momentum Pro is for people who want an ad-free app and the live AI coach without the free daily limit.",
         "आदतें बनाने के लिए ज़रूरी सब कुछ मुफ़्त है। Momentum Pro उनके लिए है जो बिना विज्ञापन वाला ऐप और मुफ़्त वाली रोज़ की सीमा के बिना लाइव AI कोच चाहते हैं।", "lead")}
    </div>
    <div class="table-wrap">
      <table class="compare">
        <caption class="sr-only">Comparison of Momentum Free and Momentum Pro</caption>
        <thead>
          <tr><th scope="col">{stack("Feature", "फ़ीचर")}</th><th scope="col">{stack("Free", "फ़्री")}</th><th scope="col" class="pro">Pro</th></tr>
        </thead>
        <tbody>
{table_rows}
        </tbody>
      </table>
    </div>
    {P("Momentum Pro is billed and managed by Google Play. You'll see the current price in Google Play before you subscribe, and you can cancel anytime in Google Play → Payments &amp; subscriptions.",
       "Momentum Pro का बिल और प्रबंधन Google Play करता है। सब्सक्राइब करने से पहले आपको Google Play में मौजूदा कीमत दिखेगी, और आप कभी भी Google Play → Payments &amp; subscriptions में जाकर इसे रद्द कर सकते हैं।", "table-note")}
  </div>
</section>

<section id="quotes" class="section-alt" aria-labelledby="quotes-title">
  <div class="wrap">
    <div class="section-head">
      <p class="eyebrow">{pair("Free quote library", "मुफ़्त सुविचार संग्रह")}</p>
      {H(2, "Need a push right now?", "अभी थोड़ा हौसला चाहिए?", id="quotes-title")}
      {P("Browse motivational quotes in English and Hindi by topic — with real sources, clear translations and one-tap WhatsApp sharing.",
         "विषय के अनुसार अंग्रेज़ी और हिन्दी में प्रेरक सुविचार पढ़िए — सही स्रोत, साफ़ अनुवाद और एक टैप में WhatsApp पर शेयर।", "lead")}
    </div>
    <ul class="chips">
{chips}
        <li><a href="{c.u('quotes/')}">{pair("All quotes", "सभी सुविचार")} {ICONS["arrow"]}</a></li>
    </ul>
  </div>
</section>

<section id="faq" class="faq" aria-labelledby="faq-title">
  <div class="narrow">
    <p class="eyebrow">{pair("FAQ", "सवाल-जवाब")}</p>
    {H(2, "Questions, answered", "आपके सवाल, हमारे जवाब", id="faq-title")}
{faq_items}
  </div>
</section>

<section id="download" aria-labelledby="download-title">
  <div class="wrap">
    <div class="cta-band">
      {H(2, "Start your streak today", "आज ही अपनी स्ट्रीक शुरू करें", id="download-title")}
      {P("Free on Android. No account, no sign-up — open it, add your first habit and tick it off.",
         "Android पर मुफ़्त। न अकाउंट, न साइन-अप — ऐप खोलिए, पहली आदत जोड़िए और उसे टिक कीजिए।")}
      <div class="cta-row">
        {play_button()}
      </div>
    </div>
  </div>
</section>"""


def home_jsonld():
    faq_entities = [
        {"@type": "Question", "name": q, "acceptedAnswer": {"@type": "Answer", "text": strip_tags(a.replace("{privacy}", "privacy policy"))}}
        for q, _, a, _ in FAQ
    ]
    return {
        "@context": "https://schema.org",
        "@graph": [
            {
                "@type": "MobileApplication",
                "@id": BASE + "#app",
                "name": "Momentum",
                "operatingSystem": "Android",
                "applicationCategory": "LifestyleApplication",
                "description": "Daily motivational quotes, a habit tracker with real day-by-day streaks, a 25-minute focus timer and a motivation coach chat. Free with a small banner ad; Momentum Pro removes ads and lifts the daily limit on the live AI coach.",
                "url": BASE,
                "installUrl": PLAY,
                "downloadUrl": PLAY,
                "image": BASE + "icon-512.png",
                "featureList": [
                    "Daily motivational quote",
                    "Habit tracker with day-by-day streaks",
                    "25-minute focus (Pomodoro) timer",
                    "Motivation coach chat with built-in offline replies",
                    "On-device AI coach on phones with Gemini Nano",
                    "Live AI coach: a few replies a day free, without that daily limit with Momentum Pro",
                    "English and Hindi",
                    "Home screen widget",
                    "Optional morning quote and evening habit check-in reminders",
                    "Light and dark theme",
                    "No account needed; habits stored on the device",
                ],
                "offers": {"@type": "Offer", "price": "0", "priceCurrency": "INR"},
            },
            {
                "@type": "WebSite",
                "@id": BASE + "#website",
                "name": "Momentum",
                "url": BASE,
                "inLanguage": ["en-IN", "hi-IN"],
            },
            {"@type": "FAQPage", "mainEntity": faq_entities},
        ],
    }


# ---------------------------------------------------------------- quote pages
TAGS = {
    ("orig", "sa"): ("Sanskrit original", "मूल संस्कृत"),
    ("orig", "hi"): ("Original (Hindi)", "मूल"),
    ("orig", "ta"): ("Tamil original", "मूल तमिल"),
    ("orig", "la"): ("Latin original", "मूल लैटिन"),
    ("tr", "en"): ("English translation", "अंग्रेज़ी अनुवाद"),
    ("tr", "hi"): ("Hindi translation", "हिन्दी अनुवाद"),
}


def cite_plain(q):
    if q["who"] == "Momentum":
        return "Momentum"
    s = f'{q["who"]} ({q["who_hi"]})'
    if q["src"]:
        s += ", " + q["src"]
    return s


def share_text(q, url):
    parts = ["“" + " / ".join(text.split("\n")) + "”" for _, _, text in q["lines"]]
    parts.append("— " + cite_plain(q))
    return "\n".join(parts) + "\n\n" + url + "\nMomentum app: " + PLAY


def render_quote(q, topic, idx):
    qid = f'{topic["slug"]}-{idx}'
    url = canonical_for("quotes/" + topic["slug"] + ".html") + "#" + qid
    lines_html = []
    for kind, lang, text in q["lines"]:
        tag = TAGS.get((kind, lang))
        cls = {"orig": "q-orig", "tr": "q-tr", "main": "q-main"}[kind]
        tag_html = ""
        if tag:
            tag_html = f'<span class="q-tag">{pair(tag[0], tag[1])}</span>'
        body = "<br>".join(esc(x, quote=False) for x in text.split("\n"))
        lines_html.append(f'      <div class="q-line {cls}">{tag_html}<p lang="{lang}">{body}</p></div>')
    if q["who"] == "Momentum":
        cap = f'— <cite>Momentum</cite> <span class="note">({pair("original line", "हमारी अपनी पंक्ति")})</span>'
    else:
        src = ""
        if q["src"]:
            if q["src_hi"] != q["src"]:
                src = f', <span class="src">{pair(esc(q["src"], quote=False), esc(q["src_hi"], quote=False))}</span>'
            else:
                src = f', <span class="src">{esc(q["src"], quote=False)}</span>'
        cap = f'— <cite>{pair(esc(q["who"]), esc(q["who_hi"]))}</cite>{src}'
    text = share_text(q, url)
    wa = "https://wa.me/?text=" + urllib.parse.quote(text, safe="!~*'()")
    return f"""  <figure class="quote" id="{qid}" data-cite="{attr(cite_plain(q))}">
    <blockquote>
{chr(10).join(lines_html)}
    </blockquote>
    <figcaption>{cap}</figcaption>
    <div class="q-actions">
      <button type="button" class="q-btn js-only" data-quote-action="share">{ICONS["share"]}{pair("Share", "शेयर करें")}</button>
      <button type="button" class="q-btn js-only" data-quote-action="copy">{ICONS["copy"]}{pair("Copy", "कॉपी करें")}</button>
      <a class="q-btn q-wa" href="{attr(wa)}" target="_blank" rel="noopener">{ICONS["message"]}WhatsApp<span class="sr-only"> (opens in a new tab)</span></a>
    </div>
  </figure>"""


def policy_note():
    return P(
        "<strong>About these quotes:</strong> we name an author only when the line is well documented in their own writing or speeches, and we cite the work. Lines we wrote ourselves are labelled “— Momentum”. Hindi lines are our translations unless marked as the original.",
        "<strong>इन सुविचारों के बारे में:</strong> हम किसी लेखक का नाम तभी देते हैं जब वह पंक्ति उनके अपने लेखन या भाषणों में अच्छी तरह दर्ज हो, और हम स्रोत भी बताते हैं। हमारी अपनी लिखी पंक्तियों पर “— Momentum” लिखा है। हिन्दी पंक्तियाँ हमारा अनुवाद हैं, जब तक उन्हें मूल न बताया गया हो।",
    )


def topic_cards(c, exclude=None):
    items = []
    for t in TOPICS:
        if t["slug"] == exclude:
            continue
        items.append(
            f"""    <li><a class="topic-card" href="{c.u('quotes/' + t['slug'] + '.html')}">
      <strong>{bi(esc(t['name']), t['name_hi'])}</strong>
      <span class="desc">{bi(t['card'], t['card_hi'])}</span>
      <span class="count">{pair(str(len(t['quotes'])) + ' quotes', str(len(t['quotes'])) + ' सुविचार')}</span>
    </a></li>"""
        )
    return '<ul class="topic-grid">\n' + "\n".join(items) + "\n  </ul>"


def app_cta(en_h, hi_h, en_p, hi_p, id_):
    return f"""<section aria-labelledby="{id_}">
  <div class="wrap">
    <div class="cta-band">
      {H(2, en_h, hi_h, id=id_)}
      {P(en_p, hi_p)}
      <div class="cta-row">
        {play_button()}
      </div>
    </div>
  </div>
</section>"""


def breadcrumbs(c, topic=None):
    items = [f'<li><a href="{c.u("")}">{pair("Home", "होम")}</a></li>']
    if topic:
        items.append(f'<li><a href="{c.u("quotes/")}">{pair("Quotes", "सुविचार")}</a></li>')
        items.append(f'<li aria-current="page">{pair(esc(topic["name"]), topic["name_hi"])}</li>')
    else:
        items.append(f'<li aria-current="page">{pair("Quotes", "सुविचार")}</li>')
    return f'<nav class="crumbs" aria-label="Breadcrumb"><ol>{"".join(items)}</ol></nav>'


def breadcrumb_ld(topic=None):
    els = [{"@type": "ListItem", "position": 1, "name": "Home", "item": BASE},
           {"@type": "ListItem", "position": 2, "name": "Quotes", "item": BASE + "quotes/"}]
    if topic:
        els.append({"@type": "ListItem", "position": 3, "name": topic["name"],
                    "item": canonical_for("quotes/" + topic["slug"] + ".html")})
    return {"@context": "https://schema.org", "@type": "BreadcrumbList", "itemListElement": els}


def topic_page(t):
    def body(c):
        quotes = "\n".join(render_quote(q, t, i + 1) for i, q in enumerate(t["quotes"]))
        return f"""<section class="page-hero" aria-labelledby="topic-title">
  <div class="wrap">
    {breadcrumbs(c, t)}
    <h1 id="topic-title"><span class="en">{esc(t['h1'])} <span class="gradient-text">in English &amp; Hindi</span></span><span class="hi" lang="hi">{t['h1_hi']} — हिन्दी और अंग्रेज़ी में</span></h1>
    {P(esc(t['intro'], quote=False), t['intro_hi'], 'lead')}
    <div class="policy-note">{policy_note()}</div>
  </div>
</section>

<section aria-label="{attr(t['name'])} quotes" style="padding-top:8px">
  <div class="wrap">
    <div class="q-list">
{quotes}
    </div>
    <div class="tip practice">
      {H(2, "Put it into practice", "इसे अमल में लाइए")}
      {P(esc(t['practice'], quote=False), t['practice_hi'])}
    </div>
  </div>
</section>

{app_cta("Turn a good quote into a daily habit", "अच्छे विचार को रोज़ की आदत बनाइए",
         "Momentum shows you a new quote every day, tracks your habits with honest streaks and gives you a 25-minute focus timer. Free on Android, no account needed.",
         "Momentum आपको हर दिन एक नया सुविचार दिखाता है, आपकी आदतों की सच्ची स्ट्रीक रखता है और 25 मिनट का फ़ोकस टाइमर देता है। Android पर मुफ़्त, कोई अकाउंट नहीं चाहिए।",
         "topic-cta")}

<section class="section-alt" aria-labelledby="more-topics">
  <div class="wrap">
    {H(2, "More quote topics", "और विषयों पर सुविचार", id="more-topics")}
  {topic_cards(c, exclude=t['slug'])}
    <p style="margin-top:20px"><a href="{c.u('quotes/')}">{pair("See all quote topics", "सभी विषय देखें")}</a></p>
  </div>
</section>"""

    return page("quotes/" + t["slug"] + ".html", t["title"], t["desc"], body, current="quotes",
                jsonld=breadcrumb_ld(t))


def quotes_hub():
    total = sum(len(t["quotes"]) for t in TOPICS)

    def body(c):
        return f"""<section class="page-hero" aria-labelledby="hub-title">
  <div class="wrap">
    {breadcrumbs(c)}
    <h1 id="hub-title"><span class="en">Motivational Quotes <span class="gradient-text">in English &amp; Hindi</span></span><span class="hi" lang="hi">प्रेरक सुविचार — हिन्दी और अंग्रेज़ी में</span></h1>
    {P(f"{total} short, honest quotes for discipline, studying, fitness, mornings, focus and not giving up. Each one comes with a Hindi or English translation, its real source, and buttons to copy it or share it on WhatsApp.",
       f"अनुशासन, पढ़ाई, फ़िटनेस, सुबह, एकाग्रता और हार न मानने पर {total} छोटे और सच्चे सुविचार। हर सुविचार के साथ हिन्दी या अंग्रेज़ी अनुवाद, उसका असली स्रोत, और कॉपी करने या WhatsApp पर शेयर करने के बटन।", "lead")}
  </div>
</section>

<section aria-labelledby="topics-title" style="padding-top:8px">
  <div class="wrap">
    {H(2, "Choose a topic", "विषय चुनिए", id="topics-title")}
  {topic_cards(c)}
  </div>
</section>

<section class="section-alt" aria-labelledby="policy-title">
  <div class="narrow">
    {H(2, "How we choose quotes", "हम सुविचार कैसे चुनते हैं", id="policy-title")}
    {P("The internet is full of famous names attached to lines they never said. We only name an author when the quote is well documented in their own writing or speeches — and we tell you the work it comes from, such as the Bhagavad Gita, Kabir's dohas, Swami Vivekananda's Raja Yoga or Seneca's letters.",
       "इंटरनेट पर बहुत-सी पंक्तियाँ मशहूर लोगों के नाम से चलती हैं जो उन्होंने कभी कही ही नहीं। हम लेखक का नाम तभी देते हैं जब वह सुविचार उनके अपने लेखन या भाषणों में अच्छी तरह दर्ज हो — और हम स्रोत भी बताते हैं, जैसे भगवद्गीता, कबीर के दोहे, स्वामी विवेकानंद का राजयोग या सेनेका के पत्र।")}
    {P("Where we weren't sure, we wrote our own lines instead and labelled them “— Momentum”. Hindi lines are our translations, except where the Hindi is the original (like a Kabir doha) — then the English is the translation. Verses from the Gita are shown in Sanskrit with English and Hindi translations.",
       "जहाँ हमें पक्का भरोसा नहीं था, वहाँ हमने अपनी पंक्तियाँ लिखीं और उन पर “— Momentum” लिखा। हिन्दी पंक्तियाँ हमारा अनुवाद हैं, सिवाय वहाँ के जहाँ हिन्दी ही मूल है (जैसे कबीर का दोहा) — तब अंग्रेज़ी अनुवाद है। गीता के श्लोक संस्कृत में, अंग्रेज़ी और हिन्दी अनुवाद के साथ दिए गए हैं।")}
  </div>
</section>

{app_cta("Get a new quote every day", "हर दिन एक नया सुविचार पाइए",
         "Momentum puts a fresh quote on your home screen each day — plus a habit tracker with real streaks and a 25-minute focus timer.",
         "Momentum हर दिन आपकी होम स्क्रीन पर एक नया सुविचार दिखाता है — साथ में सच्ची स्ट्रीक वाला हैबिट ट्रैकर और 25 मिनट का फ़ोकस टाइमर।",
         "hub-cta")}"""

    return page("quotes/index.html",
                "Motivational Quotes in English & Hindi | प्रेरक सुविचार – Momentum",
                f"{total} motivational quotes in English and Hindi on discipline, study, fitness, mornings, focus and never giving up — with real sources and WhatsApp sharing. प्रेरक सुविचार हिन्दी में।",
                body, current="quotes", jsonld=breadcrumb_ld())


# ---------------------------------------------------------------- legal pages
CONTACT_TODO = "<!-- TODO(owner): replace support@momentum.example with your real support email before launch (it must match the contact email in your Google Play listing). -->"
CONTACT_LINK = '<a href="mailto:support@momentum.example">support@momentum.example</a>'

PRIVACY_SECTIONS = [
    ("summary", "In short", "संक्षेप में",
     """<ul>
<li>There is no account: you never sign up or log in.</li>
<li>Your habits, streaks, settings and reminders are stored only on your phone.</li>
<li>If you use the live AI coach, the chat messages you send go to the Momentum coach server and are passed to xAI (Grok) to write a reply. We don't keep them after the reply is generated; xAI keeps them for up to 30 days to check for misuse.</li>
<li>The free version shows ads from Google AdMob, which may use your device's advertising ID.</li>
<li>Momentum Pro payments are handled by Google Play. We never see your card or bank details.</li>
</ul>""",
     """<ul>
<li>कोई अकाउंट नहीं है: आपको कभी साइन-अप या लॉगिन नहीं करना पड़ता।</li>
<li>आपकी आदतें, स्ट्रीक, सेटिंग्स और रिमाइंडर सिर्फ़ आपके फ़ोन में सेव रहते हैं।</li>
<li>अगर आप लाइव AI कोच का उपयोग करते हैं, तो आपके भेजे गए चैट मैसेज Momentum कोच सर्वर पर जाते हैं और जवाब लिखने के लिए xAI (Grok) को भेजे जाते हैं। जवाब बनने के बाद हम उन्हें नहीं रखते; xAI ग़लत इस्तेमाल की जाँच के लिए उन्हें ज़्यादा से ज़्यादा 30 दिन तक रखता है।</li>
<li>फ़्री वर्ज़न में Google AdMob के विज्ञापन दिखते हैं, जो आपके डिवाइस की विज्ञापन आईडी (advertising ID) का उपयोग कर सकते हैं।</li>
<li>Momentum Pro का भुगतान Google Play संभालता है। हम आपके कार्ड या बैंक की जानकारी कभी नहीं देखते।</li>
</ul>"""),
    ("on-device", "Information stored only on your device", "जानकारी जो सिर्फ़ आपके डिवाइस पर रहती है",
     """<p>Momentum saves the following on your phone so the app can work: the habits you add and the days you complete them (used to calculate streaks), your settings such as language and light or dark theme, your reminder preferences, your focus timer and how many focus sessions you finished today, and how many free live coach replies you have used today. The home screen widget shows your habits and the day's quote from this same on-device data. This information is not sent to us or to anyone else, and we cannot see it.</p>
<p>When you share a quote or a streak, the text or picture is handed to the app you choose in Android's share sheet; what happens next is up to that app.</p>
<p>You can delete it at any time by clearing the app's storage in Android settings or by uninstalling the app. If Android's own backup is turned on for your Google account, Android may include app data in that backup; that backup is controlled by Google and your device settings, not by us.</p>""",
     """<p>ऐप ठीक से चल सके, इसके लिए Momentum आपके फ़ोन पर ये चीज़ें सेव करता है: आपकी जोड़ी गई आदतें और जिन दिनों आपने उन्हें पूरा किया (स्ट्रीक गिनने के लिए), आपकी सेटिंग्स जैसे भाषा और लाइट या डार्क थीम, आपकी रिमाइंडर से जुड़ी पसंद, आपका फ़ोकस टाइमर और आज पूरे हुए फ़ोकस सत्रों की गिनती, और आज आपने कितने मुफ़्त लाइव कोच जवाब इस्तेमाल किए। होम स्क्रीन विजेट आपकी आदतें और दिन का सुविचार इसी डिवाइस पर रखे डेटा से दिखाता है। यह जानकारी न हमें भेजी जाती है, न किसी और को, और हम इसे देख नहीं सकते।</p>
<p>जब आप कोई सुविचार या स्ट्रीक शेयर करते हैं, तो वह टेक्स्ट या तस्वीर Android की शेयर शीट में आपके चुने हुए ऐप को दी जाती है; उसके बाद क्या होता है, यह उस ऐप पर निर्भर है।</p>
<p>आप Android सेटिंग्स में ऐप का स्टोरेज साफ़ करके या ऐप अनइंस्टॉल करके इसे कभी भी मिटा सकते हैं। अगर आपके Google अकाउंट के लिए Android का अपना बैकअप चालू है, तो Android उस बैकअप में ऐप का डेटा शामिल कर सकता है; वह बैकअप Google और आपकी डिवाइस सेटिंग्स से नियंत्रित होता है, हमसे नहीं।</p>"""),
    ("reminders", "Reminders", "रिमाइंडर",
     """<p>Daily reminders are optional. They are scheduled on your phone. The evening check-in only appears if you still have habits left for the day; that check happens on your device, and nothing is sent to us.</p>""",
     """<p>रोज़ के रिमाइंडर वैकल्पिक हैं और आपके फ़ोन पर ही शेड्यूल होते हैं। शाम की याद सिर्फ़ तब आती है जब उस दिन की कुछ आदतें बाकी हों; यह जाँच आपके डिवाइस पर ही होती है और हमें कुछ नहीं भेजा जाता।</p>"""),
    ("coach", "The coach chat", "कोच चैट",
     """<p>The chat screen always shows who is answering: “Offline mode”, “On-device AI” or “Live coach”.</p>
<p><strong>Built-in coach.</strong> When you're offline, or when no AI coach is available, the coach answers with replies built into the app. These conversations stay on your device.</p>
<p><strong>On-device AI coach.</strong> Some phones include Google's on-device AI model (Gemini Nano). On those phones Momentum can ask that model to write the reply. This happens on your phone: your messages are not sent to us, to xAI or to anyone else.</p>
<p><strong>Safety message.</strong> If a message contains words that suggest you may be thinking of harming yourself, the app shows a fixed message with emergency and helpline numbers instead of an AI reply. This check happens on your phone, and that message is not sent to the live coach.</p>
<p><strong>Live AI coach.</strong> The live coach answers a few messages a day in the free version, and without that limit with Momentum Pro. When you send a message to the live coach, your chat messages are sent over the internet to the Momentum coach server, which forwards them to xAI (Grok) to generate a reply. The reply is then sent back to your phone.</p>
<!-- TODO(owner): the next paragraph gives xAI's default for API accounts, read in December 2026 at https://docs.grok.com/docs/resources/faq-api/security : requests and replies stored for 30 days, not used for training without permission. Check it again before launch. Change the sentence, in both languages, if you switch on zero data retention in the xAI console or ever allow xAI to train on your API data. -->
<p>We do not store your chat messages on our server beyond the brief processing needed to get a reply, and we don't use them for advertising or sell them. xAI processes the messages to generate the reply under its own terms and <a href="https://x.ai/legal/privacy-policy">privacy policy</a>. xAI keeps the messages and its reply for up to 30 days to check for misuse, then deletes them, and does not use them to train its AI models.</p>
<!-- TODO(owner): reported replies stay in the coach server's log for as long as your host keeps logs (Google Cloud: 30 days unless you change it). Change "30 days" in the next paragraph, in both languages, if yours differs. -->
<p><strong>Reporting a reply.</strong> Every reply written by AI has a Report button under it. If you use it, that one reply, the reason you choose, which coach wrote it (the live coach or the one on your phone) and the app's language are sent to the Momentum coach server, so that we can see what went wrong and improve the coach. This is the only time a reply from the on-device coach leaves your phone. Your own messages are never sent with a report. We keep reported replies for up to 30 days.</p>
<p>Please don't share sensitive personal information in the chat — for example passwords, ID numbers, financial details or health information.</p>""",
     """<p>चैट स्क्रीन हमेशा बताती है कि जवाब कौन दे रहा है: “ऑफ़लाइन मोड”, “ऑन-डिवाइस AI” या “लाइव कोच”।</p>
<p><strong>बिल्ट-इन कोच।</strong> जब आप ऑफ़लाइन हों, या कोई AI कोच उपलब्ध न हो, तब कोच ऐप में पहले से मौजूद जवाब देता है। ये बातचीत आपके डिवाइस पर ही रहती है।</p>
<p><strong>ऑन-डिवाइस AI कोच।</strong> कुछ फ़ोन में Google का ऑन-डिवाइस AI मॉडल (Gemini Nano) होता है। ऐसे फ़ोन पर Momentum जवाब लिखने के लिए उसी मॉडल का उपयोग कर सकता है। यह सब आपके फ़ोन पर ही होता है: आपके मैसेज न हमें भेजे जाते हैं, न xAI को, न किसी और को।</p>
<p><strong>सुरक्षा संदेश।</strong> अगर किसी मैसेज में ऐसे शब्द हों जिनसे लगे कि आप ख़ुद को नुक़सान पहुँचाने के बारे में सोच रहे हैं, तो ऐप AI जवाब की जगह आपातकालीन और हेल्पलाइन नंबरों वाला एक तय संदेश दिखाता है। यह जाँच आपके फ़ोन पर होती है, और वह मैसेज लाइव कोच को नहीं भेजा जाता।</p>
<p><strong>लाइव AI कोच।</strong> फ़्री वर्ज़न में लाइव कोच रोज़ कुछ मैसेज का जवाब देता है, और Momentum Pro में यह सीमा नहीं रहती। जब आप लाइव कोच को मैसेज भेजते हैं, तो आपके चैट मैसेज इंटरनेट के ज़रिए Momentum कोच सर्वर पर भेजे जाते हैं, जो जवाब बनाने के लिए उन्हें xAI (Grok) को आगे भेजता है। फिर जवाब आपके फ़ोन पर वापस आता है।</p>
<p>जवाब पाने के लिए ज़रूरी थोड़ी-सी प्रोसेसिंग के अलावा हम आपके चैट मैसेज अपने सर्वर पर नहीं रखते, और न ही उन्हें विज्ञापन के लिए इस्तेमाल करते हैं या बेचते हैं। xAI जवाब बनाने के लिए मैसेज को अपनी शर्तों और <a href="https://x.ai/legal/privacy-policy">गोपनीयता नीति</a> के तहत प्रोसेस करता है। xAI ग़लत इस्तेमाल की जाँच के लिए इन मैसेज और अपने जवाब को ज़्यादा से ज़्यादा 30 दिन तक रखता है, फिर मिटा देता है, और इन्हें अपने AI मॉडल को सिखाने (ट्रेनिंग) के लिए इस्तेमाल नहीं करता।</p>
<p><strong>जवाब की रिपोर्ट।</strong> AI के लिखे हर जवाब के नीचे “रिपोर्ट करें” बटन होता है। इसे इस्तेमाल करने पर वही एक जवाब, आपका चुना हुआ कारण, जवाब किस कोच ने लिखा (लाइव कोच या आपके फ़ोन वाला) और ऐप की भाषा Momentum कोच सर्वर पर भेजी जाती है, ताकि हम देख सकें कि क्या ग़लत हुआ और कोच को बेहतर बना सकें। सिर्फ़ इसी स्थिति में ऑन-डिवाइस कोच का कोई जवाब आपके फ़ोन से बाहर जाता है। रिपोर्ट के साथ आपके अपने मैसेज कभी नहीं भेजे जाते। रिपोर्ट किए गए जवाब हम ज़्यादा से ज़्यादा 30 दिन तक रखते हैं।</p>
<p>कृपया चैट में संवेदनशील निजी जानकारी साझा न करें — जैसे पासवर्ड, पहचान-पत्र नंबर, आर्थिक जानकारी या स्वास्थ्य से जुड़ी बातें।</p>"""),
    ("rate-limits", "Rate limiting on the coach server", "कोच सर्वर पर रेट-लिमिट",
     """<!-- TODO(owner): if your hosting provider keeps request logs (for example IP addresses), mention it in this section. -->
<p>To keep the live coach available for everyone and to prevent abuse, the coach server keeps short-lived counters of how many requests arrive from each IP address. These counters expire automatically after a short time and are not used for anything else. Apart from these counters, the server does not keep a record of who you are or what you wrote.</p>""",
     """<p>लाइव कोच सबके लिए उपलब्ध रहे और उसका दुरुपयोग न हो, इसके लिए कोच सर्वर कुछ समय के लिए यह गिनती रखता है कि हर IP पते से कितने अनुरोध आए। ये काउंटर थोड़े समय बाद अपने-आप ख़त्म हो जाते हैं और किसी और काम में इस्तेमाल नहीं होते। इन काउंटरों के अलावा सर्वर यह रिकॉर्ड नहीं रखता कि आप कौन हैं या आपने क्या लिखा।</p>"""),
    ("ads", "Ads in the free version", "फ़्री वर्ज़न में विज्ञापन",
     """<p>The free version of Momentum shows a small banner ad served by Google AdMob. To show and measure ads, limit how often you see them and prevent fraud, Google may collect and use information such as your device's advertising ID, IP address, device and app information, and how you interact with ads. Depending on your settings, ads may be personalised. Where the law requires it (for example in the European Economic Area and the UK), the app asks for your consent with Google's consent form before any ad is requested, and you can change your choice later under Settings → Ad privacy choices.</p>
<p>You can reset your advertising ID or opt out of ad personalisation in your Android settings (usually Settings → Privacy → Ads, or Settings → Google → Ads; the exact path depends on your phone). Learn more in <a href="https://policies.google.com/technologies/partner-sites">how Google uses information from sites or apps that use its services</a> and the <a href="https://policies.google.com/privacy">Google Privacy Policy</a>.</p>
<p>With Momentum Pro, ads are not shown.</p>""",
     """<p>Momentum के फ़्री वर्ज़न में Google AdMob का एक छोटा बैनर विज्ञापन दिखता है। विज्ञापन दिखाने और मापने, आप उन्हें कितनी बार देखें इसे सीमित करने, और धोखाधड़ी रोकने के लिए Google आपके डिवाइस की विज्ञापन आईडी, IP पता, डिवाइस और ऐप की जानकारी, और आप विज्ञापनों से कैसे इंटरैक्ट करते हैं — ऐसी जानकारी जमा और इस्तेमाल कर सकता है। आपकी सेटिंग्स के अनुसार विज्ञापन व्यक्तिगत (personalised) हो सकते हैं। जहाँ क़ानूनन ज़रूरी है (जैसे यूरोपीय आर्थिक क्षेत्र और यूके में), वहाँ कोई भी विज्ञापन माँगने से पहले ऐप Google के सहमति फ़ॉर्म से आपकी सहमति लेता है, और आप बाद में Settings → विज्ञापन गोपनीयता विकल्प में अपनी पसंद बदल सकते हैं।</p>
<p>आप अपनी Android सेटिंग्स में विज्ञापन आईडी रीसेट कर सकते हैं या व्यक्तिगत विज्ञापन बंद कर सकते हैं (आमतौर पर Settings → Privacy → Ads, या Settings → Google → Ads; सही रास्ता आपके फ़ोन पर निर्भर करता है)। ज़्यादा जानने के लिए देखें: <a href="https://policies.google.com/technologies/partner-sites">Google अपनी सेवाएँ इस्तेमाल करने वाली साइटों या ऐप्स की जानकारी कैसे उपयोग करता है</a> और <a href="https://policies.google.com/privacy">Google की गोपनीयता नीति</a>।</p>
<p>Momentum Pro में विज्ञापन नहीं दिखते।</p>"""),
    ("purchases", "Purchases", "ख़रीदारी",
     """<p>Momentum Pro is a subscription sold through Google Play. Google processes your payment and manages billing, renewals and cancellations under the <a href="https://policies.google.com/privacy">Google Privacy Policy</a>. We never receive your card, UPI or bank details. The app only receives confirmation from Google Play about whether your subscription is active, so it can unlock Pro features.</p>""",
     """<p>Momentum Pro एक सब्सक्रिप्शन है जो Google Play के ज़रिए बिकता है। आपका भुगतान Google प्रोसेस करता है और <a href="https://policies.google.com/privacy">Google की गोपनीयता नीति</a> के तहत बिलिंग, रिन्यूअल और रद्द करने का प्रबंधन करता है। हमें आपके कार्ड, UPI या बैंक की जानकारी कभी नहीं मिलती। Pro फ़ीचर खोलने के लिए ऐप को Google Play से सिर्फ़ यह पुष्टि मिलती है कि आपका सब्सक्रिप्शन चालू है या नहीं।</p>"""),
    ("not-collected", "What we don't collect", "हम क्या जमा नहीं करते",
     """<p>Momentum does not ask for your name, email address, phone number, contacts, photos or precise location, and there is no account to create.</p>""",
     """<p>Momentum आपका नाम, ईमेल पता, फ़ोन नंबर, कॉन्टैक्ट, फ़ोटो या सटीक लोकेशन नहीं माँगता, और कोई अकाउंट बनाना नहीं पड़ता।</p>"""),
    ("sharing", "Sharing and selling", "जानकारी साझा करना और बेचना",
     """<p>We do not sell your personal information. Information leaves your device only in the ways described above: chat messages you send to the live AI coach (passed to xAI to generate a reply), a coach reply you choose to report, information collected by Google AdMob in the free version, and purchase handling by Google Play. We may disclose information if the law requires it.</p>""",
     """<p>हम आपकी निजी जानकारी नहीं बेचते। जानकारी आपके डिवाइस से सिर्फ़ ऊपर बताए गए तरीकों से बाहर जाती है: लाइव AI कोच को भेजे गए चैट मैसेज (जवाब बनाने के लिए xAI को भेजे जाते हैं), कोच का वह जवाब जिसकी आप रिपोर्ट करते हैं, फ़्री वर्ज़न में Google AdMob द्वारा जमा की गई जानकारी, और Google Play द्वारा ख़रीदारी का प्रबंधन। क़ानून की माँग होने पर हम जानकारी साझा कर सकते हैं।</p>"""),
    ("children", "Children", "बच्चे",
     """<p>Momentum is not directed at children under 13, and we do not knowingly collect personal information from children under 13. If you believe a child has provided personal information through the app, please contact us and we will help.</p>""",
     """<p>Momentum 13 साल से कम उम्र के बच्चों के लिए नहीं बनाया गया है, और हम जान-बूझकर 13 साल से कम उम्र के बच्चों की निजी जानकारी जमा नहीं करते। अगर आपको लगता है कि किसी बच्चे ने ऐप के ज़रिए निजी जानकारी दी है, तो कृपया हमसे संपर्क करें, हम मदद करेंगे।</p>"""),
    ("security", "Security", "सुरक्षा",
     """<p>Most of your data never leaves your phone. For the data that does, we keep what we handle to the minimum needed to provide the feature. No method of transmission or storage is completely secure, but we work to protect the information we process.</p>""",
     """<p>आपका ज़्यादातर डेटा कभी आपके फ़ोन से बाहर नहीं जाता। जो डेटा बाहर जाता है, उसे हम फ़ीचर देने के लिए ज़रूरी न्यूनतम मात्रा तक ही सीमित रखते हैं। डेटा भेजने या रखने का कोई भी तरीका पूरी तरह सुरक्षित नहीं होता, लेकिन हम जो जानकारी प्रोसेस करते हैं उसकी सुरक्षा की पूरी कोशिश करते हैं।</p>"""),
    ("website", "This website", "यह वेबसाइट",
     """<p>This website doesn't use cookies, analytics or tracking scripts. It remembers your language choice (English, Hindi or both) in your browser's local storage, which stays on your device. Fonts for Hindi text are loaded from Google Fonts, so your browser connects to Google's servers to download them. The site is hosted on GitHub Pages, which may log technical information such as IP addresses for security; see the <a href="https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement">GitHub General Privacy Statement</a>.</p>""",
     """<p>यह वेबसाइट कुकी, एनालिटिक्स या ट्रैकिंग स्क्रिप्ट का उपयोग नहीं करती। यह आपकी भाषा की पसंद (अंग्रेज़ी, हिन्दी या दोनों) आपके ब्राउज़र के लोकल स्टोरेज में याद रखती है, जो आपके डिवाइस पर ही रहता है। हिन्दी टेक्स्ट के फ़ॉन्ट Google Fonts से लोड होते हैं, इसलिए उन्हें डाउनलोड करने के लिए आपका ब्राउज़र Google के सर्वर से जुड़ता है। यह साइट GitHub Pages पर होस्ट है, जो सुरक्षा के लिए IP पते जैसी तकनीकी जानकारी लॉग कर सकता है; देखें <a href="https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement">GitHub General Privacy Statement</a>।</p>"""),
    ("choices", "Your choices", "आपके विकल्प",
     """<ul>
<li>Turn reminders on or off in the app at any time.</li>
<li>Use only the built-in coach if you don't want any chat messages to leave your phone.</li>
<li>Reset your advertising ID or opt out of personalised ads in Android settings — or subscribe to Momentum Pro, which removes ads.</li>
<li>Delete all app data by clearing the app's storage or uninstalling it.</li>
</ul>""",
     """<ul>
<li>ऐप में कभी भी रिमाइंडर चालू या बंद करें।</li>
<li>अगर आप नहीं चाहते कि कोई भी चैट मैसेज आपके फ़ोन से बाहर जाए, तो सिर्फ़ बिल्ट-इन कोच का उपयोग करें।</li>
<li>Android सेटिंग्स में अपनी विज्ञापन आईडी रीसेट करें या व्यक्तिगत विज्ञापन बंद करें — या Momentum Pro लें, जिसमें विज्ञापन नहीं होते।</li>
<li>ऐप का स्टोरेज साफ़ करके या उसे अनइंस्टॉल करके ऐप का सारा डेटा मिटाएँ।</li>
</ul>"""),
    ("changes", "Changes to this policy", "इस नीति में बदलाव",
     """<p>If we change this policy, we'll update this page and the effective date at the top. If a change is significant, we'll say so clearly on this page.</p>""",
     """<p>अगर हम इस नीति में बदलाव करते हैं, तो हम इस पेज और ऊपर दी गई प्रभावी तिथि को अपडेट करेंगे। अगर कोई बदलाव बड़ा है, तो हम इस पेज पर उसे साफ़-साफ़ बताएँगे।</p>"""),
    ("contact", "Contact", "संपर्क",
     f"""{CONTACT_TODO}
<p>Questions about privacy, or a request about your data? Email us at {CONTACT_LINK}.</p>""",
     f"""<p>गोपनीयता से जुड़ा कोई सवाल है, या अपने डेटा के बारे में कोई अनुरोध? हमें {CONTACT_LINK} पर ईमेल करें।</p>"""),
]

TERMS_SECTIONS = [
    ("what", "What Momentum is", "Momentum क्या है",
     "<p>Momentum is a motivation and habit app: a daily quote, a habit tracker with streaks, a focus timer, optional reminders and a coach chat. We may improve, change or remove features over time.</p>",
     "<p>Momentum प्रेरणा और आदतों का एक ऐप है: रोज़ का सुविचार, स्ट्रीक वाला हैबिट ट्रैकर, फ़ोकस टाइमर, वैकल्पिक रिमाइंडर और कोच चैट। समय के साथ हम फ़ीचर बेहतर कर सकते हैं, बदल सकते हैं या हटा सकते हैं।</p>"),
    ("coach", "Coach replies are encouragement, not advice", "कोच के जवाब हौसला हैं, सलाह नहीं",
     "<p>The coach — both the built-in replies and the live AI coach — is there to motivate you. It is not a doctor, therapist, lawyer or financial adviser, and its replies are not professional advice. Live AI replies are generated automatically and can be wrong or unsuitable, so please use your own judgement.</p>\n<p>If you are in crisis or thinking about harming yourself, contact local emergency services or someone you trust right away. In India, call 112 in an emergency, or the Tele-MANAS mental health helpline on 14416.</p>",
     "<p>कोच — बिल्ट-इन जवाब और लाइव AI कोच दोनों — आपका हौसला बढ़ाने के लिए है। यह डॉक्टर, थेरेपिस्ट, वकील या वित्तीय सलाहकार नहीं है, और इसके जवाब पेशेवर सलाह नहीं हैं। लाइव AI के जवाब अपने-आप बनते हैं और ग़लत या अनुपयुक्त हो सकते हैं, इसलिए कृपया अपनी समझ से काम लें।</p>\n<p>अगर आप संकट में हैं या ख़ुद को नुकसान पहुँचाने के बारे में सोच रहे हैं, तो तुरंत स्थानीय आपातकालीन सेवाओं या किसी भरोसेमंद व्यक्ति से संपर्क करें। भारत में आपात स्थिति में 112 पर, या Tele-MANAS मानसिक स्वास्थ्य हेल्पलाइन 14416 पर कॉल करें।</p>"),
    ("pro", "Momentum Pro subscription", "Momentum Pro सब्सक्रिप्शन",
     """<ul>
<li>Momentum Pro is an optional subscription that removes ads and removes the free version's daily limit on live AI coach replies.</li>
<li>The live coach has fair-use limits that keep the service running for everyone, such as a maximum number of replies in a minute and in a day. If one is reached, the coach answers with its built-in replies until the limit resets.</li>
<li>It is purchased and billed through your Google Play account. The price is shown in Google Play before you confirm.</li>
<li>The subscription renews automatically until you cancel. You can cancel anytime in Google Play → Payments &amp; subscriptions → Subscriptions; Pro stays active until the end of the period you've already paid for. Uninstalling the app does not cancel it.</li>
<li>Refunds are handled by Google Play under <a href="https://support.google.com/googleplay/answer/2479637">Google Play's refund policies</a>.</li>
<li>If we change what Pro includes or its price, Google Play will notify you where required.</li>
</ul>""",
     """<ul>
<li>Momentum Pro एक वैकल्पिक सब्सक्रिप्शन है जो विज्ञापन हटाता है और लाइव AI कोच के जवाबों पर फ़्री वर्ज़न वाली रोज़ की सीमा हटा देता है।</li>
<li>लाइव कोच पर उचित उपयोग की सीमाएँ लागू हैं ताकि सेवा सबके लिए चलती रहे, जैसे एक मिनट और एक दिन में जवाबों की अधिकतम संख्या। कोई सीमा पूरी होने पर, उसके दोबारा शुरू होने तक कोच अपने बिल्ट-इन जवाब देता है।</li>
<li>इसे आपके Google Play अकाउंट से ख़रीदा जाता है और बिल भी वहीं बनता है। पुष्टि करने से पहले Google Play में कीमत दिखाई जाती है।</li>
<li>जब तक आप रद्द न करें, सब्सक्रिप्शन अपने-आप रिन्यू होता है। आप इसे कभी भी Google Play → Payments &amp; subscriptions → Subscriptions में जाकर रद्द कर सकते हैं; Pro उस अवधि के अंत तक चालू रहता है जिसका भुगतान आप कर चुके हैं। ऐप अनइंस्टॉल करने से सब्सक्रिप्शन रद्द नहीं होता।</li>
<li>रिफ़ंड Google Play अपनी <a href="https://support.google.com/googleplay/answer/2479637">रिफ़ंड नीतियों</a> के तहत संभालता है।</li>
<li>अगर हम Pro में शामिल चीज़ें या उसकी कीमत बदलते हैं, तो ज़रूरत होने पर Google Play आपको सूचित करेगा।</li>
</ul>"""),
    ("ads", "Free version and ads", "फ़्री वर्ज़न और विज्ञापन",
     "<p>The free version is supported by a small banner ad from Google AdMob. Our {privacy} explains how ads use data.</p>",
     "<p>फ़्री वर्ज़न Google AdMob के एक छोटे बैनर विज्ञापन से चलता है। विज्ञापन डेटा का उपयोग कैसे करते हैं, यह हमारी {privacy_hi} में बताया गया है।</p>"),
    ("fair-use", "Fair use of the live coach", "लाइव कोच का उचित उपयोग",
     "<p>Please don't use the live coach to create harmful, illegal or abusive content, to harass others, or to overload, attack or reverse-engineer the service. To keep it available for everyone, the number of messages may be limited, and we may restrict access if it's misused.</p>",
     "<p>कृपया लाइव कोच का उपयोग हानिकारक, ग़ैर-क़ानूनी या अपमानजनक सामग्री बनाने, दूसरों को परेशान करने, या सेवा पर ज़रूरत से ज़्यादा बोझ डालने, हमला करने या उसे रिवर्स-इंजीनियर करने के लिए न करें। सेवा सबके लिए उपलब्ध रहे, इसके लिए मैसेज की संख्या सीमित की जा सकती है, और दुरुपयोग होने पर हम पहुँच रोक सकते हैं।</p>"),
    ("data", "Your data and your device", "आपका डेटा और आपका डिवाइस",
     "<p>Your habits are stored only on your phone — there is no account and we keep no copy. If you uninstall the app, clear its data or lose your phone, we can't restore your habits or streaks.</p>",
     "<p>आपकी आदतें सिर्फ़ आपके फ़ोन में रहती हैं — कोई अकाउंट नहीं है और हम उनकी कोई कॉपी नहीं रखते। अगर आप ऐप अनइंस्टॉल करते हैं, उसका डेटा साफ़ करते हैं या फ़ोन खो जाता है, तो हम आपकी आदतें या स्ट्रीक वापस नहीं ला सकते।</p>"),
    ("content", "Quotes and content", "सुविचार और सामग्री",
     "<p>Quotes in the app and on this website are attributed to their authors where the source is well established; lines we wrote ourselves are marked as Momentum. The Momentum name, logo, app and original content belong to us. You're welcome to share individual quotes with friends, but please don't copy the app or present our original content as your own.</p>",
     "<p>ऐप और इस वेबसाइट के सुविचार उनके लेखकों के नाम से तभी दिए गए हैं जब स्रोत अच्छी तरह स्थापित हो; हमारी अपनी लिखी पंक्तियों पर Momentum लिखा है। Momentum का नाम, लोगो, ऐप और मूल सामग्री हमारी है। आप दोस्तों के साथ अलग-अलग सुविचार ज़रूर शेयर करें, लेकिन कृपया ऐप की नकल न करें या हमारी मूल सामग्री को अपना बताकर पेश न करें।</p>"),
    ("warranty", "No guarantees", "कोई गारंटी नहीं",
     "<p>We work hard to keep Momentum reliable, but the app is provided “as is”, without guarantees that it will always be available, error-free or suited to your needs. Reminders depend on your phone's settings and may not always arrive — for example, when battery saver is on.</p>",
     "<p>हम Momentum को भरोसेमंद बनाए रखने की पूरी कोशिश करते हैं, लेकिन ऐप “जैसा है” के आधार पर दिया जाता है, इस गारंटी के बिना कि यह हमेशा उपलब्ध रहेगा, बिना ग़लती के चलेगा या आपकी हर ज़रूरत पूरी करेगा। रिमाइंडर आपके फ़ोन की सेटिंग्स पर निर्भर करते हैं और हो सकता है कि हमेशा न आएँ — जैसे बैटरी सेवर चालू होने पर।</p>"),
    ("liability", "Limitation of liability", "दायित्व की सीमा",
     "<p>To the extent the law allows, Momentum is not liable for indirect or consequential losses arising from your use of the app. Nothing in these terms limits any rights you have under consumer protection laws that cannot be excluded.</p>",
     "<p>क़ानून जितनी अनुमति देता है, उस हद तक Momentum ऐप के उपयोग से होने वाले अप्रत्यक्ष या परिणामी नुकसान के लिए ज़िम्मेदार नहीं है। इन शर्तों में कुछ भी उपभोक्ता संरक्षण क़ानूनों के तहत आपके उन अधिकारों को सीमित नहीं करता जिन्हें हटाया नहीं जा सकता।</p>"),
    ("changes", "Changes to these terms", "इन शर्तों में बदलाव",
     "<p>We may update these terms. When we do, we'll change the effective date at the top. If you keep using the app after a change, you accept the updated terms.</p>",
     "<p>हम इन शर्तों को अपडेट कर सकते हैं। ऐसा करने पर हम ऊपर दी गई प्रभावी तिथि बदल देंगे। बदलाव के बाद भी ऐप का उपयोग जारी रखने का मतलब है कि आप नई शर्तें स्वीकार करते हैं।</p>"),
    ("contact", "Contact", "संपर्क",
     f"""{CONTACT_TODO}
<p>Questions about these terms? Email {CONTACT_LINK}.</p>""",
     f"<p>इन शर्तों के बारे में कोई सवाल? {CONTACT_LINK} पर ईमेल करें।</p>"),
]


def legal_page(path, title, desc, h1, h1_hi, intro, intro_hi, sections):
    def body(c):
        link_en = f'<a href="{c.u("privacy.html")}">privacy policy</a>'
        link_hi = f'<a href="{c.u("privacy.html")}">गोपनीयता नीति</a>'
        parts = []
        for sid, hen, hhi, ben, bhi in sections:
            ben = ben.replace("{privacy}", link_en)
            bhi = bhi.replace("{privacy_hi}", link_hi)
            block = DIV(ben, bhi)
            if sid == "summary":
                block = f'<div class="summary">\n{block}\n</div>'
            parts.append(f'<section id="{sid}" style="padding:0">\n{H(2, hen, hhi)}\n{block}\n</section>')
        sections_html = "\n\n".join(parts)
        return f"""<article class="prose">
  <div class="narrow">
    <h1>{bi(h1, h1_hi)}</h1>
    {P("Effective date: 28 November 2026", "प्रभावी तिथि: 28 नवंबर 2026", "meta")}
    {P(intro, intro_hi)}
    {P("This page is available in English and Hindi. If the two versions ever differ, the English version applies.", "यह पेज अंग्रेज़ी और हिन्दी में उपलब्ध है। अगर दोनों में कभी कोई अंतर हो, तो अंग्रेज़ी संस्करण मान्य होगा।", "meta")}
{sections_html}
  </div>
</article>"""

    return page(path, title, desc, body)


def privacy_page():
    return legal_page(
        "privacy.html",
        "Privacy Policy – Momentum | गोपनीयता नीति",
        "How the Momentum app handles your information: habits stay on your phone, no account, live AI coach messages are processed only to generate a reply, ads by Google AdMob. Momentum की गोपनीयता नीति।",
        "Privacy Policy", "गोपनीयता नीति",
        "This privacy policy explains what information the Momentum Android app (“Momentum”, “the app”, “we”, “us”) handles, why, and the choices you have. It also covers this website.",
        "यह गोपनीयता नीति बताती है कि Momentum Android ऐप (“Momentum”, “ऐप”, “हम”) कौन-सी जानकारी संभालता है, क्यों, और आपके पास क्या विकल्प हैं। इसमें यह वेबसाइट भी शामिल है।",
        PRIVACY_SECTIONS,
    )


def terms_page():
    return legal_page(
        "terms.html",
        "Terms of Use – Momentum | उपयोग की शर्तें",
        "Plain-language terms for the Momentum app: Momentum Pro is billed and cancelled through Google Play, and coach replies are encouragement, not professional advice. Momentum की उपयोग की शर्तें।",
        "Terms of Use", "उपयोग की शर्तें",
        "These terms are a simple agreement between you and Momentum for using the Momentum app and this website. By using the app, you agree to them. If you don't agree, please don't use the app.",
        "ये शर्तें Momentum ऐप और इस वेबसाइट के उपयोग के लिए आपके और Momentum के बीच एक सरल समझौता हैं। ऐप का उपयोग करके आप इनसे सहमत होते हैं। अगर आप सहमत नहीं हैं, तो कृपया ऐप का उपयोग न करें।",
        TERMS_SECTIONS,
    )


def not_found_page():
    def body(c):
        return f"""<section class="notfound" aria-labelledby="nf-title">
  <div class="narrow">
    <p class="eyebrow">404</p>
    <h1 id="nf-title">{bi("Page not found", "यह पेज नहीं मिला")}</h1>
    {P("The link may be old or mistyped. Even good streaks take a wrong turn sometimes — let's get you back on track.",
       "हो सकता है लिंक पुराना हो या ग़लत टाइप हुआ हो। अच्छी स्ट्रीक भी कभी-कभी रास्ता भटक जाती है — चलिए, आपको वापस सही राह पर ले चलते हैं।", "lead")}
    <div class="cta-row">
      <a class="btn-secondary" href="{c.u('')}">{pair("Go to the home page", "होम पेज पर जाएँ")}</a>
      <a class="btn-secondary" href="{c.u('quotes/')}">{pair("Browse quotes", "सुविचार पढ़ें")}</a>
    </div>
  </div>
</section>"""

    # 404.html is served for any missing URL at any depth, so it uses absolute links.
    return page("404.html", "Page not found – Momentum | पेज नहीं मिला",
                "This page doesn't exist. Go back to Momentum: daily motivation, habit streaks and focus. यह पेज मौजूद नहीं है।",
                body, noindex=True, absolute=True)


# ---------------------------------------------------------------- run
def main():
    pages = []
    pages.append(page("index.html",
                      "Momentum – Daily Motivation, Habit Tracker & Focus Timer App | रोज़ की प्रेरणा",
                      "Momentum is a free Android app with a daily motivational quote, a habit tracker with real streaks, a 25-minute focus timer and a friendly coach. रोज़ का सुविचार, आदतों की स्ट्रीक और फ़ोकस टाइमर — मुफ़्त ऐप।",
                      home_body, jsonld=home_jsonld(),
                      og_title="Momentum – daily motivation, habit streaks & focus",
                      og_desc="A new quote every day, a habit tracker with honest streaks, a 25-minute focus timer and a friendly coach. Free on Android, no account needed. रोज़ का सुविचार, आदतों की स्ट्रीक और फ़ोकस टाइमर।"))
    pages.append(quotes_hub())
    for t in TOPICS:
        n = len(t["quotes"])
        assert 12 <= n <= 20, (t["slug"], n)
        pages.append(topic_page(t))
    pages.append(privacy_page())
    pages.append(terms_page())
    not_found_page()

    # sitemap: every indexable page (404 is excluded on purpose: it is noindex)
    urls = "\n".join(
        f"  <url>\n    <loc>{canonical_for(p)}</loc>\n    <lastmod>{LASTMOD}</lastmod>\n  </url>" for p in pages
    )
    with open(os.path.join(OUT, "sitemap.xml"), "w", encoding="utf-8") as f:
        f.write('<?xml version="1.0" encoding="UTF-8"?>\n'
                '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n' + urls + "\n</urlset>\n")
    with open(os.path.join(OUT, "robots.txt"), "w", encoding="utf-8") as f:
        f.write("# Momentum website\n"
                "# Note: crawlers only read robots.txt at the root of a host. On a GitHub Pages\n"
                "# project site (/momentum/) this file takes effect once the site has its own domain.\n"
                "User-agent: *\n"
                "Allow: /\n\n"
                f"Sitemap: {BASE}sitemap.xml\n")
    print("pages:", len(pages) + 1)
    print("quotes:", sum(len(t["quotes"]) for t in TOPICS))


if __name__ == "__main__":
    main()
