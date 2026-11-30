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


STAGE_COL = {"BEFORE": RED, "FIX": AMBER, "AFTER": GREEN}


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


def pick_renderer(post):
    """Choose the drawing function from the post's data keys (plan-agnostic)."""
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
