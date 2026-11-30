"""House Builder 3-D projects: PLAN-BUILD REEL renderer (plan_v2.json format 0).

Renders every House Builder post whose format starts with "PLAN-BUILD REEL"
(incl. the before/after variant) to v2/housebuilder/NN.mp4 + NN.json.

    python3 render_planbuild.py            # all posts
    python3 render_planbuild.py 2 12       # only posts 2 and 12

Everything is drawn in code (Pillow) and the audio is synthesised with numpy,
so there is no third-party footage, music or UI in the output.
"""
from __future__ import annotations

import json
import math
import os
import subprocess
import sys
import tempfile
import wave
from functools import lru_cache
from multiprocessing import Pool

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
PC = os.path.dirname(HERE)                      # facebook-page-bot/page-content
REPO = os.path.dirname(os.path.dirname(PC))     # repo root
sys.path.insert(0, PC)
import floorplan  # noqa: E402  (base overlap / in-plot / min-size checks)

# PLAN_FILE=plan_v3.json renders week 2 into v3/housebuilder; default plan_v2.json -> v2/housebuilder (week 1).
PLAN_FILE = os.environ.get("PLAN_FILE", "plan_v2.json")
PLAN_PATH = os.path.join(PC, os.path.basename(PLAN_FILE))
PLAN_VER = os.path.splitext(os.path.basename(PLAN_FILE))[0].replace("plan_", "")  # "v2", "v3", ...
WEEK1 = PLAN_VER == "v2"  # the per-post HEADERS / CAPTION_FIXES / TEXT_FIXES below are week-1 only
# OUT_DIR overrides the output root (default page-content/<plan version>, i.e. v2/ for plan_v2.json).
OUT = os.path.join(os.environ.get("OUT_DIR") or os.path.join(PC, PLAN_VER), "housebuilder")
W, H, FPS = 1080, 1920, 30

FONT_DIR = "/usr/share/fonts/opentype/inter/"
EXB, BOLD, SB, MED, REG = (FONT_DIR + f"Inter-{n}.otf" for n in ("ExtraBold", "Bold", "SemiBold", "Medium", "Regular"))

BG = (0xF6, 0xF3, 0xEC)
INK = (0x1E, 0x2A, 0x36)
ACCENT = (0xE0, 0x70, 0x2B)
HATCH = (0xD8, 0xD2, 0xC4)
BAND = (0xEE, 0xEA, 0xE0)
ROAD = (0x3A, 0x3F, 0x44)
MUTED = (0x5A, 0x64, 0x70)
RED = (0xC0, 0x39, 0x2B)
BEFORE_TINT = (0xF2, 0xB8, 0xB0)
FILLS = {
    "bedroom": "#DCE8F5", "living": "#F3E3C8", "kitchen": "#F6D2C4", "toilet": "#CDEBE3",
    "dining": "#EFE6D2", "circulation": "#ECECEC", "pooja": "#F7E9A8", "parking": "#E2E2E2",
    "open": "#E8F0DC", "utility": "#E6E0F0",
}
SAFE_X0, SAFE_X1, SAFE_Y0, SAFE_Y1 = 72, 960, 270, 1250
NAME_MIN, DIM_MIN = 18, 16  # smallest label sizes (px) on the full-size plan
EPS = 1e-6
BEFORE_HOOK = ["BEFORE: the toilet door", "opens onto the dining table"]
RATE = (1800, 2800)  # Rs/sq ft, indicative 2026 construction-only range used by the plan

# Short header per post (fits one line) + caption edits (see report).
HEADERS = {
    2: "30x40 EAST FACING 2BHK · PLAN 1 OF 7",
    4: "30x40 NORTH FACING 2BHK · PLAN 2 OF 7",
    6: "25x50 NORTH FACING 2BHK + PARKING · PLAN 4 OF 7",
    8: "30x50 EAST FACING 3BHK + PARKING · PLAN 5 OF 7",
    10: "20x40 NORTH FACING 2BHK · PLAN 6 OF 7",
    12: "30x45 EAST FACING 2BHK + PARKING · PLAN 7 OF 7",
}
CAPTION_FIXES = {
    # plan 2 (post 04) is already fixed in the schedule, so don't promise the answers decide it
    2: [("What's your plot size and facing? The answers decide plan 2.", "What's your plot size and facing?")],
    # only living space is a compact 8x8 living/dining and the store opens off the master: say so
    10: [("A side passage is what makes 2 proper bedrooms fit.",
          "A side passage is what makes 2 proper bedrooms fit. The trade-offs: a compact 8'x8' living + dining, "
          "and the utility / store opens off the master bedroom.")],
    # plan text said the pooja "stays" front-left, but in plan 1 (east facing) it was front-right
    4: [("and the pooja stays at the front-left (north-east).", "and the pooja moves to the front-left, still north-east.")],
    # the passage does not reach the kitchen/dining/foyer/parking, so "every room" was inaccurate
    8: [("one 4 ft passage reaches every room", "one 4 ft passage links the living room, all 3 bedrooms and the common bath")],
}
# week 1: posts whose published caption has the Vastu sentence before the cost sentence
VASTU_NOTE_EARLY = {10}
# caption edits for later weeks, keyed by plan version
CAPTION_FIXES_BY_VER = {
    "v3": {
        # wardrobe + store sit at the rear behind the bedrooms, so dropping them can't enlarge the front living room
        2: [("Would you give up the wardrobe and store for a bigger living room?",
             "Would you give up the wardrobe and store for bigger bedrooms, or keep the storage?")],
    },
}
# short in-plan names for rooms too small for their full name (the table always carries the full name)
ABBR = {"Wardrobe": "Wdr", "Store": "Str", "Pooja": "Pj", "Utility": "Utl", "Utility / Store": "Utl",
        "Wash Area": "Wash", "Toilet 2": "WC", "Attached Toilet": "WC", "Common Toilet": "WC",
        "Passage": "Psg", "Passage 2": "Psg", "Foyer": "Fyr", "Staircase": "Stair", "Sit-out": "S/O",
        "Bedroom 2": "Bed 2", "Bedroom 3": "Bed 3", "Master Bedroom": "Master", "Guest Bedroom": "Guest",
        "Car Parking": "Car", "Study": "Std", "Living + Dining": "L+D"}
# on-screen text edits (index into on_screen_text)
TEXT_FIXES = {
    10: {0: "Only 16 ft wide inside. A compact 2BHK. Watch.",
         2: "Compact living + dining 8'×8' · north-east, main door"},
}


def rgb(c):
    if isinstance(c, tuple):
        return c
    return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5))


def lerp(a, b, t):
    return a + (b - a) * t


def lerpc(c1, c2, t):
    t = max(0.0, min(1.0, t))
    return tuple(int(round(lerp(a, b, t))) for a, b in zip(c1, c2))


def clamp(v, a=0.0, b=1.0):
    return max(a, min(b, v))


def ease_io(t):
    t = clamp(t)
    return t * t * (3 - 2 * t)


def ease_out_back(t):
    t = clamp(t)
    c1 = 1.70158
    c3 = c1 + 1
    return 1 + c3 * (t - 1) ** 3 + c1 * (t - 1) ** 2


@lru_cache(maxsize=None)
def font(path, size):
    return ImageFont.truetype(path, max(8, int(size)))


def tw(d, text, f):
    b = d.textbbox((0, 0), text, font=f)
    return b[2] - b[0]


def ft(v):
    f = int(math.floor(v + EPS))
    i = round((v - f) * 12)
    if i == 12:
        f, i = f + 1, 0
    return f"{f}'" + (f"{i}\"" if i else "")


def rtype(name):
    n = name.lower()
    for keys, t in ((("parking",), "parking"), (("toilet", "bath"), "toilet"), (("kitchen",), "kitchen"),
                    (("bed",), "bedroom"), (("living",), "living"), (("dining",), "dining"), (("pooja",), "pooja"),
                    (("sit-out", "sit out", "balcony", "verandah"), "open"), (("utility", "store", "wash"), "utility"),
                    (("passage", "foyer", "lobby"), "circulation")):
        if any(k in n for k in keys):
            return t
    return "circulation"


# --------------------------------------------------------------------------- validation
def validate_strict(d):
    """Plan rules (stricter than floorplan.validate). Returns list of problems."""
    errs = []
    Wp, Dp = d["plot_w_ft"], d["plot_d_ft"]
    sb = d["setbacks_ft"]
    rooms = {r[0]: r for r in d["rooms"]}
    spec = {"plot_w": Wp, "plot_d": Dp, "rooms": [dict(name=r[0], x=r[1], y=r[2], w=r[3], h=r[4]) for r in d["rooms"]]}
    errs += floorplan.validate(spec)
    for n, x, y, w, h in d["rooms"]:
        if x < sb["sides"] - EPS or x + w > Wp - sb["sides"] + EPS or y < sb["front"] - EPS or y + h > Dp - sb["rear"] + EPS:
            errs.append(f"{n} outside buildable area")
        t, (s, l) = rtype(n), sorted((w, h))
        if t == "bedroom" and (s < 9.5 - EPS or l < 10 - EPS or w * h < 102 - EPS):
            errs.append(f"{n} {w}x{h} below 9.5x10 / 102 sq ft")
        if t == "kitchen" and (s < 7 - EPS or l < 8 - EPS or w * h < 54 - EPS):
            errs.append(f"{n} {w}x{h} below 7x8 / 54 sq ft")
        if t == "toilet" and (s < 4 - EPS or l < 6 - EPS):
            errs.append(f"{n} {w}x{h} below 4x6")
    adj = {n: set() for n in rooms}
    adj["road"] = set()

    def on_edge(r, ax, x, y, wd):
        _, rx, ry, rw, rh = r
        if ax == "x":
            return (abs(ry - y) < EPS or abs(ry + rh - y) < EPS) and rx - EPS <= x and x + wd <= rx + rw + EPS
        return (abs(rx - x) < EPS or abs(rx + rw - x) < EPS) and ry - EPS <= y and y + wd <= ry + rh + EPS

    for dr in d["doors"]:
        a, b = dr[0].split("|")
        x, y, ax, wd = dr[1:]
        for nm in (a, b):
            if nm == "road":
                ok = ax == "x" and abs(y - sb["front"]) < EPS
                other = rooms[b if nm == a else a]
                if not ok or abs(other[2] - sb["front"]) > EPS:
                    errs.append(f"door {dr[0]} not on road edge")
            elif nm not in rooms:
                errs.append(f"door {dr[0]}: unknown room {nm}")
            elif not on_edge(rooms[nm], ax, x, y, wd):
                errs.append(f"door {dr[0]} not on {nm}'s edge")
        if "road" not in (a, b) and a in rooms and b in rooms:
            ra, rb = rooms[a], rooms[b]
            if ax == "x":
                ok = (abs(ra[2] + ra[4] - y) < EPS and abs(rb[2] - y) < EPS) or (abs(rb[2] + rb[4] - y) < EPS and abs(ra[2] - y) < EPS)
            else:
                ok = (abs(ra[1] + ra[3] - x) < EPS and abs(rb[1] - x) < EPS) or (abs(rb[1] + rb[3] - x) < EPS and abs(ra[1] - x) < EPS)
            if not ok:
                errs.append(f"door {dr[0]} not on a shared wall")
        adj.setdefault(a, set()).add(b)
        adj.setdefault(b, set()).add(a)
    for oc in d.get("open_connections", []):
        a, b = oc[0].split("|")
        adj[a].add(b)
        adj[b].add(a)
    for n in rooms:  # car gate opening on the road edge
        if rtype(n) == "parking" and d.get("parking_note") is not None or (rtype(n) == "parking" and abs(rooms[n][2] - sb["front"]) < EPS):
            adj[n].add("road")
            adj["road"].add(n)
    seen, st = {"road"}, ["road"]
    while st:
        c = st.pop()
        for z in adj.get(c, ()):
            if z not in seen:
                seen.add(z)
                st.append(z)
    errs += [f"{n} not reachable from the road" for n in rooms if n not in seen]
    return errs


def inner_toilets(d):
    """Toilets with no edge on the buildable boundary (no outside wall for a window)."""
    sb, Wp, Dp = d["setbacks_ft"], d["plot_w_ft"], d["plot_d_ft"]
    return [n for n, x, y, w, h in d["rooms"] if rtype(n) == "toilet" and not (
        abs(x - sb["sides"]) < EPS or abs(x + w - (Wp - sb["sides"])) < EPS
        or abs(y - sb["front"]) < EPS or abs(y + h - (Dp - sb["rear"])) < EPS)]


# --------------------------------------------------------------------------- geometry
class Plan:
    STEP = 0.25

    def __init__(self, d, before=False):
        self.d = d
        self.W, self.D = d["plot_w_ft"], d["plot_d_ft"]
        self.sb = d["setbacks_ft"]
        self.rooms = [tuple(r) for r in d["rooms"]]
        self.byname = {r[0]: r for r in self.rooms}
        self.doors = d["doors"]
        self.open = {frozenset(oc[0].split("|")) for oc in d.get("open_connections", [])}
        self.before = before
        self._runs = {}

    def room_at(self, px, py, exclude):
        for r in self.rooms:
            if r[0] == exclude:
                continue
            _, x, y, w, h = r
            if x + 1e-3 < px < x + w - 1e-3 and y + 1e-3 < py < y + h - 1e-3:
                return r
        return None

    def edges(self, r):
        """Clockwise on screen (y_ft up): top-left -> top-right -> bottom-right -> bottom-left."""
        _, x, y, w, h = r
        return [((x, y + h), (x + w, y + h), (0, 1)), ((x + w, y + h), (x + w, y), (1, 0)),
                ((x + w, y), (x, y), (0, -1)), ((x, y), (x, y + h), (-1, 0))]

    def piece_class(self, r, mx, my, nrm, cut_doors):
        if cut_doors:
            for dr in self.doors:
                x, y, ax, wd = dr[1:]
                if ax == "x" and abs(my - y) < EPS and x - EPS < mx < x + wd + EPS:
                    return "gap"
                if ax == "y" and abs(mx - x) < EPS and y - EPS < my < y + wd + EPS:
                    return "gap"
        other = self.room_at(mx + nrm[0] * 0.05, my + nrm[1] * 0.05, r[0])
        t = rtype(r[0])
        if other is not None:
            if frozenset((r[0], other[0])) in self.open:
                return "none"
            if "parking" in (t, rtype(other[0])):
                return "ext"
            return "int"
        if t == "parking":
            return "dash"
        if t == "open":
            return "low"
        return "ext"

    def runs(self, r, cut_doors):
        key = (r[0], cut_doors)
        if key in self._runs:
            return self._runs[key]
        out = []
        for (x0, y0), (x1, y1), nrm in self.edges(r):
            L = abs(x1 - x0) + abs(y1 - y0)
            n = max(1, int(round(L / self.STEP)))
            dx, dy = (x1 - x0) / n, (y1 - y0) / n
            cls = [self.piece_class(r, x0 + dx * (i + .5), y0 + dy * (i + .5), nrm, cut_doors) for i in range(n)]
            i = 0
            while i < n:
                j = i
                while j + 1 < n and cls[j + 1] == cls[i]:
                    j += 1
                prev_gap = i > 0 and cls[i - 1] == "gap"
                next_gap = j + 1 < n and cls[j + 1] == "gap"
                out.append(dict(p0=(x0 + dx * i, y0 + dy * i), p1=(x0 + dx * (j + 1), y0 + dy * (j + 1)),
                                cls=cls[i], len=(j - i + 1) * self.STEP, cap0=not prev_gap, cap1=not next_gap))
                i = j + 1
        self._runs[key] = out
        return out


class Xf:
    """screen = (left + x*s, bottom - y*s)."""

    def __init__(self, s, left, bottom):
        self.s, self.left, self.bottom = s, left, bottom

    def P(self, x, y):
        return (self.left + x * self.s, self.bottom - y * self.s)

    def zoom(self, z, ax, ay):
        return Xf(self.s * z, ax - (ax - self.left) * z, ay + (self.bottom - ay) * z)

    @staticmethod
    def mix(a, b, t):
        return Xf(lerp(a.s, b.s, t), lerp(a.left, b.left, t), lerp(a.bottom, b.bottom, t))


# --------------------------------------------------------------------------- drawing helpers
WALLW = {"ext": 9, "int": 5, "low": 4, "dash": 3}


def draw_run(d, xf, run, frac=1.0, color=INK, wscale=1.0):
    cls = run["cls"]
    if cls in ("gap", "none") or frac <= 0:
        return
    (x0, y0), (x1, y1) = run["p0"], run["p1"]
    x1, y1 = lerp(x0, x1, frac), lerp(y0, y1, frac)
    a, b = xf.P(x0, y0), xf.P(x1, y1)
    w = max(2.0, WALLW[cls] * wscale)
    if cls == "dash":
        L = math.hypot(b[0] - a[0], b[1] - a[1])
        if L < 1:
            return
        ux, uy = (b[0] - a[0]) / L, (b[1] - a[1]) / L
        p = 0.0
        while p < L:
            q = min(L, p + 8)
            d.line([(a[0] + ux * p, a[1] + uy * p), (a[0] + ux * q, a[1] + uy * q)], fill=color, width=int(round(w)))
            p += 14
        return
    h = w / 2
    e0 = h if run["cap0"] else 0
    e1 = h if (run["cap1"] or frac < 1) else 0
    if abs(a[1] - b[1]) < 0.5:  # horizontal
        lo, hi = (a[0] - e0, b[0] + e1) if b[0] >= a[0] else (b[0] - e1, a[0] + e0)
        d.rectangle([lo, a[1] - h, hi, a[1] + h], fill=color)
    else:
        lo, hi = (a[1] - e0, b[1] + e1) if b[1] >= a[1] else (b[1] - e1, a[1] + e0)
        d.rectangle([a[0] - h, lo, a[0] + h, hi], fill=color)


def arrow_line(d, a, b, color, width=3, head=12):
    d.line([a, b], fill=color, width=width)
    for p, q in ((a, b), (b, a)):
        ang = math.atan2(p[1] - q[1], p[0] - q[0])
        pts = [p, (p[0] - head * math.cos(ang - 0.45), p[1] - head * math.sin(ang - 0.45)),
               (p[0] - head * math.cos(ang + 0.45), p[1] - head * math.sin(ang + 0.45))]
        d.polygon(pts, fill=color)


def text_rot(img, xy_center, text, f, color, angle=90, stroke=None):
    tmp = Image.new("RGBA", (int(f.size * len(text) * 0.8) + 40, int(f.size * 1.6)), (0, 0, 0, 0))
    td = ImageDraw.Draw(tmp)
    bb = td.textbbox((0, 0), text, font=f)
    tmp = tmp.crop((0, 0, bb[2] + 8, bb[3] + 8))
    kw = dict(stroke_width=3, stroke_fill=stroke) if stroke else {}
    ImageDraw.Draw(tmp).text((4, 2), text, font=f, fill=color, **kw)
    tmp = tmp.rotate(angle, expand=True)
    img.paste(tmp, (int(xy_center[0] - tmp.width / 2), int(xy_center[1] - tmp.height / 2)), tmp)


def wrap(d, text, f, maxw):
    words, lines, cur = text.split(" "), [], ""
    for w in words:
        t = (cur + " " + w).strip()
        if tw(d, t, f) <= maxw or not cur:
            cur = t
        else:
            lines.append(cur)
            cur = w
    if cur:
        lines.append(cur)
    return lines


# --------------------------------------------------------------------------- reel
class Reel:
    def __init__(self, n, post):
        self.n = n
        self.post = post
        self.d = json.loads(post["data"])
        self.variant = "before/after" in post["format"]
        self.plan = Plan(self.d)
        self.texts = list(post["on_screen_text"])
        for i, txt in (TEXT_FIXES.get(n, {}) if WEEK1 else {}).items():
            self.texts[i] = txt
        bv = self.d.get("before_variant")
        self.bv = bv if isinstance(bv, dict) else None   # week 2+: BEFORE sketch given as data
        self.before_hook = self.bv["hook"] if self.bv else BEFORE_HOOK
        self.off = 3.0 if self.variant else 0.0          # before/after: 3 s "before" sketch first
        self.T = 23.0 + self.off
        self.nfr = int(round(self.T * FPS))
        Wp, Dp = self.plan.W, self.plan.D
        s0 = min(880 / Wp, 620 / Dp)
        cx = 516  # centre of the x 72..960 safe zone
        self.base = Xf(s0, cx - Wp * s0 / 2, 1180)
        self.anchor = (cx, 1180 - Dp * s0 / 2)
        s1 = min(380 / Wp, 500 / Dp)
        self.small = Xf(s1, 72 + (380 - Wp * s1) / 2, 350 + Dp * s1)
        self.road_h0 = 60
        n_r = len(self.plan.rooms)
        self.room_t = [self.off + 3.0 + i * 12.0 / n_r for i in range(n_r)]
        self.room_dt = 12.0 / n_r
        self._captions()
        self._bg()
        self.dummy = ImageDraw.Draw(Image.new("RGB", (8, 8)))
        self._label_cache = {}
        self._no_leader = set()
        self._leaders = self._layout_leaders()
        if self.variant:
            self.before_plan = self._before_plan()

    # ---------------------------------------------------------------- texts
    def _captions(self):
        names = [r[0] for r in self.plan.rooms]
        lines = self.texts
        start = 1 if self.variant else 2  # variant has no setback line
        if self.variant:
            start = 3
        cand = list(range(start, len(lines)))

        def best(name, ptr):
            nl = name.lower()
            first = nl.split(" ")[0]
            order = [i for i in cand if i >= ptr] + [i for i in cand if i < ptr]
            for i in order:
                if nl in lines[i].lower():
                    return i
            for i in order:
                if first in lines[i].lower():
                    return i
            return ptr

        self.room_line, ptr = [], start
        for nm in names:
            ptr = best(nm, ptr)
            self.room_line.append(ptr)
        hi = self.d.get("highlight") or ["Passage", "Common Toilet"]
        self.highlight = [h for h in hi if h in self.plan.byname]
        seen, hl = set(), []
        for h in self.highlight:
            li = self.room_line[names.index(h)]
            if li not in seen:
                seen.add(li)
                hl.append(lines[li])
        self.hold_caption = " · ".join(hl) if len(" · ".join(hl)) < 105 else hl[0]
        A = self.d["builtup_sqft"]
        lo, hi_ = self.d["cost_inr_lakh"]
        parking = any(rtype(r[0]) == "parking" for r in self.plan.rooms)
        self.sum1 = f"Ground built-up ≈ {A} sq ft" + (" incl. parking" if parking else "")
        self.sum2 = f"Est. ₹{lo:.1f}–{hi_:.1f} lakh*"
        vastu = "vastu" in self.post["title"].lower() or any("vastu" in t.lower() for t in lines)
        foot = (f"*{A} sq ft × ₹{RATE[0]:,}–{RATE[1]:,}/sq ft (indicative 2026 range), construction only: "
                f"excl. land, approvals, interiors.")
        if parking:
            foot += " Parking usually costs less."
        foot += " Varies by city. Setbacks/FAR per local bye-laws."
        if vastu:
            foot += " Vastu = convention."
        self.inner_toilets = inner_toilets(self.d)
        if self.inner_toilets:
            foot += " Inner toilets need a ventilation duct."
        self.ground_only = bool(self.d.get("first_floor_note"))
        if self.ground_only:
            foot += " Ground floor only; first floor not shown or costed."
        self.foot = foot
        # sanity: cost range must equal area x rate
        assert abs(A * RATE[0] / 1e5 - lo) < 0.06 and abs(A * RATE[1] / 1e5 - hi_) < 0.06, (A, lo, hi_)
        assert abs(sum(r[3] * r[4] for r in self.plan.rooms) - A) < 1, "built-up != sum of rooms"

    def hook_lines(self, text):
        for sep in (". ", ": ", ", "):
            if sep in text:
                i = text.index(sep) + len(sep.rstrip())
                return [text[:i].strip(), text[i:].strip()]
        return [text]

    # ---------------------------------------------------------------- background
    def _bg(self):
        self.bgimg = Image.new("RGB", (W, H), BG)
        rng = np.random.default_rng(self.n)
        self.grain = []
        for _ in range(1):  # one static grain layer: per-frame noise doubled the bitrate past the 20 MB cap
            nz = rng.integers(0, 256, (H, W), dtype=np.uint8)
            self.grain.append(Image.fromarray(np.stack([nz] * 3, -1)))
        # 45-degree hatch lines, 1 px, 14 px pitch (full-frame mask, cut to the setback band per frame)
        hl = Image.new("L", (W, H), 0)
        hd = ImageDraw.Draw(hl)
        for k in range(-H, W + H, 14):
            hd.line([(k, H), (k + H, 0)], fill=255, width=1)
        self.hatchmask = hl

    # ---------------------------------------------------------------- labels
    def label_fit(self, name, dims, wpx, hpx, names_only=False):
        """Layout of a room label inside its room.

        Returns ("rot", text, font) for a rotated single line, a list of (text, font, kind) rows
        (kind "n" = name, "d" = dims), or None.  Dims are never smaller than DIM_MIN px: when name +
        dims can't fit, the label falls back to the name alone (the closing table carries the dims).
        """
        abbr_ok = names_only or name in self._no_leader  # full-size plan: a leader line beats an abbreviation
        key = (name, int(wpx), int(hpx), names_only, abbr_ok)
        if key in self._label_cache:
            return self._label_cache[key]
        res = None
        if not names_only:
            res = self._fit(name, dims, wpx, hpx)
        if res is None:
            res = self._fit(name, None, wpx, hpx)
        if res is None and abbr_ok and name in ABBR:  # e.g. a 4x4 wardrobe: "Wdr" (smaller floor in the shrunk table-phase plan)
            ab, floor = ABBR[name], (12 if names_only else 16)
            for size in range(26, floor - 1, -1):
                nf = font(SB, size)
                if tw(self.dummy, ab, nf) <= 0.86 * wpx and size * 1.2 <= 0.86 * hpx:
                    res = [(ab, nf, "n")]
                    break
                if hpx > 1.4 * wpx and tw(self.dummy, ab, nf) <= 0.86 * hpx and size * 1.3 <= 0.86 * wpx:
                    res = ("rot", ab, nf)  # narrow passage: rotated
                    break
        self._label_cache[key] = res
        return res

    def _fit(self, name, dims, wpx, hpx):
        d = self.dummy
        maxw, maxh = 0.82 * wpx, 0.82 * hpx
        parts = name.split(" ")

        def dfont(size):
            return font(MED, max(DIM_MIN, round(size * 0.8)))

        def ok(o):
            return max(tw(d, t, f) for t, f, _ in o) <= maxw and sum(f.size * 1.2 for _, f, _ in o) <= maxh

        # pass 1: name on one line (down to 20 px); pass 2: wrapped name / one-line combo (down to NAME_MIN)
        for pass_no, sizes in ((1, range(30, 19, -1)), (2, range(30, NAME_MIN - 1, -1))):
            for size in sizes:
                nf = font(SB, size)
                if dims is None:
                    opts = [[(name, nf, "n")]]
                    if pass_no == 2 and len(parts) > 1:
                        k = max(1, len(parts) // 2)
                        opts.append([(" ".join(parts[:k]), nf, "n"), (" ".join(parts[k:]), nf, "n")])
                else:
                    df = dfont(size)
                    opts = [[(name, nf, "n"), (dims, df, "d")]]
                    if pass_no == 2 and len(parts) > 1:
                        k = max(1, (len(parts) + 1) // 2)
                        opts.append([(" ".join(parts[:k]), nf, "n"), (" ".join(parts[k:]), nf, "n"), (dims, df, "d")])
                for o in opts:
                    if ok(o):
                        return o
        short = parts[-1] if len(parts) > 1 and parts[-1] in ("Toilet", "Bedroom", "Parking") else None
        if short:  # e.g. "Attached Toilet" -> "Toilet" (the table keeps the full name)
            for size in range(30, NAME_MIN - 1, -1):
                nf = font(SB, size)
                o = [(short, nf, "n")] if dims is None else [(short, nf, "n"), (dims, dfont(size), "d")]
                if ok(o):
                    return o
        if hpx > 1.4 * wpx:  # tall narrow room (passage, small toilet): rotated single line
            names = [name] + ([short] if short else [])
            for nm in names:
                txt = nm if dims is None else f"{nm}  {dims}"
                for size in range(30, (16 if dims is None else NAME_MIN) - 1, -1):
                    nf = font(SB, size)
                    if tw(d, txt, nf) <= 0.85 * hpx and size * 1.3 <= maxw:
                        return ("rot", txt, nf)
        return None

    def _leader_clear(self, room, side):
        """True if a horizontal leader from the room centre to the plot edge crosses no other room."""
        n, x, y, w, h = room
        yc = y + h / 2
        lo, hi = (x + w, self.plan.W) if side == "R" else (0, x)
        for r in self.plan.rooms:
            if r[0] == n:
                continue
            _, rx, ry, rw, rh = r
            if ry - EPS < yc < ry + rh + EPS and rx < hi - EPS and rx + rw > lo + EPS:
                return False
        return True

    def _layout_leaders(self):
        """Rooms whose name can't fit inside get a leader to a label outside the plot, but only when the
        leader can leave the room without crossing another room (else no in-plan label; the table lists it)."""
        xf = self.base
        _, cy0 = xf.P(0, self.plan.D)
        out, used = {}, {"L": [], "R": [(cy0 - 20, cy0 + 150)]}  # keep clear of the compass rose
        Wp = self.plan.W
        for r in self.plan.rooms:
            n, x, y, w, h = r
            if self.label_fit(n, f"{ft(w)}×{ft(h)}", w * xf.s, h * xf.s):
                continue
            pref = "L" if x + w / 2 < Wp / 2 else "R"
            sides = [s_ for s_ in (pref, "R" if pref == "L" else "L") if self._leader_clear(r, s_)]
            if not sides:
                self._no_leader.add(n)  # no clear path out: fall back to an in-room abbreviation
                continue
            side = sides[0]
            cx, cy = xf.P(x + w / 2, y + h / 2)
            ty = cy
            moved = True
            while moved:
                moved = False
                for (a, b) in sorted(used[side]):
                    if ty + 30 > a and ty - 30 < b:
                        ty, moved = b + 31, True
            used[side].append((ty - 30, ty + 30))
            out[n] = (side, ty)
        return out

    def _pill(self, d, box, room_box, fill):
        """Solid background behind a label (hides door swings), clipped to the room interior."""
        x0, y0, x1, y1 = box
        rx0, ry0, rx1, ry1 = room_box
        x0, y0, x1, y1 = max(x0, rx0), max(y0, ry0), min(x1, rx1), min(y1, ry1)
        if x1 > x0 and y1 > y0:
            d.rounded_rectangle([x0, y0, x1, y1], radius=8, fill=fill)

    def draw_label(self, d, xf, r, scale=1.0, alpha=1.0, names_only=False, ink=None, fill=None):
        n, x, y, w, h = r
        dims = f"{ft(w)}×{ft(h)}"
        cx, cy = xf.P(x + w / 2, y + h / 2)
        ink = ink or INK
        col = lerpc(BG, ink, alpha)
        col2 = lerpc(BG, (0x3A, 0x46, 0x52) if ink == INK else ink, alpha)
        bgfill = lerpc(BG, fill or rgb(FILLS[rtype(n)]), alpha)
        (ax, ay), (bx, by) = xf.P(x, y + h), xf.P(x + w, y)
        inset = 5 * xf.s / self.base.s + 1
        room_box = (ax + inset, ay + inset, bx - inset, by - inset)
        lay = self.label_fit(n, dims, w * xf.s, h * xf.s, names_only)
        if lay and lay[0] == "rot":
            _, txt, f = lay
            f = font(f.path, max(6, round(f.size * scale)))
            L = tw(d, txt, f)
            self._pill(d, (cx - f.size * 0.75 - 4, cy - L / 2 - 8, cx + f.size * 0.75 + 4, cy + L / 2 + 8), room_box, bgfill)
            text_rot(self._img, (cx, cy), txt, f, col)
            return
        if lay:
            rows = [(t, font(f.path, max(6, round(f.size * scale))), k) for t, f, k in lay]
            total = sum(f.size * 1.2 for _, f, _ in rows)
            wmax = max(tw(d, t, f) for t, f, _ in rows)
            self._pill(d, (cx - wmax / 2 - 8, cy - total / 2 - 4, cx + wmax / 2 + 8, cy + total / 2 + 4), room_box, bgfill)
            yy = cy - total / 2
            for t, f, k in rows:
                d.text((cx - tw(d, t, f) / 2, yy), t, font=f, fill=col2 if k == "d" else col)
                yy += f.size * 1.2
            return
        if names_only or n not in self._leaders:
            return
        side, ty = self._leaders[n]
        bx0, _ = xf.P(0, 0)
        bx1, _ = xf.P(self.plan.W, 0)
        ty = ty + (cy - self.base.P(x + w / 2, y + h / 2)[1])
        nf, df = font(SB, round(24 * scale)), font(MED, max(DIM_MIN, round(20 * scale)))
        if side == "R":
            lx = bx1 + 20
            avail = SAFE_X1 - lx
        else:
            lx = bx0 - 62
            avail = lx - SAFE_X0
        while (tw(d, n, nf) > avail or tw(d, dims, df) > avail) and nf.size > NAME_MIN:
            nf, df = font(SB, nf.size - 1), font(MED, max(DIM_MIN, df.size - 1))
        wn = max(tw(d, n, nf), tw(d, dims, df))
        tx = lx if side == "R" else lx - wn
        d.ellipse([cx - 4, cy - 4, cx + 4, cy + 4], fill=col)
        ex = lx - 6 if side == "R" else lx + 6
        elbow = bx1 + 8 if side == "R" else bx0 - 8
        d.line([(cx, cy), (elbow, cy), (ex, ty)], fill=col, width=2, joint="curve")
        d.text((tx, ty - nf.size * 1.1), n, font=nf, fill=col)
        d.text((tx, ty + 2), dims, font=df, fill=col2)

    # ---------------------------------------------------------------- pieces of a frame
    def draw_site(self, img, d, xf, t_local, dims_alpha=1.0, compass_alpha=1.0, hatch_p=0.0, road_label=True):
        P = xf.P
        Wp, Dp, sb = self.plan.W, self.plan.D, self.plan.sb
        x0, y0 = P(0, Dp)
        x1, y1 = P(Wp, 0)
        # setback band + hatch, wiping in from the road side
        if hatch_p > 0:
            bx0, by0 = P(sb["sides"], Dp - sb["rear"])
            bx1, by1 = P(Wp - sb["sides"], sb["front"])
            band = Image.new("L", (W, H), 0)
            bd = ImageDraw.Draw(band)
            bd.rectangle([x0, y0, x1, y1], fill=255)
            bd.rectangle([bx0, by0, bx1, by1], fill=0)
            top = y1 - (y1 - y0) * hatch_p
            bd.rectangle([0, 0, W, top], fill=0)
            img.paste(BAND, mask=band)
            img.paste(HATCH, mask=ImageChops.multiply(band, self.hatchmask))
        # road strip
        rh = self.road_h0 * xf.s / self.base.s
        d.rectangle([x0 - 30 * xf.s / self.base.s, y1, x1 + 30 * xf.s / self.base.s, y1 + rh], fill=ROAD)
        xx = x0 - 30 * xf.s / self.base.s + 10
        while xx < x1 + 30 * xf.s / self.base.s - 20:
            d.rectangle([xx, y1 + rh / 2 - 2, xx + 20, y1 + rh / 2 + 2], fill=(255, 255, 255))
            xx += 40
        if road_label:
            fac = self.d["facing"].upper()
            lab = f"ROAD · {fac} SIDE"
            f = font(SB, max(14, round(22 * xf.s / self.base.s)))
            lw = tw(d, lab, f)
            pad = 10
            mx = (x0 + x1) / 2
            d.rectangle([mx - lw / 2 - pad, y1 + rh / 2 - f.size * 0.75, mx + lw / 2 + pad, y1 + rh / 2 + f.size * 0.75], fill=ROAD)
            d.text((mx - lw / 2, y1 + rh / 2 - f.size * 0.62), lab, font=f, fill=(255, 255, 255))
        # plot boundary, 4 px dashed
        for (a, b) in (((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))):
            L = math.hypot(b[0] - a[0], b[1] - a[1])
            ux, uy = (b[0] - a[0]) / L, (b[1] - a[1]) / L
            p = 0
            while p < L:
                q = min(L, p + 14)
                d.line([(a[0] + ux * p, a[1] + uy * p), (a[0] + ux * q, a[1] + uy * q)], fill=INK, width=4)
                p += 22
        # dimension arrows with count-up
        if dims_alpha > 0:
            c = lerpc(BG, ACCENT, dims_alpha)
            k = 1.0 if t_local < 0.5 / FPS else 0.6 + 0.4 * clamp(t_local / 0.5)
            wv, dv = round(Wp * k), round(Dp * k)
            f = font(BOLD, 28)
            ya = y0 - 26
            arrow_line(d, (x0, ya), (x1, ya), c)
            lab = f"{wv} ft"
            lw = tw(d, lab, f)
            d.rectangle([(x0 + x1) / 2 - lw / 2 - 10, ya - 18, (x0 + x1) / 2 + lw / 2 + 10, ya + 18], fill=BG)
            d.text(((x0 + x1) / 2 - lw / 2, ya - 17), lab, font=f, fill=c)
            xa = x0 - 34
            arrow_line(d, (xa, y0), (xa, y1), c)
            lab = f"{dv} ft"
            lw = tw(d, lab, f)
            ym = (y0 + y1) / 2
            d.rectangle([xa - 18, ym - lw / 2 - 10, xa + 18, ym + lw / 2 + 10], fill=BG)
            text_rot(img, (xa, ym), lab, f, c)
        # compass rose
        if compass_alpha > 0:
            cs = self.d["compass_on_screen"]
            r = 38
            f = font(BOLD, 22)
            lw_r = tw(d, cs["right"], f)
            cx, cy = min(x1 + 82, SAFE_X1 - (r + 17) - lw_r / 2 - 2), y0 + 64  # right letter stays inside x<=960
            c = lerpc(BG, INK, compass_alpha)
            ca = lerpc(BG, ACCENT, compass_alpha)
            d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=c, width=2)
            f = font(BOLD, 22)
            dirs = {"top": (0, -1), "bottom": (0, 1), "left": (-1, 0), "right": (1, 0)}
            for side, (ux, uy) in dirs.items():
                letter = cs[side]
                lx, ly = cx + ux * (r + 17), cy + uy * (r + 17)
                lw = tw(d, letter, f)
                d.text((lx - lw / 2, ly - 14), letter, font=f, fill=ca if letter == "N" else c)
                if letter == "N":
                    tip = (cx + ux * (r - 4), cy + uy * (r - 4))
                    px_, py_ = -uy, ux
                    d.polygon([tip, (cx + px_ * 9, cy + py_ * 9), (cx - px_ * 9, cy - py_ * 9)], fill=ca)
                    d.polygon([(cx - ux * (r - 10), cy - uy * (r - 10)), (cx + px_ * 9, cy + py_ * 9), (cx - px_ * 9, cy - py_ * 9)], fill=c)

    def draw_rooms(self, img, d, xf, tl, final_state=False, names_only=False, label_alpha=1.0, wscale=1.0):
        """tl = global time; animates rooms per the timeline."""
        plan = self.plan
        self._img = img
        doors_on = final_state or tl >= self.off + 15.0
        door_p = 1.0 if final_state else clamp((tl - self.off - 15.0) / 0.5)
        states = []
        for i, r in enumerate(plan.rooms):
            t0 = self.room_t[i]
            if final_state:
                states.append((1, 1, 1))
                continue
            u = tl - t0
            if u < 0:
                states.append(None)
                continue
            states.append((clamp(u / 0.25), clamp((u - 0.08) / 0.35), clamp((u - 0.38) / 0.2)))
        # fills
        for r, st in zip(plan.rooms, states):
            if not st:
                continue
            n, x, y, w, h = r
            a, b = xf.P(x, y + h), xf.P(x + w, y)
            d.rectangle([a, b], fill=lerpc(BG, rgb(FILLS[rtype(n)]), st[0]))
        # walls
        for r, st in zip(plan.rooms, states):
            if not st or st[1] <= 0:
                continue
            runs = plan.runs(r, doors_on)
            total = sum(x["len"] for x in runs)
            left = st[1] * total
            for run in runs:
                if left <= 0:
                    break
                draw_run(d, xf, run, min(1.0, left / run["len"]), wscale=wscale)
                left -= run["len"]
        # doors
        if doors_on and door_p > 0:
            for dr in plan.doors:
                self.draw_door(d, xf, dr, door_p)
        # labels
        for r, st in zip(plan.rooms, states):
            if not st or st[2] <= 0:
                continue
            sc = lerp(0.8, 1.0, ease_out_back(st[2]))
            self.draw_label(d, xf, r, scale=sc, alpha=min(1.0, st[2] * 2) * label_alpha, names_only=names_only)

    def draw_door(self, d, xf, dr, p, color=INK):
        plan = self.plan
        a, b = dr[0].split("|")
        x, y, ax, wd = dr[1:]
        target = b
        if b == "road" or (rtype(b) == "circulation" and a != "road" and rtype(a) != "circulation"):
            target = a
        tr = plan.byname[target]
        if ax == "x":
            along, nrm = (1, 0), ((0, 1) if tr[2] >= y - EPS else (0, -1))
        else:
            along, nrm = (0, 1), ((1, 0) if tr[1] >= x - EPS else (-1, 0))
        phi = math.radians(90 * ease_io(p))
        pts = []
        for k in range(0, 21):
            th = phi * k / 20
            pts.append(xf.P(x + wd * (math.cos(th) * along[0] + math.sin(th) * nrm[0]),
                            y + wd * (math.cos(th) * along[1] + math.sin(th) * nrm[1])))
        if len(pts) > 1 and phi > 0.01:
            d.line(pts, fill=color, width=2)
        hinge = xf.P(x, y)
        d.line([hinge, pts[-1]], fill=color, width=3)

    # ---------------------------------------------------------------- before sketch (variant)
    def _before_plan(self):
        if self.bv:  # data-driven BEFORE sketch (rooms, doors from data.before_variant)
            bd = json.loads(json.dumps(self.d))
            bd["rooms"] = self.bv["rooms"]
            bd["doors"] = self.bv["doors"]
            bd["open_connections"] = self.bv.get("open_connections", [])
            errs = validate_strict(bd)
            if errs:
                raise SystemExit(f"post {self.n}: before_variant fails validation: {errs}")
            return Plan(bd, before=True)
        bd = json.loads(json.dumps(self.d))
        rooms = [r for r in bd["rooms"] if r[0] != "Passage"]
        for r in rooms:  # toilet + utility pushed straight against the dining wall (no passage)
            if r[0] == "Common Toilet":
                r[1:] = [2, 22, 6, 9]
            if r[0] == "Utility":
                r[1:] = [8, 22, 4, 9]
            if r[0] == "Passage 2":
                r[1:] = [12, 22, 4, 15]
        bd["rooms"] = rooms
        bd["doors"] = [x for x in bd["doors"] if "Passage|" not in x[0] or "Passage 2" in x[0]]
        bd["doors"] = [x for x in bd["doors"] if not x[0].startswith("Passage|")]
        bd["doors"].append(["Common Toilet|Dining", 6, 22, "x", 2])
        bd["doors"].append(["Dining|Passage 2", 12.5, 22, "x", 3])
        bd["doors"].append(["Utility|Passage 2", 12, 26, "y", 2.5])
        bd["open_connections"] = []
        return Plan(bd, before=True)

    def draw_before(self, img, d, xf):
        if self.bv:
            return self._draw_before_data(img, d, xf)
        bp = self.before_plan
        for r in bp.rooms:
            n, x, y, w, h = r
            a, b = xf.P(x, y + h), xf.P(x + w, y)
            d.rectangle([a, b], fill=BEFORE_TINT if n in ("Common Toilet", "Dining") else lerpc(BG, BEFORE_TINT, 0.45))
        for r in bp.rooms:
            for run in bp.runs(r, True):
                draw_run(d, xf, run, 1.0, color=(0x7A, 0x2E, 0x26))
        save, self.plan = self.plan, bp
        for dr in bp.doors:
            self.draw_door(d, xf, dr, 1.0, color=(0x7A, 0x2E, 0x26))
        self.plan = save
        # dining table glyph
        dn = bp.byname["Dining"]
        cx, cy = xf.P(dn[1] + 6.5, dn[2] + 6.3)
        tw_, th_ = 4.5 * xf.s, 2.6 * xf.s
        d.rounded_rectangle([cx - tw_ / 2, cy - th_ / 2, cx + tw_ / 2, cy + th_ / 2], radius=6, fill=(0xFF, 0xFF, 0xFF), outline=(0x7A, 0x2E, 0x26), width=3)
        for k in (-1, 0, 1):
            for sgn in (-1, 1):
                ccx, ccy = cx + k * tw_ / 3, cy + sgn * (th_ / 2 + 0.55 * xf.s)
                d.ellipse([ccx - 0.4 * xf.s, ccy - 0.4 * xf.s, ccx + 0.4 * xf.s, ccy + 0.4 * xf.s], outline=(0x7A, 0x2E, 0x26), width=2)
        # same room names as the AFTER plan (only the passage strip differs)
        self._img = img
        for r in bp.rooms:
            n = r[0]
            fill = BEFORE_TINT if n in ("Common Toilet", "Dining") else lerpc(BG, BEFORE_TINT, 0.45)
            if n == "Dining":  # name sits below the table glyph
                f = font(SB, 26)
                px_, py_ = xf.P(r[1] + 6.5, r[2] + 2.0)
                d.text((px_ - tw(d, n, f) / 2, py_ - 15), n, font=f, fill=(0x5A, 0x1E, 0x18))
                continue
            self.draw_label(d, xf, r, names_only=True, ink=(0x5A, 0x1E, 0x18), fill=fill)
        # red X on the toilet door that opens onto the dining
        hx, hy = xf.P(7, 22)
        r = 30
        d.line([(hx - r, hy - r), (hx + r, hy + r)], fill=RED, width=9)
        d.line([(hx - r, hy + r), (hx + r, hy - r)], fill=RED, width=9)

    def _draw_before_data(self, img, d, xf):
        """BEFORE sketch from data.before_variant: tint_rooms in full tint + red X on each, the rest pale."""
        bp = self.before_plan
        tint = set(self.bv.get("tint_rooms", []))
        ink = (0x7A, 0x2E, 0x26)

        def fill_of(n):
            return BEFORE_TINT if n in tint else lerpc(BG, BEFORE_TINT, 0.45)

        for r in bp.rooms:
            n, x, y, w, h = r
            a, b = xf.P(x, y + h), xf.P(x + w, y)
            d.rectangle([a, b], fill=fill_of(n))
        for r in bp.rooms:
            for run in bp.runs(r, True):
                draw_run(d, xf, run, 1.0, color=ink)
        save, self.plan = self.plan, bp
        for dr in bp.doors:
            self.draw_door(d, xf, dr, 1.0, color=ink)
        self.plan = save
        self._img = img
        for r in bp.rooms:
            self.draw_label(d, xf, r, names_only=True, ink=(0x5A, 0x1E, 0x18), fill=fill_of(r[0]))
        for n in tint:  # red X centred in the lower part of each tinted room (clear of its label)
            _, x, y, w, h = bp.byname[n]
            hx, hy = xf.P(x + w / 2, y + h * 0.3)
            rr = min(30, 0.25 * min(w, h) * xf.s)
            d.line([(hx - rr, hy - rr), (hx + rr, hy + rr)], fill=RED, width=9)
            d.line([(hx - rr, hy + rr), (hx + rr, hy - rr)], fill=RED, width=9)

    def draw_ghost(self, d, xf, alpha):
        """Faint outline of the final plan (before/after variant), traced over by the room build."""
        if alpha <= 0:
            return
        c = lerpc(BG, (0xB4, 0xAE, 0xA2), alpha)
        for r in self.plan.rooms:
            for run in self.plan.runs(r, True):
                draw_run(d, xf, run, 1.0, color=c, wscale=0.6)

    # ---------------------------------------------------------------- title zone
    def draw_header(self, d, alpha=1.0):
        f = font(EXB, 30)
        txt = self.d.get("header") or HEADERS[self.n]
        while tw(d, txt, f) > SAFE_X1 - SAFE_X0 and f.size > 22:
            f = font(EXB, f.size - 1)
        d.text((72, 288), txt, font=f, fill=lerpc(BG, ACCENT, alpha))

    def draw_hook(self, d, text, alpha=1.0, first_color=ACCENT):
        lines = text if isinstance(text, list) else self.hook_lines(text)
        size = 68
        while size > 44:
            f = font(EXB, size)
            if all(tw(d, ln, f) <= SAFE_X1 - SAFE_X0 for ln in lines):
                break
            size -= 2
        f = font(EXB, size)
        if any(tw(d, ln, f) > SAFE_X1 - SAFE_X0 for ln in lines):
            lines = wrap(d, text, f, SAFE_X1 - SAFE_X0)[:2]
        y = 292
        for i, ln in enumerate(lines[:2]):
            d.text((72, y), ln, font=f, fill=lerpc(BG, first_color if i == 0 else INK, alpha))
            y += size * 1.12

    def draw_caption(self, d, text, alpha=1.0):
        f = font(SB, 44)
        lines = wrap(d, text, f, SAFE_X1 - SAFE_X0)
        if len(lines) > 3:
            f = font(SB, 38)
            lines = wrap(d, text, f, SAFE_X1 - SAFE_X0)
        y = 342
        for ln in lines[:3]:
            d.text((72, y), ln, font=f, fill=lerpc(BG, INK, alpha))
            y += f.size * 1.18

    # ---------------------------------------------------------------- table phase
    def draw_table(self, img, d, u):
        """u = seconds since table phase start (19.5 s local)."""
        rooms = self.plan.rooms
        n = len(rooms)
        x0, x1 = 478, SAFE_X1
        rowh = 34 if n > 11 else 38
        fs = 25 if n > 11 else 27
        f, fb = font(SB, fs), font(BOLD, fs)
        fm = font(MED, fs)
        k = ease_io((u - 0.5) / 0.6)
        if k <= 0:
            return
        dy = (1 - k) * 140
        y = 352 + dy
        col = lambda c: lerpc(BG, c, k)  # noqa: E731
        d.rectangle([x0, y, x1, y + rowh], fill=col((0x1E, 0x2A, 0x36)))
        d.text((x0 + 12, y + (rowh - fs) / 2 - 3), "Room", font=fb, fill=col((255, 255, 255)))
        c2, c3 = x1 - 110, x1 - 12
        h2 = "W×D ft"
        d.text((c2 - tw(d, h2, fb), y + (rowh - fs) / 2 - 3), h2, font=fb, fill=col((255, 255, 255)))
        d.text((c3 - tw(d, "sq ft", fb), y + (rowh - fs) / 2 - 3), "sq ft", font=fb, fill=col((255, 255, 255)))
        y += rowh
        for i, (nm, rx, ry, w, h) in enumerate(rooms):
            d.rectangle([x0, y, x1, y + rowh], fill=col((255, 255, 255) if i % 2 == 0 else (0xEF, 0xEB, 0xE2)))
            sw = rgb(FILLS[rtype(nm)])
            d.rectangle([x0 + 8, y + 9, x0 + 20, y + rowh - 9], fill=col(sw))
            nf = f
            while tw(d, nm, nf) > c2 - 120 - (x0 + 28) and nf.size > 18:
                nf = font(SB, nf.size - 1)
            d.text((x0 + 28, y + (rowh - fs) / 2 - 3), nm, font=nf, fill=col(INK))
            dims = f"{ft(w)}×{ft(h)}"
            d.text((c2 - tw(d, dims, fm), y + (rowh - fs) / 2 - 3), dims, font=fm, fill=col(INK))
            a = f"{w * h:g}"
            d.text((c3 - tw(d, a, fm), y + (rowh - fs) / 2 - 3), a, font=fm, fill=col(INK))
            y += rowh
        self.table_bottom = y
        # summary + cost + footnote, under both columns
        k2 = ease_io((u - 1.3) / 0.4)
        if k2 > 0:
            ys = max(self.small.bottom + 60, y) + 28
            d.text((72, ys), self.sum1, font=font(BOLD, 36), fill=lerpc(BG, INK, k2))
            d.text((72, ys + 48), self.sum2, font=font(EXB, 58), fill=lerpc(BG, ACCENT, k2))
            f2 = font(SB, 26)
            sx = 72 + tw(d, self.sum2, font(EXB, 58)) + 18
            if self.ground_only:  # duplex: the estimate covers the drawn ground floor only
                d.text((sx, ys + 50), "ground floor only", font=f2, fill=lerpc(BG, ACCENT, k2))
            d.text((sx, ys + 78), "construction only", font=f2, fill=lerpc(BG, MUTED, k2))
        k3 = ease_io((u - 1.8) / 0.4)
        if k3 > 0:
            y0 = max(self.small.bottom + 60, y) + 28 + 128
            size = 23
            while True:
                ff = font(REG, size)
                lines = wrap(d, self.foot, ff, SAFE_X1 - SAFE_X0)
                lh = round(size * 1.26)
                if y0 + len(lines) * lh <= SAFE_Y1 or size <= 20:
                    break
                size -= 1
            yy = y0
            for ln in lines:
                d.text((72, yy), ln, font=ff, fill=lerpc(BG, MUTED, k3))
                yy += lh
            self.foot_bottom = yy

    # ---------------------------------------------------------------- full frame
    def frame(self, t):
        img = self.bgimg.copy()
        d = ImageDraw.Draw(img)
        z = 1 + 0.03 * t / self.T
        xf_full = self.base.zoom(z, *self.anchor)
        tl = t - self.off  # local timeline of the standard plan-build reel

        if self.variant and t < self.off + 0.5:
            if t < self.off:
                self.draw_site(img, d, xf_full, 0.5, dims_alpha=1.0, hatch_p=1.0)
                self.draw_before(img, d, xf_full)
                self.draw_hook(d, self.before_hook, first_color=RED)
                return self._grain(img, t)
            # wipe 3.0-3.5 s from the road side up: before -> after
            before = self.bgimg.copy()
            bd = ImageDraw.Draw(before)
            self.draw_site(before, bd, xf_full, 0.5, dims_alpha=1.0, hatch_p=1.0)
            self.draw_before(before, bd, xf_full)
            self.draw_hook(bd, self.before_hook, first_color=RED)
            self.draw_site(img, d, xf_full, max(0.0, tl), dims_alpha=1.0)
            self.draw_ghost(d, xf_full, 1.0)
            self.draw_hook(d, self.texts[1])
            p = ease_io((t - self.off) / 0.5)
            m = Image.new("L", (W, H), 255)
            ImageDraw.Draw(m).rectangle([0, H * (1 - p), W, H], fill=0)
            img.paste(before, mask=m)
            return self._grain(img, t)

        if tl < 19.5:
            xf = xf_full
            hatch_p = ease_io((tl - 2.0) / 1.0)
            self.draw_site(img, d, xf, tl, hatch_p=1.0 if self.variant else hatch_p)
            if self.variant:
                self.draw_ghost(d, xf, clamp((15.0 - tl) / 1.0))
            self.draw_rooms(img, d, xf, t)
            # highlight rings
            if 16.0 <= tl < 19.5:
                u = clamp((tl - 16.0) / 1.6)
                ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                od = ImageDraw.Draw(ov)
                for nm in self.highlight:
                    _, x, y, w, h = self.plan.byname[nm]
                    a, b = xf.P(x, y + h), xf.P(x + w, y)
                    g = 6 + 14 * math.sin(math.pi * u)
                    al = int(255 * (math.sin(math.pi * min(u, 0.5)) if u < 0.5 else 1 - 0.35 * (u - 0.5) / 0.5))
                    od.rounded_rectangle([a[0] - g, a[1] - g, b[0] + g, b[1] + g], radius=10, outline=ACCENT + (al,), width=6)
                img.paste(Image.alpha_composite(img.convert("RGBA"), ov).convert("RGB"))
                d = ImageDraw.Draw(img)
            # title zone
            if self.variant:
                if tl < 2.0:
                    self.draw_hook(d, self.texts[1])
                else:
                    self.draw_header(d)
                    if tl < 3.0:
                        cap = self.texts[2] + " · setbacks 3 ft front, 2 ft sides (indicative)"
                        self.draw_caption(d, cap, alpha=clamp((tl - 2.0) / 0.2))
                    else:
                        self._room_caption(d, tl, t)
            else:
                if tl < 2.0:
                    self.draw_hook(d, self.texts[0], alpha=1.0 if tl < 1.8 else 1 - (tl - 1.8) / 0.2)
                else:
                    self.draw_header(d, alpha=clamp((tl - 2.0) / 0.2))
                    if tl < 3.0:
                        self.draw_caption(d, self.texts[1], alpha=clamp((tl - 2.0) / 0.2))
                    else:
                        self._room_caption(d, tl, t)
            return self._grain(img, t)

        # table phase 19.5-22.5, crossfade to frame 1 at 22.5-23.0
        u = tl - 19.5
        k = ease_io(u / 0.7)
        xf = Xf.mix(xf_full, self.small, k)
        self.draw_site(img, d, xf, 10, dims_alpha=1 - k, compass_alpha=1 - k, hatch_p=1.0, road_label=k < 0.5)
        self.draw_rooms(img, d, xf, t, final_state=True, names_only=k > 0.5, label_alpha=1.0 if k < 0.3 or k > 0.7 else 0.3,
                        wscale=lerp(1.0, 0.75, k))
        self.draw_header(d)
        self.draw_table(img, d, u)
        img = self._grain(img, t)
        if tl >= 22.5:
            a = clamp((tl - 22.5) / 0.5)
            blank = self._grain(self.bgimg.copy(), t)
            if a < 0.5:
                img = Image.blend(img, blank, ease_io(a / 0.5))
            else:
                img = Image.blend(blank, self.first_frame, ease_io((a - 0.5) / 0.5))
        return img

    def _room_caption(self, d, tl, t):
        if tl < 15.0:
            idx = max(i for i, t0 in enumerate(self.room_t) if t0 <= t)
            li = self.room_line[idx]
            first = min(i for i, x in enumerate(self.room_line) if x == li and i <= idx and
                        all(self.room_line[j] == li for j in range(i, idx + 1)))
            a = clamp((t - self.room_t[first]) / 0.15)
            self.draw_caption(d, self.texts[li], alpha=a)
        elif tl < 16.0:
            self.draw_caption(d, "Doors cut in", alpha=clamp((tl - 15.0) / 0.15))
        else:
            self.draw_caption(d, self.hold_caption, alpha=clamp((tl - 16.0) / 0.15))

    def _grain(self, img, t):
        g = self.grain[int(t * FPS) % len(self.grain)]
        return Image.blend(img, g, 8 / 255)

    # ---------------------------------------------------------------- audio
    def audio(self, path):
        sr = 48000
        N = int(self.T * sr)
        t = np.arange(N) / sr
        out = np.zeros((N, 2))
        trem = 0.75 + 0.25 * np.sin(2 * np.pi * 0.2 * t)
        for i, f0 in enumerate((130.81, 164.81, 196.00, 246.94)):
            for ch, det in ((0, 1.0), (1, 1.0015)):
                ph = 0.7 * i + ch * 0.4
                s = np.sin(2 * np.pi * f0 * det * t + ph) + 0.3 * np.sin(2 * np.pi * 2 * f0 * det * t + ph)
                out[:, ch] += s
        out *= trem[:, None]
        # one-pole low-pass at 1.2 kHz, applied in the frequency domain
        fr = np.fft.rfftfreq(N, 1 / sr)
        hlp = 1 / np.sqrt(1 + (fr / 1200) ** 2)
        for ch in range(2):
            out[:, ch] = np.fft.irfft(np.fft.rfft(out[:, ch]) * hlp, N)
        env = np.minimum(1, t / 0.8) * np.minimum(1, np.maximum(0, (self.T - t) / 1.5))
        out *= env[:, None]
        out *= 10 ** (-20 / 20) / np.max(np.abs(out))
        # set the pad bed so the whole mix averages about -26 dB, then add SFX at their spec peaks
        out *= 10 ** (-26.5 / 20) / np.sqrt(np.mean(out ** 2))

        def add(start, sig, peak_db):
            i0 = int(start * sr)
            sig = sig / np.max(np.abs(sig)) * 10 ** (peak_db / 20)
            i1 = min(N, i0 + len(sig))
            out[i0:i1, 0] += sig[: i1 - i0] * 0.92
            out[i0:i1, 1] += sig[: i1 - i0]

        def pop(f=880):
            tt = np.arange(int(0.04 * sr)) / sr
            return np.sin(2 * np.pi * f * tt) * np.exp(-tt / 0.008)

        def whoosh(dur=0.35, lo=500, hi=3500):
            rng = np.random.default_rng(self.n)
            n = int(dur * sr)
            nz = rng.standard_normal(n)
            spec = np.fft.rfft(nz)
            ff = np.fft.rfftfreq(n, 1 / sr)
            spec[(ff < lo) | (ff > hi)] = 0
            nz = np.fft.irfft(spec, n)
            tt = np.arange(n) / n
            return nz * (tt ** 1.5) * np.minimum(1, (1 - tt) / 0.15)

        for t0 in self.room_t:
            add(t0 + 0.38, pop(), -14)
        add(self.off + 15.0, whoosh(), -18)
        add(self.off + 19.6, whoosh(0.3, 300, 2000), -22)
        add(self.off + 20.85, pop(660), -16)
        if self.variant:
            add(0.05, pop(330), -16)
            add(self.off - 0.05, whoosh(), -18)
        if np.max(np.abs(out)) > 0.3:  # keep peaks gentle (<= about -10.5 dBFS)
            out *= 0.3 / np.max(np.abs(out))
        pcm = (np.clip(out, -1, 1) * 32767).astype("<i2")
        with wave.open(path, "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(sr)
            w.writeframes(pcm.tobytes())

    # ---------------------------------------------------------------- render
    def render(self, out_mp4):
        self.first_frame = None
        self.first_frame = self.frame(0.0)
        with tempfile.TemporaryDirectory() as td:
            wav = os.path.join(td, "audio.wav")
            self.audio(wav)
            proc = subprocess.Popen(
                ["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}",
                 "-framerate", str(FPS), "-i", "-", "-i", wav, "-map", "0:v", "-map", "1:a",
                 "-c:v", "libx264", "-profile:v", "high", "-pix_fmt", "yuv420p", "-crf", "18", "-preset", "medium",
                 "-c:a", "aac", "-b:a", "128k", "-ar", "48000", "-shortest", "-movflags", "+faststart", out_mp4],
                stdin=subprocess.PIPE)
            for i in range(self.nfr):
                proc.stdin.write(self.frame(i / FPS).tobytes())
            proc.stdin.close()
            if proc.wait() != 0:
                raise RuntimeError("ffmpeg failed")


# --------------------------------------------------------------------------- captions + main
def final_caption(n, post):
    cap = post["caption"]
    fixes = CAPTION_FIXES if WEEK1 else CAPTION_FIXES_BY_VER.get(PLAN_VER, {})
    for old, new in fixes.get(n, []):
        assert old in cap, (n, old)
        cap = cap.replace(old, new)
    body, tags = cap.rsplit("\n\n", 1)
    # same test as Reel._captions: Vastu in the title or in any on-screen line
    vastu = "vastu" in post["title"].lower() or any("vastu" in t.lower() for t in post["on_screen_text"])
    vs = "Vastu placements are shown as a convention."
    early = WEEK1 and n in VASTU_NOTE_EARLY
    note = ("Indicative plan, not a construction drawing: setbacks and FAR vary by city, so check local bye-laws. "
            + (vs + " " if vastu and early else "")
            + "The cost on the last frame is a construction-only range (₹1,800–2,800/sq ft, 2026).")
    if vastu and not early:
        note += " " + vs
    d = json.loads(post["data"])
    if d.get("first_floor_note"):
        note = note.replace("construction-only range", "construction-only range for the ground floor only")
    if not WEEK1 and inner_toilets(d):  # week 1 captions stay byte-identical to the committed manifests
        note += " Toilets without an outside wall need a ventilation duct."
    return f"{body}\n\n{note}\n\n{tags}"


def plan_posts():
    p = json.load(open(PLAN_PATH))
    pg = p["pages"][0]
    return [(i + 1, po) for i, po in enumerate(pg["posts"]) if po["format"].startswith("PLAN-BUILD REEL")]


def render_one(args):
    n, post = args
    d = json.loads(post["data"])
    errs = validate_strict(d)
    if errs:
        raise SystemExit(f"post {n}: plan data fails validation: {errs}")
    reel = Reel(n, post)
    mp4 = os.path.join(OUT, f"{n:02d}.mp4")
    reel.render(mp4)
    man = {"page": "housebuilder", "n": n, "type": "reel",
           "file": os.path.relpath(mp4, REPO), "caption": final_caption(n, post)}
    with open(os.path.join(OUT, f"{n:02d}.json"), "w") as f:
        json.dump(man, f, ensure_ascii=False, indent=2)
    return n, os.path.getsize(mp4)


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    os.makedirs(OUT, exist_ok=True)
    want = {int(a) for a in argv}
    jobs = [j for j in plan_posts() if not want or j[0] in want]
    for j in jobs:
        e = validate_strict(json.loads(j[1]["data"]))
        print(f"post {j[0]}: validation {'OK' if not e else e}")
    with Pool(min(4, len(jobs))) as pool:
        for n, size in pool.imap_unordered(render_one, jobs):
            print(f"post {n}: {size / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
