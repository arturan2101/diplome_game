"""The grown dragon of a fusion: both looks (red, teal) in the colours of the nine fused
spells (six pairs and three chained ones), its aura and the transformation flash.

Input: tools/art/dragon_src/{red,teal}_grown/: base_<dir>.png (64x64 views; PixelLab
characters ruins_dragon_red_grown ee753cb3, ruins_dragon_teal_grown 9fd37da2, made from
create_image_pro concepts that kept the babies' faces) and <dir>_<n>.png (one wing beat,
8 frames, 80x80, the 64x64 view centred; frame 8 of the clip matched frame 0).

Each frame gets the base view's face pasted back at the head's offset (no flicker), then
the three parts take the look's colour ramps: body, wings, accent (horns, belly, claws).
The red one's wings share hues with its shaded body, so they are marked by boxes; the
teal one's parts differ in hue.

Output:
- assets/art/characters/dragon/dragon_<look>_fusion_<spell id>.png: 640x320, 8 frames of
  80x80 per row, rows fly_down / fly_right / fly_up / fly_left; pivot = frame centre.
- dragon_<look>_fusion_<spell id>_frames.tres: SpriteFrames with these four loops, 10 fps.
- assets/art/fx/dragon_aura_<spell id>.png: 80x80 x8, loop, drawn behind the dragon.
- assets/art/fx/fusion_flash_<spell id>.png: 96x96 x5, over the dragon, hides the swap.

Run from the project root: python tools/art/make_dragon_grown.py
"""
import colorsys
import math
import multiprocessing
import os
import random
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_batch18 import ELEMENT_KEYS, flash_frames, paste_strip  # noqa: E402

SRC = "tools/art/dragon_src"
OUT = "assets/art/characters/dragon"
FX = "assets/art/fx"
SIZE, PAD, FRAMES, FPS = 80, 8, 8, 10
VIEWS = [("south", "down"), ("east", "right"), ("north", "up"), ("west", "left")]

# Face boxes (x0, y0, x1, y1) in the 64x64 base view, always clear of the wings.
FACE = {
    "red": {"south": (26, 24, 37, 36), "east": (36, 22, 46, 32), "north": (27, 20, 37, 32), "west": (18, 22, 28, 32)},
    "teal": {"south": (21, 29, 42, 43), "east": (43, 28, 53, 40), "north": (27, 25, 37, 32), "west": (11, 28, 20, 40)},
}

# The red one's wings: boxes (x0, y0, x1, y1) per frame, in frame coordinates.
E, F = 0, 79


def _south(bottom):
    return [(E, 0, 30, 60), (50, 0, F, bottom)]


def _north(bottom):
    return [(E, 0, 31, bottom), (49, 0, F, F)]


RED_WINGS = {
    "south": [_south(b) for b in (48, 48, 50, 57, 59, 54, 52, 48)],
    "north": [_north(b) for b in (47, 51, 58, 60, 57, 50, 50, 50)],
    "east": [
        [(E, 0, 38, 45)], [(E, 0, 37, 44)],
        [(E, 38, 37, 49), (47, 41, F, 46), (56, 36, F, 46)],
        [(E, 39, 40, 51), (E, 52, 34, 60), (35, 52, 39, 56), (46, 41, F, 60)],
        [(E, 40, 39, 54), (36, 55, 39, 57), (47, 40, F, 60)],
        [(E, 34, 36, 49), (48, 39, F, 50)], [(E, 28, 36, 46)], [(E, 28, 37, 46)]],
    "west": [
        [(43, 0, F, 46)], [(43, 0, F, 44)],
        [(43, 41, F, 53), (E, 41, 33, 47)],
        [(42, 41, F, 55), (47, 56, F, 60), (E, 47, 34, 55)],
        [(43, 39, F, 54), (45, 55, F, 60), (E, 40, 34, 57)],
        [(43, 30, F, 44), (51, 45, F, 50), (E, 38, 31, 45)], [(42, 28, F, 45)], [(42, 0, F, 46)]],
}

# spell id: (body ramp, wing ramp, accent ramp), dark to light.
LOOKS = {
    # fire + water: pale mist with coral wings
    "steam": (["4a5c7c", "7e98b8", "b8d0e4", "f0f8ff"], ["8a2a34", "d8503c", "ff9a70"], ["d87838", "ffc878", "fff4d8"]),
    # fire + air: violet with hot pink wings and cyan horns
    "plasma": (["2c1258", "5e2aa4", "9a5ae0", "dcaaff"], ["a01c78", "ee4ca4", "ffb0dc"], ["3ab0d8", "9af0f0", "ffffff"]),
    # fire + earth: basalt with molten wings, the deepest shadows glow
    "lava": (["d8481a", "2a2026", "4c3a3e", "8a6a62"], ["b82a10", "ff7a1a", "ffd860"], ["e07018", "ffc040", "fff4b0"]),
    # water + air: storm blue with electric yellow wings
    "lightning": (["12204e", "2a4a94", "4a8ad8", "a8dcff"], ["b87808", "ffd030", "fff8b8"], ["7ac0f0", "c8f4ff", "ffffff"]),
    # water + earth: leaf green, light leaf wings, blossom pink horns
    "vines": (["16321e", "2c6434", "4ea04a", "a4dc7a"], ["4a7a18", "94c838", "dcf488"], ["b84a7c", "f490b4", "ffe0ec"]),
    # earth + air: sand with teal wings
    "sandstorm": (["5c3c22", "a07440", "d8b068", "f8e4ac"], ["1c6a70", "3eb0a8", "a8ecd8"], ["a85a24", "e89844", "ffdc94"]),
    # lava + lightning: black-violet with red wings, yellow bolts for horns
    "volcanic_lightning": (["f0602a", "1c1430", "3c2c58", "7a62a0"], ["901430", "f03c24", "ffa848"], ["f0b818", "fff060", "ffffff"]),
    # lightning + steam: slate cloud with indigo wings, white-blue horns
    "storm_cloud": (["28303e", "56647a", "93a3b8", "dce8f2"], ["2a2870", "4c60c8", "8cc0ff"], ["d8b020", "fff070", "ffffff"]),
    # lava + sandstorm: starry night body with burning wings
    "meteor": (["7a3ae0", "141a3c", "2c3a70", "6a86c8"], ["a02a10", "ff8a20", "ffe880"], ["c8a8ff", "f0e4ff", "ffffff"]),
}
# The aura: kind of the motes and their colours; the two halves of the flash.
AURA = {
    "steam": ("puff", ["f4f0e0", "7ac0f0"], ("fire", "water")),
    "plasma": ("spark", ["ffb0dc", "9a5ae0"], ("fire", "air")),
    "lava": ("ember", ["ffd860", "e85a3a"], ("fire", "earth")),
    "lightning": ("bolt", ["ffd860", "f4f0e0"], ("water", "air")),
    "vines": ("leaf", ["94c838", "f490b4"], ("water", "earth")),
    "sandstorm": ("streak", ["e0a070", "9af0e0"], ("earth", "air")),
    "volcanic_lightning": ("bolt", ["ff8a20", "fff060"], ("fire", "air")),
    "storm_cloud": ("bolt", ["8cc0ff", "f4f0e0"], ("water", "air")),
    "meteor": ("comet", ["ffd860", "ff8a20"], ("fire", "earth")),
}


def hx(text):
    return tuple(int(text[i:i + 2], 16) for i in (0, 2, 4))


def lum(p):
    return 0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2]


def ramp_at(stops, t):
    t = max(0.0, min(1.0, t)) * (len(stops) - 1)
    i = min(int(t), len(stops) - 2)
    a, b = hx(stops[i]), hx(stops[i + 1])
    # Four steps between two stops: flat pixel-art tones, few colours.
    f = round((t - i) * 4) / 4
    return tuple(int(a[k] + (b[k] - a[k]) * f) for k in range(3)) + (255,)


def part_of(look, view, frame, x, y, p):
    """keep (outline, eyes, teeth), body, wing or accent."""
    h, s, v = colorsys.rgb_to_hsv(p[0] / 255, p[1] / 255, p[2] / 255)
    hue = h * 360
    if v < 0.14 or (s < 0.2 and v > 0.7):
        return "keep"
    if look == "teal":
        if 90 <= hue <= 250:
            return "body"
        return "accent" if 32 <= hue <= 70 else "wing"
    if 28 <= hue <= 70:
        return "accent"
    inside = any(x0 <= x <= x1 and y0 <= y <= y1 for x0, y0, x1, y1 in RED_WINGS[view][frame])
    return "wing" if inside else "body"


def head_shift(frame, base, box):
    best = (None, 0, 0)
    for dy in range(-5, 6):
        for dx in range(-3, 4):
            score = 0
            for y in range(box[1], box[3] + 1):
                for x in range(box[0], box[2] + 1):
                    a, b = base.getpixel((x, y)), frame.getpixel((x + PAD + dx, y + PAD + dy))
                    score += sum(abs(a[k] - b[k]) for k in range(4))
            if best[0] is None or score < best[0]:
                best = (score, dx, dy)
    return best[1], best[2]


def load_look(look):
    """{view: 8 frames with the face pasted back}, and the shift of every head."""
    out = {}
    for view, _ in VIEWS:
        base = Image.open(f"{SRC}/{look}_grown/base_{view}.png").convert("RGBA")
        box = FACE[look][view]
        out[view] = []
        shifts = []
        for n in range(FRAMES):
            frame = Image.open(f"{SRC}/{look}_grown/{view}_{n}.png").convert("RGBA")
            dx, dy = head_shift(frame, base, box)
            shifts.append((dx, dy))
            for y in range(box[1], box[3] + 1):
                for x in range(box[0], box[2] + 1):
                    p = base.getpixel((x, y))
                    if p[3]:
                        frame.putpixel((x + PAD + dx, y + PAD + dy), p)
            out[view].append(frame)
        print(look, view, "head", shifts)
    return out


def parts_and_ranges(look, frames):
    parts, values = {}, {"body": [], "wing": [], "accent": []}
    for view, _ in VIEWS:
        for n, frame in enumerate(frames[view]):
            cells = []
            for y in range(SIZE):
                for x in range(SIZE):
                    p = frame.getpixel((x, y))
                    if p[3]:
                        part = part_of(look, view, n, x, y, p)
                        cells.append((x, y, p, part))
                        if part != "keep":
                            values[part].append(lum(p))
            parts[(view, n)] = cells
    ranges = {}
    for part, found in values.items():
        found.sort()
        ranges[part] = (found[int(len(found) * 0.02)], found[int(len(found) * 0.98)])
    return parts, ranges


def recolor(cells, ranges, ramps):
    img = Image.new("RGBA", (SIZE, SIZE))
    by_part = {"body": ramps[0], "wing": ramps[1], "accent": ramps[2]}
    for x, y, p, part in cells:
        if part == "keep":
            img.putpixel((x, y), p)
        else:
            lo, hi = ranges[part]
            img.putpixel((x, y), ramp_at(by_part[part], (lum(p) - lo) / (hi - lo)))
    return img


def write_tres(name):
    path = f"{OUT}/{name}_frames.tres"
    lines = [f'[gd_resource type="SpriteFrames" load_steps={2 + 4 * FRAMES} format=3]', "",
             f'[ext_resource type="Texture2D" path="res://{OUT}/{name}.png" id="sheet"]', ""]
    blocks = []
    for row, (_, direction) in enumerate(VIEWS):
        for i in range(FRAMES):
            lines += [f'[sub_resource type="AtlasTexture" id="{direction}{i}"]', 'atlas = ExtResource("sheet")',
                      f"region = Rect2({i * SIZE}, {row * SIZE}, {SIZE}, {SIZE})", ""]
        cells = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("%s%d")\n}' % (direction, i)
                          for i in range(FRAMES))
        blocks.append('{\n"frames": [%s],\n"loop": true,\n"name": &"fly_%s",\n"speed": %.1f\n}'
                      % (cells, direction, FPS))
    lines += ["[resource]", "animations = [%s]" % ", ".join(blocks), ""]
    with open(path, "w", encoding="utf-8", newline="\n") as file:
        file.write("\n".join(lines))


# --- Aura -------------------------------------------------------------------------------

def aura(kind, colours, seed):
    """Motes around the dragon. Each lives through the loop once with its own phase, so
    frame 7 runs into frame 0."""
    rng = random.Random(seed)
    main, second = hx(colours[0]) + (255,), hx(colours[1]) + (255,)
    count = 5 if kind == "bolt" else 12
    motes = [(k * math.tau / count + rng.uniform(-0.2, 0.2), rng.uniform(26, 34), rng.randrange(FRAMES), k)
             for k in range(count)]
    frames = []
    for i in range(FRAMES):
        img = Image.new("RGBA", (SIZE, SIZE))

        def dot(x, y, colour):
            x, y = int(round(x)), int(round(y))
            if 0 <= x < SIZE and 0 <= y < SIZE:
                img.putpixel((x, y), colour)

        for angle, far, phase, k in motes:
            t = ((i + phase) % FRAMES) / FRAMES
            colour = main if k % 2 else second
            other = second if k % 2 else main
            x, y = 39.5 + math.cos(angle) * far, 41 + math.sin(angle) * far * 0.85
            if kind == "bolt":
                if t >= 0.5:
                    continue
                shape = random.Random(seed * 100 + k * 10 + int(t * FRAMES))
                px, py = 39.5 + math.cos(angle) * 24, 41 + math.sin(angle) * 21
                for step in range(11):
                    side = shape.choice((-1.0, 0.0, 1.0))
                    px += math.cos(angle) - math.sin(angle) * side
                    py += math.sin(angle) + math.cos(angle) * side
                    dot(px, py, main if t < 0.3 else second)
                    if step < 5 and t < 0.2:
                        dot(px + 1, py, second)
            elif kind == "puff":
                y -= t * 12
                r = 2.6 * math.sin(math.pi * min(1.0, t + 0.15))
                for dy in range(-3, 4):
                    for dx in range(-3, 4):
                        if dx * dx + dy * dy <= r * r:
                            dot(x + dx, y + dy, main if dx + dy <= 0 else second)
            elif kind == "ember":
                x += math.sin(t * math.tau + k) * 2
                y += 6 - t * 18
                dot(x, y, main if t < 0.6 else second)
                if t < 0.5:
                    dot(x + 1, y, main)
                    dot(x, y + 1, second)
                    dot(x + 1, y + 1, second)
            elif kind == "leaf":
                turn = angle + t * math.tau / count * 2
                x, y = 39.5 + math.cos(turn) * far, 41 + math.sin(turn) * far * 0.8
                flip = 1 if int(t * FRAMES) % 4 < 2 else -1
                for dx, dy, c in ((0, 0, colour), (flip, 0, colour), (0, -1, colour), (-flip, 1, other)):
                    dot(x + dx, y + dy, c)
            elif kind == "streak":
                turn = angle + t * math.tau / count * 3
                for s in range(6):
                    a = turn - s * 0.035
                    dot(39.5 + math.cos(a) * far, 41 + math.sin(a) * far * 0.6, colour if s < 4 else other)
            elif kind == "comet":
                x, y = x + 7 - t * 14, y - 7 + t * 14
                for s in range(5):
                    dot(x + s, y - s, main if s < 2 else second)
                dot(x - 1, y, main)
                dot(x, y + 1, main)
            else:  # spark: a cross that grows and shrinks
                reach = (0, 1, 2, 2, 1, 0, -1, -1)[int(t * FRAMES)]
                for d in range(-reach, reach + 1):
                    dot(x + d, y, colour)
                    dot(x, y + d, colour)
                if reach > 0:
                    dot(x, y, hx("ffffff") + (255,))
        frames.append(img)
    return frames


def make_look(look):
    parts, ranges = parts_and_ranges(look, load_look(look))
    for spell, ramps in LOOKS.items():
        name = f"dragon_{look}_fusion_{spell}"
        sheet = Image.new("RGBA", (SIZE * FRAMES, SIZE * 4))
        for row, (view, _) in enumerate(VIEWS):
            for n in range(FRAMES):
                sheet.paste(recolor(parts[(view, n)], ranges, ramps), (n * SIZE, row * SIZE))
        sheet.save(f"{OUT}/{name}.png")
        write_tres(name)


def main():
    with multiprocessing.Pool(2) as pool:
        pool.map(make_look, ("red", "teal"))
    for seed, (spell, (kind, colours, pair)) in enumerate(AURA.items()):
        paste_strip(aura(kind, colours, seed + 3)).save(f"{FX}/dragon_aura_{spell}.png")
        flash = flash_frames(96, ELEMENT_KEYS[pair[0]], ELEMENT_KEYS[pair[1]], 2.0)
        paste_strip(flash).save(f"{FX}/fusion_flash_{spell}.png")


if __name__ == "__main__":
    main()
