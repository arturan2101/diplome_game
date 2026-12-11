"""Backdrops for the ruins, fungal and sand styles drawn by PixelLab (batch 23, take 2: the
author did not like the code-drawn ones of tools/art/make_backdrops_v2.py).

Sources: create_image_pro, 160x160, opaque, a dark palette per style; ruins and sand
with the fungal take as the style image (outline, detail, shading):
  ruins   job 0674f20c-78c3-4f55-b491-99f47eb64fad index 1   slabs and wall chunks, gravel
  fungal  job bdba3382-f049-407c-af07-2ea8a229d32d index 3   root ledges over the depth, teal mushrooms
  sand    job 34a00628-8bff-4a0d-b7d3-917945b92575 index 1   two buried temple tops in sand haze, pillars
(the author's pick, variant C of three, 2026-12-11; download:
https://api.pixellab.ai/mcp/images/<job>/download?index=<n>, saved as <style>.png)

Each picture is made seamless (tools/art/make_seamless.py: a minimum-error cut through the
32 extra columns and rows, no pixel invented) and then darkened one palette step at a time
(DARKER: every material one step down its ramp; the darkest tones and the glows stay)
until its mean brightness is at most 25, the range of the fire and flooded v2 backdrops.

Usage (from the project root):
  python tools/art/make_backdrops_ai.py <dir with ruins.png fungal.png sand.png> [--mock out.png]
      writes assets/art/tiles/<style>_backdrop.png; --mock writes only a preview
"""
import os
import sys

from PIL import Image, ImageStat

sys.path.insert(0, os.path.dirname(__file__))
from make_backdrops_v2 import room  # noqa: E402
from make_seamless import seamless  # noqa: E402

TILES = "assets/art/tiles"
STYLES = ("ruins", "fungal", "sand")
MAX_MEAN = 25

DARKER = {
    # greys
    "#5d6072": "#4c4e5f", "#4c4e5f": "#3f4050", "#3f4050": "#343442", "#343442": "#2a2935",
    "#2a2935": "#1f1e29", "#1f1e29": "#17161f",
    # fungal earth, bark, moss
    "#4a3e33": "#3a3029", "#3a3029": "#2e2622", "#2e2622": "#1f1e29",
    "#7a4a2c": "#4a2f22", "#4a2f22": "#2e2622", "#3b5a45": "#263a32", "#263a32": "#1f1e29",
    # sandstone
    "#8a7048": "#4a3c2c", "#4a3c2c": "#3a2f24", "#3a2f24": "#2e251c", "#2e251c": "#1f1e29",
}


def _rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


DARKER_RGB = {_rgb(a): _rgb(b) for a, b in DARKER.items()}


def mean(img):
    return ImageStat.Stat(img.convert("L")).mean[0]


def darken(img):
    out = img.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            p = px[x, y]
            if p[:3] in DARKER_RGB:
                px[x, y] = DARKER_RGB[p[:3]] + (255,)
    return out


def backdrop(src):
    img = seamless(Image.open(src).convert("RGBA"), 128)
    steps = 0
    while mean(img) > MAX_MEAN and steps < 3:
        img = darken(img)
        steps += 1
    return img, steps


def main():
    src_dir = sys.argv[1]
    mock = sys.argv[3] if sys.argv[2:3] == ["--mock"] else None
    parts = []
    for name in STYLES:
        img, steps = backdrop(os.path.join(src_dir, f"{name}.png"))
        print(name, "mean", round(mean(img), 1), "darkened", steps)
        if mock:
            parts.append(room(name, img).resize((512, 512), Image.NEAREST))
        else:
            img.save(f"{TILES}/{name}_backdrop.png")
    if mock:
        sheet = Image.new("RGBA", (520 * len(parts) - 8, 512), (255, 255, 255, 255))
        for i, p in enumerate(parts):
            sheet.paste(p, (i * 520, 0))
        sheet.save(mock)


if __name__ == "__main__":
    main()
