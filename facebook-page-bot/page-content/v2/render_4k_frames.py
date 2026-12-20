"""4KEdits week 3: EXAMPLE-FRAME TIP REELS (plan_v4.json pages[1]).

    PLAN_FILE=../plan_v4.json OUT_DIR=../v4 python3 render_4k_frames.py [n ...]

Week-2 stats: the tip Reels that opened on an actual image reached ~194; the
text/diagram ones 8-23. So every week-3 Reel opens on the finished (AFTER) frame,
cuts to BEFORE, then wipes BEFORE -> AFTER while the fix is explained.

The example "photo" is a sunset landscape with a person, drawn procedurally with
numpy (no stock or third-party images). Each tip's BEFORE/AFTER is the same scene
with one real image operation applied (exposure, white balance, tone curve,
vignette, saturation/vibrance, crop/reframe). Audio is synthesised.
"""
from __future__ import annotations

import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import render_4k_tips as T  # noqa: E402  (shared fonts, header, rule card, audio, encoder)

W, H, FPS = T.W, T.H, T.FPS
PX, PY, PW, PH = 90, 520, 900, 720          # example-frame panel
SECS = 17.0
T_CUT, T_FIX1, T_FIX2, T_AFTER, T_RULE = 2.6, 5.2, 7.8, 10.4, 13.6


# ------------------------------------------------------------------ the scene
def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def scene(w, h, subj_x=0.5, horizon=0.5, seed=4):
    """Linear-ish RGB float image; sun glow may exceed 1.0 (so clipping is real)."""
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    hy = horizon * h
    u = np.clip(yy / max(hy, 1), 0, 1)[..., None]
    top, mid, low = np.array([.16, .20, .42]), np.array([.62, .42, .55]), np.array([1.0, .62, .33])
    sky = np.where(u < .6, top + (mid - top) * (u / .6), mid + (low - mid) * ((u - .6) / .4))
    sx, sy = 0.30 * w, hy - 0.11 * h
    r2 = ((xx - sx) ** 2 + (yy - sy) ** 2)[..., None]
    sky = sky + np.array([1.0, .55, .25]) * 0.55 * np.exp(-r2 / (2 * (0.16 * w) ** 2))
    sky = sky + np.array([1.0, .92, .78]) * 0.9 * np.exp(-r2 / (2 * (0.035 * w) ** 2))
    disk = (np.sqrt(r2) < 0.035 * w).astype(np.float32)
    sky = sky * (1 - disk) + np.array([1.35, 1.25, 1.05]) * disk
    for _ in range(5):  # soft clouds (lit from below)
        cx, cy = rng.uniform(.05, .95) * w, rng.uniform(.12, .55) * hy
        rx, ry = rng.uniform(.10, .22) * w, rng.uniform(.018, .035) * h
        m = np.exp(-(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2))[..., None]
        sky = sky * (1 - .55 * m) + np.array([1.0, .80, .70]) * .55 * m
    img = sky.copy()
    xs = np.arange(w, dtype=np.float32)
    layers = [(.06, np.array([.42, .30, .42]), .45), (.035, np.array([.26, .18, .30]), .7), (.0, np.array([.12, .09, .16]), 1.0)]
    for li, (lift, col, k) in enumerate(layers):
        ridge = hy - (lift + .03) * h - sum(
            a * h * np.sin(f * xs / w * 2 * np.pi + p) for a, f, p in
            [(.035 * k, 1.3 + li, rng.uniform(0, 6)), (.018 * k, 3.7 + li, rng.uniform(0, 6)), (.008, 9.1, rng.uniform(0, 6))])
        m = (yy >= ridge[None, :]) & (yy < hy)
        c = col * k + low * .55 * (1 - k)
        img[m] = c
    # lake: rippled, darkened reflection of everything above the horizon
    lake = yy >= hy
    src_y = np.clip(2 * hy - yy - 1, 0, hy - 1).astype(int)
    shift = (np.sin(yy * .35) * 3 + np.sin(yy * .11 + 1) * 2).astype(int)
    src_x = np.clip(xx.astype(int) + shift, 0, w - 1)
    refl = img[src_y, src_x] * np.array([.62, .50, .46], np.float32) + np.array([.02, .03, .06])
    img = np.where(lake[..., None], refl, img)
    # foreground rock + person silhouette with warm rim light
    sil = np.zeros((h, w), np.float32)
    rock_top = h * .86 - .05 * h * np.exp(-((xs - subj_x * w) / (.18 * w)) ** 2) + .012 * h * np.sin(xs / w * 17)
    sil[yy >= rock_top[None, :]] = 1
    s = h / 720
    px_, foot = subj_x * w, rock_top[int(np.clip(subj_x * w, 0, w - 1))]
    dx, up = np.abs(xx - px_), foot - yy
    torso = (up > 72 * s) & (up < 150 * s) & (dx < (13 + (up / s - 72) / 78 * 7) * s)
    legs = (up >= 0) & (up <= 74 * s) & (np.abs(dx - 7 * s) < 5.5 * s)
    arms = (up > 80 * s) & (up < 146 * s) & (np.abs(dx - (22 + (146 - up / s) * .04) * s) < 4 * s)
    neck = (up >= 148 * s) & (up < 160 * s) & (dx < 6 * s)
    head = (xx - px_) ** 2 + (yy - (foot - 174 * s)) ** 2 < (15 * s) ** 2
    body = torso | arms | neck
    sil[body | legs | head] = 1
    rim = np.clip(sil - np.roll(sil, 3, axis=1), 0, 1) if sx < px_ else np.clip(sil - np.roll(sil, -3, axis=1), 0, 1)
    img = img * (1 - sil[..., None]) + np.array([.05, .04, .06]) * sil[..., None]
    img = img + np.array([1.0, .55, .25])[None, None, :] * rim[..., None] * .8
    return img.astype(np.float32)


def to_u8(a):
    return Image.fromarray((np.clip(a, 0, 1) ** (1 / 1.0) * 255 + .5).astype(np.uint8))


def luma(a):
    return (a @ np.array([.2126, .7152, .0722], np.float32))[..., None]


# ----------------------------------------------------------- per-tip effects
def fx_thirds():
    return scene(PW, PH, .5, .5), scene(PW, PH, .667, .667)


def fx_highlights():
    s = scene(PW, PH) * 1.7
    k = .62
    m = np.maximum(s.max(-1, keepdims=True), 1e-4)  # roll off the brightest channel, keep hue
    m2 = np.where(m < k, m, k + (1 - k) * (1 - np.exp(-(m - k) / (1 - k))))
    return s, s * (m2 / m)


def fx_whitebalance():
    s = scene(PW, PH)
    return s * np.array([.74, .90, 1.30], np.float32), s


def fx_scurve():
    s = np.clip(scene(PW, PH), 0, 1)
    flat = .20 + .58 * s
    sc = s + .45 * (smoothstep(0, 1, s) - s)
    return flat, sc * 1.04


def fx_vignette():
    s = scene(PW, PH)
    yy, xx = np.mgrid[0:PH, 0:PW].astype(np.float32)
    r = np.sqrt(((xx - PW / 2) / (PW / 2)) ** 2 + ((yy - PH / 2) / (PH / 2)) ** 2) / math.sqrt(2)
    heavy = s * (1 - .92 * smoothstep(.25, .85, r))[..., None]
    soft = s * (1 - .20 * smoothstep(.45, 1.05, r))[..., None]
    return heavy, soft


def fx_vibrance():
    s = np.clip(scene(PW, PH), 0, 1.2)
    l = luma(s)
    c = s - l
    sat = (s.max(-1, keepdims=True) - s.min(-1, keepdims=True))
    return l + c * 2.1, l + c * (1 + 0.9 * (1 - np.clip(sat, 0, 1)) ** 2)


PHONE_W = 405  # 9:16 panel for the reframe tip


def fx_reframe():
    wide = scene(1280, 720, .70, .55)  # 16:9 master
    before = np.zeros((PH, PHONE_W, 3), np.float32)
    sm = np.asarray(to_u8(wide).resize((PHONE_W, int(PHONE_W * 9 / 16)), Image.LANCZOS), np.float32) / 255
    y0 = (PH - sm.shape[0]) // 2
    before[y0:y0 + sm.shape[0]] = sm
    cw = int(720 * 9 / 16)
    x0 = int(np.clip(.70 * 1280 - cw / 2, 0, 1280 - cw))
    crop = np.asarray(to_u8(wide[:, x0:x0 + cw]).resize((PHONE_W, PH), Image.LANCZOS), np.float32) / 255
    return before, crop


FX = {"thirds": fx_thirds, "highlights": fx_highlights, "whitebalance": fx_whitebalance, "scurve": fx_scurve,
      "vignette": fx_vignette, "vibrance": fx_vibrance, "reframe": fx_reframe}


# ------------------------------------------------------------------ overlays
def overlay(d, effect, t, x0, y0, pw, ph, side):
    """Teaching overlays drawn on top of the frame during the FIX steps."""
    a = T.env_in_out(t, T_FIX1, T_AFTER, .3, .3)
    if a <= 0:
        return
    if effect == "thirds":
        c = T.fade((255, 255, 255), a * .8, (0, 0, 0))
        for k in (1, 2):
            d.line([(x0 + pw * k / 3, y0), (x0 + pw * k / 3, y0 + ph)], fill=c, width=2)
            d.line([(x0, y0 + ph * k / 3), (x0 + pw, y0 + ph * k / 3)], fill=c, width=2)
        if t > T_FIX2:
            b = T.ease((t - T_FIX2) / .4)
            for cx in (1, 2):
                for cy in (1, 2):
                    r = 9 + 5 * b
                    X, Y = x0 + pw * cx / 3, y0 + ph * cy / 3
                    d.ellipse([X - r, Y - r, X + r, Y + r], outline=T.AMBER, width=4)
    elif effect == "highlights" and side == "before" and t < T_FIX2 + .2:
        pass  # zebras are drawn into the image itself (see zebra())
    elif effect == "whitebalance" and T_FIX2 <= t:
        X, Y = x0 + int(pw * .60), y0 + int(ph * .20)
        b = T.ease((t - T_FIX2) / .4)
        d.ellipse([X - 26, Y - 26, X + 26, Y + 26], outline=T.fade(T.TXT, b, (0, 0, 0)), width=4)
        d.line([(X, Y - 40), (X, Y + 40)], fill=T.fade(T.TXT, b, (0, 0, 0)), width=2)
        d.line([(X - 40, Y), (X + 40, Y)], fill=T.fade(T.TXT, b, (0, 0, 0)), width=2)
    elif effect == "scurve":
        bx, by, bs = x0 + pw - 250, y0 + ph - 250, 220
        d.rectangle([bx, by, bx + bs, by + bs], fill=T.fade(T.PANEL, a, (0, 0, 0)), outline=T.BORDER, width=2)
        d.line([(bx, by + bs), (bx + bs, by)], fill=T.MUTED, width=1)
        k = T.ease((t - T_FIX1) / (T_FIX2 + 1.5 - T_FIX1))
        pts = []
        for i in range(41):
            v = i / 40
            y = v + .45 * k * (v * v * (3 - 2 * v) - v)
            pts.append((bx + v * bs, by + bs - y * bs))
        d.line(pts, fill=T.AMBER, width=4)


def zebra(arr, t, phase):
    """Diagonal zebra stripes on clipped pixels (any channel >= 1)."""
    clip = (arr >= .995).any(-1)
    yy, xx = np.mgrid[0:arr.shape[0], 0:arr.shape[1]]
    stripe = ((xx + yy + int(phase)) // 10) % 2 == 0
    out = np.clip(arr, 0, 1).copy()
    out[clip & stripe] = [.15, .15, .15]
    return out


# ------------------------------------------------------------------- render
def tag(d, x, y, s, col, a=1.0):
    if a <= 0:
        return
    f = T.font("Bold", 26)
    w = d.textlength(s, font=f)
    d.rounded_rectangle([x, y, x + w + 28, y + 42], 21, fill=T.fade(T.mix(T.BG, col, .35), a, (0, 0, 0)),
                        outline=T.fade(col, a, (0, 0, 0)), width=2)
    T.text(d, (x + 14, y + 21), s, f, T.fade((255, 255, 255), a, (0, 0, 0)), "lm")


def render_tip(out, post, data):
    eff = data["effect"]
    before, after = FX[eff]()
    pw = PHONE_W if eff == "reframe" else PW
    x0 = PX + (PW - pw) // 2
    B8, A8 = to_u8(before), to_u8(after)
    ost = post["on_screen_text"]   # [hook, before, fix1, fix2, after]
    labels = [(T_CUT, T_FIX1, "BEFORE", "BEFORE", ost[1]),
              (T_FIX1, T_FIX2, "FIX", "FIX 1", ost[2]),
              (T_FIX2, T_AFTER, "FIX", "FIX 2", ost[3]),
              (T_AFTER, T_RULE + .3, "AFTER", "AFTER", ost[4])]

    def wipe(t):
        if t < T_CUT:
            return 1.0
        if t < T_FIX1 + .2:
            return 0.0
        if t < T_AFTER:
            return T.ease((t - T_FIX1 - .2) / (T_AFTER - T_FIX1 - .4))
        return .5 + .5 * math.cos((t - T_AFTER) / (T_RULE - T_AFTER) * 2 * math.pi)

    def frame(t):
        img = T.make_bg()
        p = wipe(t)
        bimg = B8
        if eff == "highlights" and T_CUT <= t < T_FIX2:
            bimg = to_u8(zebra(before, t, t * 40))
        cut = int(round(p * pw))
        panel = bimg.copy()
        if cut > 0:
            panel.paste(A8.crop((0, 0, cut, PH)), (0, 0))
        zoom = 1 + .03 * min(1.0, t / SECS)
        if zoom > 1.0005:
            zw, zh = int(pw * zoom), int(PH * zoom)
            panel = panel.resize((zw, zh), Image.BILINEAR).crop(((zw - pw) // 2, (zh - PH) // 2, (zw - pw) // 2 + pw, (zh - PH) // 2 + PH))
        img.paste(panel, (x0, PY))
        d = ImageDraw.Draw(img)
        d.rectangle([x0 - 1, PY - 1, x0 + pw, PY + PH], outline=T.BORDER, width=2)
        overlay(d, eff, t, x0, PY, pw, PH, "before" if p < .5 else "after")
        if 0 < p < 1:
            X = x0 + cut
            d.line([(X, PY), (X, PY + PH)], fill=(255, 255, 255), width=4)
            d.ellipse([X - 20, PY + PH // 2 - 20, X + 20, PY + PH // 2 + 20], fill=(255, 255, 255))
            d.polygon([(X - 12, PY + PH // 2), (X - 4, PY + PH // 2 - 7), (X - 4, PY + PH // 2 + 7)], fill=T.BG)
            d.polygon([(X + 12, PY + PH // 2), (X + 4, PY + PH // 2 - 7), (X + 4, PY + PH // 2 + 7)], fill=T.BG)
        if t < T_CUT:
            tag(d, x0 + 18, PY + 18, "AFTER", T.GREEN, T.ease(t / .3))
        else:
            if p < .97:
                tag(d, x0 + pw - 150, PY + 18, "BEFORE", T.RED)
            if p > .03:
                tag(d, x0 + 18, PY + 18, "AFTER", T.GREEN)
        T.draw_header(d, t, ost[0], T_CUT, labels)
        if t >= T_RULE:
            img = T.rule_card(img, t, T_RULE, data["rule"])
        return img

    audio = T.pad(SECS, seed=11 + post.get("_n", 0))
    T.place(audio, T.whoosh(-28), T_CUT - .2)
    for t0 in (T_FIX1, T_FIX2, T_AFTER, T_RULE):
        T.place(audio, T.pop(), t0)
    T.place(audio, T.whoosh(-34, .9, 5), T_FIX1 + .2)
    audio = T.finish(audio, SECS)
    T.encode(frame, SECS, audio, out, f"4k-frames {eff}")


def main(which):
    os.makedirs(T.OUT, exist_ok=True)
    posts = json.load(open(T.PLAN))["pages"][1]["posts"]
    for i, post in enumerate(posts, 1):
        if post["format"] != "EXAMPLE-FRAME TIP REEL" or (which and i not in which):
            continue
        data = post["data"] if isinstance(post["data"], dict) else json.loads(post["data"])
        out = os.path.join(T.OUT, f"{i:02d}.mp4")
        render_tip(out, dict(post, _n=i), data)
        T.manifest(i, post["caption"])
        print(f"post {i}: {os.path.getsize(out) / 1e6:.1f} MB")


if __name__ == "__main__":
    if "--still" in sys.argv:  # quick look: python3 render_4k_frames.py --still effect out.png
        e, dst = sys.argv[2], sys.argv[3]
        b, a = FX[e]()
        im = Image.new("RGB", (b.shape[1] * 2 + 20, b.shape[0]), "black")
        im.paste(to_u8(b), (0, 0)); im.paste(to_u8(a), (b.shape[1] + 20, 0)); im.save(dst)
    else:
        main([int(a) for a in sys.argv[1:]])
