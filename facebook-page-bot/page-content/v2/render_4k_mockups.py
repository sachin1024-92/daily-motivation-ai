"""4KEdits: UI-MOCKUP POV Reels (posts 3 and 9), CHEAT-SHEET (post 5, single PNG)
and TEXT QUESTION POST (post 13, no file).  plan_v2.json pages[1].

    PLAN_FILE=plan_v3.json python3 render_4k_mockups.py   # week 2 -> v3/4kedits
    PLAN_FILE=/abs/plan_v3.json OUT_DIR=/abs/page-content/v3 python3 render_4k_mockups.py
    (OUT_DIR defaults to page-content/<plan version>, i.e. v2/ for plan_v2.json)

With a week-2+ plan the headline, panel path, right-column label, end text,
background accent, track counts/kinds, word-clip labels and the cheat-sheet
shortcuts/title/footer are read from each post's data; with plan_v2.json the
week-1 output is unchanged.

    python3 render_4k_mockups.py          # all four posts
    python3 render_4k_mockups.py 3 9      # only some posts

Everything is drawn from shapes in code (generic mockups, no real app UI,
colours or logos) and all audio is synthesised with numpy (lo-fi pad,
key-clicks, pop). Nothing third-party is used.
"""
from __future__ import annotations

import json
import math
import os
import random
import subprocess
import sys
import tempfile
import wave

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
PC = os.path.dirname(HERE)
REPO = os.path.abspath(os.path.join(PC, "..", ".."))
PLAN_FILE = os.environ.get("PLAN_FILE", "plan_v2.json")
PLAN_VER = os.path.splitext(os.path.basename(PLAN_FILE))[0].replace("plan_", "")
WEEK1 = PLAN_VER == "v2"
PLAN = PLAN_FILE if os.path.isabs(PLAN_FILE) else os.path.join(PC, os.path.basename(PLAN_FILE))
OUT_DIR = os.environ.get("OUT_DIR") or os.path.join(PC, PLAN_VER)   # default: plan_v2 -> v2/
OUT = os.path.join(OUT_DIR, "4kedits")
W, H, FPS, SR = 1080, 1920, 30, 48000
SAFE_X0, SAFE_X1, SAFE_Y0, SAFE_Y1 = 72, 960, 270, 1250

IF = "/usr/share/fonts/opentype/inter/Inter-{}.otf"
JB = "/usr/share/fonts/truetype/jetbrains-mono/JetBrainsMono-{}.ttf"
_fc: dict = {}


def font(kind: str, size: int) -> ImageFont.FreeTypeFont:
    key = (kind, size)
    if key not in _fc:
        path = JB.format(kind[3:]) if kind.startswith("jb-") else IF.format(kind)
        _fc[key] = ImageFont.truetype(path, size)
    return _fc[key]


def hexc(h: str) -> tuple:
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


TXT = hexc("#F4F4F6")
ACC = hexc("#FFB547")
RED = hexc("#FF5C5C")
MUTED = hexc("#8D93A6")
PANEL = hexc("#1C1F2A")
BORDER = hexc("#2E3345")
DOT = hexc("#5A5F70")
VID, AUD, TIT = hexc("#6C8CFF"), hexc("#3FCF8E"), hexc("#FFB547")
ADJ = hexc("#9A8CC8")

# safe-zone bookkeeping: every text draw is recorded and checked
_text_boxes: list = []


def text(d: ImageDraw.ImageDraw, xy, s, f, fill, anchor="la"):
    d.text(xy, s, font=f, fill=fill, anchor=anchor)
    _text_boxes.append((d.textbbox(xy, s, font=f, anchor=anchor), s))


def check_safe(tag: str):
    bad = [(b, s) for b, s in _text_boxes
           if b[0] < SAFE_X0 or b[2] > SAFE_X1 or b[1] < SAFE_Y0 or b[3] > SAFE_Y1]
    _text_boxes.clear()
    if bad:
        raise SystemExit(f"{tag}: text outside safe zone: {bad[:3]}")


# ---------------------------------------------------------------- background
def night_bg(accent: str, seed: int) -> Image.Image:
    top, bot = np.array(hexc("#0B0D14"), float), np.array(hexc("#161A2B"), float)
    t = np.linspace(0, 1, H)[:, None, None]
    img = top + (bot - top) * t * np.ones((1, W, 1))
    # soft accent glow
    yy, xx = np.mgrid[0:H, 0:W]
    rnd = random.Random(seed)
    cx, cy = rnd.randint(250, 830), rnd.randint(600, 1200)
    g = np.exp(-(((xx - cx) ** 2 + (yy - cy) ** 2) / (2 * 420.0 ** 2)))[..., None]
    img = img * (1 - 0.55 * g) + np.array(hexc(accent), float) * 0.55 * g
    # vignette 35% black at corners
    r = np.sqrt(((xx - W / 2) / (W / 2)) ** 2 + ((yy - H / 2) / (H / 2)) ** 2) / math.sqrt(2)
    img *= (1 - 0.35 * np.clip(r, 0, 1) ** 2)[..., None]
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))


def grain_frames(n=6, seed=1):
    rng = np.random.default_rng(seed)
    return [rng.normal(0, 6, (H, W, 1)).astype(np.float32) * 0.10 * 2.5 for _ in range(n)]


def add_grain(img: Image.Image, g) -> Image.Image:
    a = np.asarray(img, np.float32) + g
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


# --------------------------------------------------------------------- audio
def lowpass(x, fc):
    a = math.exp(-2 * math.pi * fc / SR)
    y = np.empty_like(x)
    acc = 0.0
    b = 1 - a
    for i in range(len(x)):  # one-pole
        acc = b * x[i] + a * acc
        y[i] = acc
    return y


def pad(secs: float, seed: int) -> np.ndarray:
    n = int(secs * SR)
    t = np.arange(n) / SR
    chords = [(220, 261.63, 329.63, 392.0), (174.61, 220, 261.63, 329.63)]
    x = np.zeros(n)
    for ci, ch in enumerate(chords):
        on = ((t // 2.0) % 2 == ci).astype(float)
        # 40 ms smoothing of chord switches
        k = int(0.04 * SR)
        on = np.convolve(on, np.ones(k) / k, mode="same")
        for hz in ch:
            ph = 2 * np.pi * hz * t
            tri = 2 / np.pi * np.arcsin(np.sin(ph))
            x += on * (np.sin(ph) + 0.25 * tri)
    x *= 1 - 0.15 * (0.5 + 0.5 * np.sin(2 * np.pi * 0.3 * t))
    x = lowpass(x, 1000.0)
    # pad level: RMS about -25 dBFS (plan says peak -20; raised slightly so the
    # mixed mean lands in the -28..-22 dB window), hard-capped at -14 dBFS peak
    x = x / np.sqrt(np.mean(x ** 2)) * 10 ** (-25 / 20)
    x = np.clip(x, -10 ** (-14 / 20), 10 ** (-14 / 20))
    rng = np.random.default_rng(seed)
    crack = np.zeros(n)
    idx = rng.choice(n, size=int(secs * 6), replace=False)
    crack[idx] = rng.uniform(-1, 1, len(idx)) * 10 ** (-40 / 20)
    x += crack
    fi, fo = int(0.3 * SR), int(0.4 * SR)
    x[:fi] *= np.linspace(0, 1, fi)
    x[-fo:] *= np.linspace(1, 0, fo)
    return x


def bandnoise(ms, lo, hi, seed):
    n = int(ms / 1000 * SR)
    rng = np.random.default_rng(seed)
    spec = np.fft.rfft(rng.normal(0, 1, n * 4))
    f = np.fft.rfftfreq(n * 4, 1 / SR)
    spec[(f < lo) | (f > hi)] = 0
    s = np.fft.irfft(spec)[:n]
    s *= np.exp(-np.linspace(0, 5, n))
    return s / np.max(np.abs(s))


def place(buf, sig, t, peak_db):
    i = int(t * SR)
    sig = sig * 10 ** (peak_db / 20)
    j = min(len(buf), i + len(sig))
    buf[i:j] += sig[: j - i]


def click(seed):
    return bandnoise(12, 3000, 5000, seed)


def pop():
    n = int(0.04 * SR)
    tt = np.arange(n) / SR
    return np.sin(2 * np.pi * 660 * tt) * np.exp(-tt / 0.01)


def write_wav(path, x):
    x = np.clip(x, -1, 1)
    st = (np.repeat(x[:, None], 2, axis=1) * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(st.tobytes())


# ------------------------------------------------------------------- encode
def encode(frames_fn, nframes, audio, out):
    with tempfile.TemporaryDirectory() as td:
        wav = os.path.join(td, "a.wav")
        write_wav(wav, audio)
        p = subprocess.Popen(
            ["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24",
             "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-i", wav,
             "-map", "0:v", "-map", "1:a", "-c:v", "libx264", "-profile:v", "high",
             "-pix_fmt", "yuv420p", "-crf", "18", "-preset", "medium",
             "-c:a", "aac", "-b:a", "128k", "-ar", "48000", "-shortest",
             "-movflags", "+faststart", out], stdin=subprocess.PIPE)
        first = None
        for i in range(nframes):
            img = frames_fn(i / FPS)
            if i == 0:
                first = img
            # loop: crossfade back to frame 1 over the last 0.4 s
            rem = (nframes - 1 - i) / FPS
            if rem < 0.4:
                img = Image.blend(img, first, 1 - rem / 0.4)
            p.stdin.write(img.tobytes())
        p.stdin.close()
        p.wait()
        if p.returncode:
            raise SystemExit("ffmpeg failed")


# ------------------------------------------------------------ shared mockup
PX0, PX1, PY0, PY1 = 80, 1000, 420, 1240
TB = 56


def panel(d, title=""):
    d.rounded_rectangle([PX0, PY0, PX1, PY1], 28, fill=PANEL, outline=BORDER, width=2)
    d.line([(PX0 + 2, PY0 + TB), (PX1 - 2, PY0 + TB)], fill=BORDER, width=2)
    for k in range(3):
        cx = PX0 + 36 + k * 28
        d.ellipse([cx - 7, PY0 + TB / 2 - 7, cx + 7, PY0 + TB / 2 + 7], fill=DOT)
    if title:
        text(d, (PX0 + 136, PY0 + TB / 2), title, font("jb-Medium", 26), MUTED, "lm")


def rich_line(d, x, y, parts, f):
    """parts = [(text, colour)] drawn left to right on one line."""
    for s, c in parts:
        text(d, (x, y), s, f, c)
        x += d.textlength(s, font=f)


def headline_parts(s, accent_tokens):
    parts, i = [], 0
    while i < len(s):
        hit = next((tok for tok in accent_tokens if s.startswith(tok, i)), None)
        if hit:
            parts.append((hit, ACC))
            i += len(hit)
        else:
            j = i
            while j < len(s) and not any(s.startswith(tok, j) for tok in accent_tokens):
                j += 1
            parts.append((s[i:j], TXT))
            i = j
    return parts


def ease_out(x):
    x = max(0.0, min(1.0, x))
    return 1 - (1 - x) ** 3


def file_icon(d, x, y, col):
    w, h, fold = 34, 44, 12
    d.rounded_rectangle([x, y, x + w, y + h], 6, fill=col)
    d.polygon([(x + w - fold, y), (x + w, y + fold), (x + w - fold, y + fold)], fill=(0xA9, 0xC0, 0xFF))
    d.polygon([(x + w - fold, y - 1), (x + w + 1, y - 1), (x + w + 1, y + fold)], fill=PANEL)


def drive_icon(d, x, y, col):
    """capacity bar (full) instead of a file icon: free space is not a file."""
    d.rounded_rectangle([x - 4, y + 8, x + 40, y + 36], 7, outline=col, width=3)
    d.rounded_rectangle([x + 1, y + 13, x + 35, y + 31], 4, fill=col)


# ------------------------------------------------------- post 3: file-list
def render_filelist(post, out):
    data = json.loads(post["data"])
    rows = []
    for s in post["on_screen_text"][1:]:
        if s.startswith("end text:"):
            continue
        name, ts = [p.strip() for p in s.split("·")]
        rows.append((name, ts))
    clocks = data["clock_sequence"]
    interval = data["row_interval_s"]
    punch = data["punchline_row_index"]
    t_last = interval * (len(rows) - 1)
    total = t_last + 0.25 + 4.0 + 0.4          # ~10.65 s
    nfr = int(round(total * FPS))
    bg = night_bg("#14213D", 3)
    grains = grain_frames()
    f_head = font("Bold", 56)
    f_name, f_ts = font("jb-Regular", 34), font("jb-Regular", 28)
    f_tag = font("SemiBold", 30)
    head1, head2 = data.get("headline") or ["you at 11:52 pm", "vs you at 3:41 am"]
    toks = data.get("headline_tokens") or ["11:52 pm", "3:41 am"]
    pov = "headline" not in data          # week 1 opens with a small "pov:" tag
    panel_path = data.get("panel_path", "~/exports")
    right_col = data.get("right_column_label", "modified")
    end1, end2 = data.get("end_text") or ["this one is final.", "(it is not final.)"]
    ROW_H, ROW_Y0 = 84, PY0 + TB + 18

    def frame(t):
        img = bg.copy()
        d = ImageDraw.Draw(img)
        if pov:
            text(d, (90, 284), "pov:", f_tag, hexc("#9AA0B4"))
        rich_line(d, 210 if pov else 90, 274, headline_parts(head1, toks), f_head)
        rich_line(d, 90, 342, headline_parts(head2, toks), f_head)
        panel(d, panel_path)
        nvis = min(len(rows), int(t / interval) + 1)
        clock = clocks[nvis - 1]
        if t < total - 0.5:   # hidden right before the loop crossfade (no ghosted digits)
            text(d, (950, PY0 + TB / 2), clock, font("jb-Bold", 28), ACC, "rm")
        # column header
        text(d, (120, ROW_Y0 + 4), "name", font("Medium", 26), MUTED)
        text(d, (950, ROW_Y0 + 4), right_col, font("Medium", 26), MUTED, "ra")
        y0 = ROW_Y0 + 50
        d.line([(PX0 + 20, y0 - 8), (PX1 - 20, y0 - 8)], fill=BORDER, width=1)
        for i in range(nvis):
            name, ts = rows[i]
            t0 = i * interval
            k = ease_out((t - t0) / 0.25) if i > 0 else 1.0
            dx = int((1 - k) * 600)
            y = y0 + i * ROW_H
            is_p = i == punch and t >= t0 + 0.25
            ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            od = ImageDraw.Draw(ov)
            if is_p:
                pulse = 0.5 + 0.5 * math.sin(2 * math.pi * 1.4 * (t - t0 - 0.25) - math.pi / 2)
                a = int(60 + 90 * pulse)
                od.rounded_rectangle([PX0 + 14, y - 2, PX1 - 14, y + ROW_H - 10], 14,
                                     fill=RED + (a,), outline=RED + (255,), width=3)
            elif i == nvis - 1 and i != punch and dx == 0:
                od.rounded_rectangle([PX0 + 14, y - 2, PX1 - 14, y + ROW_H - 10], 14,
                                     fill=(0x4C, 0x7D, 0xFF, 40))
            img.paste(Image.alpha_composite(img.convert("RGBA"), ov).convert("RGB"))
            d = ImageDraw.Draw(img)
            if dx > 0:
                # slide-in: clip to panel by drawing into a layer
                lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                ld = ImageDraw.Draw(lay)
                ld.rounded_rectangle([PX0 + 14 + dx, y - 2, PX1 - 14 + dx, y + ROW_H - 10], 14,
                                     fill=(0x4C, 0x7D, 0xFF, 40))
                _row(ld, 108 + dx, y, name, ts, f_name, f_ts, False, record=False,
                     drive=(not pov and i == punch))
                mask = Image.new("L", (W, H), 0)
                ImageDraw.Draw(mask).rectangle([PX0 + 4, PY0 + TB, PX1 - 4, PY1 - 4], fill=255)
                lay.putalpha(Image.composite(lay.getchannel("A"), mask, mask))
                img = Image.alpha_composite(img.convert("RGBA"), lay).convert("RGB")
                d = ImageDraw.Draw(img)
            else:
                _row(d, 108, y, name, ts, f_name, f_ts, is_p, drive=(not pov and i == punch))
        if t >= t_last + 0.6:
            a = ease_out((t - t_last - 0.6) / 0.3)
            if t > total - 0.65:   # fade out before the loop crossfade (no ghosted text)
                a *= 1 - ease_out((t - (total - 0.65)) / 0.2)
            col = tuple(int(c * a + p * (1 - a)) for c, p in zip(TXT, PANEL))
            yb = y0 + len(rows) * ROW_H + 40
            text(d, (540, yb), end1, font("Bold", 52), col, "ma")
            col2 = tuple(int(c * a + p * (1 - a)) for c, p in zip(RED, PANEL))
            text(d, (540, yb + 72), end2, font("SemiBold", 40), col2, "ma")
        return add_grain(img, grains[int(t * FPS) % len(grains)])

    def _row(d, x, y, name, ts, fn, ft, red, record=True, drive=False):
        (drive_icon if drive else file_icon)(d, x, y + 8, (255, 255, 255) if red else hexc("#4C7DFF"))
        draw = text if record else (lambda dd, xy, s, f, fill, anchor="la": dd.text(xy, s, font=f, fill=fill, anchor=anchor))
        draw(d, (x + 56, y + 30), name, fn, (255, 255, 255) if red else hexc("#E6E8EF"), "lm")
        draw(d, (x + 842, y + 30), ts, ft, (255, 255, 255) if red else hexc("#8D93A6"), "rm")

    # audio
    au = pad(nfr / FPS, 3)
    for i in range(1, len(rows)):
        place(au, click(i), i * interval, -24)
        place(au, click(i + 50), i * interval + 0.06, -27)
    place(au, pop(), t_last + 0.25, -16)
    place(au, pop(), t_last + 0.6, -19)
    for i in range(0, nfr, 15):  # safe-zone check on sampled frames
        frame(i / FPS)
        check_safe(f"post3 t={i/FPS:.2f}")
    encode(frame, nfr, au, out)
    _text_boxes.clear()


# ------------------------------------------------------- post 9: timeline
def render_timeline(post, out):
    data = json.loads(post["data"])
    rng = random.Random(data["rng_seed"])
    n_top, n_bot = data["top_tracks"], data["bottom_tracks"]
    step = data["track_add_interval_s"]
    special = data["special_clip_label"]
    bg = night_bg(data.get("bg_accent", "#2A1F4A"), 9)
    words = data.get("title_clip_labels")          # week 2+: one word clip per caption track
    head1, head2 = data.get("headline") or ["the timeline at 9 pm", "vs the timeline at 3 am"]
    toks = data.get("headline_tokens") or ["9 pm", "3 am"]
    end1, end2 = data.get("end_text") or ["it works.", "don't ask how."]
    top_lab = data.get("top_label", "9:00 pm")
    bot_lab = data.get("bottom_label", "3:00 am")
    sub_fmt = data.get("sub_label_format")
    grains = grain_frames()
    f_head, f_lab, f_sub = font("Bold", 56), font("Bold", 44), font("SemiBold", 28)
    LX0, LX1 = 112, 968            # track lane x-range
    TOP_Y0, TOP_Y1 = PY0 + TB, 790
    BOT_Y0, BOT_Y1 = 798, PY1
    if words:      # week 2+: the 2-track top panel needs less room -> taller word lanes
        TOP_Y1, BOT_Y0 = 692, 700
    # tidy tracks (3): one video, one title, one audio, each a few neat clips
    tidy = [(VID, [(0.00, 0.30), (0.31, 0.62), (0.63, 1.00)]),
            (TIT, [(0.05, 0.28), (0.66, 0.90)]),
            (AUD, [(0.00, 1.00)])]
    # messy tracks (14): order of appearance; 6 adjustment layers
    # 11 tracks added on top of the 3 tidy ones -> 14 total, 6 of them adjustment layers
    if "added_track_kinds" in data:
        kinds = list(data["added_track_kinds"])
        assert len(kinds) == n_bot - n_top, (len(kinds), n_bot, n_top)
        assert n_top in (2, 3), n_top
        if n_top == 2:
            tidy = [tidy[0], tidy[2]]                  # video + audio only
    else:
        kinds = ["vid", "adj", "aud", "adj", "tit", "adj", "vid", "adj", "aud", "adj", "adj"]
        assert len(kinds) == n_bot - n_top and kinds.count("adj") == 6
    messy = []
    if words:
        assert len(words) == len(kinds) and all(k == "tit" for k in kinds)
        wdt = 0.98 / len(words)                        # staircase: word i sits after word i-1
        for i, _ in enumerate(kinds):
            messy.append(("tit", [(0.01 + i * wdt, 0.01 + (i + 1) * wdt - 0.004)]))
        special_track, special_clip = n_top + words.index(special), 0
    else:
        for k in kinds:
            clips, x = [], rng.uniform(0, 0.15)
            while x < 0.95:
                ln = rng.uniform(0.05, 0.32)
                clips.append((x, min(1.0, x + ln)))
                x += ln + rng.uniform(0.0, 0.12)
            messy.append((k, clips))
        special_track, special_clip = 9, 1
    col = {"vid": VID, "aud": AUD, "tit": TIT, "adj": ADJ}
    t_add0 = 0.5
    t_full = t_add0 + (n_bot - n_top - 1) * step       # all 14 visible
    t_call = t_full + 0.5
    t_end = t_call + 1.6
    total = t_end + 3.4 + 0.4                            # ~10.45 s
    nfr = int(round(total * FPS))
    t_out = total - 0.65          # end text + sub-label fade out over 0.2 s before the loop

    def lanes(y0, y1, n):
        top = y0 + 84
        pitch = (y1 - 14 - top) / n
        return top, pitch

    wsize = 0
    if words:      # largest clip-label size (<= 26 px) that fits every word clip
        _top, _pitch = lanes(BOT_Y0, BOT_Y1, n_bot)
        cw = min((x1 - x0) * (LX1 - LX0) - 4 for _, cl in messy for x0, x1 in cl)
        _dd = ImageDraw.Draw(Image.new("RGB", (8, 8)))
        for s in range(min(26, int(_pitch - 5) - 4), 11, -1):
            if max(_dd.textlength(w_, font=font("jb-Bold", s)) for w_ in words) < cw - 8:
                wsize = s
                break

    def frame(t):
        img = bg.copy()
        d = ImageDraw.Draw(img)
        # headline (frame 1) -> end text in two steps: headline fades out
        # (0.15 s), then the end text fades in (0.2 s); never both at once
        ah = 1 - ease_out((t - t_end) / 0.15) if t >= t_end else 1.0
        a = ease_out((t - t_end - 0.15) / 0.2) if t >= t_end + 0.15 else 0.0
        if ah > 0:
            ov = img.copy()
            od = ImageDraw.Draw(ov)
            rich_line(od, 90, 282, headline_parts(head1, toks), f_head)
            rich_line(od, 90, 348, headline_parts(head2, toks), f_head)
            img = Image.blend(img, ov, ah) if ah < 1 else ov
        # fade the end text out just before the loop crossfade so the two
        # headlines never overlap
        fo = 1 - ease_out((t - t_out) / 0.2) if t > t_out else 1.0
        a *= fo
        if a > 0:
            ov = img.copy()
            od = ImageDraw.Draw(ov)
            text(od, (90, 282), end1, f_head, TXT)
            text(od, (90, 348), end2, f_head, ACC)
            img = Image.blend(img, ov, a)
        d = ImageDraw.Draw(img)
        panel(d, "sequence_01")
        d.line([(PX0 + 2, BOT_Y0 - 4), (PX1 - 2, BOT_Y0 - 4)], fill=BORDER, width=3)
        # top: 9 pm
        text(d, (112, TOP_Y0 + 14), top_lab, f_lab, ACC)
        sx = 112 + d.textlength(top_lab, font=f_lab) + 18
        text(d, (sx, TOP_Y0 + 24), f"{n_top} tracks", f_sub, MUTED)
        top, _ = lanes(TOP_Y0, TOP_Y1, 3)
        for i, (c, clips) in enumerate(tidy):
            y = top + 10 + i * 62
            d.rounded_rectangle([LX0, y - 4, LX1, y + 32], 8, fill=(0x23, 0x27, 0x35))
            for x0, x1 in clips:
                d.rounded_rectangle([LX0 + x0 * (LX1 - LX0) + 2, y, LX0 + x1 * (LX1 - LX0) - 2, y + 28], 7, fill=c)
        # bottom: 3 am
        n_vis = n_top if t < t_add0 else min(n_bot, n_top + 1 + int((t - t_add0) / step))
        n_adj = sum(1 for k, _ in messy[:max(0, n_vis - n_top)] if k == "adj")
        n_tit = sum(1 for k, _ in messy[:max(0, n_vis - n_top)] if k == "tit")
        text(d, (112, BOT_Y0 + 14), bot_lab, f_lab, ACC)
        sub = (sub_fmt.format(n=n_vis, w=n_tit) if sub_fmt
               else f"{n_vis} tracks · {n_adj} adjustment layers")
        # sub-label fades out with the end text (no ghosted digits in the loop crossfade)
        if fo > 0:
            sc = RED if n_vis == n_bot else MUTED
            text(d, (sx, BOT_Y0 + 24), sub, f_sub, tuple(int(c * fo + p * (1 - fo)) for c, p in zip(sc, PANEL)))
        top, pitch = lanes(BOT_Y0, BOT_Y1, n_bot)
        bar = pitch - 5
        if words:
            assert wsize >= 20 and wsize <= bar - 4, (wsize, bar)
        rows = [("tidy", c, clips) for c, clips in tidy] + \
               [(k, col[k], clips) for k, clips in messy[:n_vis - n_top]]
        for i, (k, c, clips) in enumerate(rows):
            y = top + i * pitch
            ta = t_add0 + (i - n_top) * step if i >= n_top else -1
            grow = ease_out((t - ta) / 0.2) if ta >= 0 else 1.0
            for ci, (x0, x1) in enumerate(clips):
                xa = LX0 + x0 * (LX1 - LX0) + 2
                xb = LX0 + x1 * (LX1 - LX0) - 2
                xb = xa + (xb - xa) * grow
                if xb - xa < 4:
                    continue
                cc = c
                if k == "adj":
                    d.rounded_rectangle([xa, y, xb, y + bar], 6, fill=(0x3A, 0x34, 0x55), outline=c, width=2)
                else:
                    d.rounded_rectangle([xa, y, xb, y + bar], 6, fill=cc)
                if words and k == "tit" and grow >= 1 and i >= n_top:
                    wl = words[i - n_top]
                    fw = font("jb-Bold", wsize)
                    if d.textlength(wl, font=fw) < xb - xa - 6:
                        text(d, ((xa + xb) / 2, y + bar / 2), wl, fw, hexc("#1A1300"), "mm")
                if i == special_track and ci == special_clip and t >= t_call:
                    d.rounded_rectangle([xa - 3, y - 3, xb + 3, y + bar + 3], 8, outline=RED, width=3)
        # callout for 'dont delete'
        if t >= t_call:
            y = top + special_track * pitch
            x0, x1 = messy[special_track - n_top][1][special_clip]
            cx = LX0 + (x0 + x1) / 2 * (LX1 - LX0)
            ca = ease_out((t - t_call) / 0.25)
            lab = f"'{special}'"
            fl = font("jb-Bold", 32)
            tw = d.textlength(lab, font=fl)
            ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            od = ImageDraw.Draw(ov)
            if words:
                # below the staircase step: rows under 'the' only hold clips to
                # its right, so the bubble covers no other word clip
                xr = LX0 + x1 * (LX1 - LX0) - 2
                bx0 = max(SAFE_X0 + 30, min(xr - tw - 36, cx - tw / 2 - 18))
                by0 = y + bar + 14
                by1 = by0 + 54
                od.polygon([(cx - 12, by0), (cx + 12, by0), (cx, by0 - 12)], fill=RED + (int(240 * ca),))
            else:
                bx0 = max(SAFE_X0 + 30, min(SAFE_X1 - 30 - tw - 36, cx - tw / 2 - 18))
                by1 = y - 14
                by0 = by1 - 54
                od.polygon([(cx - 12, by1), (cx + 12, by1), (cx, by1 + 12)], fill=RED + (int(240 * ca),))
            od.rounded_rectangle([bx0, by0, bx0 + tw + 36, by1], 12, fill=RED + (int(240 * ca),))
            img = Image.alpha_composite(img.convert("RGBA"), ov).convert("RGB")
            d = ImageDraw.Draw(img)
            text(d, (bx0 + 18, (by0 + by1) / 2), lab, fl,
                 tuple(int(255 * ca + v * (1 - ca)) for v in RED), "lm")
        # playhead sweeps both panels at 120 px/s
        px = LX0 + (120 * t) % (LX1 - LX0)
        for y0, y1 in ((TOP_Y0 + 80, TOP_Y1 - 8), (BOT_Y0 + 80, BOT_Y1 - 8)):
            d.line([(px, y0), (px, y1)], fill=RED, width=3)
            d.polygon([(px - 9, y0 - 12), (px + 9, y0 - 12), (px, y0)], fill=RED)
        return add_grain(img, grains[int(t * FPS) % len(grains)])

    au = pad(nfr / FPS, 9)
    for j in range(n_bot - n_top):
        place(au, click(j), t_add0 + j * step, -24)
    place(au, pop(), t_call, -16)
    place(au, pop(), t_end, -18)
    for i in range(0, nfr, 15):
        frame(i / FPS)
        check_safe(f"post9 t={i/FPS:.2f}")
    encode(frame, nfr, au, out)
    _text_boxes.clear()


# ------------------------------------------------------ post 5: cheat sheet
# All are default Adobe Premiere Pro shortcuts (Windows; Mac identical except Cmd for Ctrl).
SHORTCUTS = [
    (["V"], "selection tool", None),
    (["C"], "razor tool", "click a clip to cut it"),
    (["Ctrl/Cmd", "+", "K"], "add edit at playhead", "cuts the targeted tracks"),
    (["M"], "add marker", None),
    (["Q"], "ripple trim previous edit", "to the playhead"),
    (["W"], "ripple trim next edit", "to the playhead"),
    (["J", "K", "L"], "play back / stop / forward", "tap J or L again to go faster"),
    (["\\"], "zoom timeline to fit", "the whole sequence"),
]


def render_cheatsheet(out, data=None):
    data = data or {}
    shortcuts = [tuple(s) for s in data.get("shortcuts", [])] or SHORTCUTS
    t1, t2 = data.get("title_lines") or ["stop clicking.", "8 Premiere Pro shortcuts"]
    subtitle = data.get("subtitle", "default shortcuts · Windows (Mac: Cmd instead of Ctrl)")
    S_W, S_H = 1080, 1350
    img = Image.new("RGB", (S_W, S_H), hexc("#0F1118"))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, S_W, 8], fill=ACC)
    ft = font("ExtraBold", 64)
    d.text((72, 64), t1, font=ft, fill=TXT)
    d.text((72, 140), t2, font=ft, fill=ACC)
    assert d.textlength(t2, font=ft) + 72 < 1008, t2
    d.text((72, 232), subtitle, font=font("Medium", 28), fill=MUTED)
    fk, fl, fs = font("jb-Bold", 44), font("Medium", 36), font("Regular", 28)
    y0, row = 296, 118
    KX = 72
    for i, (keys, label, sub) in enumerate(shortcuts):
        y = y0 + i * row
        if i:
            d.line([(72, y - 10), (1008, y - 10)], fill=(0x1E, 0x22, 0x30), width=2)
        x = KX
        kh = 84
        ky = y + 6
        for k in keys:
            if k == "+":
                d.text((x + 4, ky + kh / 2), "+", font=font("jb-Bold", 36), fill=MUTED, anchor="lm")
                x += 34
                continue
            kf = fk if len(k) <= 3 else font("jb-Bold", 34)
            tw = d.textlength(k, font=kf)
            w = max(84, tw + 36)
            d.rounded_rectangle([x, ky + 3, x + w, ky + kh + 3], 16, fill=hexc("#0A0C12"))
            d.rounded_rectangle([x, ky, x + w, ky + kh], 16, fill=hexc("#232838"),
                                outline=(0x33, 0x39, 0x4D), width=2)
            d.text((x + w / 2, ky + kh / 2), k, font=kf, fill=(255, 255, 255), anchor="mm")
            x += w + 10
        lx = 440
        assert x < lx - 10, (keys, x)
        if sub:
            d.text((lx, ky + 4), label, font=fl, fill=hexc("#D5D8E2"))
            d.text((lx, ky + 50), sub, font=fs, fill=MUTED)
        else:
            d.text((lx, ky + kh / 2), label, font=fl, fill=hexc("#D5D8E2"), anchor="lm")
        assert d.textlength(label, font=fl) + lx < 1020, label
    foot = data.get("footer") or ["default keyboard layout (US); check your Keyboard",
                                  "Shortcuts panel if you have customised them"]
    for j, s in enumerate(foot):
        d.text((540, 1258 + j * 34), s, font=font("Regular", 26), fill=MUTED, anchor="ma")
    img.save(out, optimize=True)


# ------------------------------------------------------------------ driver
CAPTION_OVERRIDES = {
    # plan said "save you hours" (unverifiable); softened. Count matches the 8 shown.
    5: ("Q and W alone save a lot of drag-trimming. These are 8 default Premiere Pro "
        "shortcuts (Mac: Cmd instead of Ctrl).\n\nwhich shortcut do you use most that "
        "isn't on this list?\n\n#premierepro #editingtips #videoediting"),
}


def manifest(n, typ, ext, caption):
    nn = f"{n:02d}"
    rel = os.path.relpath(os.path.join(OUT, f"{nn}.{ext}"), REPO) if ext else None
    with open(os.path.join(OUT, f"{nn}.json"), "w") as f:
        json.dump({"page": "4kedits", "n": n, "type": typ, "file": rel, "caption": caption},
                  f, ensure_ascii=False, indent=2)


def main(which):
    os.makedirs(OUT, exist_ok=True)
    posts = json.load(open(PLAN))["pages"][1]["posts"]
    for n in which:
        p = posts[n - 1]
        cap = CAPTION_OVERRIDES.get(n, p["caption"]) if WEEK1 else p["caption"]
        if n == 3:
            render_filelist(p, os.path.join(OUT, "03.mp4"))
            manifest(3, "reel", "mp4", cap)
        elif n == 9:
            render_timeline(p, os.path.join(OUT, "09.mp4"))
            manifest(9, "reel", "mp4", cap)
        elif n == 5:
            render_cheatsheet(os.path.join(OUT, "05.png"), None if WEEK1 else json.loads(p["data"]))
            manifest(5, "photo", "png", cap)
        elif n == 13:
            manifest(13, "text", None, cap)
        print("done", n, flush=True)


if __name__ == "__main__":
    main([int(a) for a in sys.argv[1:]] or [3, 5, 9, 13])
