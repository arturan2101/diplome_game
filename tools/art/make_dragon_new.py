"""The four dragons added on 2026-12-27: wyvern, frill, beast, serpent. For each one the baby
(plain and in the four elements) and the grown fusion form in the colours of the nine fused
spells.

Input, tools/art/dragon_src/ (PixelLab: create_image_pro concepts chosen by the author,
rotate_image for the four views, pixminimax for one wing beat of 8 frames):
- <id>_baby/<dir>_<n>.png: 48x48; <id>/<dir>_<n>.png: 112x112. Frame 0 = the base view.

Every frame gets frame 0's head pasted back at the head's measured offset (no flicker), then
its parts (body, wing, accent = horns and flames) take the look's colour ramps. The wyvern's
wings share hues with its body, so they are told apart by the body's place in frame 0.

Output, assets/art/characters/dragon/ (pivot = frame centre everywhere, 10 fps, loops):
- dragon_<id>_fly_<down|right|up|left>.png, dragon_<id>_<element>_fly_<...>.png: strips of
  8 frames of 56x56, with dragon_<id>_frames.tres, dragon_<id>_<element>_frames.tres.
- dragon_<id>_fusion_<spell id>.png: 768x384, 8 frames of 96x96 per row, rows fly_down /
  fly_right / fly_up / fly_left, with dragon_<id>_fusion_<spell id>_frames.tres.

Run from the project root: python tools/art/make_dragon_new.py
"""
import colorsys
import multiprocessing
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_dragon_elements as elements  # noqa: E402
from make_dragon_grown import LOOKS, lum, ramp_at  # noqa: E402

SRC = "tools/art/dragon_src"
OUT = "assets/art/characters/dragon"
IDS = ["wyvern", "frill", "beast", "serpent"]
VIEWS = [("south", "down"), ("east", "right"), ("north", "up"), ("west", "left")]
FRAMES, FPS = 8, 10
BABY, GROWN = 56, 96

# Head boxes (x0, y0, x1, y1) in frame 0: grown (112x112) and baby (48x48).
HEAD = {
    "wyvern": {"south": (48, 38, 62, 53), "east": (58, 41, 71, 54), "north": (50, 37, 62, 50), "west": (41, 41, 54, 54)},
    "frill": {"south": (48, 31, 65, 45), "east": (58, 30, 72, 45), "north": (50, 28, 63, 42), "west": (41, 30, 55, 45)},
    "beast": {"south": (48, 48, 66, 77), "east": (74, 39, 93, 67), "north": (47, 27, 65, 39), "west": (18, 39, 38, 68)},
    "serpent": {"south": (48, 23, 66, 47), "east": (62, 22, 84, 44), "north": (50, 21, 63, 40), "west": (29, 21, 52, 45)},
}
BABY_HEAD = {
    "wyvern": {"south": (15, 16, 29, 30), "east": (26, 14, 40, 28), "north": (18, 14, 29, 26), "west": (7, 14, 21, 28)},
    "frill": {"south": (18, 14, 30, 27), "east": (26, 13, 35, 25), "north": (18, 10, 29, 21), "west": (12, 12, 22, 25)},
    "beast": {"south": (13, 15, 29, 30), "east": (28, 14, 40, 28), "north": (18, 14, 30, 25), "west": (8, 14, 20, 29)},
    "serpent": {"south": (16, 11, 31, 26), "east": (27, 9, 39, 24), "north": (18, 9, 30, 22), "west": (9, 8, 21, 24)},
}
# Views whose head is left as drawn: the cub's mane moves softly and has no face to flicker.
UNLOCKED = {("beast_baby", "north")}
# Where the element detail stands in frame 0 of the baby: the top of the head.
ANCHOR = {
    "wyvern": {"south": (22, 17), "east": (34, 17), "north": (23, 16), "west": (13, 17)},
    "frill": {"south": (24, 16), "east": (30, 14), "north": (23, 12), "west": (17, 13)},
    "beast": {"south": (21, 15), "east": (32, 16), "north": (24, 13), "west": (15, 16)},
    "serpent": {"south": (23, 14), "east": (33, 13), "north": (24, 12), "west": (15, 13)},
}
# Element ramps (body, wing, accent), dark to light: the colours of the first two dragons.
ELEMENT_RAMPS = {
    "fire": (["4a0c10", "961e1c", "d8402a", "ff7a44"], ["c84a10", "ff9a20", "ffd860"], ["e09020", "ffd050", "fff4b0"]),
    "water": (["14104a", "2c3496", "4a7ad8", "8ec8f4"], ["1aa0c8", "40e0f0", "c0ffff"], ["8ab8e8", "d0f0ff", "ffffff"]),
    "air": (["16403a", "3a8a76", "78ccb0", "d8fbec"], ["5a92c0", "94c8ec", "e4f6ff"], ["c8e8f0", "f0fbff", "ffffff"]),
    "earth": (["2e2216", "5c4630", "8c7252", "baa07a"], ["2e4a1e", "4e7a2c", "8ab84c"], ["b89850", "e4cc88", "fff0c0"]),
}
DETAIL = {
    "wyvern": {"fire": elements.draw_flame}, "frill": {"fire": elements.draw_crown},
    "beast": {"fire": elements.draw_flame}, "serpent": {"fire": elements.draw_crown},
}
SHARED_DETAIL = {"water": elements.draw_bubbles, "air": elements.draw_feathers, "earth": elements.draw_sprout}

# The grown wyvern's body in frame 0 (boxes) and its tail in every frame (one box or None).
WYVERN_BODY = {
    "south": [(48, 38, 62, 56), (50, 56, 60, 90), (46, 70, 64, 84)],
    "east": [(56, 41, 73, 57), (56, 57, 66, 90)],
    "north": [(50, 37, 62, 56), (51, 56, 61, 86), (47, 70, 65, 84)],
    "west": [(39, 41, 55, 57), (45, 57, 56, 90)],
}
_LOW, _MID = (40, 66, 78, 95), (50, 78, 76, 95)
WYVERN_TAIL = {
    "south": [_LOW, _LOW, _MID, _MID, (50, 81, 73, 95), _MID, (50, 70, 76, 95), _LOW],
    "north": [(28, 66, 56, 95)] * 3 + [(28, 79, 56, 95), (28, 82, 56, 95), (22, 78, 56, 95),
                                       (28, 70, 56, 95), (28, 66, 56, 95)],
    "east": [(30, 72, 58, 95)] * 3 + [(30, 81, 58, 95), (30, 79, 51, 88), (30, 80, 54, 88),
                                      (30, 73, 58, 95), (30, 73, 58, 95)],
    "west": [(52, 70, 78, 95)] * 3 + [(56, 78, 78, 95), None, (60, 84, 78, 95), (52, 74, 78, 95), (52, 70, 78, 95)],
}

# Where the near wing covers the hip: nothing here is body.
WYVERN_WING_OVER = {("east", 4): (48, 63, 66, 95), ("east", 5): (48, 62, 71, 92)}


def hsv(p):
    h, s, v = colorsys.rgb_to_hsv(p[0] / 255, p[1] / 255, p[2] / 255)
    return h * 360, s, v


def inside(box, x, y):
    return box is not None and box[0] <= x <= box[2] and box[1] <= y <= box[3]


def head_shift(frame, base, box):
    """The head's offset in this frame against frame 0: the best match of its pixels."""
    cells = [(x, y, base.getpixel((x, y))) for y in range(box[1], box[3] + 1) for x in range(box[0], box[2] + 1)]
    cells = [c for c in cells if c[2][3]]
    best = None
    for dy in range(-7, 4):
        for dx in range(-3, 4):
            score = abs(dx) + abs(dy)  # ties go to the smallest move
            for x, y, p in cells:
                fx, fy = x + dx, y + dy
                q = frame.getpixel((fx, fy)) if 0 <= fx < frame.width and 0 <= fy < frame.height else (0, 0, 0, 0)
                score += sum(abs(p[k] - q[k]) for k in range(4))
            if best is None or score < best[0]:
                best = (score, dx, dy)
    return best[1], best[2]


def load(folder, boxes):
    """{view: (8 frames with the head of frame 0, the head's shift in each)}"""
    out = {}
    for view, _ in VIEWS:
        frames = [Image.open(f"{SRC}/{folder}/{view}_{n}.png").convert("RGBA") for n in range(FRAMES)]
        base, box = frames[0].copy(), boxes[view]
        shifts = []
        for frame in frames:
            dx, dy = head_shift(frame, base, box)
            shifts.append((dx, dy))
            if (folder, view) in UNLOCKED:
                continue
            for y in range(box[1], box[3] + 1):
                for x in range(box[0], box[2] + 1):
                    p = base.getpixel((x, y))
                    if p[3]:
                        frame.putpixel((x + dx, y + dy), p)
        out[view] = (frames, shifts)
        print(folder, view, "head", shifts)
    return out


def is_keep(h, s, v):
    """Outline, eyes, teeth."""
    return v < 0.14 or (s < 0.2 and v > 0.7)


def part_by_hue(who, p, on_head):
    h, s, v = hsv(p)
    if is_keep(h, s, v):
        return "keep"
    if who == "wyvern_baby":
        return "accent" if 34 <= h <= 75 else "wing" if 13 <= h < 34 and not on_head else "body"
    if who == "frill_baby":
        return "body" if 230 <= h <= 330 else "accent" if 36 <= h <= 75 else "wing"
    if 75 <= h <= 300:
        return "body"
    return "accent" if 36 <= h <= 75 else "wing"


def wyvern_parts(view, n, frame, base, shift):
    """The grown wyvern: a red pixel is body where frame 0's body lies and looks alike, or in
    the tail's box; every other red pixel is wing. A flame and its rim are accent."""
    px, first = frame.load(), base.load()
    flame = set()
    for y in range(frame.height):
        for x in range(frame.width):
            h, s, v = hsv(px[x, y])
            if px[x, y][3] and 30 <= h <= 65 and s > 0.78 and v > 0.85:
                flame |= {(x + i, y + j) for i in (-2, -1, 0, 1, 2) for j in range(-7, 2)}
    tail = WYVERN_TAIL[view][n]
    cells = []
    for y in range(frame.height):
        for x in range(frame.width):
            p = px[x, y]
            if not p[3]:
                continue
            h, s, v = hsv(p)
            if is_keep(h, s, v):
                part = "keep"
            elif 26 <= h <= 70 or ((x, y) in flame and h > 9 and v > 0.83):
                part = "accent"
            else:
                bx, by = x - shift[0], y - shift[1]
                same = False
                covered = inside(WYVERN_WING_OVER.get((view, n)), x, y)
                if not covered and any(inside(b, bx, by) for b in WYVERN_BODY[view]):
                    q = first[bx, by]
                    same = q[3] and sum(abs(p[k] - q[k]) for k in range(3)) < 110
                part = "body" if same or (inside(tail, x, y) and not covered) else "wing"
            cells.append((x, y, p, part))
    return cells


def split(who, loaded):
    """Every frame as (x, y, pixel, part) cells and the brightness range of each part."""
    parts, values = {}, {"body": [], "wing": [], "accent": []}
    for view, (frames, shifts) in loaded.items():
        for n, frame in enumerate(frames):
            if who == "wyvern":
                cells = wyvern_parts(view, n, frame, frames[0], shifts[n])
            else:
                box = BABY_HEAD["wyvern"][view]  # only the baby wyvern needs it: orange glints on the head
                dx, dy = shifts[n]
                cells = [(x, y, p, part_by_hue(who, p, inside(box, x - dx, y - dy))) for y in range(frame.height)
                         for x in range(frame.width) if (p := frame.getpixel((x, y)))[3]]
            parts[(view, n)] = cells
            for _, _, p, part in cells:
                if part != "keep":
                    values[part].append(lum(p))
    ranges = {}
    for part, found in values.items():
        found.sort()
        ranges[part] = (found[int(len(found) * 0.02)], found[int(len(found) * 0.98)])
    return parts, ranges


def recolor(cells, ranges, ramps, size, target):
    """The recoloured frame on a target x target canvas, centre on centre."""
    img = Image.new("RGBA", (target, target))
    by_part = dict(zip(("body", "wing", "accent"), ramps))
    o = (target - size) // 2
    for x, y, p, part in cells:
        colour = p
        if part != "keep":
            lo, hi = ranges[part]
            colour = ramp_at(by_part[part], (lum(p) - lo) / max(1, hi - lo))
        if not (0 <= x + o < target and 0 <= y + o < target):
            raise ValueError(f"pixel outside the {target} px frame: {x}, {y}")
        img.putpixel((x + o, y + o), colour)
    return img


def write_tres(name, sheets, size):
    """SpriteFrames: sheets = [(file name, row)] for the four directions."""
    files = list(dict.fromkeys(f for f, _ in sheets))
    lines = [f'[gd_resource type="SpriteFrames" load_steps={1 + len(files) + 4 * FRAMES} format=3]', ""]
    lines += [f'[ext_resource type="Texture2D" path="res://{OUT}/{f}.png" id="s{k}"]' for k, f in enumerate(files)]
    lines.append("")
    blocks = []
    for (_, direction), (file, row) in zip(VIEWS, sheets):
        for i in range(FRAMES):
            lines += [f'[sub_resource type="AtlasTexture" id="{direction}{i}"]',
                      f'atlas = ExtResource("s{files.index(file)}")',
                      f"region = Rect2({i * size}, {row * size}, {size}, {size})", ""]
        cells = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("%s%d")\n}' % (direction, i)
                          for i in range(FRAMES))
        blocks.append('{\n"frames": [%s],\n"loop": true,\n"name": &"fly_%s",\n"speed": %.1f\n}'
                      % (cells, direction, FPS))
    lines += ["[resource]", "animations = [%s]" % ", ".join(blocks), ""]
    with open(f"{OUT}/{name}_frames.tres", "w", encoding="utf-8", newline="\n") as file:
        file.write("\n".join(lines))


def save_baby(name, frames):
    sheets = []
    for view, direction in VIEWS:
        strip = Image.new("RGBA", (BABY * FRAMES, BABY))
        for n in range(FRAMES):
            strip.paste(frames[(view, n)], (n * BABY, 0))
        strip.save(f"{OUT}/{name}_fly_{direction}.png")
        sheets.append((f"{name}_fly_{direction}", 0))
    write_tres(name, sheets, BABY)


def make_baby(who):
    loaded = load(f"{who}_baby", BABY_HEAD[who])
    parts, ranges = split(f"{who}_baby", loaded)
    o = (BABY - 48) // 2
    plain = {}
    for view, (frames, _) in loaded.items():
        for n, frame in enumerate(frames):
            plain[(view, n)] = Image.new("RGBA", (BABY, BABY))
            plain[(view, n)].paste(frame, (o, o))
    save_baby(f"dragon_{who}", plain)
    for element, ramps in ELEMENT_RAMPS.items():
        detail = DETAIL[who].get(element) or SHARED_DETAIL[element]
        looks = {}
        for view, (_, shifts) in loaded.items():
            ax, ay = ANCHOR[who][view]
            for n, (dx, dy) in enumerate(shifts):
                img = recolor(parts[(view, n)], ranges, ramps, 48, BABY)
                layer = Image.new("RGBA", (BABY, BABY))
                detail(layer, ax + dx + o, ay + dy + o, view, n)
                img.alpha_composite(layer)
                looks[(view, n)] = img
        save_baby(f"dragon_{who}_{element}", looks)


def make_grown(who):
    parts, ranges = split(who, load(who, HEAD[who]))
    for spell, ramps in LOOKS.items():
        name = f"dragon_{who}_fusion_{spell}"
        sheet = Image.new("RGBA", (GROWN * FRAMES, GROWN * 4))
        for row, (view, _) in enumerate(VIEWS):
            for n in range(FRAMES):
                sheet.paste(recolor(parts[(view, n)], ranges, ramps, 112, GROWN), (n * GROWN, row * GROWN))
        sheet.save(f"{OUT}/{name}.png")
        write_tres(name, [(name, row) for row in range(4)], GROWN)


def run(job):
    kind, who = job
    (make_baby if kind == "baby" else make_grown)(who)


def main():
    with multiprocessing.Pool() as pool:
        pool.map(run, [(kind, who) for kind in ("grown", "baby") for who in IDS], chunksize=1)


if __name__ == "__main__":
    main()
