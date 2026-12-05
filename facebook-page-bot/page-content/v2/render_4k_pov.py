"""4KEdits POV TEXT REEL renderer (plan_v2.json, pages[1], format 'POV TEXT REEL').

Renders posts 2, 4, 6, 8, 10, 12, 14 to v2/4kedits/<NN>.mp4 + <NN>.json.
Run: python3 render_4k_pov.py [N ...]   (no args = all seven)

Spec highlights implemented:
- 1080x1920 @30fps, H.264 High yuv420p CRF 18, AAC 128k 48 kHz, +faststart
- night gradient #0B0D14 -> #161A2B, rotating accent glow, film grain, vignette
- Inter Bold 66 px lowercase, left x=90, line height 1.25, max 2 lines / block
- frame 1 already shows the setup; cursor blink + zoom + drift start at once
- punchline typewriter 0.035 s/char, setup dims to 55%, accent #FFB547 tokens
- last 0.4 s crossfades back to frame 1 (seamless loop)
- audio synthesized with numpy: Am7/Fmaj7 lo-fi pad, crackle, key clicks, pop
"""
from __future__ import annotations

import json
import math
import os
import subprocess
import sys
import wave

from functools import lru_cache

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
# PLAN_FILE=plan_v3.json renders week 2 into v3/4kedits; default plan_v2.json -> v2/4kedits (week 1).
PLAN_FILE = os.environ.get("PLAN_FILE", "plan_v2.json")
PLAN = os.path.join(HERE, "..", os.path.basename(PLAN_FILE))
OUT = os.path.join(HERE, "..", os.path.splitext(os.path.basename(PLAN_FILE))[0].replace("plan_", ""), "4kedits")
W, H, FPS = 1080, 1920, 30
SR = 48000
FONT_DIR = "/usr/share/fonts/opentype/inter"
F_BOLD = ImageFont.truetype(f"{FONT_DIR}/Inter-Bold.otf", 66)
F_TAG = ImageFont.truetype(f"{FONT_DIR}/Inter-SemiBold.otf", 30)
TEXT = (0xF4, 0xF4, 0xF6)
ACC = (0xFF, 0xB5, 0x47)
TAGC = (0x9A, 0xA0, 0xB4)
X0 = 90
MAXW = 830          # 860 per spec, minus margin so the 104% zoom keeps x<=960
LH = int(round(66 * 1.25))
CHAR_T = 0.035
TAIL = 0.4
ZOOM_END = 1.04

# Per-post look so consecutive posts differ: tag text, glow centre, anchors.
LOOKS = {
    2:  dict(tag="pov:",    glow=(0.85, 0.22), setup_y=760, punch_y=1040),
    4:  dict(tag="pov:",    glow=(0.12, 0.78), setup_y=720, punch_y=1010),
    6:  dict(tag="pov:",    glow=(0.80, 0.70), setup_y=740, punch_y=1000),
    8:  dict(tag="4kedits", glow=(0.18, 0.25), setup_y=770, punch_y=1040),
    10: dict(tag="pov:",    glow=(0.50, 0.88), setup_y=740, punch_y=1030),
    12: dict(tag="pov:",    glow=(0.88, 0.50), setup_y=700, punch_y=990),
    14: dict(tag="4kedits", glow=(0.15, 0.55), setup_y=700, punch_y=960, gb=24, gp=52),
}


def hexrgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def strip_emoji(s: str) -> str:
    # Emoji glyphs do not exist in Inter; never draw them.
    return "".join(ch for ch in s if ord(ch) < 0x2190 or 0x2190 <= ord(ch) < 0x2300).strip()


# ---------------------------------------------------------------- text model
def mark_accents(text: str, tokens):
    """Return list of (char, is_accent)."""
    low = text.lower()
    flags = [False] * len(low)
    for tok in tokens:
        t = tok.lower()
        start = 0
        while True:
            i = low.find(t, start)
            if i < 0:
                break
            for k in range(i, i + len(t)):
                flags[k] = True
            start = i + len(t)
    return list(zip(low, flags))


def wrap(chars):
    """Wrap keeping accent tokens on one line unless that costs an extra line."""
    a, b = _wrap(chars, True), _wrap(chars, False)
    return a if len(a) <= len(b) else b


def _wrap(chars, keep_tokens):
    """Greedy word wrap of (char, flag) list -> list of lines (each list of (char,flag))."""
    words, cur = [], []
    for c in chars:
        if c[0] == " " and not (keep_tokens and c[1]):      # spaces inside accent tokens never break
            if cur:
                words.append(cur)
                cur = []
        else:
            cur.append(c)
    if cur:
        words.append(cur)
    lines, line = [], []
    for wd in words:
        cand = line + ([(" ", False)] if line else []) + wd
        if line and F_BOLD.getlength("".join(c for c, _ in cand)) > MAXW:
            lines.append(line)
            line = list(wd)
        else:
            line = cand
    if line:
        lines.append(line)
    return lines


def to_blocks(lines):
    return [lines[i:i + 2] for i in range(0, len(lines), 2)]


def nwords(block):
    return len("".join(c for ln in block for c, _ in ln + [(" ", 0)]).split())


def nchars(block):
    return sum(len(ln) for ln in block)


# ---------------------------------------------------------------- background
def make_bg(accent_hex, glow):
    y = np.linspace(0, 1, H)[:, None, None]
    top, bot = np.array(hexrgb("#0B0D14"), float), np.array(hexrgb("#161A2B"), float)
    img = top * (1 - y) + bot * y
    img = np.broadcast_to(img, (H, W, 3)).copy()
    acc = np.array(hexrgb(accent_hex), float)
    yy, xx = np.mgrid[0:H, 0:W]
    gx, gy = glow[0] * W, glow[1] * H
    d = np.sqrt((xx - gx) ** 2 + (yy - gy) ** 2) / 900.0
    g = np.exp(-d ** 2 * 1.6)[..., None]
    img = img * (1 - 0.85 * g) + acc * 0.85 * g * 1.15
    return img.clip(0, 255)


def make_vignette():
    yy, xx = np.mgrid[0:H, 0:W]
    r = np.sqrt(((xx - W / 2) / (W / 2)) ** 2 + ((yy - H / 2) / (H / 2)) ** 2) / math.sqrt(2)
    v = 1 - 0.35 * np.clip((r - 0.35) / 0.65, 0, 1) ** 1.6
    return v[..., None].astype(np.float32)


# ---------------------------------------------------------------- layout
TOP_LIMIT = 380      # below the 'pov:' tag at y=300
GAP_BLOCK = 34       # gap between sub-blocks of the same part
GAP_PART = 72        # gap between setup and punchline


CONJ = ("and ", "but ", "so ", "only ", "really ", "then ", "back ")


def _count_lines(chars):
    return _count_lines_t(tuple(chars))


@lru_cache(maxsize=None)
def _count_lines_t(key):
    # memoised: split_blocks recurses over every split point, exponential without this
    return sum(len(b) for b in split_blocks(list(key)))


def split_blocks(chars):
    """Split a line into blocks of <=2 wrapped lines: fewest total lines first,
    then phrase breaks (punctuation / before a conjunction), then balance."""
    lines = wrap(chars)
    if len(lines) <= 2:
        return [lines]
    text = "".join(c for c, _ in chars)
    best = None
    for i, c in enumerate(text):
        if c != " ":
            continue
        left, right = chars[:i], chars[i + 1:]
        l1 = wrap(left)
        if len(l1) > 2 or not right:
            continue
        prev, nxt = text[:i].rstrip(), text[i + 1:]
        if prev.endswith((".", ",", "...", ":", "?", "!", ";")):
            punct = 0
        elif nxt.startswith(CONJ):
            punct = 1
        else:
            punct = 2
        total = len(l1) + _count_lines(right)
        bal = abs(len(left) - len(right)) / len(text)
        score = (total, punct, bal)
        if best is None or score < best[0]:
            best = (score, left, right)
    if best is None:
        return [lines[i:i + 2] for i in range(0, len(lines), 2)]
    return [wrap(best[1])] + split_blocks(best[2])


def block_h(block):
    return len(block) * LH - 14      # last line has no trailing leading


def layout(setup_blocks, punch_blocks, look):
    """Virtual (unscrolled) top y of every block."""
    ys = []
    gb, gp = look.get("gb", GAP_BLOCK), look.get("gp", GAP_PART)
    sh = sum(block_h(b) for b in setup_blocks) + gb * (len(setup_blocks) - 1)
    y = max(TOP_LIMIT, look["setup_y"] - sh / 2)
    for b in setup_blocks:
        ys.append(y)
        y += block_h(b) + gb
    y = max(look["punch_y"] - block_h(punch_blocks[0]) / 2, y - gb + gp)
    for b in punch_blocks:
        ys.append(y)
        y += block_h(b) + gb
    return ys


def draw_block(d, block, top, alpha, nshow=None):
    """Draw block (colour runs, kerning kept); nshow = visible chars. Returns cursor xy."""
    left = nshow if nshow is not None else 10 ** 9
    cur = (X0, top)
    for li, ln in enumerate(block):
        y = top + li * LH
        vis = ln[:max(0, left)]
        left -= len(ln)
        txt = "".join(c for c, _ in vis)
        i = 0
        while i < len(vis):
            j = i
            while j < len(vis) and vis[j][1] == vis[i][1]:
                j += 1
            x = X0 + F_BOLD.getlength(txt[:i])
            col = ACC if vis[i][1] else TEXT
            d.text((x, y), txt[i:j], font=F_BOLD, fill=col + (int(255 * alpha),))
            i = j
        if vis or li == 0:
            cur = (X0 + F_BOLD.getlength(txt), y)
        if left <= 0:
            break
    return cur


def draw_cursor(d, pos, on):
    if on:
        x, y = pos
        d.rectangle([x + 8, y + 6, x + 11, y + 66], fill=TEXT + (235,))


# ---------------------------------------------------------------- audio
def one_pole(x, a):
    """y[n] = (1-a) x[n] + a y[n-1] (plain loop over float list; fast enough)."""
    y = np.empty_like(x)
    acc, b = 0.0, 1 - a
    xs = x.tolist()
    out = [0.0] * len(xs)
    for i, v in enumerate(xs):
        acc = b * v + a * acc
        out[i] = acc
    y[:] = out
    return y


def synth_audio(dur, clicks, pops, seed):
    rng = np.random.default_rng(seed)
    n = int(dur * SR)
    t = np.arange(n) / SR
    chords = [(220.0, 261.63, 329.63, 392.0), (174.61, 220.0, 261.63, 329.63)]
    pad = np.zeros(n)
    seg = 2.0
    xf = 0.25
    for k in range(int(math.ceil(dur / seg)) + 1):
        ch = chords[k % 2]
        s0 = k * seg - xf / 2
        env = np.clip((t - s0) / xf, 0, 1) * np.clip((s0 + seg + xf - t) / xf, 0, 1)
        env = np.sin(env * math.pi / 2) ** 2
        if env.max() == 0:
            continue
        for f in ch:
            ph = 2 * math.pi * f * t
            tri = 2 / math.pi * np.arcsin(np.sin(ph))
            pad += env * (np.sin(ph) + 0.25 * tri)
    pad *= 1 + 0.15 * np.sin(2 * math.pi * 0.3 * t)
    # one-pole low-pass 1 kHz
    a = math.exp(-2 * math.pi * 1000 / SR)
    pad = one_pole(pad, a)
    pad = pad / np.abs(pad).max() * 10 ** (-17 / 20)   # -17 peak lands mean ~-27 dB
    # vinyl crackle
    crack = np.zeros(n)
    idx = rng.choice(n, size=int(dur * 14), replace=False)
    crack[idx] = rng.uniform(-1, 1, len(idx))
    crack = crack - 0.6 * np.concatenate([[0.0], crack[:-1]])
    crack = crack / (np.abs(crack).max() + 1e-9) * 10 ** (-40 / 20)
    mix = pad + crack
    # key clicks: 12 ms band-passed noise 3-5 kHz
    cl_n = int(0.012 * SR)
    for ts in clicks:
        nz = rng.normal(0, 1, cl_n * 4)
        F = np.fft.rfft(nz)
        fr = np.fft.rfftfreq(len(nz), 1 / SR)
        F[(fr < 3000) | (fr > 5000)] = 0
        b = np.fft.irfft(F)[:cl_n] * np.hanning(cl_n)
        b = b / np.abs(b).max() * 10 ** (-24 / 20)
        i = int(ts * SR)
        if i + cl_n < n:
            mix[i:i + cl_n] += b
    # pop: 40 ms 660 Hz with exp decay
    pn = int(0.04 * SR)
    tp = np.arange(pn) / SR
    pop = np.sin(2 * math.pi * 660 * tp) * np.exp(-tp / 0.01)
    pop[: int(0.002 * SR)] *= np.linspace(0, 1, int(0.002 * SR))
    pop = pop / np.abs(pop).max() * 10 ** (-16 / 20)
    for ts in pops:
        i = int(ts * SR)
        if i + pn < n:
            mix[i:i + pn] += pop
    fi, fo = int(0.3 * SR), int(0.4 * SR)
    mix[:fi] *= np.linspace(0, 1, fi)
    mix[-fo:] *= np.linspace(1, 0, fo)
    return np.clip(mix, -1, 1)


def write_wav(path, x):
    pcm = (x * 32767).astype(np.int16)
    st = np.stack([pcm, pcm], 1)
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(st.tobytes())


# ---------------------------------------------------------------- render
def spinner(d, cx, cy, t):
    r, n = 34, 12
    head = (t * n) % n
    for k in range(n):
        ang = 2 * math.pi * k / n - math.pi / 2
        age = (head - k) % n
        a = int(60 + 175 * max(0, 1 - age / 9))
        x, y = cx + r * math.cos(ang), cy + r * math.sin(ang)
        d.ellipse([x - 5, y - 5, x + 5, y + 5], fill=(0xB0, 0xB4, 0xC2, a))


def render_post(n, post, look, accent_hex):
    data = json.loads(post["data"])
    tokens = data.get("accent_tokens", [])
    extra = data.get("extra_motion", "")
    setup_txt, punch_txt = (strip_emoji(s) for s in post["on_screen_text"][:2])
    setup_blocks = split_blocks(mark_accents(setup_txt, tokens))
    punch_blocks = split_blocks(mark_accents(punch_txt, tokens))
    has_bar = "progress bar" in extra
    has_spin = "spinner" in extra
    limit = 1100 if has_bar else (1104 if has_spin else 1225)
    ys = layout(setup_blocks, punch_blocks, look)
    ns = len(setup_blocks)
    if ys[ns - 1] + block_h(setup_blocks[-1]) > limit:
        raise ValueError(f"post {n}: setup alone does not fit")

    setup_words = sum(nwords(b) for b in setup_blocks)
    t_setup = max(3.0, 0.3 * setup_words + 1.0)
    p_starts, t = [], t_setup
    for b in punch_blocks:
        p_starts.append(t)
        t += nchars(b) * CHAR_T + 0.7
    punch_words = sum(nwords(b) for b in punch_blocks)
    body = t_setup + max(3.5, 0.3 * punch_words + 1.5,
                         (t - 0.7 - t_setup) + 1.8)
    dur = body + TAIL
    nfr = int(round(dur * FPS))
    # scroll offsets so the newest block stays above `limit`
    scroll_keys = [(0.0, 0.0)]
    for pi, b in enumerate(punch_blocks):
        need = max(0.0, ys[ns + pi] + block_h(b) - limit)
        if need > scroll_keys[-1][1]:
            scroll_keys.append((p_starts[pi], need))

    def scroll_at(ti):
        off = 0.0
        for k in range(1, len(scroll_keys)):
            t0, v = scroll_keys[k]
            prev = scroll_keys[k - 1][1]
            if ti >= t0:
                u = min(1.0, (ti - t0) / 0.35)
                u = 1 - (1 - u) ** 3
                off = prev + (v - prev) * u
        return off

    bg = make_bg(accent_hex, look["glow"])
    vig = make_vignette()
    rng = np.random.default_rng(n)
    # film grain: Gaussian sigma 6 at 10-25% alpha, 2x2 grain size (compresses sanely)
    grains = [np.repeat(np.repeat(rng.normal(0, 6 * 0.25, (H // 2, W // 2, 1)), 2, 0), 2, 1)
              .astype(np.float32) for _ in range(8)]

    clicks, pops = [], []
    for ps, b in zip(p_starts, punch_blocks):
        pops.append(ps)
        for c in range(0, nchars(b), 2):
            clicks.append(ps + c * CHAR_T)

    def compose(ti, u=None):
        """u in [0,1] = loop-tail progress: everything eases back to frame 1."""
        if u is not None:
            ti = body - 1e-3
        """Base frame (pre-zoom, pre-grain) at time ti as PIL RGB."""
        # slow accent glow drift for motion from frame 1
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        d.text((X0, 300), look["tag"], font=F_TAG, fill=TAGC + (255,))
        tw = F_TAG.getlength(look["tag"])
        d.rectangle([X0 + tw + 14, 318, X0 + tw + 14 + 46, 320], fill=hexrgb("#FFB547") + (200,))
        punch_on = ti >= p_starts[0]
        s_alpha = 0.55 if punch_on else 1.0
        if punch_on:  # quick 0.2 s dim, not a fade on frame 1
            s_alpha = 1.0 - 0.45 * min(1.0, (ti - p_starts[0]) / 0.2)
        if u is not None:
            s_alpha = 0.55 + 0.45 * u
        pk = 1.0 if u is None else max(0.0, 1.0 - 2.5 * u)
        cur = None
        typing = False
        off = scroll_at(ti) * (1.0 if u is None else 1.0 - u)

        def fade(top):
            return max(0.0, min(1.0, (top - (TOP_LIMIT - 70)) / 70))
        for bi, b in enumerate(setup_blocks):
            top = ys[bi] - off
            if fade(top) > 0:
                cur = draw_block(d, b, round(top), s_alpha * fade(top))
        for pi, b in enumerate(punch_blocks):
            ps = p_starts[pi]
            if ti < ps:
                break
            k = int((ti - ps) / CHAR_T) + 1
            later = pi + 1 < len(punch_blocks) and ti >= p_starts[pi + 1]
            alpha = 1.0 - 0.45 * min(1, (ti - p_starts[pi + 1]) / 0.2) if later else 1.0
            done = k >= nchars(b)
            top = ys[ns + pi] - off
            cur = draw_block(d, b, round(top), alpha * fade(top) * pk, None if done else k)
            typing = not done
        blink = typing or (int(ti / 0.25) % 2 == 0)
        if u is not None:
            cur = (X0 + F_BOLD.getlength("".join(c for c, _ in setup_blocks[-1][-1])),
                   ys[ns - 1] - off + (len(setup_blocks[-1]) - 1) * LH)
            blink = True
        draw_cursor(d, cur, blink)
        if has_bar:
            p = min(1, ti / p_starts[0]) if ti < p_starts[0] else 0.0
            d.rounded_rectangle([X0, 1176, 990, 1186], 5, fill=(255, 255, 255, 40))
            if p > 0:
                d.rounded_rectangle([X0, 1176, X0 + max(10, (990 - X0) * p), 1186], 5,
                                    fill=hexrgb("#FFB547") + (230,))
            lbl = f"exporting... {int(p * 100)}%"
            d.text((X0, 1130), lbl, font=F_TAG, fill=TAGC + (255,))
        if has_spin and punch_on and u is None:
            spinner(d, 540, 1150, ti - p_starts[0])
        base = Image.fromarray(bg.astype(np.uint8), "RGB").convert("RGBA")
        base.alpha_composite(layer)
        return base.convert("RGB")

    def finish(img, ti, gi):
        if ti <= body:
            z = 1.0 + (ZOOM_END - 1.0) * (ti / body)
        else:
            e = min(1.0, (ti - body) / TAIL)
            z = ZOOM_END - (ZOOM_END - 1.0) * (e * e * (3 - 2 * e))
        cw, ch = W / z, H / z
        box = (W / 2 - cw / 2, H / 2 - ch / 2, W / 2 + cw / 2, H / 2 + ch / 2)
        img = img.resize((W, H), Image.LANCZOS, box=box)
        a = np.asarray(img, np.float32)
        a = (a + grains[gi % len(grains)]) * vig
        return a

    frame1 = finish(compose(0.0), 0.0, 0)
    os.makedirs(OUT, exist_ok=True)
    nn = f"{n:02d}"
    vtmp = os.path.join(OUT, f".{nn}_v.mp4")
    atmp = os.path.join(OUT, f".{nn}_a.wav")
    out = os.path.join(OUT, f"{nn}.mp4")
    write_wav(atmp, synth_audio(dur, clicks, pops, seed=n))
    enc = subprocess.Popen([
        "ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24",
        "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-i", atmp,
        "-c:v", "libx264", "-profile:v", "high", "-pix_fmt", "yuv420p", "-crf", "18", "-maxrate", "12M", "-bufsize", "24M",
        "-preset", "medium", "-c:a", "aac", "-b:a", "128k", "-ar", "48000",
        "-movflags", "+faststart", "-shortest", out], stdin=subprocess.PIPE)
    for f in range(nfr):
        ti = f / FPS
        if f == 0:
            a = frame1
        elif ti > body:
            w = min(1.0, (ti - body) / TAIL)
            w = w * w * (3 - 2 * w)
            a = finish(compose(ti, u=w), ti, f)
        else:
            a = finish(compose(ti), ti, f)
        enc.stdin.write(np.clip(a, 0, 255).astype(np.uint8).tobytes())
    enc.stdin.close()
    if enc.wait() != 0:
        raise RuntimeError("ffmpeg failed")
    os.remove(vtmp) if os.path.exists(vtmp) else None
    os.remove(atmp)
    man = {"page": "4kedits", "n": n, "type": "reel",
           "file": os.path.relpath(out, REPO),
           "caption": post["caption"]}
    with open(os.path.join(OUT, f"{nn}.json"), "w") as fh:
        json.dump(man, fh, ensure_ascii=False, indent=2)
    print(f"{nn}: {dur:.2f}s blocks setup={len(setup_blocks)} punch={len(punch_blocks)} ys={ys}")


def main():
    plan = json.load(open(PLAN))
    page = plan["pages"][1]
    fmt = next(f for f in page["formats"] if f["name"].startswith("POV TEXT REEL"))
    assert fmt
    want = [int(a) for a in sys.argv[1:]]
    for i, post in enumerate(page["posts"]):
        n = i + 1
        if post["format"] != "POV TEXT REEL" or (want and n not in want):
            continue
        accent = json.loads(post["data"]).get("bg_accent", "#2A1F4A")
        render_post(n, post, LOOKS[n], accent)


if __name__ == "__main__":
    main()
