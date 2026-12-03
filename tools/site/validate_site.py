# -*- coding: utf-8 -*-
"""Validates the Momentum site: internal links, fragments, sitemap coverage, HTML well-formedness.

Run from anywhere:  python3 -I tools/site/validate_site.py [website dir]
The website dir defaults to website/ in this repository. Exits non-zero on any error.
"""
import os
import re
import sys
import xml.etree.ElementTree as ET
from html.parser import HTMLParser
from urllib.parse import urljoin, urlparse, unquote

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))  # tools/site/ -> repository root
SITE = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(REPO, "website"))
# What gets published: the site itself and the workflow that deploys it.
DELIVERABLE_ROOT = os.path.dirname(SITE)
DELIVERABLE = [SITE, os.path.join(DELIVERABLE_ROOT, ".github", "workflows", "pages.yml")]
GITHUB_USER = "sachin1024-92"
BASE = f"https://{GITHUB_USER}.github.io/momentum/"
VOID = {"area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "source", "track", "wbr"}
# SVG children that are written self-closing (<path ... />) are fine; html.parser reports them via handle_startendtag.

errors, warnings = [], []


class Page(HTMLParser):
    def __init__(self, rel):
        super().__init__(convert_charrefs=True)
        self.rel = rel
        self.stack = []
        self.links = []   # (attr, value, line)
        self.ids = []
        self.titles = []
        self.meta = {}
        self.in_title = False
        self.imgs_no_alt = []
        self.lang_hi_count = 0
        self.h1 = 0
        self.html_lang = None

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        line = self.getpos()[0]
        if tag not in VOID:
            self.stack.append((tag, line))
        if tag == "html":
            self.html_lang = a.get("lang")
        if tag == "title":
            self.in_title = True
        if tag == "h1":
            self.h1 += 1
        if "id" in a:
            self.ids.append(a["id"])
        if a.get("lang") == "hi":
            self.lang_hi_count += 1
        if tag == "img" and "alt" not in a:
            self.imgs_no_alt.append(line)
        if tag == "meta" and a.get("name") == "description":
            self.meta["description"] = a.get("content", "")
        if tag == "link" and a.get("rel") == "canonical":
            self.meta["canonical"] = a.get("href")
        for k in ("href", "src"):
            if k in a and a[k] is not None:
                self.links.append((k, a[k], line, tag, a))

    def handle_startendtag(self, tag, attrs):
        a = dict(attrs)
        if "id" in a:
            self.ids.append(a["id"])
        for k in ("href", "src"):
            if k in a:
                self.links.append((k, a[k], self.getpos()[0], tag, a))

    def handle_endtag(self, tag):
        line = self.getpos()[0]
        if tag in VOID:
            errors.append(f"{self.rel}:{line}: end tag for void element </{tag}>")
            return
        if tag == "title":
            self.in_title = False
        if not self.stack:
            errors.append(f"{self.rel}:{line}: stray </{tag}>")
            return
        top, oline = self.stack[-1]
        if top == tag:
            self.stack.pop()
        else:
            errors.append(f"{self.rel}:{line}: </{tag}> closes <{top}> opened at line {oline}")
            # try to recover
            for i in range(len(self.stack) - 1, -1, -1):
                if self.stack[i][0] == tag:
                    del self.stack[i:]
                    break

    def handle_data(self, data):
        if self.in_title:
            self.titles.append(data)


def html_files():
    out = []
    for dp, _, fns in os.walk(SITE):
        for fn in fns:
            if fn.endswith(".html"):
                out.append(os.path.relpath(os.path.join(dp, fn), SITE).replace(os.sep, "/"))
    return sorted(out)


def url_for(rel):
    if rel == "index.html":
        return BASE
    if rel.endswith("/index.html"):
        return BASE + rel[: -len("index.html")]
    return BASE + rel


def resolve_local(page_rel, href):
    """Map an internal link to (local file path, fragment) or None if external."""
    if page_rel == "404.html":
        page_url = BASE + "some/missing/path"  # 404 is served at arbitrary depths
    else:
        page_url = url_for(page_rel)
    full = urljoin(page_url, href)
    if not full.startswith(BASE):
        return None
    p = urlparse(full)
    path = unquote(p.path)[len(urlparse(BASE).path):]
    if path == "" or path.endswith("/"):
        path += "index.html"
    return path, p.fragment


pages = {}
for rel in html_files():
    with open(os.path.join(SITE, rel), encoding="utf-8") as f:
        src = f.read()
    pg = Page(rel)
    pg.feed(src)
    pg.close()
    pages[rel] = (pg, src)
    for tag, line in pg.stack:
        errors.append(f"{rel}:{line}: <{tag}> never closed")
    if not src.lstrip().lower().startswith("<!doctype html>"):
        errors.append(f"{rel}: missing doctype")
    if pg.html_lang != "en":
        errors.append(f"{rel}: <html lang> is {pg.html_lang!r}")
    if pg.h1 != 1:
        errors.append(f"{rel}: has {pg.h1} <h1> elements")
    if pg.lang_hi_count == 0:
        errors.append(f"{rel}: no lang=\"hi\" content")
    for line in pg.imgs_no_alt:
        errors.append(f"{rel}:{line}: <img> without alt")
    dup = {i for i in pg.ids if pg.ids.count(i) > 1}
    if dup:
        errors.append(f"{rel}: duplicate ids {sorted(dup)}")
    # bare ampersands in markup (outside scripts)
    body = re.sub(r"<script\b.*?</script>", "", src, flags=re.S)
    for m in re.finditer(r"&(?!(?:[a-zA-Z][a-zA-Z0-9]*|#\d+|#x[0-9a-fA-F]+);)", body):
        line = body.count("\n", 0, m.start()) + 1
        errors.append(f"{rel}:{line}: unescaped '&'")
    # JSON-LD must parse
    import json
    for m in re.finditer(r'<script type="application/ld\+json">(.*?)</script>', src, flags=re.S):
        try:
            json.loads(m.group(1))
        except Exception as e:  # noqa: BLE001
            errors.append(f"{rel}: invalid JSON-LD: {e}")

# ---- link check
checked = 0
external = set()
for rel, (pg, _) in pages.items():
    for attr_name, href, line, tag, a in pg.links:
        if href.startswith(("mailto:", "tel:", "data:")):
            continue
        if href.startswith("https://wa.me/") or href.startswith("https://play.google.com/"):
            external.add(href.split("?")[0])
            continue
        if href.startswith("#"):
            checked += 1
            if href[1:] not in pg.ids:
                errors.append(f"{rel}:{line}: missing same-page fragment {href}")
            continue
        r = resolve_local(rel, href)
        if r is None:
            external.add(href if len(href) < 90 else href[:90] + "…")
            continue
        path, frag = r
        checked += 1
        local = os.path.join(SITE, path)
        if not os.path.isfile(local):
            errors.append(f"{rel}:{line}: broken link {href!r} -> {path}")
            continue
        if frag and path.endswith(".html"):
            target = pages.get(path)
            if target and frag not in target[0].ids:
                errors.append(f"{rel}:{line}: missing fragment #{frag} in {path}")

# ---- sitemap
tree = ET.parse(os.path.join(SITE, "sitemap.xml"))
ns = {"s": "http://www.sitemaps.org/schemas/sitemap/0.9"}
locs = [e.text for e in tree.getroot().findall("s:url/s:loc", ns)]
expected = {url_for(r) for r in pages if r != "404.html"}
missing = expected - set(locs)
extra = set(locs) - expected
for m in sorted(missing):
    errors.append(f"sitemap.xml: missing {m}")
for x in sorted(extra):
    errors.append(f"sitemap.xml: lists unknown page {x}")
for rel, (pg, _) in pages.items():
    if rel == "404.html":
        continue
    if pg.meta.get("canonical") != url_for(rel):
        errors.append(f"{rel}: canonical {pg.meta.get('canonical')!r} != {url_for(rel)!r}")

# ---- unique titles & descriptions
titles = {}
descs = {}
for rel, (pg, _) in pages.items():
    t = "".join(pg.titles).strip()
    d = pg.meta.get("description", "")
    titles.setdefault(t, []).append(rel)
    descs.setdefault(d, []).append(rel)
    if not t:
        errors.append(f"{rel}: empty <title>")
    if not d:
        errors.append(f"{rel}: missing meta description")
    if not re.search(r"[ऀ-ॿ]", d):
        errors.append(f"{rel}: meta description has no Hindi")
for t, rs in titles.items():
    if len(rs) > 1:
        errors.append(f"duplicate <title> {t!r}: {rs}")
for d, rs in descs.items():
    if len(rs) > 1:
        errors.append(f"duplicate description: {rs}")

# ---- content rules over every file in the deliverable
def deliverable_files():
    for top in DELIVERABLE:
        if os.path.isfile(top):
            yield top
        for dp, _, fns in os.walk(top):
            for fn in fns:
                yield os.path.join(dp, fn)


# The owner's name may only appear as part of the GitHub username (in URLs).
# It is derived from the username so that it is not spelled out here.
NAME_RE = re.compile(re.escape(GITHUB_USER.rstrip("-0123456789")), re.I)
USER_RE = re.compile(re.escape(GITHUB_USER) + r"(\.github\.io)?")
for p in deliverable_files():
    if p.endswith(".png"):
        continue
    rel = os.path.relpath(p, DELIVERABLE_ROOT)
    with open(p, encoding="utf-8") as f:
        txt = f.read()
    for m in NAME_RE.finditer(txt):
        ctx = txt[max(0, m.start() - 8): m.end() + 30]
        if not USER_RE.match(txt, m.start()):
            errors.append(f"{rel}: personal name outside github.io URL: {ctx!r}")
    if rel != os.path.join("website", "privacy.html"):
        # The coach's AI provider is named in the privacy policy only.
        for word in ("Grok", "xAI"):
            if re.search(r"\b" + word + r"\b", txt):
                errors.append(f"{rel}: model/provider name {word!r} outside privacy policy")
    if re.search(r"(₹|\bRs\.?\s?\d|\$\s?\d|per month|/month)", txt):
        errors.append(f"{rel}: looks like a price")

# ---- play link exactness
PLAY = "https://play.google.com/store/apps/details?id=app.momentumcoach"
for rel, (_, src) in pages.items():
    if rel == "index.html" or rel.startswith("quotes/"):
        if PLAY not in src:
            errors.append(f"{rel}: missing Play Store CTA")
    for m in re.finditer(r'href="(https://play\.google\.com[^"]*)"', src):
        if m.group(1) != PLAY:
            errors.append(f"{rel}: unexpected Play URL {m.group(1)}")

print(f"HTML files parsed: {len(pages)}")
print(f"Internal links/assets checked: {checked}")
print(f"Sitemap URLs: {len(locs)} (expected {len(expected)})")
print("External link targets:")
for e in sorted(external):
    print("  ", e)
if errors:
    print(f"\n{len(errors)} ERROR(S):")
    for e in errors:
        print("  -", e)
    sys.exit(1)
print("\nAll checks passed.")
