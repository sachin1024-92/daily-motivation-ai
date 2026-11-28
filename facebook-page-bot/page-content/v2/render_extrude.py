"""House Builder 3-D projects: PLAN TO 3D EXTRUSION REEL (plan_v2.json format 2, post 14).

    python3 render_extrude.py          # renders v2/housebuilder/14.mp4 + 14.json
    python3 render_extrude.py --stills # also writes check frames to ./_extrude_check/

Geometry comes from post 4's data ("30x40 North Facing 2BHK", Plan 2) in plan_v2.json,
used exactly as given after it passes render_planbuild.validate_strict().

Rendering: orthographic camera (azimuth a, elevation phi), every wall is an axis-aligned
prism; the prisms are made disjoint (corner posts + wall runs + door lintels) and drawn
with the painter's algorithm, ordered by a pairwise "behind" relation that is exact for
disjoint axis-aligned boxes, then topologically sorted. Everything is drawn in Pillow at
2x and downsampled; audio is synthesised with numpy.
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
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
PC = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(PC))
sys.path.insert(0, HERE)
sys.path.insert(0, PC)
from render_planbuild import validate_strict, rtype  # noqa: E402

# PLAN_FILE=plan_v3.json renders week 2 into v3/housebuilder; default plan_v2.json -> v2/housebuilder (week 1).
PLAN_FILE = os.environ.get("PLAN_FILE", "plan_v2.json")
PLAN_PATH = os.path.join(PC, os.path.basename(PLAN_FILE))
PLAN_VER = os.path.splitext(os.path.basename(PLAN_FILE))[0].replace("plan_", "")
OUT = os.path.join(PC, PLAN_VER, "housebuilder")
POST_N = 14
SOURCE_N = 4  # week-1 default; overridden by the extrusion post's data.source_post
W, H, FPS = 1080, 1920, 30
SS = 2  # supersampling
T_TOTAL = 20.0

FONT_DIR = "/usr/share/fonts/opentype/inter/"
EXB, BOLD, SB, MED, REG = (FONT_DIR + f"Inter-{n}.otf" for n in ("ExtraBold", "Bold", "SemiBold", "Medium", "Regular"))

BG = (0xF6, 0xF3, 0xEC)
INK = (0x1E, 0x2A, 0x36)
ACCENT = (0xE0, 0x70, 0x2B)
MUTED = (0x5A, 0x64, 0x70)
PLOT = (0xEE, 0xEA, 0xE0)
SETBACK = (0xE2, 0xDC, 0xCE)
ROAD = (0x3A, 0x3F, 0x44)
SIDE_A = (0x8C, 0x97, 0xA3)
SIDE_B = (0xB7, 0xC0, 0xC9)
TOP = INK
FILLS = {
    "bedroom": "#DCE8F5", "living": "#F3E3C8", "kitchen": "#F6D2C4", "toilet": "#CDEBE3",
    "dining": "#EFE6D2", "circulation": "#ECECEC", "pooja": "#F7E9A8", "parking": "#E2E2E2",
    "open": "#E8F0DC", "utility": "#E6E0F0",
}

WALL_H, DOOR_H, PARAPET_H, LABEL_Z = 10.0, 7.0, 3.5, 11.0
T_EXT, T_INT = 0.75, 0.42  # wall thickness (ft): 9 in exterior, 5 in interior
ELEV_END, AZ_END, ORBIT = 30.0, 45.0, -15.0  # orbit swings toward the road-side facade
# model area (px, final 1080x1920 frame): x 90-960, y 420-1250 per render_spec
MX0, MX1, MY0, MY1 = 96, 954, 500, 1196

SHORT = {"Common Toilet": "Com. Toilet", "Attached Toilet": "Att. Toilet",
         "Master Bedroom": "Master Bed", "Wash Area": "Wash"}          # flat plan labels
FLOAT = {"Attached Toilet": "Att. Toilet", "Master Bedroom": "Master Bed", "Wash Area": "Wash Area"}  # 3D cards


def rgb(c):
    return c if isinstance(c, tuple) else tuple(int(c[i:i + 2], 16) for i in (1, 3, 5))


def clamp(v, a=0.0, b=1.0):
    return max(a, min(b, v))


def ease(t):
    t = clamp(t)
    return t * t * (3 - 2 * t)


def ease_out_back(t):
    t = clamp(t)
    c1 = 1.70158
    return 1 + (c1 + 1) * (t - 1) ** 3 + c1 * (t - 1) ** 2


def mix(c1, c2, t):
    t = clamp(t)
    return tuple(int(round(a + (b - a) * t)) for a, b in zip(c1, c2))


@lru_cache(maxsize=None)
def font(path, size):
    return ImageFont.truetype(path, max(8, int(round(size))))


def ft(v):
    f = int(math.floor(v + 1e-6))
    i = round((v - f) * 12)
    return f"{f}'" + (f"{i}\"" if i else "")


def load():
    p = json.load(open(PLAN_PATH))
    posts = p["pages"][0]["posts"]
    post = posts[POST_N - 1]
    try:
        pdata = json.loads(post["data"])
    except (ValueError, TypeError):
        pdata = {}
    src_n = int(pdata.get("source_post", SOURCE_N))
    src = posts[src_n - 1]
    if "source_post" not in pdata:  # week-1 plan: guard against the wrong source post
        assert "30x40 North Facing 2BHK" in src["title"], src["title"]
    if not src["format"].startswith("PLAN"):
        raise SystemExit(f"source post {src_n} is not a plan post: {src['format']}")
    d = json.loads(src["data"])
    if "rooms" not in d:
        raise SystemExit(f"source post {src_n} has no rooms")
    errs = validate_strict(d)
    if errs:
        raise SystemExit(f"post {src_n} data fails validation: {errs}")
    return d, post


# --------------------------------------------------------------------------- geometry
class Model:
    def __init__(self, d):
        self.d = d
        self.Wp, self.Dp = d["plot_w_ft"], d["plot_d_ft"]
        self.sb = d["setbacks_ft"]
        self.rooms = [tuple(r) for r in d["rooms"]]
        self.boxes = self._walls()

    def _inside(self, px, py):
        for n, x, y, w, h in self.rooms:
            if x < px < x + w and y < py < y + h:
                return n
        return None

    def _walls(self):
        # union of room edges per line
        hl, vl = {}, {}
        for _, x, y, w, h in self.rooms:
            for yy in (y, y + h):
                hl.setdefault(yy, []).append((x, x + w))
            for xx in (x, x + w):
                vl.setdefault(xx, []).append((y, y + h))

        def union(iv):
            iv = sorted(iv)
            out = [list(iv[0])]
            for a, b in iv[1:]:
                if a <= out[-1][1] + 1e-9:
                    out[-1][1] = max(out[-1][1], b)
                else:
                    out.append([a, b])
            return out

        hl = {k: union(v) for k, v in hl.items()}
        vl = {k: union(v) for k, v in vl.items()}

        def on(lines, c, p):
            return any(a - 1e-9 <= p <= b + 1e-9 for a, b in lines.get(c, []))

        # vertices = room corners + crossings
        verts = set()
        for _, x, y, w, h in self.rooms:
            verts |= {(x, y), (x + w, y), (x, y + h), (x + w, y + h)}
        for yy, ivs in hl.items():
            for xx in vl:
                if on(hl, yy, xx) and on(vl, xx, yy):
                    verts.add((xx, yy))
        verts = {v for v in verts if on(hl, v[1], v[0]) or on(vl, v[0], v[1])}

        def kind(mx, my, horiz):
            e = 0.05
            a = self._inside(mx, my + e) if horiz else self._inside(mx + e, my)
            b = self._inside(mx, my - e) if horiz else self._inside(mx - e, my)
            ext = a is None or b is None
            names = {a, b} - {None}
            open_ = ext and any(rtype(n) == "open" for n in names)
            return ext, open_

        segs = []  # (horiz, line, a, b, thick, open)
        for yy, ivs in hl.items():
            for a, b in ivs:
                cuts = sorted({v[0] for v in verts if abs(v[1] - yy) < 1e-9 and a - 1e-9 <= v[0] <= b + 1e-9})
                for p, q in zip(cuts, cuts[1:]):
                    ext, op = kind((p + q) / 2, yy, True)
                    segs.append((True, yy, p, q, T_EXT if ext else T_INT, op))
        for xx, ivs in vl.items():
            for a, b in ivs:
                cuts = sorted({v[1] for v in verts if abs(v[0] - xx) < 1e-9 and a - 1e-9 <= v[1] <= b + 1e-9})
                for p, q in zip(cuts, cuts[1:]):
                    ext, op = kind(xx, (p + q) / 2, False)
                    segs.append((False, xx, p, q, T_EXT if ext else T_INT, op))

        # post size at each vertex
        post = {}
        for v in verts:
            tx = [s[4] for s in segs if not s[0] and abs(s[1] - v[0]) < 1e-9 and (abs(s[2] - v[1]) < 1e-9 or abs(s[3] - v[1]) < 1e-9)]
            ty = [s[4] for s in segs if s[0] and abs(s[1] - v[1]) < 1e-9 and (abs(s[2] - v[0]) < 1e-9 or abs(s[3] - v[0]) < 1e-9)]
            px_ = max(tx) if tx else max(ty)
            py_ = max(ty) if ty else max(tx)
            op = all(s[5] for s in segs if ((s[0] and abs(s[1] - v[1]) < 1e-9 and (abs(s[2] - v[0]) < 1e-9 or abs(s[3] - v[0]) < 1e-9))
                                             or (not s[0] and abs(s[1] - v[0]) < 1e-9 and (abs(s[2] - v[1]) < 1e-9 or abs(s[3] - v[1]) < 1e-9))))
            post[v] = (px_, py_, op)

        boxes = []  # dict(x0,x1,y0,y1,kind) kind: wall | parapet | lintel | open
        for v, (px_, py_, op) in post.items():
            boxes.append(dict(x0=v[0] - px_ / 2, x1=v[0] + px_ / 2, y0=v[1] - py_ / 2, y1=v[1] + py_ / 2,
                              kind="parapet" if op else "wall"))
        doors = self.d["doors"]
        for horiz, c, a, b, t, op in segs:
            va = (a, c) if horiz else (c, a)
            vb = (b, c) if horiz else (c, b)
            ia = a + post[va][0 if horiz else 1] / 2
            ib = b - post[vb][0 if horiz else 1] / 2
            cuts = []
            for dr in doors:
                x, y, ax, wd = dr[1:]
                if horiz and ax == "x" and abs(y - c) < 1e-9 and a < x + wd / 2 < b:
                    cuts.append((x, x + wd, "road" in dr[0]))
                if not horiz and ax == "y" and abs(x - c) < 1e-9 and a < y + wd / 2 < b:
                    cuts.append((y, y + wd, "road" in dr[0]))
            cuts.sort()
            pos = ia
            pieces = []
            for g0, g1, road in cuts:
                assert ia - 1e-9 <= g0 and g1 <= ib + 1e-9, ("door overlaps a wall junction", g0, g1)
                if g0 > pos + 1e-6:
                    pieces.append((pos, g0, "parapet" if op else "wall"))
                pieces.append((g0, g1, "open" if (road or op) else "lintel"))
                pos = g1
            if ib > pos + 1e-6:
                pieces.append((pos, ib, "parapet" if op else "wall"))
            for p, q, k in pieces:
                if k == "open":
                    continue
                if horiz:
                    boxes.append(dict(x0=p, x1=q, y0=c - t / 2, y1=c + t / 2, kind=k))
                else:
                    boxes.append(dict(x0=c - t / 2, x1=c + t / 2, y0=p, y1=q, kind=k))
        # sanity: boxes pairwise disjoint (touching allowed)
        for i, A in enumerate(boxes):
            for B in boxes[i + 1:]:
                ox = min(A["x1"], B["x1"]) - max(A["x0"], B["x0"])
                oy = min(A["y1"], B["y1"]) - max(A["y0"], B["y0"])
                assert not (ox > 1e-6 and oy > 1e-6), ("overlapping prisms", A, B)
        return boxes

    @staticmethod
    def zrange(b, h):
        """z extent of a box when the walls stand at height h (0..WALL_H)."""
        if b["kind"] == "wall":
            return 0.0, h
        if b["kind"] == "parapet":
            return 0.0, min(h, PARAPET_H)
        if b["kind"] == "lintel":
            return (DOOR_H, h) if h > DOOR_H + 1e-3 else None
        return None


# --------------------------------------------------------------------------- camera
class Cam:
    def __init__(self, az, el, s, cx, cy, xc, yc):
        self.a, self.el = math.radians(az), math.radians(el)
        self.ca, self.sa = math.cos(self.a), math.sin(self.a)
        self.se, self.ce = math.sin(self.el), math.cos(self.el)
        self.s, self.cx, self.cy, self.xc, self.yc = s, cx, cy, xc, yc
        # horizontal unit vector pointing from the model toward the viewer
        self.e = (self.sa, -self.ca)

    def uv(self, x, y):
        x, y = x - self.xc, y - self.yc
        return x * self.ca + y * self.sa, -x * self.sa + y * self.ca

    def p(self, x, y, z=0.0):
        u, v = self.uv(x, y)
        return (self.cx + self.s * u, self.cy - self.s * (v * self.se + z * self.ce))


def raw_bbox(model, az, el):
    c = Cam(az, el, 1.0, 0, 0, model.Wp / 2, model.Dp / 2)
    pts = []
    for x in (0, model.Wp):
        for y in (-8.6 + 4.1 * clamp((90 - el) / 20), model.Dp):
            pts.append(c.p(x, y, 0))
    for x in (1.5, 28.5):
        for y in (2.5, 38.5):
            pts.append(c.p(x, y, WALL_H))
            pts.append(c.p(x, y, LABEL_Z + 2.2))
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    return min(xs), max(xs), min(ys), max(ys)


def fit_scale(model, views):
    s = 1e9
    for az, el in views:
        x0, x1, y0, y1 = raw_bbox(model, az, el)
        s = min(s, (MX1 - MX0) / (x1 - x0), (MY1 - MY0) / (y1 - y0))
    return s


# --------------------------------------------------------------------------- reel
class Reel:
    def __init__(self):
        self.d, self.post = load()
        self.m = Model(self.d)
        self.txt = self.post["on_screen_text"]
        self.s_flat = fit_scale(self.m, [(0, 90)]) * 0.96
        self.s_iso = fit_scale(self.m, [(AZ_END + ORBIT * k / 8, ELEV_END) for k in range(9)])
        self.nfr = int(T_TOTAL * FPS)
        self.label_dz = self._label_offsets()
        self.first = None

    # ---- timeline
    def camera(self, t):
        if t < 2:
            k = 0.0
        else:
            k = ease((t - 2) / 3)
        az = AZ_END * k
        el = 90 + (ELEV_END - 90) * k
        if t > 16:
            az += ORBIT * ease((t - 16) / 3)
        s = self.s_flat + (self.s_iso - self.s_flat) * k
        x0, x1, y0, y1 = raw_bbox(self.m, az, el)
        cx = (MX0 + MX1) / 2 - s * (x0 + x1) / 2
        cy = (MY0 + MY1) / 2 - s * (y0 + y1) / 2
        return Cam(az, el, s * SS, cx * SS, cy * SS, self.m.Wp / 2, self.m.Dp / 2)

    @staticmethod
    def wall_h(t):
        return WALL_H * ease((t - 5) / 7)

    # ---- labels
    def label_items(self):
        out = []
        for n, x, y, w, h in self.m.rooms:
            out.append((n, FLOAT.get(n, n), f"{ft(w)}×{ft(h)}", x + w / 2, y + h / 2))
        return out

    def _label_offsets(self):
        """Extra height per label so the floating cards never overlap at any orbit angle."""
        items = self.label_items()
        dz = {it[0]: 0.0 for it in items}
        im = Image.new("RGB", (10, 10))
        dr = ImageDraw.Draw(im)
        for _ in range(40):
            moved = False
            for ti in (16, 17, 18, 19, 20 - 1e-3, 14):
                c = self.camera(ti)
                rects = {}
                for it in items:
                    rects[it[0]] = self.label_rect(dr, c, it, dz[it[0]])
                names = [it[0] for it in items]
                # nearer labels (smaller depth) keep their height, farther ones go up
                for i, a in enumerate(names):
                    for b in names[i + 1:]:
                        ra, rb = rects[a], rects[b]
                        if ra[0] < rb[2] + 6 * SS and rb[0] < ra[2] + 6 * SS and ra[1] < rb[3] + 4 * SS and rb[1] < ra[3] + 4 * SS:
                            up = a if ra[1] < rb[1] else b
                            dz[up] += 0.5
                            rects[up] = self.label_rect(dr, c, [it for it in items if it[0] == up][0], dz[up])
                            moved = True
            if not moved:
                break
        return dz

    def label_rect(self, dr, c, it, dz, scale=1.0):
        _, name, dims, x, y = it
        fn, fd = font(SB, 23 * SS * scale), font(MED, 19 * SS * scale)
        wn = dr.textbbox((0, 0), name, font=fn)[2]
        wd = dr.textbbox((0, 0), dims, font=fd)[2]
        bw = max(wn, wd) + 20 * SS * scale
        bh = (23 + 19 + 16) * SS * scale
        px, py = c.p(x, y, LABEL_Z + dz)
        return (px - bw / 2, py - bh, px + bw / 2, py)

    # ---- drawing
    def draw_ground(self, dr, c, t):
        m = self.m
        poly = lambda pts: [c.p(*q) for q in pts]  # noqa: E731
        # road strip
        dr.polygon(poly([(-0.0, -4.5), (m.Wp, -4.5), (m.Wp, -0.6), (0, -0.6)]), fill=ROAD)
        for k in range(0, int(m.Wp), 4):
            a, b = k + 0.8, min(k + 2.6, m.Wp)
            dr.line([c.p(a, -2.55), c.p(b, -2.55)], fill=(255, 255, 255), width=int(3 * SS))
        # plot + setback band
        dr.polygon(poly([(0, 0), (m.Wp, 0), (m.Wp, m.Dp), (0, m.Dp)]), fill=SETBACK)
        sb = m.sb
        dr.polygon(poly([(sb["sides"], sb["front"]), (m.Wp - sb["sides"], sb["front"]),
                         (m.Wp - sb["sides"], m.Dp - sb["rear"]), (sb["sides"], m.Dp - sb["rear"])]), fill=PLOT)
        # dashed plot boundary
        corners = [(0, 0), (m.Wp, 0), (m.Wp, m.Dp), (0, m.Dp), (0, 0)]
        for (x0, y0), (x1, y1) in zip(corners, corners[1:]):
            L = math.hypot(x1 - x0, y1 - y0)
            n = int(L / 1.2)
            for i in range(n):
                f0, f1 = i / n, (i + 0.55) / n
                dr.line([c.p(x0 + (x1 - x0) * f0, y0 + (y1 - y0) * f0), c.p(x0 + (x1 - x0) * f1, y0 + (y1 - y0) * f1)],
                        fill=INK, width=int(3 * SS))
        # room floors
        for n, x, y, w, h in m.rooms:
            dr.polygon(poly([(x, y), (x + w, y), (x + w, y + h), (x, y + h)]), fill=rgb(FILLS[rtype(n)]))

    def draw_walls(self, dr, c, hgt):
        boxes = []
        for b in self.m.boxes:
            zr = Model.zrange(b, hgt)
            if zr is None:
                continue
            z0, z1 = zr
            corners = [c.p(x, y, z) for x in (b["x0"], b["x1"]) for y in (b["y0"], b["y1"]) for z in (z0, z1)]
            xs, ys = [q[0] for q in corners], [q[1] for q in corners]
            boxes.append((b, z0, z1, (min(xs), min(ys), max(xs), max(ys))))
        ex, ey = c.e
        n = len(boxes)
        before = [set() for _ in range(n)]  # before[j] = boxes that must be drawn before j
        E = 1e-6
        for i in range(n):
            A, _, _, ra = boxes[i]
            for j in range(i + 1, n):
                B, _, _, rb = boxes[j]
                if ra[0] >= rb[2] or rb[0] >= ra[2] or ra[1] >= rb[3] or rb[1] >= ra[3]:
                    continue
                votes = set()
                if abs(ex) > 1e-6:
                    if A["x1"] <= B["x0"] + E:
                        votes.add("A" if ex > 0 else "B")  # name = which one is behind
                    elif B["x1"] <= A["x0"] + E:
                        votes.add("B" if ex > 0 else "A")
                if abs(ey) > 1e-6:
                    if A["y1"] <= B["y0"] + E:
                        votes.add("A" if ey > 0 else "B")
                    elif B["y1"] <= A["y0"] + E:
                        votes.add("B" if ey > 0 else "A")
                if len(votes) != 1:
                    continue  # conflicting separations: the prisms cannot overlap on screen
                if votes == {"A"}:
                    before[j].add(i)
                else:
                    before[i].add(j)
        # topological sort (Kahn), tie-break by depth toward the viewer (far first)
        def depth(k):
            b = boxes[k][0]
            return -(((b["x0"] + b["x1"]) / 2) * ex + ((b["y0"] + b["y1"]) / 2) * ey)
        indeg = [len(before[k]) for k in range(n)]
        after = [[] for _ in range(n)]
        for j in range(n):
            for i in before[j]:
                after[i].append(j)
        import heapq
        heap = [(-depth(k), k) for k in range(n) if indeg[k] == 0]
        heapq.heapify(heap)
        order = []
        while heap:
            _, k = heapq.heappop(heap)
            order.append(k)
            for j in after[k]:
                indeg[j] -= 1
                if indeg[j] == 0:
                    heapq.heappush(heap, (-depth(j), j))
        assert len(order) == n, "cycle in painter's order"
        self.last_order = [boxes[k] for k in order]
        for k in order:
            b, z0, z1, _ = boxes[k]
            x0, x1, y0, y1 = b["x0"], b["x1"], b["y0"], b["y1"]
            if z1 - z0 > 1e-3 and c.ce > 1e-3:
                # visible vertical faces: the x-face toward the viewer and the y-face toward the viewer
                if abs(ey) > 1e-6:
                    yy = y0 if ey < 0 else y1
                    dr.polygon([c.p(x0, yy, z0), c.p(x1, yy, z0), c.p(x1, yy, z1), c.p(x0, yy, z1)], fill=SIDE_B)
                if abs(ex) > 1e-6:
                    xx = x1 if ex > 0 else x0
                    dr.polygon([c.p(xx, y0, z0), c.p(xx, y1, z0), c.p(xx, y1, z1), c.p(xx, y0, z1)], fill=SIDE_A)
            top = [c.p(x0, y0, z1), c.p(x1, y0, z1), c.p(x1, y1, z1), c.p(x0, y1, z1)]
            dr.polygon(top, fill=TOP)

    def draw_flat_labels(self, dr, c, alpha_img, a):
        """Plan labels in the top-down phase (name + dims)."""
        if a <= 0:
            return
        for n, x, y, w, h in self.m.rooms:
            cx, cy = c.p(x + w / 2, y + h / 2)
            bw = w * c.s * 0.85
            name = SHORT.get(n, n)
            size = 26
            while size > 15 and dr.textbbox((0, 0), name, font=font(SB, size * SS))[2] > bw:
                size -= 1
            dims = f"{ft(w)}×{ft(h)}"
            ds = min(21, size)
            while ds > 14 and dr.textbbox((0, 0), dims, font=font(MED, ds * SS))[2] > bw:
                ds -= 1
            col = mix(PLOT, INK, a)
            dr.text((cx, cy - 2 * SS), name, font=font(SB, size * SS), fill=col, anchor="ms")
            dr.text((cx, cy + 4 * SS), dims, font=font(MED, ds * SS), fill=mix(PLOT, MUTED, a), anchor="mt")

    def draw_dims(self, dr, c, a):
        if a <= 0:
            return
        m = self.m
        col = mix(BG, ACCENT, a)
        # front width arrow under the road, depth arrow on the left
        y = -6.3
        p0, p1 = c.p(0, y), c.p(m.Wp, y)
        dr.line([p0, p1], fill=col, width=3 * SS)
        for p in (p0, p1):
            dr.line([(p[0], p[1] - 12 * SS), (p[0], p[1] + 12 * SS)], fill=col, width=3 * SS)
        dr.text(((p0[0] + p1[0]) / 2, p0[1] + 6 * SS), f"{m.Wp}'", font=font(BOLD, 28 * SS), fill=col, anchor="mt")
        x = -1.6
        q0, q1 = c.p(x, 0), c.p(x, m.Dp)
        dr.line([q0, q1], fill=col, width=3 * SS)
        for q in (q0, q1):
            dr.line([(q[0] - 12 * SS, q[1]), (q[0] + 12 * SS, q[1])], fill=col, width=3 * SS)
        lab = Image.new("RGBA", (200 * SS, 40 * SS), (0, 0, 0, 0))
        ImageDraw.Draw(lab).text((100 * SS, 20 * SS), f"{m.Dp}'", font=font(BOLD, 28 * SS), fill=col + (255,), anchor="mm")
        lab = lab.rotate(90, expand=True)
        self._paste_on = (lab, (int(q0[0] - 20 * SS - lab.width / 2), int((q0[1] + q1[1]) / 2 - lab.height / 2)))

    def draw_compass(self, dr, c):
        """Compass rose that turns with the camera. North = road side (bottom of the plan)."""
        ox, oy, r = 880 * SS, 530 * SS, 34 * SS
        dr.ellipse([ox - r, oy - r, ox + r, oy + r], outline=INK, width=2 * SS, fill=BG)
        dirs = {"N": (0, -1), "S": (0, 1), "E": (-1, 0), "W": (1, 0)}  # world directions for a north-facing plot
        for lab, (dx, dy) in dirs.items():
            u, v = dx * c.ca + dy * c.sa, -dx * c.sa + dy * c.ca
            sx, sy = u, -v * c.se
            L = math.hypot(sx, sy) or 1
            sx, sy = sx / L, sy / L
            if lab == "N":
                tip = (ox + sx * (r - 6 * SS), oy + sy * (r - 6 * SS))
                base = (-sy * 7 * SS, sx * 7 * SS)
                dr.polygon([tip, (ox + base[0], oy + base[1]), (ox - base[0], oy - base[1])], fill=ACCENT)
            dr.text((ox + sx * (r + 14 * SS), oy + sy * (r + 14 * SS)), lab, font=font(BOLD, 20 * SS),
                    fill=ACCENT if lab == "N" else INK, anchor="mm")

    def draw_float_labels(self, img, c, t):
        if t < 12:
            return
        items = self.label_items()
        dr = ImageDraw.Draw(img, "RGBA")
        # draw far labels first
        def dep(it):
            u, v = c.uv(it[3], it[4])
            return -v
        for k, it in enumerate(sorted(items, key=dep)):
            idx = [i[0] for i in items].index(it[0])
            t0 = 12.0 + idx * (3.0 / len(items))
            p = clamp((t - t0) / 0.3)
            if p <= 0:
                continue
            sc = 0.8 + 0.2 * ease_out_back(p)
            dz = self.label_dz[it[0]]
            x0, y0, x1, y1 = self.label_rect(dr, c, it, dz, sc)
            al = int(255 * clamp(p * 1.6))
            fp = c.p(it[3], it[4], 0)
            tp = ((x0 + x1) / 2, y1)
            dr.line([fp, tp], fill=ACCENT + (al,), width=2 * SS)
            dr.ellipse([fp[0] - 4 * SS, fp[1] - 2.5 * SS, fp[0] + 4 * SS, fp[1] + 2.5 * SS], fill=ACCENT + (al,))
            dr.rounded_rectangle([x0, y0, x1, y1], radius=8 * SS, fill=(255, 255, 255, int(al * 0.94)),
                                 outline=INK + (al,), width=2 * SS)
            cx = (x0 + x1) / 2
            dr.text((cx, y0 + 7 * SS * sc), it[1], font=font(SB, 23 * SS * sc), fill=INK + (al,), anchor="mt")
            dr.text((cx, y0 + 33 * SS * sc), it[2], font=font(MED, 19 * SS * sc), fill=MUTED + (al,), anchor="mt")

    def captions(self, t):
        """List of (text, colour, alpha) caption lines for the title zone at time t."""
        tx = self.txt
        hook = tx[0].split(". ", 1)
        hook = [hook[0] + ".", hook[1]] if len(hook) == 2 else [tx[0]]

        def fade(a, b):
            fi = 1.0 if a <= 0 else clamp((t - a) / 0.3)
            fo = 1.0 if b >= 19.0 else clamp((b - t) / 0.3)
            return min(fi, fo)

        if t < 5.0:
            return [(ln, INK, fade(0.0, 5.0)) for ln in hook]
        if t < 12.6:  # counter while the walls rise, holds "10 ft" briefly
            h = int(round(self.wall_h(t)))
            return [(f"walls up: {h} ft", INK, fade(5.0, 12.6))]
        if t < 16.0:
            return [(tx[3], INK, fade(12.6, 16.0))]
        out = [(tx[4], INK, fade(16.0, 19.0))]
        if t >= 17.0:
            out.append((tx[5], ACCENT, fade(17.0, 19.0)))
        return out

    def wrap(self, dr, text, f, maxw):
        words, lines, cur = text.split(" "), [], ""
        for w_ in words:
            cand = (cur + " " + w_).strip()
            if dr.textbbox((0, 0), cand, font=f)[2] <= maxw or not cur:
                cur = cand
            else:
                lines.append(cur)
                cur = w_
        lines.append(cur)
        return lines

    def draw_static_text(self, dr, k):
        try:
            pdata = json.loads(self.post.get("data") or "{}")
        except (ValueError, TypeError):
            pdata = {}
        header = pdata.get("header") or "PLAN 2 IN 3D  ·  30x40 NORTH FACING 2BHK"
        dr.text((72 * k, 284 * k), header, font=font(BOLD, 28 * k), fill=ACCENT)
        dr.text((72 * k, 1214 * k), "Indicative plan, not a construction drawing · setbacks vary by city",
                font=font(REG, 22 * k), fill=MUTED)

    def draw_captions(self, dr, t, k, mult=1.0):
        """Big caption lines (max 2, ExtraBold 50 px, shrinks to fit 2 lines) at y=334..450."""
        items = self.captions(t)
        if not items:
            return
        maxw = (960 - 72) * k
        size = 50
        while True:
            f = font(EXB, size * k)
            lines = [(l2, col, al) for (s, col, al) in items for l2 in self.wrap(dr, s, f, maxw)]
            if len(lines) <= 2 or size <= 36:
                break
            size -= 2
        assert len(lines) <= 2, lines
        for i, (ln, col, al) in enumerate(lines):
            a = al * mult
            if a > 0:
                dr.text((72 * k, (334 + i * (size + 8)) * k), ln, font=f, fill=mix(BG, col, a))

    def base_frame(self, t, text=True):
        img = Image.new("RGB", (W * SS, H * SS), BG)
        dr = ImageDraw.Draw(img)
        c = self.camera(t)
        self._paste_on = None
        self.draw_ground(dr, c, t)
        self.draw_walls(dr, c, self.wall_h(t))
        flat_a = 1 - clamp((t - 2.0) / 0.8)
        self.draw_flat_labels(dr, c, None, flat_a)
        self.draw_dims(dr, c, flat_a)
        if self._paste_on:
            img.paste(self._paste_on[0], self._paste_on[1], self._paste_on[0])
        self.draw_compass(dr, c)
        self.draw_float_labels(img, c, t)
        dr = ImageDraw.Draw(img)
        self.draw_static_text(dr, SS)
        if text:
            self.draw_captions(dr, t, SS)
        return img.resize((W, H), Image.LANCZOS)

    def frame(self, i):
        t = i / FPS
        if t < 19.0:
            return self.base_frame(t)
        # loop: picture crossfades to frame 1; captions hand over sequentially (no doubled text)
        if self.first is None:
            self.first = self.base_frame(0.0, text=False)
        k = ease((t - 19.0) / (T_TOTAL - 1 / FPS - 19.0))
        img = Image.blend(self.base_frame(t, text=False), self.first, k)
        dr = ImageDraw.Draw(img)
        if k < 0.5:
            self.draw_captions(dr, 18.99, 1, 1 - 2 * k)
        else:
            self.draw_captions(dr, 0.0, 1, 2 * k - 1)
        return img

    # ---- audio
    def audio(self, path):
        sr = 48000
        T = T_TOTAL
        N = int(T * sr)
        t = np.arange(N) / sr
        out = np.zeros((N, 2))
        trem = 0.75 + 0.25 * np.sin(2 * np.pi * 0.2 * t)
        for i, f0 in enumerate((130.81, 164.81, 196.00, 246.94)):
            for ch, det in ((0, 1.0), (1, 1.0015)):
                ph = 0.7 * i + ch * 0.4
                out[:, ch] += np.sin(2 * np.pi * f0 * det * t + ph) + 0.3 * np.sin(2 * np.pi * 2 * f0 * det * t + ph)
        out *= trem[:, None]
        fr = np.fft.rfftfreq(N, 1 / sr)
        hlp = 1 / np.sqrt(1 + (fr / 1200) ** 2)
        for ch in range(2):
            out[:, ch] = np.fft.irfft(np.fft.rfft(out[:, ch]) * hlp, N)
        # loop-friendly: short fade in, fade out over the crossfade second
        env = np.minimum(1, t / 0.5) * np.minimum(1, np.maximum(0, (T - t) / 1.2))
        out *= env[:, None]
        out *= 10 ** (-20 / 20) / np.max(np.abs(out))
        rng = np.random.default_rng(14)

        def add(start, sig, peak_db):
            i0 = int(start * sr)
            sig = sig / np.max(np.abs(sig)) * 10 ** (peak_db / 20)
            i1 = min(N, i0 + len(sig))
            out[i0:i1, 0] += sig[: i1 - i0] * 0.92
            out[i0:i1, 1] += sig[: i1 - i0]

        def pop(f=880):
            tt = np.arange(int(0.04 * sr)) / sr
            return np.sin(2 * np.pi * f * tt) * np.exp(-tt / 0.008)

        def whoosh(dur=0.35, lo=500, hi=3500, rise=1.5):
            n = int(dur * sr)
            spec = np.fft.rfft(rng.standard_normal(n))
            ff = np.fft.rfftfreq(n, 1 / sr)
            spec[(ff < lo) | (ff > hi)] = 0
            nz = np.fft.irfft(spec, n)
            tt = np.arange(n) / n
            return nz * (tt ** rise) * np.minimum(1, (1 - tt) / 0.15)

        add(2.0, whoosh(0.9, 300, 2500, 1.2), -20)          # camera tilt
        # extrusion: soft low rumble that swells while the walls rise (5-12 s)
        n = int(7 * sr)
        spec = np.fft.rfft(rng.standard_normal(n))
        ff = np.fft.rfftfreq(n, 1 / sr)
        spec[(ff < 60) | (ff > 400)] = 0
        rum = np.fft.irfft(spec, n)
        tt = np.arange(n) / n
        add(5.0, rum * np.sin(np.pi * tt) ** 1.5, -26)
        add(12.0, pop(660), -21)                               # walls reach 10 ft
        for idx in range(len(self.m.rooms)):
            add(12.0 + idx * (3.0 / len(self.m.rooms)) + 0.05, pop(880 + 40 * (idx % 3)), -23)
        add(16.0, whoosh(0.6, 300, 2000, 1.3), -22)           # orbit
        rms = np.sqrt(np.mean(out ** 2))
        out *= 10 ** (-25 / 20) / rms
        if np.max(np.abs(out)) > 0.5:
            out *= 0.5 / np.max(np.abs(out))
        pcm = (np.clip(out, -1, 1) * 32767).astype("<i2")
        with wave.open(path, "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(sr)
            w.writeframes(pcm.tobytes())


_R = None


def _init():
    global _R
    _R = Reel()


def _frame_bytes(i):
    return _R.frame(i).tobytes()


def caption(post):
    cap = post["caption"]
    body, tags = cap.rsplit("\n\n", 1)
    note = ("Indicative plan, not a construction drawing: setbacks and FAR vary by city, so check local bye-laws "
            "before you build.")
    return f"{body}\n\n{note}\n\n{tags}"


def render():
    r = Reel()
    os.makedirs(OUT, exist_ok=True)
    mp4 = os.path.join(OUT, f"{POST_N:02d}.mp4")
    with tempfile.TemporaryDirectory() as td:
        wav = os.path.join(td, "audio.wav")
        r.audio(wav)
        tmp = os.path.join(td, "out.mp4")
        proc = subprocess.Popen(
            ["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}",
             "-framerate", str(FPS), "-i", "-", "-i", wav, "-map", "0:v", "-map", "1:a",
             "-c:v", "libx264", "-profile:v", "high", "-pix_fmt", "yuv420p", "-crf", "18", "-preset", "medium",
             "-c:a", "aac", "-b:a", "128k", "-ar", "48000", "-shortest", "-movflags", "+faststart", tmp],
            stdin=subprocess.PIPE)
        with Pool(min(6, os.cpu_count() or 2), initializer=_init) as pool:
            for b in pool.imap(_frame_bytes, range(r.nfr), chunksize=4):
                proc.stdin.write(b)
        proc.stdin.close()
        if proc.wait() != 0:
            raise RuntimeError("ffmpeg failed")
        os.replace(tmp, mp4)
    man = {"page": "housebuilder", "n": POST_N, "type": "reel", "file": os.path.relpath(mp4, REPO),
           "caption": caption(r.post)}
    with open(os.path.join(OUT, f"{POST_N:02d}.json"), "w") as f:
        json.dump(man, f, ensure_ascii=False, indent=2)
    print(f"post {POST_N}: {os.path.getsize(mp4) / 1e6:.1f} MB")


if __name__ == "__main__":
    if "--stills" in sys.argv:
        r = Reel()
        dst = sys.argv[sys.argv.index("--stills") + 1] if len(sys.argv) > sys.argv.index("--stills") + 1 else "_extrude_check"
        os.makedirs(dst, exist_ok=True)
        for t in (0.2, 3.5, 8.0, 12.4, 14.9, 16.0, 17.5, 18.9, 19.5):
            r.frame(int(t * FPS)).save(os.path.join(dst, f"t{t:05.2f}.png"))
        print("stills ->", dst)
    else:
        render()
