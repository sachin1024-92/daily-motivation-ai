"""Relatable 'POV' text Reel renderer (1080x1920, 30fps, H.264 + AAC).

Dark late-night look, words appear one by one, a subtle CTA at the end, and an
original synthesized ambient pad (no third-party music) so the Reel isn't silent.
"""
from __future__ import annotations

import random
import subprocess
import textwrap

from PIL import Image, ImageDraw, ImageFilter, ImageFont

BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
REG = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
W, H, FPS = 1080, 1920, 30

PALETTES = [
    ("#0B0B1A", "#1E1B3A", "#B8A9FF"),   # midnight purple
    ("#05070D", "#14233A", "#7FD3FF"),   # 3am blue
    ("#0D0A0A", "#2B1A1A", "#FFB38A"),   # warm lamp
    ("#060A08", "#13261E", "#8EF0C0"),   # quiet green
]

# Pleasant, original chord pads (frequencies in Hz).
CHORDS = [
    (220.00, 261.63, 329.63),   # A minor
    (174.61, 220.00, 261.63),   # F major
    (196.00, 246.94, 293.66),   # G major
    (164.81, 196.00, 246.94),   # E minor
]


def _bg(c1: str, c2: str, seed: int) -> Image.Image:
    a = tuple(int(c1[i:i + 2], 16) for i in (1, 3, 5))
    b = tuple(int(c2[i:i + 2], 16) for i in (1, 3, 5))
    img = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(img)
    for y in range(H):
        t = y / H
        d.line([(0, y), (W, y)], fill=tuple(int(a[k] + (b[k] - a[k]) * t) for k in range(3)))
    # soft glow blob + film grain for a less "flat graphic" look
    glow = Image.new("RGB", (W, H), (0, 0, 0))
    gd = ImageDraw.Draw(glow)
    rnd = random.Random(seed)
    cx, cy = rnd.randint(200, 880), rnd.randint(500, 1400)
    gd.ellipse([cx - 420, cy - 420, cx + 420, cy + 420], fill=tuple(min(255, v + 40) for v in b))
    glow = glow.filter(ImageFilter.GaussianBlur(220))
    img = Image.blend(img, glow, 0.35)
    noise = Image.effect_noise((W, H), 18).convert("RGB")
    return Image.blend(img, noise, 0.05)


def _audio_filter(seed: int, secs: float) -> str:
    rnd = random.Random(seed)
    f = rnd.choice(CHORDS)
    expr = "+".join(f"0.05*sin(2*PI*{hz}*t)*(0.6+0.4*sin(2*PI*0.25*t+{i}))" for i, hz in enumerate(f))
    return (f"aevalsrc='{expr}|{expr}':s=44100:d={secs},"
            f"afade=t=in:st=0:d=1.2,afade=t=out:st={secs - 1.5}:d=1.5,lowpass=f=1800")


def render(text: str, path: str, cta: str, brand: str = "@4KEdits", seed: int = 0, secs: float = 8.0) -> None:
    c1, c2, accent = PALETTES[seed % len(PALETTES)]
    base = _bg(c1, c2, seed)
    font = ImageFont.truetype(BOLD, 64)
    small = ImageFont.truetype(REG, 40)
    lines = textwrap.wrap(text, width=24)
    words_per_line = [ln.split(" ") for ln in lines]
    total_words = sum(len(w) for w in words_per_line)
    line_h = 92
    y0 = (H - len(lines) * line_h) // 2 - 80
    type_end = min(secs - 2.5, 0.6 + total_words * 0.22)

    proc = subprocess.Popen(
        ["ffmpeg", "-y", "-loglevel", "error",
         "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
         "-f", "lavfi", "-i", _audio_filter(seed, secs),
         "-map", "0:v", "-map", "1:a", "-shortest",
         "-c:v", "libx264", "-pix_fmt", "yuv420p", "-profile:v", "high", "-crf", "20",
         "-c:a", "aac", "-b:a", "128k", "-movflags", "+faststart", path],
        stdin=subprocess.PIPE)

    for i in range(int(FPS * secs)):
        t = i / FPS
        img = base.copy()
        d = ImageDraw.Draw(img)
        d.text((80, 220), "pov:", font=ImageFont.truetype(BOLD, 48), fill=accent)
        shown = int(max(0, t - 0.6) / 0.22) + 1 if t >= 0.6 else 0
        k = 0
        for li, words in enumerate(words_per_line):
            vis = words[: max(0, min(len(words), shown - k))]
            k += len(words)
            if vis:
                d.text((80, y0 + li * line_h), " ".join(vis), font=font, fill="#F4F4F8")
        if t > type_end + 0.4:
            a = min(1.0, (t - type_end - 0.4) / 0.5)
            col = tuple(int(v * a) for v in (255, 255, 255))
            cw = d.textbbox((0, 0), cta, font=small)[2]
            d.text(((W - cw) / 2, y0 + len(lines) * line_h + 120), cta, font=small, fill=col)
        bw = d.textbbox((0, 0), brand, font=small)[2]
        d.text(((W - bw) / 2, H - 330), brand, font=small, fill=accent)
        proc.stdin.write(img.tobytes())
    proc.stdin.close()
    proc.wait()


if __name__ == "__main__":
    out = "/tmp/claude-0/-home-user-daily-motivation-ai/0535c0ed-b0c0-50c7-8af3-93024ab0000e/scratchpad/pov_demo.mp4"
    render("you finish a 40 minute edit, export it, and immediately spot the one frame you missed",
           out, cta='comment "1 frame" if this is you', seed=1)
    print(out)
