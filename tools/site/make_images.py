# -*- coding: utf-8 -*-
"""Renders og-image.png, apple-touch-icon.png and icon-512.png for the Momentum site.

Run from anywhere:  python3 -I tools/site/make_images.py [output dir] [--og-only]
The output dir defaults to website/ in this repository. With --store it writes
only the Google Play feature graphic, docs/store-listing/feature-graphic.png. Needs Pillow (with
libraqm for the Hindi line) and the Inter and FreeFont fonts below; see
tools/site/README.md.
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))  # tools/site/ -> repository root
_ARGS = [a for a in sys.argv[1:] if not a.startswith("--")]
OUT = _ARGS[0] if _ARGS else os.path.join(REPO, "website")
INTER_BOLD = "/usr/share/fonts/opentype/inter/Inter-Bold.otf"
INTER_MED = "/usr/share/fonts/opentype/inter/Inter-Medium.otf"
DEVA_BOLD = "/usr/share/fonts/truetype/freefont/FreeSansBold.ttf"


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(len(a)))


def hexrgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def logo(size):
    """Draws the logo (same geometry as logo.svg, 64-unit grid) at `size` px, supersampled."""
    ss = 4
    S = size * ss
    k = S / 64.0
    # diagonal gradient bottom-left (#F97316) -> top-right (#E11D48)
    grad = Image.new("RGB", (S, S))
    c0, c1 = hexrgb("F97316"), hexrgb("E11D48")
    px = grad.load()
    for y in range(S):
        for x in range(S):
            t = ((x / S) + (1 - y / S)) / 2
            px[x, y] = lerp(c0, c1, t)
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, S - 1, S - 1], radius=int(15 * k), fill=255)
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    img.paste(grad, (0, 0), mask)

    over = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(over)
    for x, y, h, a in ((13, 43, 8, 0.55), (25, 37, 14, 0.72), (37, 31, 20, 0.9)):
        d.rounded_rectangle([x * k, y * k, (x + 7) * k, (y + h) * k], radius=2 * k, fill=(255, 255, 255, int(255 * a)))
    img = Image.alpha_composite(img, over)

    d = ImageDraw.Draw(img)
    w = int(5 * k)
    r = w / 2

    def poly(points):
        pts = [(x * k, y * k) for x, y in points]
        d.line(pts, fill=(255, 255, 255, 255), width=w, joint="curve")
        for x, y in pts:
            d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 255, 255, 255))

    poly([(12, 34), (22, 26), (29, 31), (48, 12)])
    poly([(37, 12), (48, 12), (48, 23)])
    return img.resize((size, size), Image.LANCZOS)


def icons():
    logo(512).save(os.path.join(OUT, "icon-512.png"), optimize=True)
    # apple-touch-icon: opaque square (iOS adds its own rounding)
    big = logo(180 * 4)
    bg = Image.new("RGBA", big.size, hexrgb("F2541B") + (255,))
    flat = Image.alpha_composite(bg, big).resize((180, 180), Image.LANCZOS).convert("RGB")
    flat.save(os.path.join(OUT, "apple-touch-icon.png"), optimize=True)


def og_image():
    W, H = 1200, 630
    img = Image.new("RGB", (W, H))
    top, bottom = hexrgb("FFF8F1"), hexrgb("FFE7D6")
    d = ImageDraw.Draw(img)
    for y in range(H):
        d.line([(0, y), (W, y)], fill=lerp(top, bottom, y / H))
    # soft warm glow on the right
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    for i in range(60, 0, -1):
        a = int(3 + 1.2 * (60 - i))
        rr = i * 7
        gd.ellipse([980 - rr, 300 - rr, 980 + rr, 300 + rr], fill=(251, 146, 60, min(a, 60) // 6))
    img = Image.alpha_composite(img.convert("RGBA"), glow)

    mark = logo(270)
    img.alpha_composite(mark, (870, 180))

    d = ImageDraw.Draw(img)
    ink = hexrgb("1F1A17")
    muted = hexrgb("5B5048")
    brand = hexrgb("C2410C")
    f_title = ImageFont.truetype(INTER_BOLD, 112)
    f_sub = ImageFont.truetype(INTER_MED, 36)
    f_hi = ImageFont.truetype(DEVA_BOLD, 36, layout_engine=ImageFont.Layout.RAQM)
    f_pill = ImageFont.truetype(INTER_BOLD, 30)

    x = 80
    d.text((x, 120), "Momentum", font=f_title, fill=ink)
    d.text((x, 270), "Daily quotes · Habit streaks · Focus timer", font=f_sub, fill=muted)
    d.text((x, 330), "रोज़ का सुविचार · आदतों की स्ट्रीक · फ़ोकस टाइमर", font=f_hi, fill=muted,
           direction="ltr", language="hi")
    # pill
    label = "Free on Android"
    tw = d.textlength(label, font=f_pill)
    d.rounded_rectangle([x, 440, x + tw + 56, 440 + 64], radius=32, fill=brand)
    d.text((x + 28, 455), label, font=f_pill, fill=(255, 255, 255))
    img.convert("RGB").save(os.path.join(OUT, "og-image.png"), optimize=True)


def feature_graphic():
    """Google Play feature graphic: 1024 x 500, no transparency."""
    W, H = 1024, 500
    img = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(img)
    # The logo's gradient, orange at the bottom left to rose at the top right.
    a, b = hexrgb("C2410C"), hexrgb("BE123C")
    px = img.load()
    for y in range(H):
        for x in range(W):
            px[x, y] = lerp(a, b, (x / W + (1 - y / H)) / 2)
    img = img.convert("RGBA")
    img.alpha_composite(logo(260), (700, 120))
    d = ImageDraw.Draw(img)
    white = (255, 255, 255)
    f_title = ImageFont.truetype(INTER_BOLD, 96)
    f_sub = ImageFont.truetype(INTER_MED, 32)
    f_hi = ImageFont.truetype(DEVA_BOLD, 32, layout_engine=ImageFont.Layout.RAQM)
    x = 64
    d.text((x, 120), "Momentum", font=f_title, fill=white)
    d.text((x, 250), "Habits · Focus · Quotes · AI coach", font=f_sub, fill=white)
    d.text((x, 305), "आदतें · फ़ोकस · सुविचार · AI कोच", font=f_hi, fill=white,
           direction="ltr", language="hi")
    out = os.path.join(REPO, "docs", "store-listing", "feature-graphic.png")
    img.convert("RGB").save(out, optimize=True)


if __name__ == "__main__":
    if "--store" in sys.argv:
        feature_graphic()
    else:
        if "--og-only" not in sys.argv:
            icons()
        og_image()
    print("images written")
