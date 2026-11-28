"""House Builder 3-D projects: v2 non-reel posts (stills + text question post).

Renders each "PLAN ALBUM / STILL" post of plan_v2.json (pages[0]) as ONE 1080x1350 PNG
(Facebook photo posts here accept a single image, so multi-slide albums are merged
into one sheet) and writes a manifest JSON for every post handled here, including the
text-only question post (no file).

    python3 render_hb_stills.py          # renders posts 1, 3, 5, 7, 9, 11, 13
"""
from __future__ import annotations

import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
PC = os.path.dirname(HERE)  # facebook-page-bot/page-content
sys.path.insert(0, PC)
import floorplan  # noqa: E402

PAGE = "housebuilder"
OUT = os.path.join(HERE, PAGE)
REPO_REL = "facebook-page-bot/page-content/v2/" + PAGE
W, H = 1080, 1350

INTER = "/usr/share/fonts/opentype/inter/Inter-{}.otf"

BG = "#F6F3EC"
INK = "#1E2A36"
ACC = "#E0702B"
HATCH = "#D8D2C4"
ROAD = "#3A3F44"
MUTED = "#5A6470"
WHITE = "#FFFFFF"
ZEBRA = ("#FFFFFF", "#EFEBE2")
FILLS = [
    ("bed", "#DCE8F5"), ("master", "#DCE8F5"), ("living", "#F3E3C8"), ("kitchen", "#F6D2C4"),
    ("toilet", "#CDEBE3"), ("bath", "#CDEBE3"), ("dining", "#EFE6D2"), ("passage", "#ECECEC"),
    ("foyer", "#ECECEC"), ("pooja", "#F7E9A8"), ("parking", "#E2E2E2"), ("sit-out", "#E8F0DC"),
    ("utility", "#E6E0F0"), ("store", "#E6E0F0"),
]
COMPASS = {"East": {"bottom": "E", "left": "S", "right": "N", "top": "W"},
           "North": {"bottom": "N", "left": "E", "right": "W", "top": "S"}}

_fc: dict = {}


def F(weight: str, size: int) -> ImageFont.FreeTypeFont:
    k = (weight, size)
    if k not in _fc:
        _fc[k] = ImageFont.truetype(INTER.format(weight), size)
    return _fc[k]


def fill_for(name: str) -> str:
    n = name.lower()
    for k, v in FILLS:
        if k in n:
            return v
    return "#ECECEC"


def ftin(v: float) -> str:
    f = int(v)
    i = round((v - f) * 12)
    if i == 12:
        f, i = f + 1, 0
    return f"{f}'" + (f"{i}\"" if i else "")


def dims(w, h) -> str:
    return f"{ftin(w)}×{ftin(h)}"


def tw(d, s, f):
    b = d.textbbox((0, 0), s, font=f)
    return b[2] - b[0]


def wrap(d, text, font, maxw):
    words, lines, cur = text.split(), [], ""
    for w_ in words:
        t = (cur + " " + w_).strip()
        if tw(d, t, font) <= maxw or not cur:
            cur = t
        else:
            lines.append(cur)
            cur = w_
    if cur:
        lines.append(cur)
    return lines


def text_block(d, xy, text, font, fill, maxw, lh=None, align="left"):
    x, y = xy
    lh = lh or int(font.size * 1.28)
    for ln in wrap(d, text, font, maxw):
        xx = x if align == "left" else x + (maxw - tw(d, ln, font)) / 2
        d.text((xx, y), ln, font=font, fill=fill)
        y += lh
    return y


# --------------------------------------------------------------------------- base canvas

def canvas(seed: int) -> Image.Image:
    return Image.new("RGB", (W, H), BG)


def grain(img: Image.Image, seed: int) -> Image.Image:
    rng = np.random.default_rng(seed)
    a = np.asarray(img).astype(np.int16)
    n = rng.integers(-8, 9, size=a.shape[:2], dtype=np.int16)[..., None]  # ~3% noise
    return Image.fromarray(np.clip(a + n, 0, 255).astype(np.uint8))


def title(d, l1, l2, y=60, size=60):
    f = F("ExtraBold", size)
    while (tw(d, l1, f) > W - 144 or tw(d, l2, f) > W - 144) and size > 44:
        size -= 2
        f = F("ExtraBold", size)
    d.text((72, y), l1, font=f, fill=ACC)
    d.text((72, y + int(size * 1.18)), l2, font=f, fill=INK)
    return y + int(size * 1.18) * 2


def footer(d, text):
    d.rectangle([0, 1250, W, H], fill=INK)
    f = F("Medium", 25)
    lines = wrap(d, text, f, W - 144)
    lh = 33
    y0 = 1250 + (100 - lh * len(lines)) / 2 + 2
    for i, ln in enumerate(lines):
        d.text((72, y0 + i * lh), ln, font=f, fill=WHITE)


def brand(d, y=1212):
    f = F("SemiBold", 22)
    s = "HOUSE BUILDER 3-D PROJECTS"
    d.text((W - 72 - tw(d, s, f), y), s, font=f, fill=MUTED)


# --------------------------------------------------------------------------- geometry primitives

def dashed_line(d, p, q, fill, width, dash=14, gap=10):
    (x0, y0), (x1, y1) = p, q
    L = math.hypot(x1 - x0, y1 - y0)
    if L == 0:
        return
    ux, uy = (x1 - x0) / L, (y1 - y0) / L
    t = 0.0
    while t < L:
        e = min(t + dash, L)
        d.line([(x0 + ux * t, y0 + uy * t), (x0 + ux * e, y0 + uy * e)], fill=fill, width=width)
        t += dash + gap


def dashed_rect(d, box, fill, width, dash=14, gap=10):
    x0, y0, x1, y1 = box
    for p, q in (((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))):
        dashed_line(d, p, q, fill, width, dash, gap)


def hatch_band(img, outer, inner):
    """45-degree 1 px hatch, 14 px pitch, in the band between outer and inner boxes."""
    x0, y0, x1, y1 = [int(round(v)) for v in outer]
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ld.rectangle(outer, fill=(0xEE, 0xEA, 0xE0, 255))
    for k in range(x0 - (y1 - y0), x1 + 1, 14):
        ld.line([(k, y1), (k + (y1 - y0), y0)], fill=(0xB9, 0xB1, 0x9F, 255), width=1)
    mask = Image.new("L", img.size, 0)
    md = ImageDraw.Draw(mask)
    md.rectangle(outer, fill=255)
    md.rectangle(inner, fill=0)
    img.paste(layer, (0, 0), mask)


def arrow_head(d, tip, direction, color, size=14):
    ang = math.atan2(direction[1], direction[0])
    a1, a2 = ang + math.radians(150), ang - math.radians(150)
    d.polygon([tip, (tip[0] + size * math.cos(a1), tip[1] + size * math.sin(a1)),
               (tip[0] + size * math.cos(a2), tip[1] + size * math.sin(a2))], fill=color)


def dim_h(d, x0, x1, y, label, color=INK, font=None, bg=BG):
    font = font or F("SemiBold", 28)
    d.line([(x0, y), (x1, y)], fill=color, width=2)
    for x in (x0, x1):
        d.line([(x, y - 12), (x, y + 12)], fill=color, width=2)
    arrow_head(d, (x0, y), (-1, 0), color)
    arrow_head(d, (x1, y), (1, 0), color)
    w_ = tw(d, label, font)
    cx = (x0 + x1) / 2
    d.rectangle([cx - w_ / 2 - 10, y - font.size * 0.75, cx + w_ / 2 + 10, y + font.size * 0.75], fill=bg)
    d.text((cx, y), label, font=font, fill=color, anchor="mm")


def dim_v(img, d, x, y0, y1, label, color=INK, font=None, bg=BG):
    font = font or F("SemiBold", 28)
    d.line([(x, y0), (x, y1)], fill=color, width=2)
    for y in (y0, y1):
        d.line([(x - 12, y), (x + 12, y)], fill=color, width=2)
    arrow_head(d, (x, y0), (0, -1), color)
    arrow_head(d, (x, y1), (0, 1), color)
    w_ = tw(d, label, font) + 20
    h_ = int(font.size * 1.5)
    t = Image.new("RGBA", (w_, h_), bg)
    ImageDraw.Draw(t).text((w_ / 2, h_ / 2), label, font=font, fill=color, anchor="mm")
    t = t.rotate(90, expand=True)
    img.paste(t, (int(x - t.width / 2), int((y0 + y1) / 2 - t.height / 2)))


def compass(d, cx, cy, facing, r=38):
    lab = COMPASS[facing]
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=WHITE, outline=INK, width=2)
    d.polygon([(cx, cy + r - 6), (cx - 9, cy), (cx, cy - r + 6), (cx + 9, cy)], fill=INK)
    d.polygon([(cx, cy + r - 6), (cx - 9, cy), (cx + 9, cy)], fill=ACC)  # points to the road side
    f = F("Bold", 22)
    d.text((cx, cy + r + 14), lab["bottom"], font=f, fill=ACC, anchor="mm")
    d.text((cx, cy - r - 14), lab["top"], font=f, fill=INK, anchor="mm")
    d.text((cx - r - 14, cy), lab["left"], font=f, fill=INK, anchor="mm")
    d.text((cx + r + 14, cy), lab["right"], font=f, fill=INK, anchor="mm")


def road(d, x0, x1, y, h, label):
    d.rectangle([x0, y, x1, y + h], fill=ROAD)
    f = F("SemiBold", 22)
    w_ = tw(d, label, f)
    cx, cy = (x0 + x1) / 2, y + h / 2
    gx0, gx1 = cx - w_ / 2 - 18, cx + w_ / 2 + 18
    x = x0 + 12
    while x + 20 < x1 - 12:
        if x + 20 < gx0 or x > gx1:
            d.rectangle([x, cy - 2, x + 20, cy + 2], fill=WHITE)
        x += 34
    d.text((cx, cy), label, font=f, fill=WHITE, anchor="mm")


# --------------------------------------------------------------------------- plan validation

def strict_validate(data: dict) -> list[str]:
    pw, pd = data["plot_w_ft"], data["plot_d_ft"]
    sb = data["setbacks_ft"]
    rooms = [dict(name=r[0], x=r[1], y=r[2], w=r[3], h=r[4]) for r in data["rooms"]]
    errs = floorplan.validate({"plot_w": pw, "plot_d": pd, "rooms": rooms})
    bx0, by0, bx1, by1 = sb["sides"], sb["front"], pw - sb["sides"], pd - sb["rear"]
    for r in rooms:
        if r["x"] < bx0 - 1e-6 or r["y"] < by0 - 1e-6 or r["x"] + r["w"] > bx1 + 1e-6 or r["y"] + r["h"] > by1 + 1e-6:
            errs.append(f"{r['name']} outside buildable [{bx0},{bx1}]x[{by0},{by1}]")
        n, a = r["name"].lower(), r["w"] * r["h"]
        if "bed" in n and a < 102:
            errs.append(f"{r['name']} {a} sq ft < 102")
        if "kitchen" in n and a < 54:
            errs.append(f"{r['name']} {a} sq ft < 54")
    total = sum(r["w"] * r["h"] for r in rooms)
    if abs(total - data["builtup_sqft"]) > 0.01:
        errs.append(f"room areas sum {total} != builtup {data['builtup_sqft']}")
    if abs((bx1 - bx0) * (by1 - by0) - total) > 0.01:
        errs.append("rooms do not tile the buildable rectangle")
    # doors on shared edges + reachability from the road
    byname = {r["name"]: r for r in rooms}
    adj: dict = {}
    for name, x, y, axis, wd in data["doors"]:
        a, b = name.split("|")
        x1 = x + (wd if axis == "x" else 0)
        y1 = y + (wd if axis == "y" else 0)

        def on_edge(r, which=None):
            if axis == "x":
                return (abs(y - r["y"]) < 1e-6 or abs(y - (r["y"] + r["h"])) < 1e-6) and r["x"] - 1e-6 <= x and x1 <= r["x"] + r["w"] + 1e-6
            return (abs(x - r["x"]) < 1e-6 or abs(x - (r["x"] + r["w"])) < 1e-6) and r["y"] - 1e-6 <= y and y1 <= r["y"] + r["h"] + 1e-6
        for nm in (a, b):
            if nm == "road":
                if not (axis == "x" and abs(y - by0) < 1e-6):
                    errs.append(f"road door {name} not on front wall")
            elif nm not in byname or not on_edge(byname[nm]):
                errs.append(f"door {name} not on an edge of {nm}")
        adj.setdefault(a, set()).add(b)
        adj.setdefault(b, set()).add(a)
    seen, stack = {"road"}, ["road"]
    while stack:
        for nb in adj.get(stack.pop(), ()):
            if nb not in seen:
                seen.add(nb)
                stack.append(nb)
    for r in rooms:
        if r["name"] not in seen:
            errs.append(f"{r['name']} not reachable from road")
    return errs


# --------------------------------------------------------------------------- plan drawing

def draw_plan(img, data, left, bottom, s, *, label_max=28, dims_on=True, dim_arrows=True,
              compass_at=None, road_h=46, underlay=None, alias=None):
    d = ImageDraw.Draw(img)
    pw, pd = data["plot_w_ft"], data["plot_d_ft"]
    sb = data["setbacks_ft"]

    def P(x, y):
        return left + x * s, bottom - y * s

    top, right = bottom - pd * s, left + pw * s
    road(d, left - 10, right + 10, bottom + 8, road_h, f"ROAD · {data['facing'].upper()}")
    bx = (P(sb["sides"], pd - sb["rear"])[0], P(0, pd - sb["rear"])[1],
          P(pw - sb["sides"], 0)[0], P(0, sb["front"])[1])
    hatch_band(img, (left, top, right, bottom), bx)
    d = ImageDraw.Draw(img)
    rooms = [dict(name=r[0], x=r[1], y=r[2], w=r[3], h=r[4]) for r in data["rooms"]]

    def rbox(r):
        x0, y1 = P(r["x"], r["y"])
        x1, y0 = P(r["x"] + r["w"], r["y"] + r["h"])
        return x0, y0, x1, y1

    for r in rooms:
        d.rectangle(rbox(r), fill=fill_for(r["name"]))
    for r in rooms:
        d.rectangle(rbox(r), outline=INK, width=5)
    d.rectangle([bx[0] - 2, bx[1] - 2, bx[2] + 2, bx[3] + 2], outline=INK, width=9)
    dashed_rect(d, (left, top, right, bottom), INK, 4)

    # doors: swing into the larger room (road doors swing inside); record swing boxes
    area = {r["name"]: r["w"] * r["h"] for r in rooms}
    centers = {r["name"]: (r["x"] + r["w"] / 2, r["y"] + r["h"] / 2) for r in rooms}
    swings = []
    for name, x, y, axis, wd in data["doors"]:
        a, b = name.split("|")
        if b == "road":
            into = a
        elif a == "road":
            into = b
        else:
            into = a if area[a] >= area[b] else b
        cx, cy = centers[into]
        R = wd * s
        if axis == "x":
            gx0, gy = P(x, y)
            d.rectangle([gx0, gy - 6, gx0 + R, gy + 6], fill=fill_for(into))
            sgn = -1 if cy > y else 1  # screen direction toward 'into'
            d.line([(gx0, gy), (gx0, gy + sgn * R)], fill=INK, width=2)
            d.arc([gx0 - R, gy - R, gx0 + R, gy + R], 270 if sgn < 0 else 0, 360 if sgn < 0 else 90, fill=INK, width=2)
            swings.append((gx0 - 2, min(gy, gy + sgn * R) - 2, gx0 + R + 2, max(gy, gy + sgn * R) + 2))
        else:
            gx, gy0 = P(x, y)
            d.rectangle([gx - 6, gy0 - R, gx + 6, gy0], fill=fill_for(into))
            sgn = 1 if cx > x else -1
            d.line([(gx, gy0), (gx + sgn * R, gy0)], fill=INK, width=2)
            d.arc([gx - R, gy0 - R, gx + R, gy0 + R], 270 if sgn > 0 else 180, 360 if sgn > 0 else 270, fill=INK, width=2)
            swings.append((min(gx, gx + sgn * R) - 2, gy0 - R - 2, max(gx, gx + sgn * R) + 2, gy0 + 2))

    def free_spot(box, bw_, bh_):
        x0, y0, x1, y1 = box
        cx0, cy0 = (x0 + x1) / 2, (y0 + y1) / 2
        best = None
        for dx in range(-int((x1 - x0) / 2), int((x1 - x0) / 2) + 1, 2):
            for dy in range(-int((y1 - y0) / 2), int((y1 - y0) / 2) + 1, 2):
                cx, cy = cx0 + dx, cy0 + dy
                lb = (cx - bw_ / 2, cy - bh_ / 2, cx + bw_ / 2, cy + bh_ / 2)
                if lb[0] < x0 + 4 or lb[2] > x1 - 4 or lb[1] < y0 + 4 or lb[3] > y1 - 4:
                    continue
                if any(lb[0] < q[2] and lb[2] > q[0] and lb[1] < q[3] and lb[3] > q[1] for q in swings):
                    continue
                dist = dx * dx + dy * dy
                if best is None or dist < best[0]:
                    best = (dist, cx, cy)
        return (best[1], best[2]) if best else None

    if underlay:
        underlay(img, P)
        d = ImageDraw.Draw(img)
    alias = alias or {}

    # labels
    for r in rooms:
        x0, y0, x1, y1 = rbox(r)
        rw, rh = (x1 - x0) * 0.85, (y1 - y0) * 0.85
        dm = dims(r["w"], r["h"])
        r0 = r["name"]
        r = dict(r, name=alias.get(r["name"], r["name"]))
        placed = False
        for size in range(label_max, 17, -1):
            nf, df = F("SemiBold", size), F("Medium", max(18, size - 4))
            lines = wrap(d, r["name"], nf, rw)
            if max(tw(d, ln, nf) for ln in lines) > rw:
                continue
            lh = int(size * 1.15)
            block = lh * len(lines) + (int(df.size * 1.2) if dims_on else 0)
            bw_ = max([tw(d, ln, nf) for ln in lines] + ([tw(d, dm, df)] if dims_on else []))
            if block > rh or bw_ > rw:
                continue
            spot = free_spot((x0, y0, x1, y1), bw_ + 2, block)
            if not spot:
                continue
            cx, cy = spot
            yy = cy - block / 2
            for ln in lines:
                d.text((cx, yy + lh / 2), ln, font=nf, fill=INK, anchor="mm", stroke_width=3, stroke_fill=fill_for(r0))
                yy += lh
            if dims_on:
                d.text((cx, yy + df.size * 0.6), dm, font=df, fill=MUTED, anchor="mm", stroke_width=3, stroke_fill=fill_for(r0))
            placed = True
            break
        if not placed:  # one line, rotated for tall narrow rooms
            s1 = f"{r['name']} {dm}" if dims_on else r["name"]
            vertical = (y1 - y0) > (x1 - x0)
            avail_w = rh if vertical else rw
            avail_h = rw if vertical else rh
            for size in range(label_max - 2, 15, -1):
                nf = F("SemiBold", size)
                if tw(d, s1, nf) <= avail_w and size * 1.2 <= avail_h:
                    break
            t = Image.new("RGBA", (tw(d, s1, nf) + 8, int(nf.size * 1.4)), (0, 0, 0, 0))
            ImageDraw.Draw(t).text((t.width / 2, t.height / 2), s1, font=nf, fill=INK, anchor="mm")
            if vertical:
                t = t.rotate(90, expand=True)
            spot = free_spot((x0 - 6, y0 - 6, x1 + 6, y1 + 6), t.width, t.height) or ((x0 + x1) / 2, (y0 + y1) / 2)
            img.paste(t, (int(spot[0] - t.width / 2), int(spot[1] - t.height / 2)), t)

    if dim_arrows:
        dim_h(d, left, right, top - 34, f"{pw}'")
        dim_v(img, d, left - 38, top, bottom, f"{pd}'")
    if compass_at:
        compass(d, *compass_at, data["facing"])
    return dict(top=top, right=right, P=P, bx=bx)


# --------------------------------------------------------------------------- posts

def plan_data(posts, n):
    return json.loads(posts[n - 1]["data"])


def bullet(d, x, y, text, font, maxw, color=INK, dot=ACC, lh=None):
    r = 6
    lh = lh or int(font.size * 1.3)
    d.ellipse([x, y + font.size * 0.55 - r, x + 2 * r, y + font.size * 0.55 + r], fill=dot)
    return text_block(d, (x + 26, y), text, font, color, maxw - 26, lh)


def post01(posts):
    data = plan_data(posts, 1)
    pw, pd = data["plot_w_ft"], data["plot_d_ft"]
    sb = data["setbacks_ft"]
    bw, bd = pw - 2 * sb["sides"], pd - sb["front"] - sb["rear"]
    area = bw * bd
    lo, hi = area * data["rate_inr_per_sqft"][0] / 1e5, area * data["rate_inr_per_sqft"][1] / 1e5
    assert (bw, bd, area) == (26, 35, 910) and data["buildable_sqft"] == area
    assert (round(lo, 2), round(hi, 2)) == tuple(data["cost_inr_lakh"]) == (16.38, 25.48)
    img = canvas(1)
    d = ImageDraw.Draw(img)
    title(d, "A 30x40 plot is 1200 sq ft.", "Your ground floor isn't.")

    s = 15
    left, bottom = 120, 862
    top, right = bottom - pd * s, left + pw * s
    road(d, left - 10, right + 10, bottom + 8, 40, "ROAD")
    inner = (left + sb["sides"] * s, top + sb["rear"] * s, right - sb["sides"] * s, bottom - sb["front"] * s)
    hatch_band(img, (left, top, right, bottom), inner)
    d = ImageDraw.Draw(img)
    d.rectangle(inner, fill="#DCE8F5", outline=INK, width=6)
    dashed_rect(d, (left, top, right, bottom), INK, 4)
    cx, cy = (inner[0] + inner[2]) / 2, (inner[1] + inner[3]) / 2
    d.text((cx, cy - 46), "Buildable", font=F("SemiBold", 30), fill=INK, anchor="mm")
    d.text((cx, cy), "26'×35'", font=F("ExtraBold", 40), fill=INK, anchor="mm")
    d.text((cx, cy + 46), "= 910 sq ft", font=F("SemiBold", 30), fill=ACC, anchor="mm")
    dim_h(d, left, right, top - 34, "30'")
    dim_v(img, d, left - 40, top, bottom, "40'")
    # setback labels to the right of the diagram, with leader lines
    lf = F("SemiBold", 26)
    lx = right + 40
    items = [((right - sb["sides"] * s / 2, top + sb["rear"] * s / 2), top + 10, "2 ft rear"),
             ((right - sb["sides"] * s / 2, top + 150), top + 120, "2 ft each side"),
             ((right - 60, bottom - sb["front"] * s / 2), bottom - 34, "3 ft front")]
    for (px_, py_), ty, lab in items:
        d.line([(px_, py_), (lx - 8, ty + 16)], fill=ACC, width=2)
        d.ellipse([px_ - 5, py_ - 5, px_ + 5, py_ + 5], fill=ACC)
        d.text((lx, ty), lab, font=lf, fill=INK)
    d.text((lx, bottom - 2), "(indicative setbacks)", font=F("Regular", 24), fill=MUTED)
    # callout
    cxl, cyt = 640, 470
    d.rounded_rectangle([cxl - 20, cyt - 20, 1010, cyt + 230], 18, fill=WHITE, outline=HATCH, width=2)
    d.text((cxl, cyt), "1200 sq ft plot", font=F("Bold", 34), fill=INK)
    d.text((cxl, cyt + 50), "→ ≈ 910 sq ft", font=F("ExtraBold", 44), fill=ACC)
    d.text((cxl, cyt + 104), "buildable on the", font=F("Medium", 28), fill=INK)
    d.text((cxl, cyt + 140), "ground floor at these", font=F("Medium", 28), fill=INK)
    d.text((cxl, cyt + 176), "indicative setbacks", font=F("Medium", 28), fill=INK)

    # cost card
    y0 = 928
    d.rounded_rectangle([56, y0, W - 56, 1236], 22, fill=WHITE, outline=HATCH, width=2)
    d.text((88, y0 + 22), "What 910 sq ft costs to build", font=F("Bold", 34), fill=INK)
    d.text((88, y0 + 66), "₹16.4–25.5 lakh", font=F("ExtraBold", 72), fill=ACC)
    d.text((88, y0 + 158), "910 sq ft × ₹1,800–2,800 per sq ft", font=F("SemiBold", 30), fill=INK)
    bf = F("Regular", 27)
    yb = y0 + 210
    bullet(d, 92, yb, "Construction only", bf, 440)
    bullet(d, 92, yb + 40, "2026 estimate", bf, 440)
    bullet(d, 540, yb, "Excludes land, approvals, interiors", bf, 480)
    bullet(d, 540, yb + 40, "Varies by city and spec", bf, 480)
    footer(d, "Indicative · setbacks/FAR vary by city and road width — check local bye-laws")
    return img


def post03(posts):
    data = plan_data(posts, 3)
    k = data["sqm_to_sqft"]
    m2ft = 3.28084

    def fi(m):
        inches = m * m2ft * 12
        return f"{int(inches // 12)}'{int(round(inches % 12))}\""
    # verify the conversions quoted in the plan
    assert round(data["habitable_room"]["min_area_sqm"] * k) == 102 and fi(2.4) == "7'10\""
    assert round(data["kitchen"]["min_area_sqm"] * k) == 54 and fi(1.8) == "5'11\""
    assert round(data["bathroom"]["min_area_sqm"] * k) == 19 and fi(1.2) == "3'11\""
    assert round(data["wc"]["min_area_sqm"] * k) == 12 and fi(0.9) == "2'11\""
    assert round(data["clear_height_m"] * m2ft) == 9 and round(25 / 2.54) == 10

    img = canvas(3)
    d = ImageDraw.Draw(img)
    y = title(d, "Is your plan too tight?", "Minimum room sizes")
    d.text((72, y + 4), "Commonly cited model bye-law figures, with practical targets", font=F("Medium", 28), fill=MUTED)

    rows = [
        ("Bedroom / habitable room", "#DCE8F5", "≥ 9.5 sq m (≈102 sq ft)", "width ≥ 2.4 m (≈7'10\")", "10'×10'", (10, 10)),
        ("Kitchen", "#F6D2C4", "≥ 5.0 sq m (≈54 sq ft)", "width ≥ 1.8 m (≈5'11\")", "7'×8'", (7, 8)),
        ("Bathroom", "#CDEBE3", "≥ 1.8 sq m (≈19 sq ft)", "width ≥ 1.2 m (≈3'11\")", "4'×7'", (4, 7)),
        ("WC", "#CDEBE3", "≥ 1.1 sq m (≈12 sq ft)", "width ≥ 0.9 m (≈2'11\")", None, None),
    ]
    y = 300
    d.text((72, y), "ROOM", font=F("Bold", 24), fill=MUTED)
    d.text((470, y), "MINIMUM", font=F("Bold", 24), fill=MUTED)
    d.text((800, y), "AIM FOR", font=F("Bold", 24), fill=MUTED)
    y += 40
    rh = 150
    sc = 9  # px per ft for the to-scale swatch
    for i, (name, col, a, wdt, target, tsz) in enumerate(rows):
        d.rounded_rectangle([56, y, W - 56, y + rh - 14], 16, fill=ZEBRA[i % 2], outline=HATCH, width=1)
        # to-scale swatch of the target size
        if tsz:
            sx, sy = 84, y + (rh - 14 - tsz[1] * sc) / 2
            d.rectangle([sx, sy, sx + tsz[0] * sc, sy + tsz[1] * sc], fill=col, outline=INK, width=3)
        text_block(d, (200, y + 22), name, F("Bold", 32), INK, 250, 38)
        d.text((470, y + 26), a, font=F("SemiBold", 28), fill=INK)
        d.text((470, y + 70), wdt, font=F("Regular", 27), fill=INK)
        if target:
            d.text((800, y + 26), target, font=F("ExtraBold", 32), fill=ACC)
            d.text((800, y + 70), "or more" if name.startswith("Bedroom") else "common practice", font=F("Regular", 24), fill=MUTED)
        else:
            d.text((800, y + 26), "—", font=F("ExtraBold", 32), fill=MUTED)
        y += rh
    # height + stairs strip
    y += 6
    d.rounded_rectangle([56, y, W - 56, y + 250], 16, fill=WHITE, outline=HATCH, width=1)
    col1, col2 = 88, 560
    d.text((col1, y + 24), "Clear room height", font=F("Bold", 30), fill=INK)
    d.text((col1, y + 70), "≈ 2.75 m (≈9 ft)", font=F("ExtraBold", 40), fill=ACC)
    d.text((col2, y + 24), "Stairs", font=F("Bold", 30), fill=INK)
    d.text((col2, y + 70), "tread ≥ 25 cm (≈10\")", font=F("ExtraBold", 36), fill=ACC)
    d.text((col2, y + 124), "common practice: 3–4 ft wide", font=F("Regular", 27), fill=INK)
    d.text((col1, y + 124), "floor to ceiling", font=F("Regular", 27), fill=INK)
    d.line([(col1, y + 178), (W - 88, y + 178)], fill=HATCH, width=2)
    d.text((col1, y + 194), "Coloured squares show each practical target, drawn to the same scale", font=F("Regular", 25), fill=MUTED)
    footer(d, "Model bye-law / NBC-style figures · your city's bye-laws can differ")
    return img


def post05(posts):
    data = plan_data(posts, 5)
    errs = strict_validate(data)
    assert not errs, errs
    rate = (1800, 2800)
    total = sum(r[3] * r[4] for r in data["rooms"])
    assert total == 400 == data["builtup_sqft"]
    assert (total * rate[0] / 1e5, total * rate[1] / 1e5) == tuple(data["cost_inr_lakh"])
    img = canvas(5)
    d = ImageDraw.Draw(img)
    title(d, "Only 20x30?", "A full 1BHK fits.")
    d.text((72, 212), "East facing · 600 sq ft plot · Plan 3 of 7", font=F("Medium", 28), fill=MUTED)
    s = 26
    left, bottom = 120, 1150
    g = draw_plan(img, data, left, bottom, s, label_max=28, compass_at=(left + 20 * s + 110, 1150 - 30 * s - 30))
    d = ImageDraw.Draw(img)
    # right column: room table
    x0, cw = 680, W - 56 - 680
    y = 440
    d.text((x0, y), "Room table", font=F("Bold", 32), fill=INK)
    y += 50
    order = ["Living", "Kitchen", "Passage", "Toilet", "Bedroom"]
    rooms = {r[0]: r for r in data["rooms"]}
    rf = F("Medium", 27)
    for i, nm in enumerate(order):
        r = rooms[nm]
        d.rectangle([x0, y, x0 + cw, y + 44], fill=ZEBRA[i % 2])
        d.text((x0 + 12, y + 22), nm, font=F("SemiBold", 27), fill=INK, anchor="lm")
        d.text((x0 + 200, y + 22), dims(r[3], r[4]), font=rf, fill=INK, anchor="mm")
        d.text((x0 + cw - 12, y + 22), str(r[3] * r[4]), font=rf, fill=INK, anchor="rm")
        y += 44
    d.line([(x0, y + 4), (x0 + cw, y + 4)], fill=INK, width=2)
    d.text((x0 + 12, y + 30), "Built-up", font=F("Bold", 28), fill=INK, anchor="lm")
    d.text((x0 + cw - 12, y + 30), "400 sq ft", font=F("Bold", 28), fill=INK, anchor="rm")
    y += 80
    d.text((x0, y), "Buildable ≈ 16'×25'", font=F("SemiBold", 28), fill=INK)
    d.text((x0, y + 38), "after setbacks", font=F("Regular", 26), fill=MUTED)
    y += 96
    d.rounded_rectangle([x0 - 18, y, x0 + cw + 6, y + 214], 16, fill=WHITE, outline=HATCH, width=2)
    d.text((x0 + 2, y + 16), "Est. cost", font=F("SemiBold", 28), fill=INK)
    d.text((x0 + 2, y + 52), "₹7.2–11.2 lakh", font=F("ExtraBold", 46), fill=ACC)
    for k_, ln in enumerate(["400 sq ft × ₹1,800–2,800", "per sq ft · construction only", "2026 estimate"]):
        d.text((x0 + 2, y + 114 + k_ * 32), ln, font=F("Regular", 25), fill=INK)
    footer(d, "Indicative · setbacks/FAR vary by city · not a full Vastu layout")
    return img


def post09(posts):
    data = plan_data(posts, 2)  # Plan 1: 30x40 East 2BHK
    meta = plan_data(posts, 9)
    errs = strict_validate(data)
    assert not errs, errs
    assert data["facing"] == meta["facing"] == "East"
    img = canvas(9)
    d = ImageDraw.Draw(img)
    title(d, "East facing plot?", "The common Vastu zones")
    d.text((72, 212), "Shown on Plan 1 (30x40 east 2BHK) · road at the bottom = East", font=F("Medium", 26), fill=MUTED)
    s = 19
    left, bottom = 112, 1100
    gx = [2 + i * 26 / 3 for i in range(4)]
    gy = [3 + j * 35 / 3 for j in range(4)]
    corner_cells = {"NE": (2, 0), "SE": (0, 0), "SW": (0, 2), "NW": (2, 2)}

    def zones(im, P):
        ov = Image.new("RGBA", im.size, (0, 0, 0, 0))
        od = ImageDraw.Draw(ov)
        for code, (i, j) in corner_cells.items():
            x0, y1 = P(gx[i], gy[j])
            x1, y0 = P(gx[i + 1], gy[j + 1])
            od.rectangle([x0, y0, x1, y1], fill=(0xE0, 0x70, 0x2B, 46))
        im.paste(Image.alpha_composite(im.convert("RGBA"), ov).convert("RGB"))
        dd = ImageDraw.Draw(im)
        for v in gx[1:3]:
            dashed_line(dd, P(v, 3), P(v, 38), ACC, 3, 12, 9)
        for v in gy[1:3]:
            dashed_line(dd, P(2, v), P(28, v), ACC, 3, 12, 9)

    g = draw_plan(img, data, left, bottom, s, label_max=26, dims_on=False, underlay=zones,
                  alias={"Common Toilet": "Toilet", "Attached Toilet": "Toilet", "Master Bedroom": "Master Bedroom"},
                  compass_at=(left + 30 * s + 84, 330))
    P = g["P"]
    d = ImageDraw.Draw(img)
    bf = F("ExtraBold", 22)
    # zone badges sit in the setback band next to each corner cell
    for code, (i, j) in corner_cells.items():
        bw_, bh_ = 54, 30
        cx = (P(gx[i], 0)[0] + P(gx[i + 1], 0)[0]) / 2
        if j == 0:
            cy = (P(0, 0)[1] + P(0, 3)[1]) / 2
        else:
            cy = (P(0, 38)[1] + P(0, 40)[1]) / 2
        d.rounded_rectangle([cx - bw_ / 2, cy - bh_ / 2, cx + bw_ / 2, cy + bh_ / 2], 9, fill=ACC)
        d.text((cx, cy), code, font=bf, fill=WHITE, anchor="mm")
    # legend column
    x0 = 790
    y = 410
    d.text((x0, y), "Zone → usual room", font=F("Bold", 27), fill=INK)
    y += 48
    legend = [("NE", "front-right", "Pooja / living"), ("SE", "front-left", "Kitchen"),
              ("SW", "back-left", "Master bedroom"), ("NW", "back-right", "Kitchen alt. / guest room"),
              ("Centre", "", "Keep open / circulation")]
    for code, where, use in legend:
        bw_ = tw(d, code, F("ExtraBold", 24)) + 20
        d.rounded_rectangle([x0, y, x0 + bw_, y + 34], 9, fill=ACC if code != "Centre" else MUTED)
        d.text((x0 + bw_ / 2, y + 17), code, font=F("ExtraBold", 24), fill=WHITE, anchor="mm")
        if where:
            d.text((x0 + bw_ + 10, y + 17), where, font=F("Regular", 24), fill=MUTED, anchor="lm")
        y = text_block(d, (x0, y + 44), use, F("SemiBold", 27), INK, W - 40 - x0, 33) + 18
    d.rounded_rectangle([56, 1168, W - 56, 1236], 14, fill=WHITE, outline=ACC, width=2)
    d.text((W / 2, 1202), "Avoid (commonly cited): kitchen in north-east or south-west",
           font=F("SemiBold", 27), fill=INK, anchor="mm")
    footer(d, "Vastu is a traditional convention, not an engineering or safety rule. Light, ventilation and bye-laws come first.")
    return img


def post11(posts):
    data = plan_data(posts, 11)
    lo_r, hi_r = data["rate_inr_per_sqft"]
    shown = []
    for plan, a, lo, hi in data["rows"]:
        assert abs(a * lo_r / 1e5 - lo) < 1e-9 and abs(a * hi_r / 1e5 - hi) < 1e-9, plan
        shown.append((plan, a, f"₹{lo:.1f}–{hi:.1f} L"))
    assert [x[2] for x in shown] == ["₹7.2–11.2 L", "₹10.1–15.7 L", "₹16.4–25.5 L", "₹21.1–32.8 L"]
    img = canvas(11)
    d = ImageDraw.Draw(img)
    title(d, "Same plans,", "real ranges")
    d.text((72, 212), "Construction cost per plan, 2026 estimate (ranges, not promises)", font=F("Medium", 27), fill=MUTED)
    # table
    x0, x1 = 56, W - 56
    y = 268
    d.rectangle([x0, y, x1, y + 48], fill=INK)
    hf = F("Bold", 25)
    d.text((x0 + 20, y + 24), "PLAN", font=hf, fill=WHITE, anchor="lm")
    d.text((560, y + 24), "BUILT-UP", font=hf, fill=WHITE, anchor="mm")
    d.text((x1 - 20, y + 24), "EST. COST", font=hf, fill=WHITE, anchor="rm")
    y += 48
    for i, (plan, a, c) in enumerate(shown):
        d.rectangle([x0, y, x1, y + 70], fill=ZEBRA[i % 2])
        d.text((x0 + 20, y + 35), plan, font=F("SemiBold", 32), fill=INK, anchor="lm")
        d.text((560, y + 35), f"{a:,} sq ft", font=F("Medium", 30), fill=INK, anchor="mm")
        d.text((x1 - 20, y + 35), c, font=F("ExtraBold", 36), fill=ACC, anchor="rm")
        y += 70
    d.text((x0 + 20, y + 14), "Ground-floor built-up × ₹1,800–2,800 per sq ft · L = lakh", font=F("Regular", 26), fill=MUTED)
    # why a range: range bars
    y += 74
    d.text((72, y), "Why a range? Quotes per sq ft vary a lot", font=F("Bold", 32), fill=INK)
    y += 56
    bars = [("Basic", data["source_ranges"]["basic"]), ("Standard", data["source_ranges"]["standard"]),
            ("National 2026 quotes", data["source_ranges"]["national_2026"]), ("Used here", [lo_r, hi_r])]
    ax0, ax1, vmin, vmax = 400, 900, 1000, 3600

    def X(v):
        return ax0 + (v - vmin) / (vmax - vmin) * (ax1 - ax0)
    for v in (1000, 2000, 3000):
        dashed_line(d, (X(v), y - 6), (X(v), y + 4 * 64 - 10), HATCH, 1, 6, 6)
    for i, (lab, (lo, hi)) in enumerate(bars):
        yy = y + i * 64
        used = lab == "Used here"
        d.text((72, yy + 18), lab, font=F("Bold" if used else "SemiBold", 27), fill=ACC if used else INK, anchor="lm")
        d.rounded_rectangle([X(lo), yy + 6, X(hi), yy + 30], 12, fill=ACC if used else "#8C97A3")
        d.text((X(lo) - 8, yy + 18), f"₹{lo:,}", font=F("Medium", 24), fill=INK, anchor="rm")
        d.text((X(hi) + 8, yy + 18), f"₹{hi:,}", font=F("Medium", 24), fill=INK, anchor="lm")
    y += 4 * 64 + 14
    # not included
    d.rounded_rectangle([56, y, W - 56, 1236], 18, fill=WHITE, outline=HATCH, width=2)
    d.text((88, y + 20), "Not included", font=F("Bold", 32), fill=INK)
    bf = F("Regular", 28)
    items = ["Land", "Approvals & fees", "Interiors & premium fittings", "Compound wall", "Price changes by city"]
    yy = y + 72
    for k_, it in enumerate(items):
        cx = 92 if k_ < 3 else 580
        ry = yy + (k_ if k_ < 3 else k_ - 3) * 42
        bullet(d, cx, ry, it, bf, 460)
    footer(d, "Single-floor ground built-up × ₹1,800–2,800/sq ft. Get 3 local quotes.")
    return img


def post13(posts):
    data = plan_data(posts, 13)
    pw, pd = data["diagram_plot_ft"]
    sb = data["drawn_setbacks_ft"]
    img = canvas(13)
    d = ImageDraw.Draw(img)
    title(d, "Your plot ≠ your", "building footprint")
    d.text((72, 212), "Setbacks are open margins your bye-laws keep free of building", font=F("Medium", 27), fill=MUTED)
    s = 17
    left, bottom = 118, 1000
    top, right = bottom - pd * s, left + pw * s
    road(d, left - 10, right + 10, bottom + 8, 44, "ROAD")
    inner = (left + sb["sides"] * s, top + sb["rear"] * s, right - sb["sides"] * s, bottom - sb["front"] * s)
    hatch_band(img, (left, top, right, bottom), inner)
    d = ImageDraw.Draw(img)
    d.rectangle(inner, fill="#E8F0DC", outline=INK, width=6)
    dashed_rect(d, (left, top, right, bottom), INK, 4)
    cx, cy = (inner[0] + inner[2]) / 2, (inner[1] + inner[3]) / 2
    d.text((cx, cy - 24), "Buildable", font=F("ExtraBold", 40), fill=INK, anchor="mm")
    d.text((cx, cy + 24), "area", font=F("ExtraBold", 40), fill=INK, anchor="mm")
    # accent arrows from each setback band into the buildable area
    ax_ = inner[0] + 70
    for (p0, p1) in [((ax_, bottom - 6), (ax_, bottom - 150)), ((left + 10, cy + 150), (cx - 120, cy + 150)),
                     ((right - 10, cy + 150), (cx + 120, cy + 150)), ((ax_, top + 6), (ax_, top + 150))]:
        d.line([p0, p1], fill=ACC, width=4)
        arrow_head(d, p1, (p1[0] - p0[0], p1[1] - p0[1]), ACC, 18)
    # labels inside the bands, with a background halo
    hf = F("Bold", 24)
    d.text((cx, bottom - sb["front"] * s / 2), "3 ft front", font=hf, fill=INK, anchor="mm", stroke_width=5, stroke_fill="#EEEAE0")
    d.text((cx, top + sb["rear"] * s / 2), "2 ft rear", font=hf, fill=INK, anchor="mm", stroke_width=5, stroke_fill="#EEEAE0")
    for xx, ang in ((left + sb["sides"] * s / 2, 90), (right - sb["sides"] * s / 2, 270)):
        t = Image.new("RGBA", (130, 34), (0, 0, 0, 0))
        ImageDraw.Draw(t).text((65, 17), "2 ft side", font=F("Bold", 22), fill=INK, anchor="mm", stroke_width=5, stroke_fill="#EEEAE0")
        t = t.rotate(ang, expand=True)
        img.paste(t, (int(xx - t.width / 2), int(cy - 200 - t.height / 2)), t)
    dim_h(d, left, right, top - 34, f"{pw}'")
    dim_v(img, d, left - 40, top, bottom, f"{pd}'")
    # legend
    ly = 1076
    hatch_band(img, (72, ly, 112, ly + 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([72, ly, 112, ly + 32], outline=INK, width=2)
    d.text((126, ly + 16), "Hatched = setback (our drawing margins: 3 ft front, 2 ft sides & rear)",
           font=F("Medium", 25), fill=INK, anchor="lm")
    # factors column
    x0 = 676
    y = 300
    d.text((x0, y), "3 things decide", font=F("Bold", 32), fill=INK)
    d.text((x0, y + 42), "your real setback", font=F("Bold", 32), fill=ACC)
    y += 116
    factors = [("1", "City / authority", "Each one sets its own rules"),
               ("2", "Road width", "Some need more at the front on wider roads"),
               ("3", "Plot size", "Very small plots can get relaxations")]
    for num, head, sub in factors:
        d.ellipse([x0, y, x0 + 52, y + 52], fill=ACC)
        d.text((x0 + 26, y + 26), num, font=F("ExtraBold", 30), fill=WHITE, anchor="mm")
        d.text((x0 + 68, y + 6), head, font=F("Bold", 29), fill=INK)
        y2 = text_block(d, (x0 + 68, y + 46), sub, F("Regular", 26), INK, W - 56 - x0 - 68, 32)
        y = max(y + 110, y2 + 34)
    d.rounded_rectangle([56, 1140, W - 56, 1222], 16, fill=WHITE, outline=HATCH, width=2)
    text_block(d, (84, 1163), "Our 3/2 ft margins are indicative drawing margins, not your city's rule.",
               F("Medium", 27), INK, W - 168, 36)
    footer(d, "Always confirm setbacks and FAR with your local authority before building.")
    return img


RENDER = {1: post01, 3: post03, 5: post05, 9: post09, 11: post11, 13: post13}

BAIT = ("comment ", "type yes", "tag someone", "tag us", "http", "www.", "#reels", "#viral")


def check_caption(c: str):
    low = c.lower()
    for b in BAIT:
        assert b not in low, (b, c)
    tags = [w for w in c.split() if w.startswith("#")]
    assert 1 <= len(tags) <= 5, tags
    assert "?" in c


def main():
    plan = json.load(open(os.path.join(PC, "plan_v2.json")))
    page = plan["pages"][0]
    assert page["page"].startswith("House Builder") or "House Builder" in page["page"]
    posts = page["posts"]
    os.makedirs(OUT, exist_ok=True)
    for n, p in enumerate(posts, 1):
        fmt = p["format"]
        if fmt.startswith("PLAN ALBUM / STILL"):
            img = grain(RENDER[n](posts), n)
            fn = f"{n:02d}.png"
            img.save(os.path.join(OUT, fn), optimize=True)
            typ, file_ = "photo", f"{REPO_REL}/{fn}"
        elif fmt == "TEXT QUESTION POST":
            typ, file_ = "text", None
        else:
            continue
        cap = p["caption"]
        check_caption(cap)
        with open(os.path.join(OUT, f"{n:02d}.json"), "w", encoding="utf-8") as fh:
            json.dump({"page": PAGE, "n": n, "type": typ, "file": file_, "caption": cap}, fh, ensure_ascii=False, indent=1)
        print(n, typ, file_)


if __name__ == "__main__":
    main()
