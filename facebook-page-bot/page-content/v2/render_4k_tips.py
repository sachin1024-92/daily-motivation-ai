"""4KEdits: ANIMATED TIP REELS (posts 1, 7, 11) from a plan file's pages[1].

    python3 render_4k_tips.py          # every tip post in the plan
    python3 render_4k_tips.py 7        # only some posts
    PLAN_FILE=../plan_v3.json OUT_DIR=../v3 python3 render_4k_tips.py   # week 2

The drawing function is picked from each post's data keys.
Week 1 (plan_v2.json, default -> v2/4kedits/):

  1  J-cut vs L-cut shown on a drawn timeline
  7  shutter rule (180 deg) and indoor flicker under 50 Hz mains
 11  the click at a hard audio cut, fixed by a short crossfade
Week 2 (plan_v3.json):
  1  speed ramps: the speed-graph cliff vs eased keyframes, plus 60 fps for slow-mo
  7  correct first, then grade: test frame + luma waveform + RGB parade (computed)
 11  ducking music under a (synthesised) voice with a keyframed volume line

Structure per render_spec: hook (diagram already visible) -> BEFORE (red) ->
FIX step by step -> AFTER (green check) -> one-line rule card -> crossfade loop.
Every diagram is drawn in code; all audio is synthesised with numpy.  The
waveforms drawn on screen are sampled from the same functions that generate the
audible demo sound.  Every text draw is checked against the Reels safe zone.
"""
from __future__ import annotations

import json
import math
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
PC = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(PC))
# PLAN_FILE / OUT_DIR let the same renderer produce later weeks; defaults keep
# the week-1 behaviour (plan_v2.json -> v2/4kedits/).
PLAN = os.path.abspath(os.environ.get("PLAN_FILE") or os.path.join(PC, "plan_v2.json"))
OUT_ROOT = os.path.abspath(os.environ.get("OUT_DIR") or HERE)
OUT = os.path.join(OUT_ROOT, "4kedits")
W, H, FPS, SR = 1080, 1920, 30, 48000
SAFE_X0, SAFE_X1, SAFE_Y0, SAFE_Y1 = 72, 960, 270, 1250

IF = "/usr/share/fonts/opentype/inter/Inter-{}.otf"
JB = "/usr/share/fonts/truetype/jetbrains-mono/JetBrainsMono-{}.ttf"
_fc: dict = {}


def font(kind: str, size: int):
    key = (kind, size)
    if key not in _fc:
        path = JB.format(kind[3:]) if kind.startswith("jb-") else IF.format(kind)
        _fc[key] = ImageFont.truetype(path, size)
    return _fc[key]


def hexc(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


BG = hexc("#0F1118")
TXT = hexc("#F4F4F6")
MUTED = hexc("#8D93A6")
RED = hexc("#FF5C5C")
GREEN = hexc("#3FCF8E")
AMBER = hexc("#FFB547")
PANEL = hexc("#1C1F2A")
BORDER = hexc("#2E3345")
VA, AA = hexc("#6C8CFF"), hexc("#3FCF8E")      # clip A video / audio
VB, AB = hexc("#B58CFF"), hexc("#FFB547")      # clip B video / audio
DARK = hexc("#0F1118")


def mix(c1, c2, a):
    a = max(0.0, min(1.0, a))
    return tuple(int(round(c1[k] + (c2[k] - c1[k]) * a)) for k in range(3))


def fade(c, a, under=BG):
    return mix(under, c, a)


def ease(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3 - 2 * x)


def env_in_out(t, t0, t1, fin=0.25, fout=0.2):
    if t < t0 or t > t1:
        return 0.0
    return min(ease((t - t0) / fin), ease((t1 - t) / fout) if fout > 0 else 1.0)


# ------------------------------------------------------------ safe-zone log
_boxes: list = []


def text(d, xy, s, f, fill, anchor="la"):
    d.text(xy, s, font=f, fill=fill, anchor=anchor)
    _boxes.append((d.textbbox(xy, s, font=f, anchor=anchor), s))


def check_safe(tag):
    bad = [(b, s) for b, s in _boxes
           if b[0] < SAFE_X0 or b[2] > SAFE_X1 or b[1] < SAFE_Y0 or b[3] > SAFE_Y1]
    _boxes.clear()
    if bad:
        raise SystemExit(f"{tag}: text outside safe zone: {bad[:3]}")


def wrap(d, s, f, maxw):
    words, lines, cur = s.split(), [], ""
    for w_ in words:
        test = (cur + " " + w_).strip()
        if d.textlength(test, font=f) <= maxw or not cur:
            cur = test
        else:
            lines.append(cur)
            cur = w_
    if cur:
        lines.append(cur)
    return lines


# ----------------------------------------------------------- shared visuals
def make_bg():
    return Image.new("RGB", (W, H), BG)


_rng = np.random.default_rng(7)
GRAIN = [(_rng.normal(0, 1, (H, W, 1)) * 0.04 * 255 * 0.2).astype(np.float32)
         for _ in range(4)]


def add_grain(img, i):
    a = np.asarray(img, np.float32) + GRAIN[i % len(GRAIN)]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


STAGE_COL = {"BEFORE": RED, "FIX": AMBER, "AFTER": GREEN, "TIP": AMBER}


def draw_header(d, t, hook, hook_end, labels):
    """Hook (ExtraBold 64, y 290..) then stage pill + label (SemiBold 36)."""
    a = env_in_out(t, -1, hook_end, 0.01, 0.3)
    if a > 0:
        f = font("ExtraBold", 64)
        for i, ln in enumerate(wrap(d, hook, f, 860)):
            text(d, (90, 290 + i * 74), ln, f, fade(TXT, a))
    for (t0, t1, stage, pill, s) in labels:
        a = env_in_out(t, t0, t1, 0.3, 0.25)
        if a <= 0:
            continue
        col = STAGE_COL[stage]
        fp = font("Bold", 28)
        pw = d.textlength(pill, font=fp)
        d.rounded_rectangle([90, 290, 90 + pw + 36, 334], 22,
                            fill=fade(mix(BG, col, 0.22), a), outline=fade(col, a), width=2)
        text(d, (90 + 18, 312), pill, fp, fade(col, a), "lm")
        f = font("SemiBold", 36)
        for i, ln in enumerate(wrap(d, s, f, 860)):
            text(d, (90, 356 + i * 48), ln, f, fade(TXT, a))


def check_icon(d, x, y, s, col, a=1.0):
    c = fade(col, a)
    d.ellipse([x, y, x + s, y + s], outline=c, width=4)
    d.line([(x + s * .27, y + s * .52), (x + s * .44, y + s * .69), (x + s * .74, y + s * .33)],
           fill=c, width=5, joint="curve")


def cross_icon(d, x, y, s, col, a=1.0):
    c = fade(col, a)
    d.ellipse([x, y, x + s, y + s], outline=c, width=4)
    m = s * .3
    d.line([(x + m, y + m), (x + s - m, y + s - m)], fill=c, width=5)
    d.line([(x + s - m, y + m), (x + m, y + s - m)], fill=c, width=5)


def status(d, y, ok, msg, a):
    if a <= 0:
        return
    (check_icon if ok else cross_icon)(d, 90, y, 46, GREEN if ok else RED, a)
    text(d, (152, y + 23), msg, font("SemiBold", 34), fade(GREEN if ok else RED, a), "lm")


def rule_card(img, t, t0, rule):
    """Dim the diagram and show 'rule: ...' (rule word in amber)."""
    a = ease((t - t0) / 0.35)
    if a <= 0:
        return img
    img = Image.blend(img, Image.new("RGB", (W, H), BG), 0.78 * a)
    d = ImageDraw.Draw(img)
    f = font("ExtraBold", 58)
    lines = [ln for part in rule.split("\n") for ln in wrap(d, part, f, 760)]
    lh = 72
    h = len(lines) * lh + 90
    y0 = 760 - h // 2
    d.rounded_rectangle([90, y0, 990, y0 + h], 32, fill=fade(PANEL, a), outline=fade(AMBER, a), width=3)
    for i, ln in enumerate(lines):
        x = 140
        y = y0 + 45 + i * lh
        if i == 0 and ln.startswith("rule:"):
            text(d, (x, y), "rule:", f, fade(AMBER, a))
            x += d.textlength("rule: ", font=f)
            ln = ln[6:]
        text(d, (x, y), ln, f, fade(TXT, a))
    return img


def playhead(d, x, y0, y1):
    d.line([(x, y0), (x, y1)], fill=RED, width=3)
    d.polygon([(x - 11, y0 - 18), (x + 11, y0 - 18), (x, y0)], fill=RED)


# --------------------------------------------------------------------- audio
def lowpass(x, fc):
    a = math.exp(-2 * math.pi * fc / SR)
    y = np.empty_like(x)
    acc, b = 0.0, 1 - a
    for i in range(len(x)):
        acc = b * x[i] + a * acc
        y[i] = acc
    return y


def pad(secs, seed, rms_db=-25.0):
    n = int(secs * SR)
    t = np.arange(n) / SR
    chords = [(220, 261.63, 329.63, 392.0), (174.61, 220, 261.63, 329.63)]
    x = np.zeros(n)
    k = int(0.04 * SR)
    for ci, ch in enumerate(chords):
        on = np.convolve(((t // 2.0) % 2 == ci).astype(float), np.ones(k) / k, mode="same")
        for hz in ch:
            ph = 2 * np.pi * hz * t
            x += on * (np.sin(ph) + 0.25 * 2 / np.pi * np.arcsin(np.sin(ph)))
    x *= 1 - 0.15 * (0.5 + 0.5 * np.sin(2 * np.pi * 0.3 * t))
    x = lowpass(x, 1000.0)
    x = x / np.sqrt(np.mean(x ** 2)) * 10 ** (rms_db / 20)
    rng = np.random.default_rng(seed)
    idx = rng.choice(n, size=int(secs * 5), replace=False)
    x[idx] += rng.uniform(-1, 1, len(idx)) * 10 ** (-40 / 20)
    return x


def smooth(g, ms=15):
    k = max(1, int(ms / 1000 * SR))
    return np.convolve(g, np.ones(k) / k, mode="same")


def duck_curve(n, spans, db=-10.0):
    g = np.ones(n)
    for a, b in spans:
        g[int(a * SR):int(b * SR)] = 10 ** (db / 20)
    return smooth(g, 120)


def pop(peak_db=-26):
    n = int(0.05 * SR)
    tt = np.arange(n) / SR
    return np.sin(2 * np.pi * 660 * tt) * np.exp(-tt / 0.012) * 10 ** (peak_db / 20)


def whoosh(peak_db=-30, secs=0.45, seed=3):
    n = int(secs * SR)
    rng = np.random.default_rng(seed)
    x = lowpass(rng.normal(0, 1, n), 1800.0)
    e = np.sin(np.linspace(0, np.pi, n)) ** 2
    x = x * e
    return x / np.max(np.abs(x)) * 10 ** (peak_db / 20)


def place(buf, sig, t):
    i = int(t * SR)
    j = min(len(buf), i + len(sig))
    buf[i:j] += sig[: j - i]


def finish(x, secs):
    fi, fo = int(0.3 * SR), int(0.4 * SR)
    x[:fi] *= np.linspace(0, 1, fi)
    x[-fo:] *= np.linspace(1, 0, fo)
    return np.clip(x, -0.5, 0.5)


def write_wav(path, x):
    st = (np.repeat(np.clip(x, -1, 1)[:, None], 2, axis=1) * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(st.tobytes())


LOOP_OUT, LOOP_XF = 0.3, 0.4


def encode(frame_fn, secs, audio, out, tag):
    nframes = int(round(secs * FPS))
    with tempfile.TemporaryDirectory() as td:
        wav = os.path.join(td, "a.wav")
        write_wav(wav, audio)
        p = subprocess.Popen(
            ["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24",
             "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-i", wav,
             "-map", "0:v", "-map", "1:a", "-c:v", "libx264", "-profile:v", "high",
             "-pix_fmt", "yuv420p", "-crf", "20", "-preset", "medium",
             "-maxrate", "5M", "-bufsize", "10M",  # keeps the file well under 20 MB
             "-c:a", "aac", "-b:a", "128k", "-ar", "48000", "-shortest",
             "-movflags", "+faststart", out], stdin=subprocess.PIPE)
        first = None
        for i in range(nframes):
            img = frame_fn(i / FPS)
            check_safe(f"{tag} t={i / FPS:.2f}")
            if i == 0:
                first = add_grain(img, i)
            rem = (nframes - 1 - i) / FPS
            # Loop: first fade the closing card (and everything under it) out to the
            # plain background, THEN fade the hook frame in, so no two text layers
            # are ever on screen together in the final ~0.7 s.
            if LOOP_XF <= rem < LOOP_XF + LOOP_OUT:
                img = Image.blend(img, make_bg(), ease((LOOP_XF + LOOP_OUT - rem) / LOOP_OUT))
            img = add_grain(img, i) if i else first
            if rem < LOOP_XF:
                img = Image.blend(add_grain(make_bg(), i), first, ease(1 - rem / LOOP_XF))
            p.stdin.write(img.tobytes())
        p.stdin.close()
        if p.wait():
            raise SystemExit("ffmpeg failed")


# ======================================================== POST 1: J / L cut
def render_jl(out):
    SECS = 23.4
    X0, X1, TMAX = 170, 940, 12.0

    def X(s):
        return X0 + s * (X1 - X0) / TMAX

    LANES = {"V1": (660, 730), "A1": (750, 820), "A2": (840, 910)}
    # timeline-second audio textures (envelopes) for each clip, seeded
    rng = np.random.default_rng(11)

    def smooth_env(seed):
        r = np.random.default_rng(seed)
        pts = r.uniform(0.35, 1.0, 50)
        xs = np.linspace(0, TMAX, 50)
        return lambda s: np.interp(s, xs, pts)
    envA, envB = smooth_env(1), smooth_env(2)

    HOOK_END = 2.6
    labels = [
        (2.6, 7.6, "BEFORE", "BEFORE: HARD CUT",
         "before: hard cut. video and audio of clip B start at the same frame"),
        (7.6, 14.0, "FIX", "FIX 1: J-CUT",
         "J-cut: clip B's audio starts before its picture. you hear the next scene first"),
        (14.0, 20.4, "FIX", "FIX 2: L-CUT",
         "L-cut: clip A's audio keeps playing after the picture cuts to B"),
    ]
    RULE_T = 20.4
    SWEEPS = [(2.9, 7.2), (9.3, 13.6), (15.7, 20.0)]

    def p_at(t):
        for a, b in SWEEPS:
            if a <= t <= b:
                return (t - a) / (b - a) * TMAX
        for a, b in SWEEPS:
            if b < t < b + 0.6:
                return TMAX
        return None

    def edges(t):
        """(clip A audio end, clip B audio start) in timeline seconds."""
        if t < 7.9:
            return 6.0, 6.0
        if t < 14.0:
            v = 6.0 - 1.5 * ease((t - 7.9) / 1.0)
            return v, v
        if t < RULE_T + 5:
            v = 6.0 + 1.5 * ease((t - 14.3) / 1.0)
            return v, v
        return 7.5, 7.5

    def mode(t):
        return "before" if t < 7.6 else ("j" if t < 14.0 else "l")

    def frame(t):
        img = make_bg()
        d = ImageDraw.Draw(img)
        draw_header(d, t, "why does this cut feel smooth and yours feels choppy?", HOOK_END, labels)
        # ruler
        fr = font("jb-Regular", 26)
        for s in range(0, 13):
            x = X(s)
            d.line([(x, 634), (x, 646 if s % 2 == 0 else 641)], fill=BORDER, width=2)
            if s % 2 == 0:
                text(d, (x, 610), str(s), fr, MUTED, "mm")
        text(d, (90, 610), "sec", fr, MUTED, "lm")
        for name, (y0, y1) in LANES.items():
            d.rounded_rectangle([X0 - 6, y0 - 4, X1 + 6, y1 + 4], 12, fill=hexc("#151823"))
            text(d, (90, (y0 + y1) / 2), name, font("jb-Regular", 28), MUTED, "lm")
        aEnd, bStart = edges(t)
        fl = font("SemiBold", 26)

        def clip(lane, s0, s1, col, label, env=None):
            y0, y1 = LANES[lane]
            d.rounded_rectangle([X(s0) + 2, y0, X(s1) - 2, y1], 10, fill=col)
            if env is not None:
                wc = mix(col, DARK, 0.45)
                mid = (y0 + y1) / 2
                x = X(s0) + 104
                while x < X(s1) - 10:
                    s = (x - X0) / (X1 - X0) * TMAX
                    hgt = float(env(s)) * 26
                    d.line([(x, mid - hgt), (x, mid + hgt)], fill=wc, width=2)
                    x += 4
            text(d, (X(s0) + 14, (y0 + y1) / 2), label, fl, DARK, "lm")

        clip("V1", 0, 6, VA, "clip A")
        clip("V1", 6, 12, VB, "clip B")
        clip("A1", 0, aEnd, AA, "clip A", envA)
        clip("A2", bStart, 12, AB, "clip B", envB)

        m = mode(t)
        p = p_at(t)
        # BEFORE: highlight the cut line in red once the playhead reaches it
        if m == "before" and t >= 2.6:
            a = 1.0 if (p is not None and p >= 5.6) or t > 7.2 else 0.35
            d.rectangle([X(6) - 3, 652, X(6) + 3, 918], fill=fade(RED, a))
            text(d, (X(6), 934), "both switch here", font("jb-Medium", 26), fade(RED, a), "ma")
        # J / L shape: dashed edit boundary
        if m in ("j", "l"):
            tt0 = 9.0 if m == "j" else 15.4
            a = ease((t - tt0) / 0.4)
            if a > 0:
                xa = X(aEnd)
                pts = [(X(6), 650), (X(6), 740), (xa, 740), (xa, 918)]
                d.line(pts, fill=fade(AMBER, a), width=5, joint="curve")
                tag = "'J' shape" if m == "j" else "'L' shape"
                text(d, (xa, 934), tag, font("jb-Bold", 28), fade(AMBER, a), "ma")
        # readout under the timeline
        if p is not None:
            see = "clip A" if p < 6 else "clip B"
            hear = "clip A" if p < aEnd else "clip B"
            fj = font("jb-Medium", 30)
            text(d, (90, 1010), "see:", fj, MUTED, "lm")
            text(d, (90, 1066), "hear:", fj, MUTED, "lm")
            for yy, nm, cols in ((1010, see, (VA, VB)), (1066, hear, (AA, AB))):
                col = cols[0] if nm == "clip A" else cols[1]
                d.rounded_rectangle([210, yy - 22, 350, yy + 22], 10, fill=col)
                text(d, (280, yy), nm, fl, DARK, "mm")
        # status line
        if m == "before":
            a = ease((t - 4.9) / 0.3)
            status(d, 1130, False, "picture and sound jump together", a)
        elif m == "j":
            a = ease((t - 11.5) / 0.3)
            status(d, 1130, True, "sound leads you into clip B", a)
        else:
            a = ease((t - 17.9) / 0.3)
            status(d, 1130, True, "sound lingers into clip B", a)
        if p is not None:
            playhead(d, X(p), 640, 920)
        if t >= RULE_T:
            _boxes.clear()  # diagram underneath is dimmed; card text is checked below
            img = rule_card(img, t, RULE_T, "rule: J = hear it first.\nL = let it linger.")
        return img

    # ---- audio
    n = int(SECS * SR)
    tt = np.arange(n) / SR
    toneA = np.sin(2 * np.pi * 146.83 * tt) + 0.35 * np.sin(2 * np.pi * 293.66 * tt)
    toneB = np.sin(2 * np.pi * 659.25 * tt) + 0.2 * np.sin(2 * np.pi * 1318.5 * tt)
    gA, gB = np.zeros(n), np.zeros(n)
    for a, b in SWEEPS:
        i0, i1 = int(a * SR), int(b * SR)
        ps = (tt[i0:i1] - a) / (b - a) * TMAX
        mid_t = (a + b) / 2
        aEnd, _ = edges(mid_t)
        gA[i0:i1] = (ps < aEnd) * envA(ps)
        gB[i0:i1] = (ps >= aEnd) * envB(ps)
    lvl = 10 ** (-26 / 20)
    demo = smooth(gA, 12) * toneA * lvl / 1.06 + smooth(gB, 12) * toneB * lvl * 0.7
    x = pad(SECS, 1) * duck_curve(n, [(a - 0.1, b + 0.1) for a, b in SWEEPS], -8) + demo
    for tp in (2.6, 7.6, 14.0):
        place(x, pop(-27), tp)
    for tp in (11.5, 17.9):
        place(x, pop(-30), tp)
    place(x, whoosh(), RULE_T - 0.2)
    encode(frame, SECS, finish(x, SECS), out, "post1")


# ================================================= POST 7: shutter / flicker
MAINS = 50.0


def light(t):
    """Light output of a lamp on 50 Hz mains: pulses at 100 Hz."""
    return np.abs(np.sin(2 * np.pi * MAINS * t))


def captured(t0, T, n=400):
    s = t0 + np.linspace(0, T, n, endpoint=False) + T / (2 * n)
    return float(np.mean(light(s)))


def render_shutter(out):
    SECS = 23.6
    HOOK_END = 2.6
    labels = [
        (2.6, 8.0, "BEFORE", "BEFORE: 30 FPS AT 1/60",
         "before: 1/60 under 50 Hz tube lights. dark bands roll through the frame"),
        (8.0, 11.4, "FIX", "STEP 1: THE 180° RULE",
         "the 180° rule: shutter ≈ 1 / (2 × frame rate)"),
        (11.4, 15.2, "FIX", "STEP 2: MATCH THE LIGHTS",
         "india runs on 50 Hz power, so lights pulse 100 times a second"),
        (15.2, 19.9, "AFTER", "AFTER: 1/100 OR 1/50",
         "under those lights, 1/50 or 1/100 avoids banding and flicker"),
    ]
    RULE_T = 19.9
    RX0, RY0, RX1, RY1 = 90, 580, 560, 844
    # static room illustration
    room = Image.new("RGB", (RX1 - RX0, RY1 - RY0), hexc("#5B5F6B"))
    rd = ImageDraw.Draw(room)
    rw, rh = room.size
    rd.rectangle([0, int(rh * .72), rw, rh], fill=hexc("#3E3A36"))           # floor
    rd.rectangle([40, 60, 170, 170], fill=hexc("#7E8FA8"))                   # window
    rd.line([(105, 60), (105, 170)], fill=hexc("#5B5F6B"), width=6)
    rd.rounded_rectangle([rw * .38, 22, rw * .78, 36], 7, fill=hexc("#F2F4F8"))  # tube light
    rd.rectangle([250, 140, 420, 200], fill=hexc("#6E5A48"))                 # table
    rd.rectangle([262, 200, 276, int(rh * .86)], fill=hexc("#4E4034"))
    rd.rectangle([394, 200, 408, int(rh * .86)], fill=hexc("#4E4034"))
    rd.rounded_rectangle([300, 104, 360, 140], 6, fill=hexc("#2B2E36"))      # laptop
    room_arr = np.asarray(room, np.float32)
    READOUT = 0.025            # rolling-shutter top-to-bottom read time (illustrative)
    rows = np.arange(rh) / rh

    def setting(t):
        if t < 15.2:
            return 30, 1 / 60
        if t < 17.55:
            return 30, 1 / 100
        return 25, 1 / 50

    def bands(t):
        fps, T = setting(t)
        t0 = t * 0.011                   # slowed roll so it reads clearly (illustrative)
        vals = np.array([captured(t0 + r * READOUT, T, 120) for r in rows])
        v = vals / vals.mean()
        return 1 + (v - 1) * 3.5          # contrast boosted for a phone screen

    def frame(t):
        img = make_bg()
        d = ImageDraw.Draw(img)
        draw_header(d, t, "your indoor clips flicker? it's usually the shutter.", HOOK_END, labels)
        fps, T = setting(t)
        # room with rolling bands
        b = bands(t)[:, None, None]
        arr = np.clip(room_arr * b, 0, 255).astype(np.uint8)
        img.paste(Image.fromarray(arr), (RX0, RY0))
        d.rounded_rectangle([RX0 - 3, RY0 - 3, RX1 + 3, RY1 + 3], 10, outline=BORDER, width=3)
        flicker = T not in (1 / 100, 1 / 50)
        col = RED if flicker else GREEN
        fj = font("jb-Bold", 32)
        denom = round(1 / T)
        text(d, (RX0, RY1 + 36), f"{fps} fps · 1/{denom}", fj, col, "lm")
        if flicker:
            cross_icon(d, RX1 - 44, RY1 + 14, 44, RED)
        else:
            check_icon(d, RX1 - 44, RY1 + 14, 44, GREEN)
        # shutter disc
        cx, cy, r = 790, 700, 112
        angle = 360 * fps * T
        rot = (t * 140) % 360
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=hexc("#2A2E3B"), outline=BORDER, width=3)
        d.pieslice([cx - r + 6, cy - r + 6, cx + r - 6, cy + r - 6], rot, rot + angle,
                   fill=mix(BG, col, 0.35))
        d.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill=MUTED)
        text(d, (cx, cy + r + 30), f"shutter angle {angle:.0f}°", font("jb-Medium", 26),
             MUTED, "mm")
        # lower region: table (step 1) or light graph
        GX0, GX1, GY0, GY1 = 170, 860, 1000, 1135
        a_tab = env_in_out(t, 8.1, 11.4, 0.3, 0.3)
        a_graph = 1 - a_tab if t > 2.6 else 0.0
        if a_tab > 0:
            fr = font("jb-Medium", 32)
            rows_t = [("24 fps", "1/48", "→ use 1/50"), ("25 fps", "1/50", ""),
                      ("30 fps", "1/60", ""), ("60 fps", "1/120", "(or 1/125)")]
            text(d, (110, 930), "frame rate", font("jb-Regular", 26), fade(MUTED, a_tab), "lm")
            text(d, (380, 930), "180° shutter", font("jb-Regular", 26), fade(MUTED, a_tab), "lm")
            for i, (c1, c2, c3) in enumerate(rows_t):
                y = 990 + i * 62
                text(d, (110, y), c1, fr, fade(TXT, a_tab), "lm")
                text(d, (380, y), c2, fr, fade(AMBER, a_tab), "lm")
                if c3:
                    text(d, (560, y), c3, fr, fade(TXT, a_tab), "lm")
        if a_graph > 0:
            ag = a_graph
            SPAN = 0.040
            def GX(s):
                return GX0 + s / SPAN * (GX1 - GX0)
            def GY(v):
                return GY1 - v * (GY1 - GY0)
            d.line([(GX0, GY1), (GX1, GY1)], fill=fade(BORDER, ag), width=2)
            text(d, (90, 935), "light from a 50 Hz lamp (0-40 ms)", font("jb-Regular", 26),
                 fade(MUTED, ag), "lm")
            # exposure window sliding
            t0 = (t * 0.0045) % 0.010 + 0.004
            x0, x1 = GX(t0), GX(min(SPAN, t0 + T))
            ss = np.linspace(t0, min(SPAN, t0 + T), 120)
            poly = [(GX(s), GY(float(light(s)))) for s in ss] + [(x1, GY1), (x0, GY1)]
            d.polygon(poly, fill=fade(mix(BG, col, 0.45), ag))
            d.rectangle([x0, GY0 - 14, x1, GY1], outline=fade(col, ag), width=2)
            text(d, ((x0 + x1) / 2, GY0 - 34), f"exposure 1/{denom}", font("jb-Bold", 26),
                 fade(col, ag), "mm")
            ss = np.linspace(0, SPAN, 500)
            pts = [(GX(s), GY(float(light(s)))) for s in ss]
            d.line(pts, fill=fade(AMBER, ag), width=3)
            # captured-light meter
            v = captured(t0, T) / (2 / np.pi)
            mx0, mx1 = 900, 950
            d.rectangle([mx0, GY0 - 14, mx1, GY1], outline=fade(BORDER, ag), width=2)
            top = GY1 - min(1.0, v * 0.78) * (GY1 - GY0 + 14)
            d.rectangle([mx0 + 4, top, mx1 - 4, GY1 - 2], fill=fade(col, ag))
            # step-2 annotation: 10 ms between pulses
            a2 = env_in_out(t, 12.0, 99, 0.3, 0.01) * ag
            if a2 > 0:
                ya = GY1 + 22
                d.line([(GX(0.010), ya), (GX(0.020), ya)], fill=fade(TXT, a2), width=2)
                for xx in (GX(0.010), GX(0.020)):
                    d.line([(xx, ya - 10), (xx, ya + 10)], fill=fade(TXT, a2), width=2)
                text(d, (GX(0.020) + 14, ya), "10 ms apart = 100 pulses/s",
                     font("jb-Medium", 26), fade(TXT, a2), "lm")
            if t > 15.4:
                fits = "exactly 1 pulse" if denom == 100 else "exactly 2 pulses"
                status(d, 1194, True, f"1/{denom} = {fits}: no flicker", ag)
            elif t > 3.6:
                status(d, 1194, False, "1/60 catches uneven light", ag)
        if t >= RULE_T:
            _boxes.clear()
            img = rule_card(img, t, RULE_T,
                            "rule: shutter ≈ 1/(2 × fps). under 50 Hz lights, use 1/50 or 1/100.")
        return img

    n = int(SECS * SR)
    x = pad(SECS, 7)
    for tp in (2.6, 8.0, 11.4, 15.2):
        place(x, pop(-27), tp)
    place(x, pop(-30), 17.55)
    place(x, whoosh(), RULE_T - 0.2)
    encode(frame, SECS, finish(x, SECS), out, "post7")


# ================================================ POST 11: click at audio cut
CUT = 0.5
XF = 0.1                      # 3 frames at 30 fps
PHI_B = math.asin(-0.8)


def toneA(s):
    return np.cos(2 * np.pi * 220 * (s - CUT))           # value 1.0 at the cut


def toneB(s):
    return np.sin(2 * np.pi * 330 * (s - CUT) + PHI_B)   # value -0.8 at the cut


def demo_wave(s, fixed):
    s = np.asarray(s, float)
    if not fixed:
        y = np.where(s < CUT, toneA(s), toneB(s))
    else:
        u = np.clip((s - (CUT - XF / 2)) / XF, 0, 1)
        y = toneA(s) * np.cos(np.pi / 2 * u) + toneB(s) * np.sin(np.pi / 2 * u)
    e = np.clip(s / 0.03, 0, 1) * np.clip((1.0 - s) / 0.03, 0, 1)   # soft clip edges
    return y * e


def render_click(out):
    SECS = 23.4
    HOOK_END = 2.6
    labels = [
        (2.6, 8.0, "BEFORE", "BEFORE: HARD AUDIO CUT",
         "before: the waveform jumps at the cut. that sudden jump is the click"),
        (8.0, 15.0, "FIX", "FIX: TINY CROSSFADE",
         "fix: a short audio crossfade, about 2–4 frames (~0.1 s), on every audio edit"),
        (15.0, 20.9, "AFTER", "AFTER: SMOOTH CUT",
         "after: the waveform blends instead of jumping. the click is gone"),
    ]
    RULE_T = 20.9
    PLAYS = [(3.6, False), (5.9, False), (16.2, True), (18.4, True)]
    X0, X1 = 150, 940
    LY0, LY1 = 640, 740

    def LX(s):
        return X0 + s * (X1 - X0)

    def fixed_at(t):
        return t >= 11.0

    def frame(t):
        img = make_bg()
        d = ImageDraw.Draw(img)
        draw_header(d, t, "hear that tiny 'tick' at your cuts? here's what it is.", HOOK_END, labels)
        fixed = fixed_at(t)
        # --- timeline lane (1 s)
        fr = font("jb-Regular", 26)
        text(d, (90, LY0 - 46), "A1", font("jb-Regular", 28), MUTED, "lm")
        text(d, (X0, LY0 - 46), "1 second of timeline", fr, MUTED, "lm")
        d.rounded_rectangle([X0 - 6, LY0 - 4, X1 + 6, LY1 + 4], 12, fill=hexc("#151823"))
        a_end = CUT + (XF / 2 if fixed else 0)
        b_st = CUT - (XF / 2 if fixed else 0)
        d.rounded_rectangle([LX(0), LY0, LX(CUT) - 1, LY1], 10, fill=AA)
        d.rounded_rectangle([LX(CUT) + 1, LY0, LX(1.0), LY1], 10, fill=AB)
        mid = (LY0 + LY1) / 2
        for xa, xb, cc in ((LX(0) + 100, LX(CUT) - 8, AA), (LX(CUT) + 150, LX(1.0) - 6, AB)):
            x = xa
            while x < xb:
                s0 = (x - X0) / (X1 - X0)
                ss = np.linspace(s0, s0 + 4 / (X1 - X0), 40)
                amp = float(np.max(np.abs(demo_wave(ss, fixed))))
                d.line([(x, mid - amp * 34), (x, mid + amp * 34)], fill=mix(cc, DARK, 0.45), width=2)
                x += 4
        fl = font("SemiBold", 26)
        text(d, (LX(0) + 14, mid), "clip A", fl, DARK, "lm")
        text(d, (LX(CUT) + 64, mid), "clip B", fl, DARK, "lm")
        # frame ticks at 30 fps
        for k in range(31):
            xx = LX(k / 30)
            d.line([(xx, LY1 + 10), (xx, LY1 + (24 if k % 5 == 0 else 18))], fill=BORDER, width=2)
        text(d, (X0, LY1 + 46), "frames @ 30 fps", fr, MUTED, "lm")
        # crossfade box (animated in during FIX)
        ax = ease((t - 9.6) / 0.6) if t >= 9.6 else 0
        if ax > 0:
            w = XF * (X1 - X0) * ax
            bx0, bx1 = LX(CUT) - w / 2, LX(CUT) + w / 2
            d.rectangle([bx0, LY0 - 2, bx1, LY1 + 2], fill=fade(hexc("#E6E8EF"), 0.9 * ax),
                        outline=fade(TXT, ax), width=2)
            d.line([(bx0, LY1), (bx1, LY0)], fill=DARK, width=3)
            d.line([(bx0, LY0), (bx1, LY1)], fill=DARK, width=3)
            a2 = ease((t - 10.3) / 0.3)
            text(d, (940, LY1 + 46), "crossfade: 3 frames = 0.1 s", font("jb-Bold", 26),
                 fade(AMBER, a2), "rm")
        elif t >= 2.6:
            d.rectangle([LX(CUT) - 2, LY0 - 8, LX(CUT) + 2, LY1 + 8], fill=RED)
        # --- zoom panel: 40 ms around the cut
        ZX0, ZX1, ZY0, ZY1 = 90, 990, 840, 1150
        d.rounded_rectangle([ZX0, ZY0, ZX1, ZY1], 22, fill=PANEL, outline=BORDER, width=2)
        text(d, (ZX0 + 24, ZY0 + 34), "zoom: 40 ms around the cut", font("jb-Medium", 26), MUTED, "lm")
        zx0, zx1 = ZX0 + 30, ZX1 - 30
        zmid, zamp = (ZY0 + 70 + ZY1 - 20) / 2, 92
        def ZX(s):
            return zx0 + (s - (CUT - 0.02)) / 0.04 * (zx1 - zx0)
        d.line([(zx0, zmid), (zx1, zmid)], fill=BORDER, width=1)
        cutx = ZX(CUT)
        d.line([(cutx, ZY0 + 60), (cutx, ZY1 - 14)], fill=MUTED, width=1)
        xs = np.arange(zx0, zx1, 4)
        ss = (CUT - 0.02) + (xs - zx0) / (zx1 - zx0) * 0.04
        ys = demo_wave(ss, fixed)
        for xx, s, y in zip(xs, ss, ys):
            if fixed:
                u = np.clip((s - (CUT - XF / 2)) / XF, 0, 1)
                c = mix(AA, AB, float(u))
            else:
                c = AA if s < CUT else AB
            c = mix(c, PANEL, 0.35)
            d.line([(xx, zmid), (xx, zmid - y * zamp)], fill=c, width=2)
        ssf = np.linspace(CUT - 0.02, CUT + 0.02, 1600)
        yf = demo_wave(ssf, fixed)
        pts = [(ZX(s), zmid - y * zamp) for s, y in zip(ssf, yf)]
        if not fixed:
            k = int(np.searchsorted(ssf, CUT))
            d.line(pts[:k], fill=AA, width=3)
            d.line(pts[k:], fill=AB, width=3)
            ja = 1.0 if t >= 3.0 else 0.0
            if ja:
                y_a, y_b = zmid - 1.0 * zamp, zmid + 0.8 * zamp
                d.line([(cutx, y_a), (cutx, y_b)], fill=RED, width=5)
                d.ellipse([cutx - 34, y_a - 12, cutx + 34, y_b + 12], outline=RED, width=3)
                text(d, (cutx + 50, ZY0 + 34), "jump = click", font("jb-Bold", 28), RED, "lm")
        else:
            d.line(pts, fill=TXT, width=3)
            text(d, (cutx + 50, ZY0 + 34), "smooth blend", font("jb-Bold", 28), GREEN, "lm")
        # playhead on the timeline lane during plays
        hear = None
        for t0, fx in PLAYS:
            if t0 <= t <= t0 + 1.0:
                playhead(d, LX(t - t0), LY0 - 10, LY1 + 10)
                if t - t0 > CUT:
                    hear = fx
            elif t0 + 1.0 < t < t0 + 1.8:
                hear = fx
        if 3.6 < t < 8.0:
            status(d, 1186, False, "you hear: a tick at the cut", 1.0 if hear is False or t > 4.2 else 0.0)
        elif t >= 16.2:
            status(d, 1186, True, "you hear: a clean change", 1.0 if t > 16.7 else ease((t - 16.2) / 0.3))
        if t >= RULE_T:
            _boxes.clear()
            img = rule_card(img, t, RULE_T, "rule: every audio cut gets a tiny crossfade.")
        return img

    # ---- audio: demo clips placed exactly under the playhead, pad ducked 10 dB
    n = int(SECS * SR)
    x = pad(SECS, 11) * duck_curve(n, [(t0 - 0.15, t0 + 1.15) for t0, _ in PLAYS], -10)
    s = np.arange(int(1.0 * SR)) / SR
    for t0, fx in PLAYS:
        place(x, demo_wave(s, fx) * 10 ** (-24 / 20), t0)
    for tp in (2.6, 8.0, 15.0):
        place(x, pop(-27), tp)
    place(x, whoosh(), RULE_T - 0.2)
    encode(frame, SECS, finish(x, SECS), out, "post11")


# ============================================================ week-2 helpers
def build_schedule(hook, stages, rule, min_secs=None):
    """Label timing from the plan text: every label holds >= 0.3 s per word.

    stages: [(stage, pill, text, extra_secs)].  Returns
    (hook_end, labels, rule_t, secs) where the rule card stays fully readable for
    >= 0.3 s/word before the loop fade (LOOP_OUT + LOOP_XF) starts."""
    t = max(2.6, 0.3 * len(hook.split()))
    hook_end, labels = t, []
    for i, (stage, pill, s, extra) in enumerate(stages):
        d = max(2.4, 0.3 * len(s.split())) + 0.25 + extra
        if min_secs:
            d = max(d, min_secs[i])
        labels.append((t, t + d, stage, pill, s))
        t += d
    secs = t + 0.35 + max(2.4, 0.3 * len(rule.split())) + LOOP_OUT + LOOP_XF
    return hook_end, labels, t, round(secs * FPS) / FPS


def stage_t(labels, i):
    return labels[i][0], labels[i][1]


def dashed(d, p0, p1, col, width=2, dash=10, gap=8):
    (x0, y0), (x1, y1) = p0, p1
    L = math.hypot(x1 - x0, y1 - y0)
    k = 0.0
    while k < L:
        k2 = min(L, k + dash)
        d.line([(x0 + (x1 - x0) * k / L, y0 + (y1 - y0) * k / L),
                (x0 + (x1 - x0) * k2 / L, y0 + (y1 - y0) * k2 / L)], fill=col, width=width)
        k += dash + gap


def dim_line(d, xa, xb, y, col, label, f, above=True):
    d.line([(xa, y), (xb, y)], fill=col, width=2)
    for xx in (xa, xb):
        d.line([(xx, y - 9), (xx, y + 9)], fill=col, width=2)
    text(d, ((xa + xb) / 2, y - 22 if above else y + 22), label, f, col, "mm")


def diamond(d, x, y, r, col, outline=DARK):
    d.polygon([(x, y - r), (x + r, y), (x, y + r), (x - r, y)], fill=col, outline=outline)


# ======================================================= W2 POST 1: speed ramp
def speed_fn(kx, ky, m_ease):
    """Speed (%) at timeline frame(s) f.  Between keyframes the value is linear
    (m_ease=0) or a smoothstep ease-in/out (m_ease=1, the usual bezier ease)."""
    kx, ky = np.asarray(kx, float), np.asarray(ky, float)

    def f(fr):
        fr = np.asarray(fr, float)
        i = np.clip(np.searchsorted(kx, fr, side="right") - 1, 0, len(kx) - 2)
        x0, x1, y0, y1 = kx[i], kx[i + 1], ky[i], ky[i + 1]
        u = np.clip((fr - x0) / np.maximum(x1 - x0, 1e-6), 0, 1)
        u = (1 - m_ease) * u + m_ease * u * u * (3 - 2 * u)
        return y0 + (y1 - y0) * u
    return f


def render_speedramp(out, post, data):
    hook, l_bef, l_fix, l_act, l_slow, rule = post["on_screen_text"]
    kb = np.array(data["before"]["keyframes"], float)
    ka = np.array(data["after"]["keyframes"], float)
    e_lo, e_hi = data["ease_frames"]
    sm = data["slowmo_note"]
    NFR = float(max(kb[-1, 0], ka[-1, 0]))            # 90 timeline frames (3 s)
    HOOK_END, labels, RULE_T, SECS = build_schedule(hook, [
        ("BEFORE", "BEFORE: A SPEED CLIFF", l_bef, 0.4),
        ("FIX", "FIX 1: EASE THE KEYFRAMES", l_fix, 0.6),
        ("AFTER", "AFTER: FAST ON THE ACTION", l_act, 0.4),
        ("TIP", "TIP: SLOW-MO", l_slow, 0.0)], rule)
    (b0, b1), (f0, f1), (a0, a1), (s0, s1) = [stage_t(labels, i) for i in range(4)]
    M0, M1 = f0 + 0.5, f0 + 1.7                       # keyframe morph window
    SWEEP = NFR / FPS                                  # play the 90 frames in real time
    # BEFORE sweep (the cliff) and AFTER sweep (eased, on the action); the FIX
    # stage shows only the keyframe morph and the ramp lengths.
    SWEEPS = [(b0 + 0.4, False), (a0 + 0.4, True)]

    def morph(t):
        return ease((t - M0) / (M1 - M0))

    def state(t):
        m = morph(t)
        kx = kb[:, 0] + (ka[:, 0] - kb[:, 0]) * m
        ky = kb[:, 1] + (ka[:, 1] - kb[:, 1]) * m
        return m, kx, ky, speed_fn(kx, ky, m)

    FINE = np.linspace(0, NFR, 1801)

    def positions(sp):
        v = sp(FINE) / 100.0                            # source frames per timeline frame
        cum = np.concatenate([[0], np.cumsum((v[1:] + v[:-1]) / 2 * np.diff(FINE))])
        return cum
    SRC_TOTAL = float(positions(speed_fn(ka[:, 0], ka[:, 1], 1))[-1])   # ~180 source frames
    ACT = (SRC_TOTAL / 3, 2 * SRC_TOTAL / 3)          # the "swing" happens mid-clip

    def hop(p):
        p = np.asarray(p, float)
        u = np.clip((p - ACT[0]) / (ACT[1] - ACT[0]), 0, 1)
        return 62 * np.sin(np.pi * u)

    def p_at(t):
        for st, _ in SWEEPS:
            if st <= t <= st + SWEEP:
                return (t - st) / SWEEP * NFR
            if st + SWEEP < t < st + SWEEP + 0.5:
                return NFR
        return None

    GX0, GX1, GT, GB = 200, 940, 616, 860
    AXR = 526          # axis-label row, clear of the ramp brackets (562..584) and playhead (594+)
    VMAX = 450.0

    def GX(fr):
        return GX0 + fr / NFR * (GX1 - GX0)

    def GY(v):
        return GB - v / VMAX * (GB - GT)

    TX0, TX1, TY = 140, 940, 1062

    def TX(p):
        return TX0 + p / SRC_TOTAL * (TX1 - TX0)

    fj24 = font("jb-Regular", 24)

    def frame(t):
        img = make_bg()
        d = ImageDraw.Draw(img)
        draw_header(d, t, hook, HOOK_END, labels)
        m, kx, ky, sp = state(t)
        col = mix(RED, GREEN, m)
        # ---- speed graph
        text(d, (90, AXR), "speed", fj24, MUTED, "lm")
        a_dim = (ease((t - M1) / 0.4) if t >= M1 else 0.0) * (1 - (ease((t - a0 - 0.1) / 0.4) if t >= a0 else 0.0))
        text(d, (GX1, AXR), "timeline frames @ 30 fps", fj24, fade(MUTED, 1 - a_dim), "rm")
        for v in (100, 200, 300, 400):
            d.line([(GX0, GY(v)), (GX1, GY(v))], fill=hexc("#1A1D28"), width=1)
            text(d, (GX0 - 14, GY(v)), f"{v}%", fj24, MUTED, "rm")
        d.line([(GX0, GB), (GX1, GB)], fill=BORDER, width=2)
        for fr in range(0, int(NFR) + 1, 15):
            d.line([(GX(fr), GB), (GX(fr), GB + 8)], fill=BORDER, width=2)
            text(d, (GX(fr), GB + 26), str(fr), fj24, MUTED, "mm")
        # action band (AFTER stage): the 400% stretch sits on the swing
        aa = ease((t - a0 - 0.1) / 0.4) if t >= a0 else 0.0
        ys = sp(FINE)
        pts = [(GX(fr), GY(v)) for fr, v in zip(FINE, ys)]
        d.polygon(pts + [(GX1, GB), (GX0, GB)], fill=mix(BG, col, 0.14))
        if aa > 0:
            fx0, fx1 = ka[2, 0], ka[3, 0]
            d.rectangle([GX(fx0), GY(400) + 4, GX(fx1), GB - 1],
                        fill=fade(mix(BG, AMBER, 0.22), aa, mix(BG, col, 0.14)))
            text(d, ((GX(fx0) + GX(fx1)) / 2, GY(230)), "the action", font("jb-Bold", 26),
                 fade(AMBER, aa, mix(BG, col, 0.14)), "mm")
        d.line(pts, fill=col, width=5, joint="curve")
        for x_, y_ in zip(kx, ky):
            diamond(d, GX(x_), GY(y_), 10, TXT)
        # BEFORE: the cliffs in red
        # gone completely before the curve starts to bend (no ghost under the morph)
        ab = ((ease((t - b0 - 1.3) / 0.3) if t >= b0 else 0.0)
              * (1 - (ease((t - M0 + 0.45) / 0.4) if t >= M0 - 0.45 else 0.0)))
        if ab > 0:
            for i in (1, 3):
                xc = GX((kb[i, 0] + kb[i + 1, 0]) / 2)
                d.line([(xc, GY(kb[i, 1]) - 4), (xc, GY(kb[i + 1, 1]) + 4)], fill=fade(RED, ab), width=9)
            # sits left of the frame-30/31 rise, clear of both cliffs
            xr = GX((kb[1, 0] + kb[2, 0]) / 2) - 18
            fb26 = font("jb-Bold", 26)
            text(d, (xr, GY(350)), "1 frame:", fb26, fade(RED, ab), "rm")
            text(d, (xr, GY(250)), "100% → 400%", fb26, fade(RED, ab), "rm")
        # FIX: ramp length in frames, computed from the after keyframes
        af = ease((t - M1) / 0.4) if t >= M1 else 0.0
        if af > 0 and aa < 1:
            c = fade(AMBER, af * (1 - aa))
            for i in (1, 3):
                n_ = int(round(ka[i + 1, 0] - ka[i, 0]))
                dim_line(d, GX(ka[i, 0]), GX(ka[i + 1, 0]), GT - 32, c, f"{n_} frames",
                         font("jb-Bold", 24))
        # ---- filmstrip with the moving dot (one ghost every 3 timeline frames)
        a_slow = ease((t - s0 - 0.1) / 0.4) if t >= s0 else 0.0
        a_strip = 1 - a_slow
        text(d, (90, 922), "the clip: the dot's path, one ghost every 3 frames" if a_slow < 0.5
             else "timeline frames at 50% speed (each box = 1 frame shown)", fj24, MUTED, "lm")
        d.rounded_rectangle([90, 946, 990, 1112], 16, fill=hexc("#151823"), outline=BORDER, width=2)
        for xx in range(110, 980, 44):
            for yy in (956, 1092):
                d.rounded_rectangle([xx, yy, xx + 22, yy + 12], 3, fill=BG)
        if a_strip > 0:
            pos = positions(sp)
            d.line([(TX0, TY), (TX1, TY)], fill=fade(BORDER, a_strip), width=2)
            if aa > 0:
                xa0, xa1 = TX(ACT[0]), TX(ACT[1])
                d.line([(xa0, TY + 22), (xa1, TY + 22)], fill=fade(AMBER, aa * a_strip), width=4)
            for fr in range(0, int(NFR) + 1, 3):
                p = float(np.interp(fr, FINE, pos))
                x_, y_ = TX(p), TY - float(hop(p))
                d.ellipse([x_ - 6, y_ - 6, x_ + 6, y_ + 6], fill=fade(mix(MUTED, col, 0.4), a_strip))
            ph = p_at(t)
            if ph is not None:
                p = float(np.interp(ph, FINE, pos))
                x_, y_ = TX(p), TY - float(hop(p))
                d.ellipse([x_ - 17, y_ - 17, x_ + 17, y_ + 17], fill=fade(TXT, a_strip),
                          outline=fade(col, a_strip), width=5)
        if a_slow > 0:
            fj = font("jb-Medium", 26)
            for row, (fps_src, okc) in enumerate(((sm["timeline_fps"], RED), (sm["shoot_fps"], GREEN))):
                y = 1000 + row * 64
                text(d, (110, y), f"{fps_src} fps clip", fj, fade(TXT, a_slow), "lm")
                for k in range(9):
                    # source frame shown at timeline frame k
                    src = int(k * sm["clean_slow_pct"] / 100 * fps_src / sm["timeline_fps"]) + 1
                    prev = (int((k - 1) * sm["clean_slow_pct"] / 100 * fps_src / sm["timeline_fps"]) + 1
                            if k else 0)
                    x = 380 + k * 64
                    rep = src == prev
                    cc = RED if rep else okc
                    d.rounded_rectangle([x, y - 24, x + 54, y + 24], 8,
                                        fill=fade(mix(BG, cc, 0.28 if not rep else 0.5), a_slow),
                                        outline=fade(cc, a_slow), width=2)
                    text(d, (x + 27, y), str(src), fj, fade(TXT, a_slow), "mm")
        # ---- playhead on the graph
        ph = p_at(t)
        if ph is not None and a_slow < 1:
            playhead(d, GX(ph), GT - 4, GB)
        # ---- status
        if b0 <= t < b1:
            status(d, 1160, False, "the speed snaps in one frame: a glitch", ab)
        elif f0 <= t < f1:
            status(d, 1160, True, f"the speed curves over {int(ka[2, 0] - ka[1, 0])} frames "
                                  f"(aim {e_lo}–{e_hi})", af)
        elif a0 <= t < a1:
            status(d, 1160, True, "fast on the swing, eased in and out",
                   ease((t - a0 - 1.2) / 0.3))
        elif s0 <= t < s1:
            k = ease((t - s0 - 1.0) / 0.3)
            status(d, 1160, True, f"{sm['shoot_fps']} fps at {sm['clean_slow_pct']}%: "
                                  "no repeated frames", k)
        if t >= RULE_T:
            _boxes.clear()
            img = rule_card(img, t, RULE_T, rule)
        return img

    x = pad(SECS, 21)
    for tp in (HOOK_END, f0, a0, s0):
        place(x, pop(-27), tp)
    for st, eased in SWEEPS:          # a soft whoosh follows the fast stretch of each sweep
        place(x, whoosh(-34, 1.0 if eased else 0.5, 5), st + (0.8 if eased else 1.0))
    place(x, whoosh(), RULE_T - 0.2)
    encode(frame, SECS, finish(x, SECS), out, "w2-speedramp")


# ===================================================== W2 POST 7: correct/grade
def grade_scene(w=200, h=260):
    yy, xx = np.mgrid[0:h, 0:w]
    u, v = xx / (w - 1), yy / (h - 1)
    rgb = np.empty((h, w, 3))
    rgb[:] = (0.84 - 0.12 * np.clip(v / 0.62, 0, 1))[..., None]          # white wall
    floor = v >= 0.62
    rgb[floor] = (0.11 - 0.10 * (v[floor] - 0.62) / 0.38)[:, None]        # deep shadows
    win = (u > 0.08) & (u < 0.42) & (v > 0.07) & (v < 0.36)
    rgb[win] = 0.985                                                      # bright window
    rgb[win & (np.abs(u - 0.25) < 0.012)] = 0.70
    card = (u > 0.56) & (u < 0.88) & (v > 0.30) & (v < 0.48)
    rgb[card] = 0.45                                                      # grey card
    skin = ((u - 0.36) / 0.15) ** 2 + ((v - 0.78) / 0.11) ** 2 < 1
    rgb[skin] = (0.70, 0.52, 0.42)                                        # skin tone patch
    rgb += np.random.default_rng(4).normal(0, 0.008, rgb.shape)
    # keep the scene in 0..1 so the black / white points map exactly onto it
    rgb = np.clip(rgb, 0.0, 1.0)
    return rgb, {"card": card, "win": win, "skin": skin}


def render_grade(out, post, data):
    hook, l_bef, l_s1, l_s2, l_s3, rule = post["on_screen_text"]
    B, C = data["before"], data["after_correct"]
    HOOK_END, labels, RULE_T, SECS = build_schedule(hook, [
        ("BEFORE", "BEFORE: A LOOK ON A BAD BASE", l_bef, 0.0),
        ("FIX", "STEP 1: CORRECT", l_s1, 0.3),
        ("FIX", "STEP 2: BALANCE", l_s2, 0.3),
        ("AFTER", "AFTER: STEP 3, GRADE", l_s3, 0.3)], rule)
    (b0, b1), (c0, c1), (w0, w1), (g0, g1) = [stage_t(labels, i) for i in range(4)]
    scene, masks = grade_scene()
    sh, sw = scene.shape[:2]
    L = scene.mean(axis=2)
    gain_b, gain_c = np.array(B["rgb_gain"], float), np.array(C["rgb_gain"], float)

    def params(t):
        k1 = ease((t - c0 - 0.8) / 1.6)        # levels
        k2 = ease((t - w0 - 0.8) / 1.6)        # balance
        k3 = ease((t - g0 - 0.8) / 1.6)        # grade back on
        bp = B["black_point"] + (C["black_point"] - B["black_point"]) * k1
        wp = B["white_point"] + (C["white_point"] - B["white_point"]) * k1
        gain = gain_b + (gain_c - gain_b) * k2
        look = (1 - k1) if t < g0 else k3      # the look sat on the bad base; off while correcting
        return bp, wp, gain, look, k1, k2, k3

    def render(bp, wp, gain, look):
        pct = (bp + (wp - bp) * scene) * gain
        # look: warmer highlights (+R/-B small), slightly cooler shadows (+B small)
        hi, lo = L ** 2, (1 - L) ** 2
        pct[..., 0] += look * 4.0 * hi
        pct[..., 2] += look * (-3.0 * hi + 4.0 * lo)
        return np.clip(pct, 0, 100)

    PX0, PY0 = 90, 604                 # test frame, displayed 2x (400 x 520)
    WX0, WX1, WY0, WY1 = 520, 990, 604, 834
    QX0, QX1, QY0, QY1 = 520, 990, 912, 1102

    def scope_img(vals, cols, h_px, w_px, tint):
        """vals: (h, w) percentages 0-100 -> waveform raster from the real pixels."""
        bins = np.clip(np.round(vals).astype(int), 0, 100)
        idx = (100 - bins) * cols + np.arange(cols)[None, :]
        cnt = np.bincount(idx.ravel(), minlength=101 * cols).reshape(101, cols)
        inten = np.clip(cnt / 5.0, 0, 1) ** 0.55
        a = (inten[..., None] * np.array(tint, float)[None, None, :]).astype(np.uint8)
        return Image.fromarray(a).resize((w_px, h_px), Image.BILINEAR)

    fj22 = font("jb-Medium", 22)
    fj24 = font("jb-Regular", 24)

    def scope_frame(d, x0, y0, x1, y1):
        d.rounded_rectangle([x0, y0, x1, y1], 12, fill=hexc("#0A0C12"), outline=BORDER, width=2)

    def lvl_y(v, y0, y1):
        return y1 - 10 - v / 100 * (y1 - y0 - 20)

    def frame(t):
        img = make_bg()
        d = ImageDraw.Draw(img)
        draw_header(d, t, hook, HOOK_END, labels)
        bp, wp, gain, look, k1, k2, k3 = params(t)
        pct = render(bp, wp, gain, look)
        # luma clipping is judged on the signal before the 8-bit clip: a pixel whose
        # luma would fall outside 0..100 is lost.  Single-channel overflow (the blue
        # gain pushing B past 100) is reported separately on the parade.
        raw = (bp + (wp - bp) * scene) * gain
        Yraw = 0.2126 * raw[..., 0] + 0.7152 * raw[..., 1] + 0.0722 * raw[..., 2]
        disp = (pct / 100 * 255).round().astype(np.uint8)
        # what the scopes read is the rendered 8-bit frame itself
        dv = disp.astype(float) / 255 * 100
        Y = 0.2126 * dv[..., 0] + 0.7152 * dv[..., 1] + 0.0722 * dv[..., 2]
        # ---- test frame
        text(d, (PX0, 584), "test frame", fj24, MUTED, "lm")
        img.paste(Image.fromarray(disp).resize((sw * 2, sh * 2), Image.NEAREST), (PX0, PY0))
        d.rectangle([PX0 - 2, PY0 - 2, PX0 + sw * 2 + 1, PY0 + sh * 2 + 1], outline=BORDER, width=2)
        for s, (fx, fy) in (("window", (0.25, 0.40)), ("white wall", (0.72, 0.16)),
                            ("grey card", (0.72, 0.53)), ("skin", (0.36, 0.62)),
                            ("shadows", (0.78, 0.86))):
            cx, cy = PX0 + fx * sw * 2, PY0 + fy * sh * 2
            tw = d.textlength(s, font=fj22)
            d.rounded_rectangle([cx - tw / 2 - 8, cy - 15, cx + tw / 2 + 8, cy + 15], 8,
                                fill=hexc("#11131B"))
            text(d, (cx, cy), s, fj22, TXT, "mm")
        a_card = env_in_out(t, w0 + 0.3, w1, 0.3, 0.3)
        if a_card > 0:
            ys_, xs_ = np.where(masks["card"])
            d.rectangle([PX0 + xs_.min() * 2 - 5, PY0 + ys_.min() * 2 - 5,
                         PX0 + xs_.max() * 2 + 7, PY0 + ys_.max() * 2 + 7],
                        outline=fade(AMBER, a_card), width=4)
        # ---- luma waveform
        text(d, (WX0, 584), "luma waveform", fj24, MUTED, "lm")
        text(d, (956, 584), "0–100", fj24, MUTED, "rm")
        scope_frame(d, WX0, WY0, WX1, WY1)
        WP0 = WX0 + 58                      # plot area; the 0/50/100 scale sits in the gutter
        for v in (0, 50, 100):
            d.line([(WP0, lvl_y(v, WY0, WY1)), (WX1 - 4, lvl_y(v, WY0, WY1))],
                   fill=hexc("#232838"), width=1)
        wimg = scope_img(Y, sw, WY1 - WY0 - 20 + 1, WX1 - WP0 - 12, (210, 255, 220))
        img.paste(wimg, (WP0 + 4, WY0 + 10), Image.fromarray(np.asarray(wimg.convert("L"))))
        for v in (0, 50, 100):
            text(d, (WX0 + 48, lvl_y(v, WY0, WY1)), str(v), font("jb-Regular", 20), MUTED, "rm")
        clip_frac = float(np.mean((Yraw <= 0) | (Yraw >= 100)))
        b_clip = float(np.mean((raw[..., 2] <= 0) | (raw[..., 2] >= 100)))
        lo, hi = float(Y.min()), float(Y.max())
        bad = clip_frac > 0.005
        if bad and t >= b0 + 0.6:
            for v in (0, 100):
                d.line([(WP0, lvl_y(v, WY0, WY1)), (WX1 - 4, lvl_y(v, WY0, WY1))], fill=RED, width=3)
        text(d, (WX0, 862), f"luma {lo:.0f}–{hi:.0f}", fj24, TXT, "lm")
        text(d, (956, 862), f"clipped {max(clip_frac * 100, 1):.0f}%" if bad else "not clipped",
             font("jb-Bold", 24), RED if bad else GREEN, "rm")
        # ---- RGB parade
        text(d, (QX0, 892), "RGB parade", fj24, MUTED, "lm")
        if b_clip > 0.005 and t >= b0 + 0.6:
            text(d, (956, 892), "B clips" if bad else "B over 100: step 2",
                 font("jb-Bold", 24), RED if bad else AMBER, "rm")
        scope_frame(d, QX0, QY0, QX1, QY1)
        sub_w = (QX1 - QX0 - 24 - 16) // 3
        tints = ((255, 110, 110), (110, 255, 140), (120, 160, 255))
        card = masks["card"]
        cvals = [float(dv[..., c][card].mean()) for c in range(3)]
        for c in range(3):
            sx = QX0 + 12 + c * (sub_w + 8)
            for v in (0, 50, 100):
                d.line([(sx, lvl_y(v, QY0, QY1)), (sx + sub_w, lvl_y(v, QY0, QY1))],
                       fill=hexc("#232838"), width=1)
            pim = scope_img(dv[..., c], sw, QY1 - QY0 - 20 + 1, sub_w, tints[c])
            img.paste(pim, (sx, QY0 + 10), Image.fromarray(np.asarray(pim.convert("L"))))
            if a_card > 0:
                cu = np.where(card.any(axis=0))[0]
                yy = lvl_y(cvals[c], QY0, QY1)
                d.line([(sx + cu.min() / sw * sub_w, yy), (sx + cu.max() / sw * sub_w, yy)],
                       fill=fade(AMBER, a_card, under=hexc("#0A0C12")), width=4)
        if a_card > 0:
            dashed(d, (QX0 + 8, lvl_y(cvals[1], QY0, QY1)), (QX1 - 8, lvl_y(cvals[1], QY0, QY1)),
                   fade(AMBER, a_card * 0.7, under=hexc("#0A0C12")), 2)
        if t >= b0 + 0.6 and k2 < 0.5:
            sx = QX0 + 12 + 2 * (sub_w + 8)
            d.rounded_rectangle([sx - 3, QY0 + 4, sx + sub_w + 3, QY1 - 4], 8,
                                outline=fade(RED, 1 - 2 * k2), width=3)
        # grey card readout, read from the rendered frame
        text(d, (QX0, 1128), "grey card", fj24, MUTED, "lm")
        fb = font("jb-Bold", 24)
        x = QX0 + 150
        for c, nm in enumerate("RGB"):
            s = f"{nm} {cvals[c]:.0f}"
            text(d, (x, 1128), s, fb, mix(TXT, tints[c], 0.6), "lm")
            x += d.textlength(s, font=fb) + 22
        # ---- status
        if b0 <= t < b1:
            status(d, 1170, False, "crushed, clipped and blue", ease((t - b0 - 1.0) / 0.3))
        elif c0 <= t < c1:
            status(d, 1170, True, f"black point {C['black_point']}, white point {C['white_point']}",
                   ease((t - c0 - 2.6) / 0.3))
        elif w0 <= t < w1:
            status(d, 1170, True, "grey card R = G = B: no cast", ease((t - w0 - 2.6) / 0.3))
        elif g0 <= t < g1:
            status(d, 1170, True, "now the look sits on a clean base", ease((t - g0 - 2.6) / 0.3))
        if t >= RULE_T:
            _boxes.clear()
            img = rule_card(img, t, RULE_T, rule)
        return img

    x = pad(SECS, 31)
    for tp in (HOOK_END, c0, w0, g0):
        place(x, pop(-27), tp)
    for tp in (c0 + 2.6, w0 + 2.6, g0 + 2.6):
        place(x, pop(-31), tp)
    place(x, whoosh(), RULE_T - 0.2)
    encode(frame, SECS, finish(x, SECS), out, "w2-grade")


# ======================================================== W2 POST 11: ducking
def synth_voice(secs, spans, seed=5, rms_db=-21.0):
    """Speech-like syllables: a glottal harmonic series shaped by vowel formants.
    No recorded speech; purely synthetic tone bursts."""
    n = int(secs * SR)
    x = np.zeros(n)
    rng = np.random.default_rng(seed)
    vowels = [(730, 1090, 2440), (530, 1840, 2480), (270, 2290, 3010),
              (570, 840, 2410), (440, 1020, 2240), (660, 1720, 2410)]
    for a, b in spans:
        s = a
        while s < b - 0.08:
            dur = min(rng.uniform(0.13, 0.27), b - s)
            m = int(dur * SR)
            tt = np.arange(m) / SR
            f0 = rng.uniform(125, 165) * (1 + 0.08 * (tt / dur - 0.5) * rng.choice([-1, 1]))
            ph = 2 * np.pi * np.cumsum(f0) / SR
            F = vowels[rng.integers(len(vowels))]
            syl = np.zeros(m)
            for k in range(1, 28):
                fk = k * f0.mean()
                if fk > 4000:
                    break
                g = sum(1.0 / (1 + ((fk - Fi) / (60 + 0.06 * Fi)) ** 2) for Fi in F) / k ** 0.3
                syl += g * np.sin(k * ph + rng.uniform(0, 6.28))
            env = np.sin(np.pi * np.clip(tt / dur, 0, 1)) ** 1.2
            i = int(s * SR)
            x[i:i + m] += syl * env
            s += dur + (rng.uniform(0.18, 0.3) if rng.random() < 0.18 else rng.uniform(0.03, 0.07))
    on = np.zeros(n, bool)
    for a, b in spans:
        on[int(a * SR):int(b * SR)] = True
    return x / np.sqrt(np.mean(x[on] ** 2)) * 10 ** (rms_db / 20)


def synth_music(secs, seed=9, rms_db=-21.0):
    """Original pad + plucked arpeggio on the same two chords as pad()."""
    n = int(secs * SR)
    tt = np.arange(n) / SR
    x = pad(secs, seed, -26.0) * 1.0
    arps = [(440.0, 523.25, 659.25, 523.25), (349.23, 440.0, 523.25, 440.0)]
    k = 0
    t0 = 0.0
    while t0 < secs:
        ch = arps[int(t0 // 2.0) % 2]
        hz = ch[k % 4]
        i = int(t0 * SR)
        m = min(n - i, int(0.45 * SR))
        u = tt[:m]
        x[i:i + m] += (np.sin(2 * np.pi * hz * u) + 0.3 * np.sin(4 * np.pi * hz * u)) * \
            np.exp(-u / 0.16) * 0.09
        k += 1
        t0 += 0.25
    return x / np.sqrt(np.mean(x ** 2)) * 10 ** (rms_db / 20)


def render_duck(out, post, data):
    hook, l_bef, l_fix, l_fade, l_after, rule = post["on_screen_text"]
    tl = data["timeline"]
    spans = [tuple(s) for s in tl["A1_voice"]]
    TMAX = float(tl["A2_music"][1])
    DUCK = float(data["shown_duck_db"])
    FD, FU = float(data["fade_down_s"]), float(data["fade_up_s"])
    rng_db = data["duck_db"]
    HOOK_END, labels, RULE_T, SECS = build_schedule(hook, [
        ("BEFORE", "BEFORE: MUSIC AT ONE LEVEL", l_bef, 0.0),
        ("FIX", "FIX 1: DUCK THE MUSIC", l_fix, 0.0),
        ("FIX", "FIX 2: FADE AROUND THE WORDS", l_fade, 0.0),
        ("AFTER", "AFTER: VOICE ON TOP", l_after, 0.0)], rule,
        min_secs=(4.35, 3.25, 3.25, 4.95))      # BEFORE / AFTER hold one full demo play
    (b0, b1), (f0, f1), (d0, d1), (a0, a1) = [stage_t(labels, i) for i in range(4)]
    EX0 = spans[0][0] - FD - 0.15                 # excerpt played: around the first line
    EX1 = spans[0][1] + FU + 0.2
    PLAYS = [(b0 + 0.15, False), (a0 + 0.15, True)]
    PLAY_LEN = EX1 - EX0

    voice = synth_voice(TMAX, spans)
    music = synth_music(TMAX)

    def state(t):
        k1 = ease((t - f0 - 0.5) / 1.0)            # depth 0 -> DUCK
        k2 = ease((t - d0 - 0.5) / 1.0)            # ramps 0.02 s -> FD / FU
        return k1, k2

    def keyframes(k1, k2):
        pts = [(0.0, 0.0)]
        dn, up = 0.02 + (FD - 0.02) * k2, 0.02 + (FU - 0.02) * k2
        for a, b in spans:
            pts += [(a - dn, 0.0), (a, DUCK * k1), (b, DUCK * k1), (b + up, 0.0)]
        pts.append((TMAX, 0.0))
        return pts

    def gain_db(s, kf):
        xs, ys = zip(*kf)
        return np.interp(s, xs, ys)

    def peaks(sig, s0, s1, ncol):
        edges = np.linspace(s0, s1, ncol + 1)
        idx = (edges * SR).astype(int)
        return np.array([np.max(np.abs(sig[idx[i]:max(idx[i + 1], idx[i] + 1)]))
                         for i in range(ncol)]), (edges[:-1] + edges[1:]) / 2

    X0, X1 = 170, 940

    def X(s):
        return X0 + s / TMAX * (X1 - X0)
    NCOL = (X1 - X0) // 4
    vpk, cs = peaks(voice, 0, TMAX, NCOL)
    mpk, _ = peaks(music, 0, TMAX, NCOL)
    ZX0, ZX1, ZY0, ZY1 = 90, 990, 866, 1130
    zx0, zx1 = ZX0 + 30, ZX1 - 30

    def ZX(s):
        return zx0 + (s - EX0) / (EX1 - EX0) * (zx1 - zx0)
    ZCOL = (zx1 - zx0) // 4
    ZPB = ZY1 - 64                 # plot bottom; below it a label row the playhead never enters
    ZLR = ZY1 - 34                 # label row centre
    zvp, zcs = peaks(voice, EX0, EX1, ZCOL)
    zmp, _ = peaks(music, EX0, EX1, ZCOL)
    LANE_V, LANE_M = (640, 710), (730, 800)
    YEL = hexc("#FFE45C")
    PK = max(vpk.max(), mpk.max())

    def lane_db_y(db):
        y0, y1 = LANE_M
        return y0 + 9 + (-db / 15.0) * (y1 - y0 - 18)

    def zoom_db_y(db):
        return ZY0 + 78 + (-db / 15.0) * (ZPB - ZY0 - 92)

    def play_pos(t):
        for st, fx in PLAYS:
            if st <= t <= st + PLAY_LEN:
                return EX0 + (t - st), fx
        return None, None

    fj24 = font("jb-Regular", 24)
    fl = font("SemiBold", 26)

    def frame(t):
        img = make_bg()
        d = ImageDraw.Draw(img)
        draw_header(d, t, hook, HOOK_END, labels)
        k1, k2 = state(t)
        kf = keyframes(k1, k2)
        g = 10 ** (gain_db(cs, kf) / 20)
        # ruler
        for s in range(0, int(TMAX) + 1):
            d.line([(X(s), 614), (X(s), 626 if s % 2 == 0 else 620)], fill=BORDER, width=2)
            if s % 2 == 0:
                text(d, (X(s), 592), str(s), fj24, MUTED, "mm")
        text(d, (90, 592), "sec", fj24, MUTED, "lm")
        for nm, (y0, y1) in (("A1", LANE_V), ("A2", LANE_M)):
            d.rounded_rectangle([X0 - 6, y0 - 4, X1 + 6, y1 + 4], 12, fill=hexc("#151823"))
            text(d, (90, (y0 + y1) / 2), nm, font("jb-Regular", 28), MUTED, "lm")
        # voice clips (A1) and music clip (A2) with waveforms from the real signals
        for a, b in spans:
            d.rounded_rectangle([X(a) + 1, LANE_V[0], X(b) - 1, LANE_V[1]], 10, fill=AA)
        d.rounded_rectangle([X(0) + 2, LANE_M[0], X(TMAX) - 2, LANE_M[1]], 10, fill=AB)
        for i, s in enumerate(cs):
            x = X0 + 2 + i * 4
            if any(a + 0.04 < s < b - 0.04 for a, b in spans) and not (
                    spans[0][0] <= s < spans[0][0] + 1.4):
                h_ = vpk[i] / PK * 30
                mv = (LANE_V[0] + LANE_V[1]) / 2
                d.line([(x, mv - h_), (x, mv + h_)], fill=mix(AA, DARK, 0.5), width=2)
            if 1.4 < s < TMAX - 0.05:
                h_ = mpk[i] * g[i] / PK * 30
                mm_ = (LANE_M[0] + LANE_M[1]) / 2
                d.line([(x, mm_ - h_), (x, mm_ + h_)], fill=mix(AB, DARK, 0.5), width=2)
        text(d, (X(spans[0][0]) + 12, (LANE_V[0] + LANE_V[1]) / 2), "voice", fl, DARK, "lm")
        text(d, (X(0) + 14, (LANE_M[0] + LANE_M[1]) / 2), "music", fl, DARK, "lm")
        # BEFORE: words covered
        ab = env_in_out(t, b0 + 0.8, f0 + 0.5, 0.3, 0.3)
        if ab > 0:
            for a, b in spans:
                d.rectangle([X(a), LANE_M[0] - 2, X(b), LANE_M[1] + 2], outline=fade(RED, ab), width=3)
        # volume line (rubber band) on A2
        line = [(X(s_), lane_db_y(float(gain_db(s_, kf)))) for s_ in np.linspace(0, TMAX, 400)]
        d.line(line, fill=DARK, width=7)
        d.line(line, fill=YEL, width=3)
        if k1 > 0:
            for s_, db in kf[1:-1]:
                diamond(d, X(s_), lane_db_y(db), 7, YEL)
        # ---- zoom panel
        d.rounded_rectangle([ZX0, ZY0, ZX1, ZY1], 22, fill=PANEL, outline=BORDER, width=2)
        text(d, (ZX0 + 24, ZY0 + 30), f"zoom: {EX0:.1f}–{EX1:.1f} s", font("jb-Medium", 24), MUTED, "lm")
        zg = 10 ** (gain_db(zcs, kf) / 20)
        zmid = (ZY0 + 60 + ZPB) / 2
        a_, b_ = spans[0]
        d.rectangle([ZX(a_), ZY0 + 56, ZX(b_), ZPB], fill=mix(PANEL, AA, 0.10))
        d.line([(ZX0 + 20, ZPB + 3), (ZX1 - 20, ZPB + 3)], fill=BORDER, width=1)
        for i, s in enumerate(zcs):
            x = zx0 + 2 + i * 4
            hm = zmp[i] * zg[i] / PK * 64
            d.line([(x, zmid - hm), (x, zmid + hm)], fill=mix(AB, PANEL, 0.35), width=2)
            if a_ + 0.01 < s < b_ - 0.01:
                hv = zvp[i] / PK * 64
                d.line([(x, zmid - hv), (x, zmid + hv)], fill=mix(AA, PANEL, 0.15), width=2)
        zl = [(ZX(s_), zoom_db_y(float(gain_db(s_, kf)))) for s_ in np.linspace(EX0, EX1, 300)]
        d.line(zl, fill=DARK, width=8)
        d.line(zl, fill=YEL, width=4)
        if k1 > 0:
            for s_, db in kf:
                if EX0 <= s_ <= EX1:
                    diamond(d, ZX(s_), zoom_db_y(db), 9, YEL)
        fz = font("jb-Bold", 24)
        text(d, (ZX(EX0) + 6, zoom_db_y(0) - 20), "0 dB", fz, YEL, "lm")
        a_lbl = ease((t - f0 - 1.5) / 0.3) if t >= f0 else 0.0
        if a_lbl > 0:
            # depth label in the label row under the plot, tied to the line by a leader
            cx = (ZX(a_) + ZX(b_)) / 2
            dashed(d, (cx, zoom_db_y(DUCK * k1) + 8), (cx, ZLR - 18), fade(YEL, a_lbl * 0.8, PANEL), 2, 6, 6)
            text(d, (cx, ZLR), f"{DUCK:.0f} dB (range {rng_db[0]} to {rng_db[1]})", fz,
                 fade(YEL, a_lbl, PANEL), "mm")
        a_dim = ease((t - d0 - 1.5) / 0.3) if t >= d0 else 0.0
        if a_dim > 0:
            c = fade(TXT, a_dim, PANEL)
            yv = ZY0 + 62
            for xa, xb, lb in ((ZX(a_ - FD), ZX(a_), f"{FD:g} s"), (ZX(b_), ZX(b_ + FU), f"{FU:g} s")):
                d.line([(xa, ZLR - 12), (xb, ZLR - 12)], fill=c, width=2)
                for xx in (xa, xb):
                    d.line([(xx, ZLR - 19), (xx, ZLR - 5)], fill=c, width=2)
                text(d, ((xa + xb) / 2, ZLR + 14), lb, fz, c, "mm")
            text(d, (ZX(a_) + 8, yv + 10), "first word", font("jb-Regular", 22), fade(AA, a_dim, PANEL), "lm")
            text(d, (ZX(b_) - 8, yv + 10), "last word", font("jb-Regular", 22), fade(AA, a_dim, PANEL), "rm")
        # ---- playheads
        s_ph, fx = play_pos(t)
        if s_ph is not None:
            playhead(d, X(s_ph), LANE_V[0] - 8, LANE_M[1] + 8)
            playhead(d, ZX(s_ph), ZY0 + 104, ZPB)     # below the title / first-last-word row
        # ---- status
        if b0 <= t < b1:
            status(d, 1170, False, "you hear: words buried in the music",
                   ease((t - b0 - 1.0) / 0.3))
        elif f0 <= t < f1:
            status(d, 1170, True, f"music {DUCK:.0f} dB under the voice", a_lbl)
        elif d0 <= t < d1:
            status(d, 1170, True, f"down {FD:g} s early, up {FU:g} s late", a_dim)
        elif a0 <= t < a1:
            status(d, 1170, True, "you hear: the voice on top", ease((t - a0 - 0.9) / 0.3))
        if t >= RULE_T:
            _boxes.clear()
            img = rule_card(img, t, RULE_T, rule)
        return img

    # ---- audio: the excerpt under the playhead is the exact timeline audio
    n = int(SECS * SR)
    bed = pad(SECS, 13) * duck_curve(n, [(st - 0.15, st + PLAY_LEN + 0.15) for st, _ in PLAYS], -20)
    x = bed
    i0, i1 = int(EX0 * SR), int(EX0 * SR) + int(PLAY_LEN * SR)
    st_ = np.arange(i0, i1) / SR
    k_full = keyframes(1.0, 1.0)
    for st, fx in PLAYS:
        mg = 10 ** (gain_db(st_, k_full) / 20) if fx else 1.0
        clip = voice[i0:i1] + music[i0:i1] * mg
        m = int(0.03 * SR)
        clip[:m] *= np.linspace(0, 1, m)
        clip[-m:] *= np.linspace(1, 0, m)
        place(x, clip, st)
    for tp in (f0, d0):                 # no pops on top of the two demo plays
        place(x, pop(-27), tp)
    place(x, whoosh(), RULE_T - 0.2)
    encode(frame, SECS, finish(x, SECS), out, "w2-duck")


# ------------------------------------------------------------------ driver
CAPTION_OVERRIDES = {   # week-1 (plan_v2.json) only
    7: ("The 180-degree shutter rule, plus the reason your clips flicker under tube lights "
        "in India (50 Hz mains, so many lamps pulse 100 times a second). Not every light "
        "flickers, but cheap tube lights and LEDs often do.\n\nwhat fps do you shoot at most?"
        "\n\n#videoediting #filmmakingtips #cinematography"),
}
IS_V2 = os.path.basename(PLAN) == "plan_v2.json"


def manifest(n, caption):
    nn = f"{n:02d}"
    rel = os.path.relpath(os.path.join(OUT, f"{nn}.mp4"), REPO)
    with open(os.path.join(OUT, f"{nn}.json"), "w") as f:
        json.dump({"page": "4kedits", "n": n, "type": "reel", "file": rel,
                   "caption": caption}, f, ensure_ascii=False, indent=2)
        f.write("\n")


# Week-2 on-screen lines condensed to ~10-12 words so each tip reel stays within
# the plan's 18-24 s (labels hold 0.3 s/word).  Keyed by the exact plan text, so a
# plan that already carries short lines (or any other week) is used unchanged.
SHORT_LINES = {
    "before: speed jumps from 100% to 400% in one frame. the speed graph is a cliff":
        "before: the speed jumps 100% to 400% in one frame",
    "fix: drag the keyframes apart and ease them, so the speed curves up over ~8–12 frames":
        "fix: pull the keyframes apart, ease the ramp over 8–12 frames",
    "put the fast part on the action (the swing, the turn, the jump), not on the still bits":
        "put the fast part on the action, not on the still bits",
    "going slow too? shoot at 60 fps so 50% on a 30 fps timeline stays smooth":
        "going slow? shoot 60 fps for a smooth 50% on 30 fps",
    "before: a look on top of a bad base. the waveform is crushed at the bottom and the blue channel sits high":
        "before: a look on a bad base. blacks crushed, blue sits high",
    "step 1, correct: lift the blacks just above 0 and keep the highlights below 100. nothing clipped":
        "step 1: lift blacks above 0, highlights below 100. luma not clipped",
    "step 2, balance: line up the RGB parade on something white or grey. the colour cast is gone":
        "step 2: line up R, G and B on the grey card",
    "step 3, grade: now add the look, warmer highlights, slightly cooler shadows, by eye":
        "step 3: now add the look by eye. warm highs, cool shadows",
    "can't hear the voice over your music? turn your sound on.":
        "can't hear the voice over your music? sound on.",
    "before: the music sits at the same level all the way through and covers the words":
        "before: the music stays at one level and covers the words",
    "fade it down ~0.3 s before the first word and back up ~0.5 s after the last":
        "fade down ~0.3 s before the words, up ~0.5 s after",
}


def pick_renderer(post):
    """Choose the drawing function from the post's data keys (plan-agnostic)."""
    if not IS_V2:
        post = dict(post, on_screen_text=[SHORT_LINES.get(s, s) for s in post["on_screen_text"]])
    data = json.loads(post["data"]) if isinstance(post["data"], str) else post["data"]
    if "j_cut" in data:
        return lambda out: render_jl(out)
    if "mains_hz_india" in data:
        return lambda out: render_shutter(out)
    if "crossfade_frames" in data:
        return lambda out: render_click(out)
    if "keyframes" in data.get("before", {}):
        return lambda out: render_speedramp(out, post, data)
    if "after_correct" in data:
        return lambda out: render_grade(out, post, data)
    if "duck_db" in data:
        return lambda out: render_duck(out, post, data)
    raise SystemExit(f"no renderer for tip post: {post['title']}")


def main(which):
    os.makedirs(OUT, exist_ok=True)
    posts = json.load(open(PLAN))["pages"][1]["posts"]
    if not which:
        which = [i + 1 for i, p in enumerate(posts) if p["format"] == "ANIMATED TIP REEL"]
    for n in which:
        post = posts[n - 1]
        pick_renderer(post)(os.path.join(OUT, f"{n:02d}.mp4"))
        cap = CAPTION_OVERRIDES.get(n) if IS_V2 else None
        manifest(n, cap or post["caption"])
        print("done", n, flush=True)


if __name__ == "__main__":
    main([int(a) for a in sys.argv[1:]])
