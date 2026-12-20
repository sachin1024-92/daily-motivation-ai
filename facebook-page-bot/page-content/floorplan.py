"""Renders a dimensioned, labelled house floor plan (1080x1350) from a JSON-like spec.

spec = {
  "title": "30x40 East-Facing 2BHK", "plot_w": 30, "plot_d": 40, "facing": "E",
  "rooms": [{"name": "Living", "x": 2, "y": 3, "w": 13, "h": 14}, ...]   # feet, origin top-left = front-left
}
The front (road side) of the plot is drawn at the BOTTOM of the image.
"""
from __future__ import annotations

from PIL import Image, ImageDraw, ImageFont

BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
REG = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
W, H = 1080, 1350

FILL = {
    "living": "#FCE9C8", "hall": "#FCE9C8", "drawing": "#FCE9C8", "dining": "#FDF3D7",
    "kitchen": "#FFD6CC", "bed": "#D6E8FF", "master": "#C9DEFF", "toilet": "#D7F2EE", "bath": "#D7F2EE",
    "wc": "#D7F2EE", "pooja": "#FFF0B3", "stair": "#E6E0F5", "parking": "#E9ECEF", "porch": "#E9ECEF",
    "store": "#EFE6DA", "utility": "#EFE6DA", "balcony": "#E3F5D8", "passage": "#F5F5F5", "lobby": "#F5F5F5",
    "study": "#E8F0D8", "garden": "#D8F0CF", "wash": "#D7F2EE",
}


def _fill(name: str) -> str:
    n = name.lower()
    for k, v in FILL.items():
        if k in n:
            return v
    return "#F2F2F2"


def ft(v: float) -> str:
    f = int(v)
    i = round((v - f) * 12)
    if i == 12:
        f, i = f + 1, 0
    return f"{f}'" + (f"{i}\"" if i else "")


def validate(spec: dict) -> list[str]:
    """Returns a list of problems (overlaps, out of plot, too small)."""
    errs = []
    pw, pd = spec["plot_w"], spec["plot_d"]
    rooms = spec["rooms"]
    for r in rooms:
        if r["x"] < 0 or r["y"] < 0 or r["x"] + r["w"] > pw + 1e-6 or r["y"] + r["h"] > pd + 1e-6:
            errs.append(f"{r['name']} outside plot")
    for i, a in enumerate(rooms):
        for b in rooms[i + 1:]:
            ox = min(a["x"] + a["w"], b["x"] + b["w"]) - max(a["x"], b["x"])
            oy = min(a["y"] + a["h"], b["y"] + b["h"]) - max(a["y"], b["y"])
            if ox > 0.01 and oy > 0.01:
                errs.append(f"{a['name']} overlaps {b['name']}")
    mins = {"bed": (9.5, 10), "kitchen": (7, 8), "toilet": (4, 6), "bath": (4, 6)}
    for r in rooms:
        n = r["name"].lower()
        for k, (a, b) in mins.items():
            if k in n:
                s, l = sorted((r["w"], r["h"]))
                if s < min(a, b) - 0.01 or l < max(a, b) - 0.01:
                    errs.append(f"{r['name']} {r['w']}x{r['h']} below {a}x{b}")
    return errs


def render(spec: dict, path: str, brand: str = "HOUSE BUILDER 3-D PROJECTS", accent: str = "#134E5E") -> None:
    pw, pd = spec["plot_w"], spec["plot_d"]
    img = Image.new("RGB", (W, H), "white")
    d = ImageDraw.Draw(img)

    # header
    d.rectangle([0, 0, W, 170], fill=accent)
    d.text((60, 32), brand, font=ImageFont.truetype(BOLD, 26), fill="#FFE29A")
    tsize = 64
    while tsize > 30:
        tf = ImageFont.truetype(BOLD, tsize)
        if d.textbbox((0, 0), spec["title"], font=tf)[2] <= W - 120:
            break
        tsize -= 4
    d.text((60, 74), spec["title"], font=tf, fill="white")

    # drawing area
    top, bottom, side = 250, H - 270, 110
    scale = min((W - 2 * side) / pw, (bottom - top) / pd)
    ox = (W - pw * scale) / 2
    oy = top + ((bottom - top) - pd * scale) / 2

    def px(x, y):
        return ox + x * scale, oy + y * scale

    # plot boundary (dashed)
    x0, y0 = px(0, 0)
    x1, y1 = px(pw, pd)
    for i in range(int(x0), int(x1), 16):
        d.line([(i, y0), (min(i + 8, x1), y0)], fill="#888", width=2)
        d.line([(i, y1), (min(i + 8, x1), y1)], fill="#888", width=2)
    for j in range(int(y0), int(y1), 16):
        d.line([(x0, j), (x0, min(j + 8, y1))], fill="#888", width=2)
        d.line([(x1, j), (x1, min(j + 8, y1))], fill="#888", width=2)

    # rooms
    for r in spec["rooms"]:
        a = px(r["x"], r["y"])
        b = px(r["x"] + r["w"], r["y"] + r["h"])
        d.rectangle([a, b], fill=_fill(r["name"]), outline="#222", width=6)
    for r in spec["rooms"]:
        a = px(r["x"], r["y"])
        b = px(r["x"] + r["w"], r["y"] + r["h"])
        cx, cy = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        bw = b[0] - a[0]
        name = r["name"].upper()
        size = 30
        while size > 14 and d.textbbox((0, 0), name, font=ImageFont.truetype(BOLD, size))[2] > bw - 12:
            size -= 2
        nf = ImageFont.truetype(BOLD, size)
        dim = f"{ft(r['w'])} x {ft(r['h'])}"
        dsize = max(12, size - 6)
        while dsize > 12 and d.textbbox((0, 0), dim, font=ImageFont.truetype(REG, dsize))[2] > bw - 12:
            dsize -= 2
        df = ImageFont.truetype(REG, dsize)
        nw = d.textbbox((0, 0), name, font=nf)[2]
        dw = d.textbbox((0, 0), dim, font=df)[2]
        d.text((cx - nw / 2, cy - size), name, font=nf, fill="#111")
        d.text((cx - dw / 2, cy + 4), dim, font=df, fill="#444")

    # overall dimensions
    df = ImageFont.truetype(BOLD, 30)
    d.line([(x0, y1 + 40), (x1, y1 + 40)], fill="#C0392B", width=3)
    for x in (x0, x1):
        d.line([(x, y1 + 28), (x, y1 + 52)], fill="#C0392B", width=3)
    t = f"{pw}' FRONT"
    tw = d.textbbox((0, 0), t, font=df)[2]
    d.rectangle([(x0 + x1) / 2 - tw / 2 - 8, y1 + 22, (x0 + x1) / 2 + tw / 2 + 8, y1 + 60], fill="white")
    d.text(((x0 + x1) / 2 - tw / 2, y1 + 22), t, font=df, fill="#C0392B")
    d.line([(x1 + 40, y0), (x1 + 40, y1)], fill="#C0392B", width=3)
    for y in (y0, y1):
        d.line([(x1 + 28, y), (x1 + 52, y)], fill="#C0392B", width=3)
    side_txt = Image.new("RGBA", (300, 44), (255, 255, 255, 0))
    ImageDraw.Draw(side_txt).text((0, 0), f"{pd}' DEPTH", font=df, fill="#C0392B")
    side_txt = side_txt.rotate(90, expand=True)
    img.paste(side_txt, (int(x1 + 46), int((y0 + y1) / 2 - 150)), side_txt)

    # road + facing
    rf = ImageFont.truetype(BOLD, 28)
    road = f"ROAD  ({spec.get('facing', '?')}-FACING)"
    rw = d.textbbox((0, 0), road, font=rf)[2]
    d.rectangle([60, H - 185, W - 60, H - 135], fill="#555")
    d.text(((W - rw) / 2, H - 177), road, font=rf, fill="white")

    # footer
    d.text((60, H - 80), "Save & share with someone planning a home", font=ImageFont.truetype(REG, 30), fill=accent)
    d.text((60, 196), "Not to scale for construction • consult a licensed architect", font=ImageFont.truetype(REG, 22), fill="#777")
    img.save(path, optimize=True)


if __name__ == "__main__":
    demo = {
        "title": "30x40 East-Facing 2BHK", "plot_w": 30, "plot_d": 40, "facing": "E",
        "rooms": [
            {"name": "Bedroom 2", "x": 2, "y": 0, "w": 12, "h": 11},
            {"name": "Toilet", "x": 14, "y": 0, "w": 5, "h": 7},
            {"name": "Master Bed", "x": 19, "y": 0, "w": 11, "h": 13},
            {"name": "Kitchen", "x": 2, "y": 11, "w": 12, "h": 9},
            {"name": "Dining", "x": 14, "y": 7, "w": 5, "h": 13},
            {"name": "Toilet 2", "x": 19, "y": 13, "w": 6, "h": 6},
            {"name": "Stair", "x": 25, "y": 13, "w": 5, "h": 10},
            {"name": "Living", "x": 2, "y": 20, "w": 16, "h": 14},
            {"name": "Pooja", "x": 18, "y": 20, "w": 5, "h": 5},
            {"name": "Parking", "x": 18, "y": 25, "w": 12, "h": 12},
        ],
    }
    print(validate(demo))
    render(demo, "/tmp/claude-0/-home-user-daily-motivation-ai/0535c0ed-b0c0-50c7-8af3-93024ab0000e/scratchpad/plan_demo.png")
