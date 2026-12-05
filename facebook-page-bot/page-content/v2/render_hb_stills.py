"""House Builder 3-D projects: v2 non-reel posts (stills + text question post).

Renders each "PLAN ALBUM / STILL" post of plan_v2.json (pages[0]) as ONE 1080x1350 PNG
(Facebook photo posts here accept a single image, so multi-slide albums are merged
into one sheet) and writes a manifest JSON for every post handled here, including the
text-only question post (no file).

    python3 render_hb_stills.py          # week 1: plan_v2.json -> v2/housebuilder
    PLAN_FILE=../plan_v3.json OUT_DIR=../v3 python3 render_hb_stills.py   # week 2 -> v3/housebuilder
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
REPO = os.path.dirname(os.path.dirname(PC))
# Inputs: PLAN_FILE (default plan_v2.json) and OUT_DIR (default this v2/ folder).
#   PLAN_FILE=.../plan_v3.json OUT_DIR=.../page-content/v3 python3 render_hb_stills.py
PLAN_FILE = os.path.abspath(os.environ.get("PLAN_FILE", os.path.join(PC, "plan_v2.json")))
OUT_DIR = os.path.abspath(os.environ.get("OUT_DIR", HERE))
OUT = os.path.join(OUT_DIR, PAGE)
REPO_REL = os.path.relpath(OUT, REPO).replace(os.sep, "/")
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
              compass_at=None, road_h=46, underlay=None, alias=None, leader_x=None, leader_min=19,
              outline=None, labels_on=True, leader_via_front=False, narrow_ft=0, narrow_drop=0):
    # leader_via_front: callout leaders drop into the front setback before turning right, so they
    #   never cross another room. narrow_ft/narrow_drop: labels in rooms <= narrow_ft wide are drawn
    #   narrow_drop px smaller than the size that fits, so they clear the walls. Defaults keep
    #   week-1 output unchanged.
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

    # labels (with leader_x set, rooms too small for a readable label get an outside callout
    # joined to the room by a leader line, so shrunk plans keep every room named)
    callouts = []
    for r in (rooms if labels_on else []):
        x0, y0, x1, y1 = rbox(r)
        rw, rh = (x1 - x0) * 0.85, (y1 - y0) * 0.85
        drop = narrow_drop if r["w"] <= narrow_ft else 0
        dm = dims(r["w"], r["h"])
        r0 = r["name"]
        r = dict(r, name=alias.get(r["name"], r["name"]))
        placed = False
        for size in range(label_max, (leader_min if leader_x else 18) - 1, -1):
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
            if drop:
                nf, df = F("SemiBold", size - drop), F("Medium", max(18, size - 4) - drop)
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
            ok = False
            for size in range(label_max - 2, 15, -1):
                nf = F("SemiBold", size)
                if tw(d, s1, nf) <= avail_w and size * 1.2 <= avail_h:
                    ok = True
                    break
            if leader_x is not None and (not ok or size < leader_min):
                callouts.append((r["name"], dm, ((x0 + x1) / 2, (y0 + y1) / 2)))
                continue
            t = Image.new("RGBA", (tw(d, s1, nf) + 8, int(nf.size * 1.4)), (0, 0, 0, 0))
            ImageDraw.Draw(t).text((t.width / 2, t.height / 2), s1, font=nf, fill=INK, anchor="mm")
            if vertical:
                t = t.rotate(90, expand=True)
            spot = free_spot((x0 - 6, y0 - 6, x1 + 6, y1 + 6), t.width, t.height) or ((x0 + x1) / 2, (y0 + y1) / 2)
            img.paste(t, (int(spot[0] - t.width / 2), int(spot[1] - t.height / 2)), t)

    if callouts:
        cf, cdf = F("SemiBold", 24), F("Medium", 21)
        callouts.sort(key=lambda c: c[2][1])
        ys, last = [], -1e9
        via_y = P(0, sb["front"] / 2)[1]
        for _, _, (_, cy) in callouts:
            yy = max(via_y if leader_via_front else cy, last + 62)
            ys.append(yy)
            last = yy
        for (nm, dm, (cx, cy)), ty in zip(callouts, ys):
            if leader_via_front:
                d.line([(cx, cy), (cx, via_y), (right + 14, via_y), (leader_x - 10, ty)], fill=ACC, width=3)
            else:
                d.line([(cx, cy), (right + 14, cy), (leader_x - 10, ty)], fill=ACC, width=3)
            d.ellipse([cx - 6, cy - 6, cx + 6, cy + 6], fill=ACC, outline=WHITE, width=2)
            d.text((leader_x, ty - 14), nm, font=cf, fill=INK, anchor="lm")
            if dims_on:
                d.text((leader_x, ty + 14), dm, font=cdf, fill=MUTED, anchor="lm")
    for nm in (outline or []):
        r = next(q for q in rooms if q["name"] == nm)
        x0, y0, x1, y1 = rbox(r)
        d.rectangle([x0 + 5, y0 + 5, x1 - 5, y1 - 5], outline=ACC, width=4)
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


# =========================================================================== week 2 (plan_v3.json)

M2FT = 3.28084


def footer_fit(d, text, size=25):
    """Footer band that shrinks its font until the text fits in 3 lines."""
    d.rectangle([0, 1250, W, H], fill=INK)
    while True:
        f = F("Medium", size)
        lines = wrap(d, text, f, W - 144)
        lh = int(size * 1.3)
        if len(lines) * lh <= 92 or size <= 19:
            break
        size -= 1
    y0 = 1250 + (100 - lh * len(lines)) / 2 + 2
    for i, ln in enumerate(lines):
        d.text((72, y0 + i * lh), ln, font=f, fill=WHITE)


def ftin_m(m):
    inches = m * M2FT * 12
    f, i = int(inches // 12), int(round(inches % 12))
    if i == 12:
        f, i = f + 1, 0
    return f"{f}'" + (f"{i}\"" if i else "")


def car_top(d, box, color="#FFFFFF"):
    """Generic top-view car silhouette (no brand), nose pointing up."""
    x0, y0, x1, y1 = box
    w_, h_ = x1 - x0, y1 - y0
    d.rounded_rectangle(box, int(w_ * 0.28), fill=color, outline=INK, width=3)
    # windscreen, roof, rear glass
    d.rounded_rectangle([x0 + w_ * 0.12, y0 + h_ * 0.24, x1 - w_ * 0.12, y0 + h_ * 0.36], 8, fill="#C9D3DD", outline=INK, width=2)
    d.rounded_rectangle([x0 + w_ * 0.14, y0 + h_ * 0.38, x1 - w_ * 0.14, y0 + h_ * 0.72], 10, outline=INK, width=2)
    d.rounded_rectangle([x0 + w_ * 0.14, y0 + h_ * 0.74, x1 - w_ * 0.14, y0 + h_ * 0.83], 8, fill="#C9D3DD", outline=INK, width=2)
    # mirrors
    for sx, sgn in ((x0, -1), (x1, 1)):
        d.rectangle([sx + sgn * 2 - (8 if sgn < 0 else 0), y0 + h_ * 0.27, sx + sgn * 2 + (8 if sgn > 0 else 0), y0 + h_ * 0.31], fill=INK)


def bike_top(d, box):
    x0, y0, x1, y1 = box
    cx, w_, h_ = (x0 + x1) / 2, x1 - x0, y1 - y0
    d.rounded_rectangle([cx - w_ * 0.12, y0 + h_ * 0.08, cx + w_ * 0.12, y1 - h_ * 0.08], 10, fill=WHITE, outline=INK, width=3)
    d.line([(cx - w_ * 0.34, y0 + h_ * 0.24), (cx + w_ * 0.34, y0 + h_ * 0.24)], fill=INK, width=4)
    d.rounded_rectangle([cx - w_ * 0.09, y0 + h_ * 0.42, cx + w_ * 0.09, y0 + h_ * 0.70], 8, fill="#C9D3DD", outline=INK, width=2)


def v3_post01(posts):
    p = posts[0]
    data = json.loads(p["data"])
    cars = data["cars_m"]
    bay_w, bay_d = data["bay"]["practical_ft"]
    cost = data["cost"]
    assert bay_w * bay_d == cost["area_sqft"] == 180
    lo, hi = (cost["area_sqft"] * r / 1e5 for r in cost["rate_inr_per_sqft"])
    assert (round(lo, 2), round(hi, 2)) == tuple(cost["cost_inr_lakh"])
    mn = data["bay"]["commonly_cited_min_m"]
    assert (ftin_m(mn[0]), ftin_m(mn[1])) == ("8'2\"", "16'5\"")
    img = canvas(1)
    d = ImageDraw.Draw(img)
    title(d, "Planning a car bay?", "Measure the car, then add the doors.", size=58)
    d.text((72, 206), "Top view, drawn to scale · three 10'×18' covered bays + two bike bays", font=F("Medium", 26), fill=MUTED)

    s = 22  # px per ft
    bike_w, bike_d = data["two_wheeler_ft"]
    total_ft = 3 * bay_w + 2 * bike_w
    left = (W - total_ft * s) / 2
    top = 300
    bottom = top + bay_d * s
    names = [("hatchback", "Hatchback"), ("compact_suv_sub4m", "Compact SUV (sub-4 m)"), ("midsize_suv", "Mid-size SUV")]
    door_side, other_side = 2.5, 1.5
    x = left
    labels = []  # (centre x, [lines]) drawn in a row under the road so no car overlaps text
    for key, lab in names:
        c = cars[key]
        L = sum(c["length"]) / 2 * M2FT
        Wd = sum(c["width"]) / 2 * M2FT
        bx = (x, top, x + bay_w * s, bottom)
        d.rectangle(bx, fill="#E2E2E2")
        dashed_rect(d, bx, INK, 3, 10, 7)
        # door clearance zones either side of the car (driver's door on the right for RHD cars)
        cx0 = x + (bay_w - Wd - door_side - other_side) / 2 * s + other_side * s
        cy0 = top + (bay_d - L) / 2 * s
        car_box = (cx0, cy0, cx0 + Wd * s, cy0 + L * s)
        layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        ld.rectangle([car_box[2], cy0 + L * s * 0.22, car_box[2] + door_side * s, cy0 + L * s * 0.62], fill=(0xE0, 0x70, 0x2B, 70))
        ld.rectangle([car_box[0] - other_side * s, cy0 + L * s * 0.22, car_box[0], cy0 + L * s * 0.62], fill=(0xE0, 0x70, 0x2B, 38))
        img.paste(Image.alpha_composite(img.convert("RGBA"), layer).convert("RGB"))
        d = ImageDraw.Draw(img)
        car_top(d, car_box)
        # door swing hint on the driver's side
        hy = cy0 + L * s * 0.30
        d.line([(car_box[2], hy), (car_box[2] + door_side * s * 0.92, hy + door_side * s * 0.55)], fill=ACC, width=4)
        ls = f"{ftin_m(c['length'][0])}–{ftin_m(c['length'][1])}" if ftin_m(c['length'][0]) != ftin_m(c['length'][1]) else ftin_m(c['length'][0])
        ws = f"{ftin_m(c['width'][0])}–{ftin_m(c['width'][1])}"
        labels.append((x + bay_w * s / 2, bay_w * s - 8, [lab, f"≈ {ls} long", f"× {ws} wide"]))
        x += bay_w * s
    bike_x0 = x
    for _ in range(2):
        bx = (x, bottom - bike_d * s, x + bike_w * s, bottom)
        d.rectangle(bx, fill="#E8F0DC")
        dashed_rect(d, bx, INK, 3, 10, 7)
        bike_top(d, (x + 8, bx[1] + 10, x + bike_w * s - 8, bottom - 10))
        x += bike_w * s
    labels.append(((bike_x0 + x) / 2, x - bike_x0 + 40, ["Bikes", f"{bike_w}'×{bike_d}'", "each"]))
    dim_h(d, left, left + bay_w * s, top - 30, f"{bay_w}'", font=F("SemiBold", 26))
    dim_v(img, d, left - 30, top, bottom, f"{bay_d}'", font=F("SemiBold", 26))
    d = ImageDraw.Draw(img)
    road(d, left - 10, left + total_ft * s + 10, bottom + 10, 40, f"ROAD · CAR GATE {data['gate_clear_ft'][0]}–{data['gate_clear_ft'][1]} FT CLEAR")
    # label row under the road: class name, then length and width, one column per bay
    ly0 = bottom + 60
    df = F("Medium", 22)
    for cx, maxw, (nm, l1, l2) in labels:
        size = 22
        while tw(d, nm, F("Bold", size)) > maxw + 40 and size > 18:  # neighbours' names are short
            size -= 1
        d.text((cx, ly0), nm, font=F("Bold", size), fill=INK, anchor="mt")
        for k, t in enumerate((l1, l2)):
            assert tw(d, t, df) <= maxw, t
            d.text((cx, ly0 + 28 + k * 26), t, font=df, fill=INK, anchor="mt")
    # legend for the door zones
    ly = ly0 + 92
    d.rectangle([72, ly, 104, ly + 24], fill="#F0B48E", outline=INK, width=1)
    d.text((114, ly + 12), "Door zone: ~2'6\" driver's side + ~1'6\" other side", font=F("Medium", 24), fill=INK, anchor="lm")

    # rules strip (box height from the measured wrapped bullets)
    y = ly + 40
    bf = F("Regular", 25)
    b1 = "Rule of thumb: car width + ~2'6\" + ~1'6\" ≈ 10 ft wide bay"
    b2 = f"Commonly cited minimum bay: {mn[0]} m × {mn[1]:g} m (≈ 8'2\"×16'5\") · practical covered bay with walls: {bay_w}'×{bay_d}'"
    nl = len(wrap(d, b1, bf, W - 168 - 26)) + len(wrap(d, b2, bf, W - 168 - 26))
    y_end = y + 14 + nl * 31 + 6 + 14
    d.rounded_rectangle([56, y, W - 56, y_end], 16, fill=WHITE, outline=HATCH, width=2)
    yy = bullet(d, 84, y + 14, b1, bf, W - 168, lh=31)
    yy = bullet(d, 84, yy + 6, b2, bf, W - 168, lh=31)
    assert yy <= y_end - 8, (yy, y_end)
    # cost card
    y0 = y_end + 12
    assert 1236 - y0 >= 200, y0
    d.rounded_rectangle([56, y0, W - 56, 1236], 20, fill=WHITE, outline=HATCH, width=2)
    d.text((84, y0 + 16), f"A {bay_w}'×{bay_d}' covered bay = {cost['area_sqft']} sq ft of your ground floor", font=F("Bold", 28), fill=INK)
    d.text((84, y0 + 54), f"≈ ₹{lo:.1f}–{hi:.1f} lakh", font=F("ExtraBold", 60), fill=ACC)
    d.text((560, y0 + 66), f"{cost['area_sqft']} sq ft × ₹1,000–1,800", font=F("SemiBold", 26), fill=INK)
    d.text((560, y0 + 98), "per sq ft · 2026 estimate", font=F("Regular", 24), fill=INK)
    text_block(d, (84, y0 + 136), "Assumes RCC slab on columns, basic flooring, no rooms or finishes inside · often quoted below the living-space rate · varies by city",
               F("Regular", 23), MUTED, W - 168, 29)
    footer_fit(d, "Car sizes are typical class ranges; check your own car's length and width · this week's plans use 12'–14' × 18' bays · parking rules vary by city")
    return img


def stair_treads(d, x0, y0, x1, y1, n, axis, color=INK):
    """n treads across a flight box; axis = direction of travel ('x' or 'y')."""
    for k in range(1, n):
        if axis == "x":
            xx = x0 + (x1 - x0) * k / n
            d.line([(xx, y0), (xx, y1)], fill=color, width=2)
        else:
            yy = y0 + (y1 - y0) * k / n
            d.line([(x0, yy), (x1, yy)], fill=color, width=2)


def up_arrow(d, pts, color=ACC):
    d.line(pts, fill=color, width=4, joint="curve")
    (ax, ay), (bx_, by_) = pts[-2], pts[-1]
    arrow_head(d, (bx_, by_), (bx_ - ax, by_ - ay), color, 16)
    d.ellipse([pts[0][0] - 6, pts[0][1] - 6, pts[0][0] + 6, pts[0][1] + 6], fill=color)


def v3_post03(posts):
    p = posts[2]
    data = json.loads(p["data"])
    ftf = data["footprints_drawn_for_ft"] * 12
    risers = data["risers"][0]
    assert abs(ftf / risers - data["riser_in"][0]) < 0.01
    treads = risers - 1
    tread = data["tread_in"]
    run_in = treads * tread
    assert run_in == 170  # 14'2"
    fw = data["flight_width_ft"]
    rules = data["rules_commonly_cited"]
    types = {t[0]: t for t in data["types"]}
    img = canvas(3)
    d = ImageDraw.Draw(img)
    title(d, "Which stair fits your plan?", "Space each type needs", size=58)
    d.text((72, 206), f"About 10–11 ft floor to floor · all four drawn to the same scale (for {data['footprints_drawn_for_ft']} ft)", font=F("Medium", 26), fill=MUTED)
    s = 22
    cells = [(56, 262, 532, 668), (548, 262, W - 56, 668), (56, 680, 532, 1060), (548, 680, W - 56, 1060)]
    for c in cells:
        d.rounded_rectangle(c, 18, fill=WHITE, outline=HATCH, width=2)
    hf, sf, nf = F("ExtraBold", 32), F("SemiBold", 24), F("Regular", 22)
    FILL = "#F3E3C8"
    LAND = "#EFE6D2"

    def head(c, name, size, note):
        d.text((c[0] + 24, c[1] + 18), name, font=hf, fill=INK)
        d.text((c[0] + 24, c[1] + 60), size, font=sf, fill=ACC)
        text_block(d, (c[0] + 24, c[3] - 64), note, nf, MUTED, c[2] - c[0] - 48, 27)

    # Straight: 8 treads + 3'6" mid landing + 8 treads (9 risers per flight, 18 total) = 16'10"
    c = cells[0]
    head(c, "Straight", "≈ 3'6\" × 17' incl. mid landing", "Simplest to build · longest footprint")
    per = 8
    assert 2 * (per + 1) == risers <= 2 * 15  # each flight stays within the per-flight riser cap
    fl_ft = per * tread / 12
    L_land = fw  # landing as deep as the stair is wide
    tot = 2 * fl_ft + L_land
    assert abs(tot * 12 - 202) < 0.01  # 16'10"
    x0 = (c[0] + c[2]) / 2 - tot * s / 2
    y0 = c[1] + 152
    xa, xb = x0 + fl_ft * s, x0 + (fl_ft + L_land) * s
    x1 = x0 + tot * s
    d.rectangle([x0, y0, xa, y0 + fw * s], fill=FILL, outline=INK, width=3)
    stair_treads(d, x0, y0, xa, y0 + fw * s, per, "x")
    d.rectangle([xa, y0, xb, y0 + fw * s], fill=LAND, outline=INK, width=3)
    d.rectangle([xb, y0, x1, y0 + fw * s], fill=FILL, outline=INK, width=3)
    stair_treads(d, xb, y0, x1, y0 + fw * s, per, "x")
    up_arrow(d, [(x0 + 10, y0 + fw * s * 0.72), (x1 - 12, y0 + fw * s * 0.72)])
    d.text(((xa + xb) / 2, y0 + fw * s * 0.32), "landing", font=F("Medium", 18), fill=INK, anchor="mm")
    df = F("SemiBold", 20)
    dim_h(d, x0, xa, y0 - 24, "6'8\"", font=df, bg=WHITE)
    dim_h(d, xa, xb, y0 - 24, "3'6\"", font=df, bg=WHITE)
    dim_h(d, xb, x1, y0 - 24, "6'8\"", font=df, bg=WHITE)
    dim_h(d, x0, x1, y0 + fw * s + 30, "16'10\" overall", font=F("SemiBold", 22), bg=WHITE)
    d.text(((x0 + x1) / 2, y0 + fw * s + 66), "8 treads + landing + 8 treads · 9 risers each", font=F("Medium", 21), fill=INK, anchor="mm")
    assert y0 + fw * s + 66 + 14 < c[3] - 64
    d.text((x1 + 6, y0 + fw * s / 2), "3'6\"", font=F("SemiBold", 20), fill=INK, anchor="lm")
    assert x1 + 6 + 40 < c[2] - 6

    # L-shaped: 8 treads + 3'6" landing + 8 treads, 10'2" each leg (about 10' x 10')
    c = cells[1]
    head(c, "L-shaped", "≈ 10' × 10' corner", "")
    text_block(d, (c[0] + 24, c[3] - 42), "Mid landing · storage under upper flight", nf, MUTED, c[2] - c[0] - 48, 27)
    assert tw(d, "Mid landing · storage under upper flight", nf) <= c[2] - c[0] - 48
    leg = 8 * tread / 12
    side = leg + fw
    ox = c[0] + 70
    oy = c[1] + 98
    bot = oy + side * s
    # flight 1 along the bottom (left -> right), landing bottom-right, flight 2 up the right side
    d.rectangle([ox, bot - fw * s, ox + leg * s, bot], fill=FILL, outline=INK, width=3)
    stair_treads(d, ox, bot - fw * s, ox + leg * s, bot, 8, "x")
    d.rectangle([ox + leg * s, bot - fw * s, ox + side * s, bot], fill=LAND, outline=INK, width=3)
    d.rectangle([ox + leg * s, oy, ox + side * s, bot - fw * s], fill=FILL, outline=INK, width=3)
    stair_treads(d, ox + leg * s, oy, ox + side * s, bot - fw * s, 8, "y")
    up_arrow(d, [(ox + 10, bot - fw * s / 2), (ox + (leg + fw / 2) * s, bot - fw * s / 2), (ox + (leg + fw / 2) * s, oy + 12)])
    d.rectangle([ox, oy, ox + leg * s, bot - fw * s], fill="#E6E0F0")
    dashed_rect(d, (ox, oy, ox + leg * s, bot - fw * s), MUTED, 2, 8, 6)
    d.text((ox + leg * s / 2, oy + leg * s / 2 - 12), "open", font=F("Medium", 20), fill=MUTED, anchor="mm")
    d.text((ox + leg * s / 2, oy + leg * s / 2 + 12), "floor", font=F("Medium", 20), fill=MUTED, anchor="mm")
    d.text((ox + side * s + 14, oy + 30), "8 treads", font=nf, fill=INK)
    d.text((ox + side * s + 14, bot - fw * s + 4), "landing", font=nf, fill=INK)
    d.text((ox + side * s + 14, bot - fw * s + 30), "3'6\"×3'6\"", font=nf, fill=INK)
    d.text((ox + leg * s / 2, bot + 6), "8 treads", font=nf, fill=INK, anchor="mt")
    assert bot + 6 + 24 < c[3] - 42

    # Dog-leg: two 3'6" flights + 6" gap = 7'6" wide; 6'8" flights + 3'6" landing within 10'6"
    c = cells[2]
    head(c, "Dog-leg (U)", "≈ 7'6\" × 10'6\"", "Two flights side by side · most compact main stair in Indian homes")
    dw, dl = 7.5, 10.5
    fl = 8 * tread / 12
    ox = c[0] + 60
    oy = c[1] + 98
    # drawn sideways (length along x) to fit the cell; landing on the right
    d.rectangle([ox, oy, ox + dl * s, oy + dw * s], outline=INK, width=2)
    lxp = ox + (dl - fw) * s
    d.rectangle([lxp, oy, ox + dl * s, oy + dw * s], fill=LAND, outline=INK, width=3)
    fx0 = lxp - fl * s
    d.rectangle([fx0, oy + (dw - fw) * s, lxp, oy + dw * s], fill=FILL, outline=INK, width=3)
    stair_treads(d, fx0, oy + (dw - fw) * s, lxp, oy + dw * s, 8, "x")
    d.rectangle([fx0, oy, lxp, oy + fw * s], fill=FILL, outline=INK, width=3)
    stair_treads(d, fx0, oy, lxp, oy + fw * s, 8, "x")
    up_arrow(d, [(fx0 + 10, oy + (dw - fw / 2) * s), (lxp + fw / 2 * s, oy + (dw - fw / 2) * s),
                 (lxp + fw / 2 * s, oy + fw / 2 * s), (fx0 + 14, oy + fw / 2 * s)])
    dim_y = oy + dw * s + 20
    assert dim_y + 15 + 10 <= c[3] - 64, (dim_y, c[3] - 64)  # dimension clears the caption
    dim_h(d, ox, ox + dl * s, dim_y, "10'6\"", font=F("SemiBold", 20), bg=WHITE)
    d.text((ox + dl * s + 12, oy + dw * s / 2), "7'6\"", font=F("SemiBold", 20), fill=INK, anchor="lm")

    # Spiral: 5'-6' diameter (drawn at 6')
    c = cells[3]
    head(c, "Spiral", "≈ 5'–6' diameter", "Fine for terrace access; hard for elders and furniture")
    R = 3 * s
    cx, cy = c[0] + 140, c[1] + 108 + R
    d.ellipse([cx - R, cy - R, cx + R, cy + R], fill=FILL, outline=INK, width=3)
    for k in range(12):
        a = math.radians(-90 + k * 27)
        d.line([(cx + 10 * math.cos(a), cy + 10 * math.sin(a)), (cx + R * math.cos(a), cy + R * math.sin(a))], fill=INK, width=2)
    d.ellipse([cx - 12, cy - 12, cx + 12, cy + 12], fill=INK)
    d.arc([cx - R * 0.66, cy - R * 0.66, cx + R * 0.66, cy + R * 0.66], -80, 220, fill=ACC, width=4)
    a = math.radians(220)
    arrow_head(d, (cx + R * 0.66 * math.cos(a), cy + R * 0.66 * math.sin(a)), (math.sin(a), -math.cos(a)), ACC, 16)
    d.text((cx + R + 24, cy - 26), "6' Ø drawn", font=sf, fill=INK)
    text_block(d, (cx + R + 24, cy + 6), "check your authority accepts it as the main stair", nf, INK, c[2] - (cx + R + 24) - 18, 26)

    # rules strip
    y = 1072
    d.rounded_rectangle([56, y, W - 56, 1238], 16, fill=WHITE, outline=ACC, width=2)
    d.text((84, y + 14), "Rules commonly cited (NBC-style; bye-laws vary)", font=F("Bold", 25), fill=INK)
    rf = F("Regular", 23)
    wm = rules["width_min_m"]
    items = [f"Riser ≤ {rules['riser_max_cm']} cm (≈7.5\")", f"Tread ≥ {rules['tread_min_cm']} cm (≈10\")",
             f"Headroom ≥ {rules['headroom_min_m'][0]}–{rules['headroom_min_m'][1]} m (≈6'11\"–7'3\")",
             f"Width ≥ {wm[0]}–{wm[1]:.1f} m (3'–3'3\"); 3'6\"–4' comfy",
             "Max ~12–15 risers per flight (varies by bye-law)"]
    row_y = y + 52
    for k in range(0, len(items), 2):
        ends = []
        for j, it in enumerate(items[k:k + 2]):
            solo = len(items[k:k + 2]) == 1
            ends.append(bullet(d, 88 if j == 0 else 520, row_y, it, rf, (W - 56 - 88 - 16) if solo else (428 if j == 0 else 500), lh=30))
        row_y = max(ends) + 4
    assert row_y <= 1238 - 6, row_y
    footer_fit(d, "Drawn for 10 ft floor to floor (9'6\" ceiling + slab: 18 risers ≈6.7\", 10\" treads). 10'6\"–11' needs 19–20 risers: ~10\"–1'8\" more run. Bye-laws and your engineer decide.")
    return img


def v3_post05(posts):
    p = posts[4]
    data = json.loads(p["data"])
    errs = strict_validate(data)
    assert not errs, errs
    total = sum(r[3] * r[4] for r in data["rooms"])
    rate = data["rate_inr_per_sqft"]
    lo, hi = total * rate[0] / 1e5, total * rate[1] / 1e5
    assert total == data["builtup_sqft"] == 720
    assert (round(lo, 2), round(hi, 2)) == tuple(data["cost_inr_lakh"])
    assert data["compass_on_screen"] == COMPASS[data["facing"]]
    pw, pd = data["plot_w_ft"], data["plot_d_ft"]
    sb = data["setbacks_ft"]
    bw_, bd_ = pw - 2 * sb["sides"], pd - sb["front"] - sb["rear"]
    img = canvas(5)
    d = ImageDraw.Draw(img)
    title(d, "20x50 north facing.", "Long and narrow, still 2BHK + 2 toilets.", size=54)
    d.text((72, 200), data["header"].title().replace("Bhk", "BHK").replace("X", "x") + " of 14 · 1000 sq ft plot", font=F("Medium", 26), fill=MUTED)
    left, bottom = 128, 1160
    sub_bottom = 200 + 32  # subtitle baseline area (26 px font incl. descenders)
    top_min = sub_bottom + 12 + 34 + 21  # dim line sits 34 px above the plot, label box is +-21 px
    s = (bottom - top_min) / pd
    g = draw_plan(img, data, left, bottom, s, label_max=24, leader_x=left + pw * s + 40, leader_min=19,
                  outline=data["highlight"], alias={"Common Toilet": "Common Toilet", "Attached Toilet": "Attached Toilet"},
                  leader_via_front=True, narrow_ft=6, narrow_drop=2)
    d = ImageDraw.Draw(img)
    x0, x1 = 640, W - 56
    ccx = (left + pw * s + x0) / 2  # centred in the gap so E/W letters clear the plan and the card
    assert ccx - 38 - 30 > left + pw * s and ccx + 38 + 30 < x0, ccx
    compass(d, ccx, 330, data["facing"])
    # right column
    y = 262
    d.rounded_rectangle([x0, y, x1, y + 98], 14, fill=WHITE, outline=ACC, width=2)
    d.text((x0 + 18, y + 14), f"Buildable ≈ {bw_}'×{bd_}'", font=F("Bold", 28), fill=INK)
    d.text((x0 + 18, y + 54), f"= {bw_ * bd_} sq ft after setbacks", font=F("Medium", 24), fill=ACC)
    y += 116
    d.text((x0, y), "Room table (sq ft)", font=F("Bold", 28), fill=INK)
    y += 42
    rf = F("Medium", 23)
    for i, r in enumerate(data["rooms"]):
        nm = r[0]
        hl = nm in data["highlight"]
        d.rectangle([x0, y, x1, y + 38], fill=ZEBRA[i % 2])
        d.rectangle([x0, y, x0 + 8, y + 38], fill=fill_for(nm))
        d.text((x0 + 18, y + 19), nm, font=F("Bold" if hl else "SemiBold", 23), fill=ACC if hl else INK, anchor="lm")
        d.text((x0 + 268, y + 19), dims(r[3], r[4]), font=rf, fill=MUTED, anchor="mm")
        d.text((x1 - 12, y + 19), str(r[3] * r[4]), font=rf, fill=INK, anchor="rm")
        y += 38
    d.line([(x0, y + 3), (x1, y + 3)], fill=INK, width=2)
    d.text((x0 + 18, y + 26), "Built-up", font=F("Bold", 25), fill=INK, anchor="lm")
    d.text((x1 - 12, y + 26), f"{total} sq ft", font=F("Bold", 25), fill=INK, anchor="rm")
    y += 62
    d.rounded_rectangle([x0, y, x1, y + 174], 16, fill=WHITE, outline=HATCH, width=2)
    d.text((x0 + 18, y + 12), "Est. cost, construction only", font=F("SemiBold", 24), fill=INK)
    d.text((x0 + 18, y + 44), f"₹{lo:.1f}–{hi:.1f} lakh", font=F("ExtraBold", 46), fill=ACC)
    d.text((x0 + 18, y + 104), f"{total} sq ft × ₹{rate[0]:,}–{rate[1]:,}", font=F("Regular", 23), fill=INK)
    d.text((x0 + 18, y + 134), "per sq ft · 2026 estimate", font=F("Regular", 23), fill=INK)
    y += 188
    d.rectangle([x0, y + 4, x0 + 26, y + 24], outline=ACC, width=4)
    text_block(d, (x0 + 38, y), "Front kitchen (north-west) and the 3 ft side passage", F("Medium", 22), INK, x1 - x0 - 38, 27)
    footer_fit(d, "Indicative · setbacks/FAR vary by city · the inner common toilet needs a ventilation duct · kitchen in the north-west is the usual Vastu alternative (convention)")
    return img


def zone_grid(im, P, b, cells, labels, alpha=44, lab_font=None, show_text=True):
    """3x3 equal zones over buildable box b=(x0,y0,x1,y1) in feet; cells: code->(i,j) (i across, j away from road)."""
    bx0, by0, bx1, by1 = b
    gx = [bx0 + i * (bx1 - bx0) / 3 for i in range(4)]
    gy = [by0 + j * (by1 - by0) / 3 for j in range(4)]
    ov = Image.new("RGBA", im.size, (0, 0, 0, 0))
    od = ImageDraw.Draw(ov)
    for code, (i, j) in cells.items():
        x0, y1 = P(gx[i], gy[j])
        x1, y0 = P(gx[i + 1], gy[j + 1])
        od.rectangle([x0, y0, x1, y1], fill=(0xE0, 0x70, 0x2B, alpha))
    im.paste(Image.alpha_composite(im.convert("RGBA"), ov).convert("RGB"))
    dd = ImageDraw.Draw(im)
    for v in gx[1:3]:
        dashed_line(dd, P(v, by0), P(v, by1), ACC, 3, 12, 9)
    for v in gy[1:3]:
        dashed_line(dd, P(bx0, v), P(bx1, v), ACC, 3, 12, 9)
    boxes = {}
    for code, (i, j) in cells.items():
        x0, y1 = P(gx[i], gy[j])
        x1, y0 = P(gx[i + 1], gy[j + 1])
        boxes[code] = (x0, y0, x1, y1)
    return boxes


def v3_post09(posts):
    p = posts[8]
    meta = json.loads(p["data"])
    import re
    ov_n = int(re.search(r"post (\d+)", meta["overlay_plans"]["north"]).group(1))
    data = json.loads(posts[ov_n - 1]["data"])
    errs = strict_validate(data)
    assert not errs, errs
    assert data["facing"] == "North" and data["plot_w_ft"] == 35 and data["plot_d_ft"] == 50
    nf_, ef_ = meta["north_facing"], meta["east_facing"]
    img = canvas(9)
    d = ImageDraw.Draw(img)
    title(d, "North facing plot?", "Here's where the Vastu zones land.", size=56)
    d.text((72, 200), "Road at the bottom = north · drawn over Plan 11 (35x50 north 3BHK)", font=F("Medium", 25), fill=MUTED)
    pw, pd = data["plot_w_ft"], data["plot_d_ft"]
    left, bottom = 112, 1040
    top_min = 200 + 31 + 12 + 34 + 21  # subtitle bottom + 12 px gap + dimension band
    s = (bottom - top_min) / pd
    sb = data["setbacks_ft"]
    b = (sb["sides"], sb["front"], pw - sb["sides"], pd - sb["rear"])
    # north facing: front-left = NE (i0,j0), front-right = NW (i2,j0), back-left = SE (i0,j2), back-right = SW (i2,j2)
    cells = {"NE": (0, 0), "NW": (2, 0), "SE": (0, 2), "SW": (2, 2)}
    where = {"NE": "front_left", "NW": "front_right", "SE": "back_left", "SW": "back_right"}
    for code, k in where.items():
        assert nf_[k].startswith(code + ":"), (code, nf_[k])
    boxes = {}

    def under(im, P):
        # fade the plan so the grid reads first
        wash = Image.new("RGBA", im.size, (0, 0, 0, 0))
        wd = ImageDraw.Draw(wash)
        x0, y1 = P(0, 0)
        x1, y0 = P(pw, pd)
        wd.rectangle([x0, y0, x1, y1], fill=(0xF6, 0xF3, 0xEC, 150))
        im.paste(Image.alpha_composite(im.convert("RGBA"), wash).convert("RGB"))
        boxes.update(zone_grid(im, P, b, cells, None, alpha=60))
        # centre cell
        dd = ImageDraw.Draw(im)
        gx = [b[0] + i * (b[2] - b[0]) / 3 for i in range(4)]
        gy = [b[1] + j * (b[3] - b[1]) / 3 for j in range(4)]
        cx0, cy1 = P(gx[1], gy[1])
        cx1, cy0 = P(gx[2], gy[2])
        boxes["C"] = (cx0, cy0, cx1, cy1)

    # draw plan without labels (room names would fight the zone labels): use dims_on False and tiny labels
    g = draw_plan(img, data, left, bottom, s, labels_on=False, dims_on=False, dim_arrows=True, underlay=under,
                  compass_at=None, road_h=40)
    d = ImageDraw.Draw(img)
    # zone labels on top
    for code, (x0, y0, x1, y1) in boxes.items():
        if code == "C":
            txt = nf_["centre"].split(":")[-1].strip()
            d.rounded_rectangle([(x0 + x1) / 2 - 76, (y0 + y1) / 2 - 34, (x0 + x1) / 2 + 76, (y0 + y1) / 2 + 34], 10, fill=WHITE, outline=MUTED, width=2)
            d.text(((x0 + x1) / 2, (y0 + y1) / 2 - 14), "Centre", font=F("Bold", 22), fill=MUTED, anchor="mm")
            d.text(((x0 + x1) / 2, (y0 + y1) / 2 + 14), "keep open", font=F("Medium", 20), fill=MUTED, anchor="mm")
            continue
        use = nf_[where[code]].split(":", 1)[1].strip()
        use = {"guest / kitchen alternative": "guest / kitchen alt."}.get(use, use)
        cx = (x0 + x1) / 2
        bwid = x1 - x0 - 16
        f = F("Medium", 21)
        lines = wrap(d, use, f, bwid - 8)
        hbox = 44 + 26 * len(lines) + 10
        cy = (y0 + y1) / 2
        d.rounded_rectangle([x0 + 8, cy - hbox / 2, x1 - 8, cy + hbox / 2], 10, fill=WHITE, outline=ACC, width=2)
        d.rounded_rectangle([cx - 32, cy - hbox / 2 + 8, cx + 32, cy - hbox / 2 + 40], 8, fill=ACC)
        d.text((cx, cy - hbox / 2 + 24), code, font=F("ExtraBold", 22), fill=WHITE, anchor="mm")
        for k, ln in enumerate(lines):
            d.text((cx, cy - hbox / 2 + 58 + k * 26), ln, font=f, fill=INK, anchor="mm")
    # position words in the setback band
    P = g["P"]
    d.text((P(b[0], 0)[0] + 4, P(0, 1.5)[1]), "front-left", font=F("SemiBold", 18), fill=INK, anchor="lm", stroke_width=4, stroke_fill="#EEEAE0")
    d.text((P(b[2], 0)[0] - 4, P(0, 1.5)[1]), "front-right", font=F("SemiBold", 18), fill=INK, anchor="rm", stroke_width=4, stroke_fill="#EEEAE0")
    d.text((P(b[0], 0)[0] + 4, P(0, pd - 1)[1]), "back-left", font=F("SemiBold", 18), fill=INK, anchor="lm", stroke_width=4, stroke_fill="#EEEAE0")
    d.text((P(b[2], 0)[0] - 4, P(0, pd - 1)[1]), "back-right", font=F("SemiBold", 18), fill=INK, anchor="rm", stroke_width=4, stroke_fill="#EEEAE0")

    # east facing inset (labels only)
    ix0, iy0, iw = 744, 262, 280
    legend_h = 42 + 3 * 27
    card_bot = iy0 + 84 + iw + legend_h + 16
    d.rounded_rectangle([ix0 - 14, iy0 - 10, W - 40, card_bot], 16, fill=WHITE, outline=HATCH, width=2)
    d.text((ix0, iy0 + 4), "For reference:", font=F("SemiBold", 22), fill=MUTED)
    d.text((ix0, iy0 + 32), "EAST facing", font=F("ExtraBold", 28), fill=INK)
    gs = iw / 3
    gy0 = iy0 + 84
    ecells = {"front_right": (2, 0), "front_left": (0, 0), "back_left": (0, 2), "back_right": (2, 2)}
    for k, (i, j) in ecells.items():
        code = ef_[k].split(":")[0]
        x0 = ix0 + i * gs
        y0 = gy0 + (2 - j) * gs
        d.rectangle([x0, y0, x0 + gs, y0 + gs], fill="#F6D9C4")
        d.rounded_rectangle([x0 + gs / 2 - 30, y0 + gs / 2 - 17, x0 + gs / 2 + 30, y0 + gs / 2 + 17], 8, fill=ACC)
        d.text((x0 + gs / 2, y0 + gs / 2), code, font=F("ExtraBold", 21), fill=WHITE, anchor="mm")
    for k in range(4):
        d.line([(ix0 + k * gs, gy0), (ix0 + k * gs, gy0 + iw)], fill=ACC, width=2)
        d.line([(ix0, gy0 + k * gs), (ix0 + iw, gy0 + k * gs)], fill=ACC, width=2)
    d.rectangle([ix0, gy0 + iw + 4, ix0 + iw, gy0 + iw + 28], fill=ROAD)
    d.text((ix0 + iw / 2, gy0 + iw + 16), "ROAD · EAST", font=F("SemiBold", 17), fill=WHITE, anchor="mm")
    ef = F("Regular", 21)
    yy = gy0 + iw + 42
    for k, lab in (("front_right", "front-right"), ("front_left", "front-left"), ("back_left", "back-left")):
        code, use = [t.strip() for t in ef_[k].split(":", 1)]
        d.text((ix0, yy), f"{code} = {lab}", font=F("SemiBold", 21), fill=INK)
        yy += 27
    assert yy + 4 <= card_bot - 8, (yy, card_bot)
    # compass for the main (north facing) plan, in free space below the inset
    ccx, ccy = (ix0 - 14 + W - 40) / 2, card_bot + 40 + 38 + 30
    d.text((ccx, card_bot + 30), "Main plan", font=F("SemiBold", 21), fill=MUTED, anchor="mm")
    compass(d, ccx, ccy + 10, "North")
    # what moves strip
    y = 1096
    d.rounded_rectangle([56, y, W - 56, 1238], 16, fill=WHITE, outline=ACC, width=2)
    d.text((84, y + 14), "What moves vs east facing", font=F("Bold", 28), fill=INK)
    bf = F("Regular", 25)
    bullet(d, 88, y + 56, "Kitchen: usually from the front (SE) to the back-left (SE)", bf, W - 176, lh=30)
    bullet(d, 88, y + 94, "Master bedroom: swaps from back-left to back-right (SW)", bf, W - 176, lh=30)
    footer_fit(d, "Vastu is a traditional convention, not an engineering or safety rule. Light, ventilation and bye-laws come first.")
    return img


def v3_post11(posts):
    p = posts[10]
    data = json.loads(p["data"])
    a = data["example_area_sqft"]
    lo, hi = (a * r / 1e5 for r in data["rate_inr_per_sqft"])
    assert (round(lo, 2), round(hi, 2)) == tuple(data["cost_inr_lakh"])
    shown = f"₹{lo:.1f}–{hi:.1f} lakh"
    assert shown == data["shown"].replace("₹", "₹"), (shown, data["shown"])
    img = canvas(11)
    d = ImageDraw.Draw(img)
    title(d, "Adding a first floor later?", "Here's the range.", size=58)
    d.text((72, 206), "Ranges, not promises · our 30x40 plans · 2026 estimate", font=F("Medium", 26), fill=MUTED)
    # big figure card
    y = 262
    d.rounded_rectangle([56, y, W - 56, y + 196], 20, fill=WHITE, outline=HATCH, width=2)
    d.text((88, y + 16), f"First floor, {a} sq ft", font=F("Bold", 30), fill=INK)
    d.text((88, y + 54), "≈ " + shown, font=F("ExtraBold", 72), fill=ACC)
    r0, r1 = data["rate_inr_per_sqft"]
    d.text((88, y + 146), f"{a} sq ft × ₹{r0:,}–{r1:,} per sq ft · construction only", font=F("SemiBold", 26), fill=INK)
    # section sketch G+1
    y0 = y + 220
    sx0, sx1 = 170, 910
    gl = y0 + 330  # ground line
    fh = 110  # floor height px
    pl = 26
    d.rectangle([56, gl, W - 56, gl + 16], fill=HATCH)
    for k in range(56, W - 56, 14):
        d.line([(k, gl + 16), (k + 10, gl + 4)], fill="#B9B1A0", width=1)
    # foundation footings
    for cx in (sx0 + 20, (sx0 + sx1) / 2, sx1 - 20):
        d.rectangle([cx - 34, gl + 18, cx + 34, gl + 44], fill="#C8C1B2", outline=INK, width=2)
    d.rectangle([sx0, gl - pl, sx1, gl], fill="#D8D2C4", outline=INK, width=2)  # plinth
    gtop = gl - pl - fh
    d.rectangle([sx0, gtop, sx1, gl - pl], fill="#F3E3C8", outline=INK, width=4)
    d.rectangle([sx0 - 10, gtop - 14, sx1 + 10, gtop], fill=INK)  # GF roof slab
    # columns
    for cx in (sx0 + 20, (sx0 + sx1) / 2, sx1 - 20):
        d.rectangle([cx - 8, gtop, cx + 8, gl - pl], fill="#8C97A3")
    d.text(((sx0 + sx1) / 4 + sx0 / 2 + 40, gl - pl - fh / 2), "Ground floor (built)", font=F("Bold", 26), fill=INK, anchor="mm")
    # first floor (dashed, accent)
    ftop = gtop - 14 - fh
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).rectangle([sx0, ftop, sx1, gtop - 14], fill=(0xE0, 0x70, 0x2B, 40))
    img.paste(Image.alpha_composite(img.convert("RGBA"), layer).convert("RGB"))
    d = ImageDraw.Draw(img)
    dashed_rect(d, (sx0, ftop, sx1, gtop - 14), ACC, 4, 14, 9)
    for cx in (sx0 + 20, (sx0 + sx1) / 2, sx1 - 20):
        dashed_line(d, (cx, ftop), (cx, gtop - 14), ACC, 6, 10, 8)
    d.text(((sx0 + sx1) / 2 - 190, ftop + fh / 2), "First floor (added later)", font=F("Bold", 26), fill=ACC, anchor="mm")
    # stair + water tank
    stx = sx1 - 200
    for k in range(7):
        d.rectangle([stx + k * 18, gtop - 14 - (k + 1) * 16, stx + (k + 1) * 18, gtop - 14], outline=ACC, width=2)
    d.text((stx + 64, gtop - 14 - 132), "new stair", font=F("SemiBold", 20), fill=ACC, anchor="mm")
    # water tank: old spot on the ground-floor roof (ghost) -> new spot on the new roof
    tx = 566
    d.rectangle([tx, gtop - 14 - 40, tx + 90, gtop - 16], fill=(250, 238, 228))
    dashed_rect(d, (tx, gtop - 14 - 40, tx + 90, gtop - 16), MUTED, 2, 6, 5)
    d.text((tx + 45, gtop - 14 - 20), "old", font=F("Medium", 18), fill=MUTED, anchor="mm")
    d.rectangle([tx, ftop - 46, tx + 90, ftop - 6], fill=WHITE, outline=INK, width=2)
    d.text((tx + 45, ftop - 26), "tank", font=F("SemiBold", 19), fill=INK, anchor="mm")
    dashed_line(d, (tx + 45, gtop - 14 - 44), (tx + 45, ftop + 8), INK, 2, 6, 5)
    arrow_head(d, (tx + 45, ftop - 2), (0, -1), INK, 12)
    d.text((tx - 14, ftop - 26), "tank moves up to the new roof", font=F("Medium", 20), fill=INK, anchor="rm")
    # check label for foundation: callout in clear space right of the house, leader to the footing
    fx = sx1 - 20 + 34
    d.text((sx1 + 22, gl - 74), "designed", font=F("SemiBold", 20), fill=INK, anchor="lm")
    d.text((sx1 + 22, gl - 50), "for G+1?", font=F("SemiBold", 20), fill=ACC, anchor="lm")
    d.line([(sx1 + 40, gl - 36), (fx - 6, gl + 22)], fill=INK, width=2)
    d.ellipse([fx - 11, gl + 25, fx - 3, gl + 33], fill=ACC)
    # three columns
    y = gl + 66
    cols = [("Can cost less per sq ft", ["No foundation", "No plinth", "Ground-floor roof becomes your floor"], "#E8F0DC"),
            ("Can cost more", ["New staircase", "Shifting the water tank", "Breaking the parapet", "Scaffolding around a lived-in house", "Matching old finishes"], "#F6D2C4"),
            ("Check first", ["Foundation and columns designed for G+1? Ask a structural engineer", "Approval for the extra floor (FAR)", "Plumbing and wiring routes"], "#DCE8F5")]
    raw = {"Can cost less per sq ft": data["cheaper_because"], "Can cost more": data["costlier_because"], "Check first": data["check_first"]}
    assert [len(raw[c[0]]) for c in cols] == [len(c[1]) for c in cols]
    cw = (W - 112 - 24) / 3
    cy1 = 1172
    for k, (hd, items, col) in enumerate(cols):
        x0 = 56 + k * (cw + 12)
        d.rounded_rectangle([x0, y, x0 + cw, cy1], 14, fill=WHITE, outline=HATCH, width=2)
        d.rounded_rectangle([x0, y, x0 + cw, y + 50], 14, fill=col)
        d.rectangle([x0, y + 36, x0 + cw, y + 50], fill=col)
        d.text((x0 + 16, y + 25), hd, font=F("Bold", 23), fill=INK, anchor="lm")
        yy = y + 62
        for it in items:
            yy = bullet(d, x0 + 14, yy, it, F("Regular", 21), cw - 24, lh=25) + 6
        assert yy <= cy1 + 2, (hd, yy)
    d.text((72, 1184), "Excludes approvals, interiors, strengthening work · varies by city and spec", font=F("Medium", 22), fill=MUTED)
    footer_fit(d, "If the ground floor wasn't designed for a second storey, adding one may not be safe without strengthening.")
    return img


def v3_post13(posts):
    p = posts[12]
    data = json.loads(p["data"])
    assert abs(data["habitable_clear_min_m"] * M2FT - 9.02) < 0.01
    assert abs(data["parapet_m"][0] * M2FT - 3.28) < 0.01
    ffl_ft = data["floor_to_ceiling_ft"] + data["slab_in"][1] / 12
    assert data["floor_to_floor_ft"][0] <= ffl_ft + 0.01
    img = canvas(13)
    d = ImageDraw.Draw(img)
    title(d, "Every height in your house,", "in one drawing", size=58)
    d.text((72, 206), "Wall section, indicative, commonly cited figures (to scale)", font=F("Medium", 26), fill=MUTED)
    s = 47  # px per ft
    plinth = data["plinth_common_ft"][0]
    ceil_ = data["floor_to_ceiling_ft"]
    slab = data["slab_in"][1] / 12
    par = data["parapet_ft"][1]
    lintel = data["lintel_ft"]
    sill = data["sill_ft"][1]
    gl = 1080  # ground line (road level)
    ffl = gl - plinth * s
    ceil_y = ffl - ceil_ * s
    roof = ceil_y - slab * s
    ptop = roof - par * s
    wx0, wx1 = 72, 484  # building body
    # ground + road (road tag kept left of the label column)
    lx = 616
    d.rectangle([56, gl, wx1 + 10, gl + 30], fill="#C8C1B2")
    d.rectangle([wx1 + 10, gl - 6, lx - 14, gl + 30], fill=ROAD)
    d.text(((wx1 + 10 + lx - 14) / 2, gl + 12), "ROAD", font=F("SemiBold", 18), fill=WHITE, anchor="mm")
    # plinth (hatched)
    hatch_band(img, (wx0, ffl, wx1, gl), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([wx0, ffl, wx1, gl], outline=INK, width=3)
    d.text(((wx0 + wx1) / 2, (ffl + gl) / 2), "plinth", font=F("Bold", 24), fill=INK, anchor="mm", stroke_width=4, stroke_fill="#EEEAE0")
    # room interior
    d.rectangle([wx0, ceil_y, wx1, ffl], fill="#F3E3C8", outline=INK, width=4)
    # slab + parapet
    d.rectangle([wx0 - 16, roof, wx1 + 16, ceil_y], fill="#8C97A3", outline=INK, width=2)
    d.rectangle([wx0 - 6, ptop, wx0 + 18, roof], fill="#D8D2C4", outline=INK, width=2)
    d.rectangle([wx1 - 18, ptop, wx1 + 6, roof], fill="#D8D2C4", outline=INK, width=2)
    d.text(((wx0 + wx1) / 2, (ptop + roof) / 2), "terrace", font=F("Medium", 22), fill=MUTED, anchor="mm")
    # door (3 ft) at left, window (3'6") at right, separate openings sharing the 7 ft lintel line
    dw_, ww_ = 3 * s, 3.5 * s
    dx0 = wx0 + 56
    wx_ = wx1 - 28 - ww_
    assert wx_ - (dx0 + dw_) >= 18, "door and window must not overlap"
    lint_y = ffl - lintel * s
    d.rectangle([dx0, lint_y, dx0 + dw_, ffl], fill=WHITE, outline=INK, width=3)
    d.rectangle([dx0 - 8, lint_y - 0.5 * s, dx0 + dw_ + 8, lint_y], fill="#B9B1A0", outline=INK, width=2)
    d.text((dx0 + dw_ / 2, ffl - lintel * s / 2), "door", font=F("Medium", 22), fill=INK, anchor="mm")
    d.rectangle([wx_, lint_y, wx_ + ww_, ffl - sill * s], fill="#C9D3DD", outline=INK, width=3)
    d.line([(wx_ + ww_ / 2, lint_y), (wx_ + ww_ / 2, ffl - sill * s)], fill=INK, width=2)
    d.rectangle([wx_ - 8, lint_y - 0.5 * s, wx_ + ww_ + 8, lint_y], fill="#B9B1A0", outline=INK, width=2)
    d.text((wx_ + ww_ / 2, lint_y - 0.25 * s), "lintel", font=F("SemiBold", 18), fill=INK, anchor="mm")
    d.text((dx0 + dw_ / 2, lint_y - 0.25 * s), "lintel", font=F("SemiBold", 18), fill=INK, anchor="mm")
    d.text((wx_ + ww_ * 0.25, ffl - (lintel + sill) * s / 2), "window", font=F("Medium", 19), fill=INK, anchor="mm",
           stroke_width=3, stroke_fill="#C9D3DD")
    # inner dims for openings: 7 ft beside the door, 3 ft sill under the window
    small = F("SemiBold", 20)
    dim_v(img, d, dx0 - 28, lint_y, ffl, "7 ft", font=small, bg="#F3E3C8")
    d = ImageDraw.Draw(img)
    dim_v(img, d, wx_ + ww_ / 2, ffl - sill * s, ffl, "3 ft", font=small, bg="#F3E3C8")
    d = ImageDraw.Draw(img)
    # outer dimension chain on the right
    cx = 530
    chain = [(ptop, roof, "parapet"), (roof, ceil_y, None), (ceil_y, ffl, "ceiling"), (ffl, gl, "plinth")]
    for y0, y1, _ in chain:
        if y1 - y0 > 40:
            d.line([(cx, y0), (cx, y1)], fill=INK, width=2)
            arrow_head(d, (cx, y0), (0, -1), INK, 12)
            arrow_head(d, (cx, y1), (0, 1), INK, 12)
        for yy in (y0, y1):
            d.line([(cx - 14, yy), (cx + 14, yy)], fill=INK, width=2)
            dashed_line(d, (wx1 + 22, yy), (cx - 16, yy), MUTED, 1, 5, 5)
    # floor to floor bracket
    bx = 586
    d.line([(bx, ceil_y - slab * s), (bx, ffl)], fill=ACC, width=3)
    for yy in (roof, ffl):
        d.line([(bx - 10, yy), (bx + 10, yy)], fill=ACC, width=3)
    # labels column (lx set above)
    hf, vf, nf = F("Bold", 25), F("ExtraBold", 28), F("Regular", 21)

    def lab(yc, head, val, note, col=INK):
        d.text((lx, yc - 34), head, font=hf, fill=col)
        d.text((lx, yc - 4), val, font=vf, fill=ACC)
        if note:
            text_block(d, (lx, yc + 32), note, nf, MUTED, W - 48 - lx, 25)

    lab((ptop + roof) / 2 - 8, "Parapet", "≈ 3'3\"–3'6\" (1.0–1.07 m)", "≥ 1 m is commonly cited for safety")
    d.text((lx, roof + 4), f"Slab ≈ {data['slab_in'][0]}–{data['slab_in'][1]}\"", font=F("Bold", 23), fill=INK)
    lab(ceil_y + 100, "Floor to ceiling", "≈ 10 ft", "habitable rooms ≥ 2.75 m (≈ 9 ft) clear")
    # 10 ft ceiling + 5-6" slab = 10'5"-10'6"; 11' only with floor finishes or a thicker slab
    assert abs(ffl_ft - 10.5) < 0.01
    d.text((lx, ceil_y + 204), "Floor to floor ≈ 10'6\"", font=F("Bold", 24), fill=ACC)
    d.text((lx, ceil_y + 234), "(up to ~11' with finishes / thicker slab)", font=F("Regular", 21), fill=MUTED)
    d.text((lx, ceil_y + 270), "Door / lintel ≈ 7 ft (2.1 m)", font=F("SemiBold", 23), fill=INK)
    d.text((lx, ceil_y + 302), "Window sill ≈ 2'6\"–3'", font=F("SemiBold", 23), fill=INK)
    wy = text_block(d, (lx, ceil_y + 334), "Window area ≥ 1/10 of floor area (some bye-laws ask 1/6)", F("Regular", 21), MUTED, W - 48 - lx, 25)
    pl_head = (ffl + gl) / 2 - 4 - 34
    assert wy + 10 <= pl_head, (wy, pl_head)
    assert len(wrap(d, "many go 2–3 ft where roads keep rising", F("Regular", 21), W - 48 - lx)) == 1
    lab((ffl + gl) / 2 - 4, "Plinth", "≥ 1'6\" above ground", "many go 2–3 ft where roads keep rising")
    # why the plinth matters
    y = 1124
    d.rounded_rectangle([56, y, W - 56, 1236], 16, fill=WHITE, outline=ACC, width=2)
    d.text((84, y + 16), "Why the plinth matters", font=F("Bold", 26), fill=INK)
    text_block(d, (84, y + 52), "Roads get resurfaced higher every few years, so a low plinth floods first.", F("Regular", 25), INK, W - 168, 30)
    footer_fit(d, "Figures are commonly cited guidelines; your local bye-laws and engineer set the final heights.")
    return img


RENDER = {1: post01, 3: post03, 5: post05, 9: post09, 11: post11, 13: post13}
RENDER_V3 = {1: v3_post01, 3: v3_post03, 5: v3_post05, 9: v3_post09, 11: v3_post11, 13: v3_post13}
RENDERERS = {"plan_v2.json": RENDER, "plan_v3.json": RENDER_V3}

BAIT = ("comment ", "type yes", "tag someone", "tag us", "http", "www.", "#reels", "#viral")


def check_caption(c: str):
    low = c.lower()
    for b in BAIT:
        assert b not in low, (b, c)
    tags = [w for w in c.split() if w.startswith("#")]
    assert 1 <= len(tags) <= 5, tags
    assert "?" in c


def main():
    plan = json.load(open(PLAN_FILE, encoding="utf-8"))
    render = RENDERERS[os.path.basename(PLAN_FILE)]
    page = plan["pages"][0]
    assert page["page"].startswith("House Builder") or "House Builder" in page["page"]
    posts = page["posts"]
    os.makedirs(OUT, exist_ok=True)
    for n, p in enumerate(posts, 1):
        fmt = p["format"]
        if fmt.startswith("PLAN ALBUM / STILL"):
            img = grain(render[n](posts), n)
            assert img.size == (W, H) and img.mode == "RGB"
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
