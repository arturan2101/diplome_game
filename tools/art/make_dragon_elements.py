"""Build the dragon companion's element looks (fire, water, air, earth) for both variants.

Input: the head-locked flight cycles of tools/art/dragon_src/<variant>/ (see import_dragons.py).
Every frame is recoloured for the element, then an animated element detail is drawn on the
head (6 detail frames; a cycle of n frames uses frames 0..n-1, so the detail loops with the
wing beat). The detail is placed at the head's offset in that frame, so it sits on the head
and does not flicker.

Looks (approved by the author, 2026-12-25):
- red:  fire = the original colours + a flame on the head (outline 8a2a0e);
        water = deep indigo with cyan frills (W3) + rising bubbles;
        air = light jade with white (A3) + two fluttering feathers and a wind streak;
        earth = brown with green (hue shift) + a swaying two-leaf sprout.
- teal: fire = crimson with gold frills (P3) + a crown of three small flames;
        water = W3 + bubbles; air = A3 with pale blue frills + feathers;
        earth = brown with moss frills + sprout. (The teal's big frills take a contrasting
        colour where the detail would get lost on them.)

Output (assets/art/characters/dragon/):
- dragon_<variant>_<element>_fly_<down|right|up|left>.png: strips of 40x40 frames, the
  centre of the 32x32 base view at the frame centre (same layout as dragon_<variant>_fly_*).
- dragon_<variant>_<element>_frames.tres: SpriteFrames, animations fly_down / fly_right /
  fly_up / fly_left, same frame counts and speeds as dragon_<variant>_frames.tres.

Run: python tools/art/make_dragon_elements.py
"""
import colorsys
import glob
import os
import re

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "tools", "art", "dragon_src")
OUT = os.path.join(ROOT, "assets", "art", "characters", "dragon")
RES = "res://assets/art/characters/dragon"
CANVAS = 40
PAD = 8
VIEWS = ["south", "east", "north", "west"]
NAMES = {"south": "down", "east": "right", "north": "up", "west": "left"}
ELEMENTS = ["fire", "water", "air", "earth"]
FPS = {"red": {"south": 8, "east": 8, "north": 8, "west": 8},
       "teal": {"south": 10, "east": 10, "north": 8, "west": 10}}


def hx(s: str) -> tuple:
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


# --- Recolour ---------------------------------------------------------------------------
# Pixels fall into three classes by hue: body (skin), accent (belly, frills, horns) and keep
# (outline, eyes, teeth: dark or grey pixels).

def _class(variant: str, r: int, g: int, b: int) -> str:
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    if v < 0.12 or s < 0.12:
        return "keep"
    hd = h * 360
    if variant == "red":
        return "accent" if 30 <= hd <= 70 else "body"
    return "body" if 160 <= hd <= 220 else "accent"


# Hue shift (red earth): (body hue, sat x, val x, accent hue, sat x, val x).
HUE_EARTH = (32, 0.65, 0.80, 85, 0.75, 0.95)


def recolor_hue(img: Image.Image, variant: str, spec: tuple) -> Image.Image:
    bh, bs, bv, ah, as_, av = spec
    out = img.convert("RGBA").copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            c = _class(variant, r, g, b)
            if c == "keep":
                continue
            if c == "body":
                nh, ns, nv = bh / 360, min(1, s * bs), min(1, v * bv)
            else:
                nh, ns, nv = ah / 360, min(1, s * as_), min(1, v * av)
            rr, gg, bb = colorsys.hsv_to_rgb(nh % 1, ns, nv)
            px[x, y] = (int(rr * 255), int(gg * 255), int(bb * 255), a)
    return out


# Ramp recolour: a pixel's brightness inside its class picks a colour on the ramp, so the
# shading survives. (body ramp, accent ramp), dark to light.
RAMPS = {
    "water": (["14104a", "2c3496", "4a7ad8", "8ec8f4"], ["1aa0c8", "40e0f0", "c0ffff"]),
    "air": (["16403a", "3a8a76", "78ccb0", "d8fbec"], ["c8e8f0", "f0fbff", "ffffff"]),
}
TEAL_RAMPS = {
    "fire": (["3a0a12", "781a20", "b43026", "e2603a"], ["e07418", "ffb03a", "ffe68a"]),
    "water": RAMPS["water"],
    "air": (RAMPS["air"][0], ["5a92c0", "94c8ec", "d4ecff"]),
    "earth": (["2e2216", "5c4630", "8c7252", "baa07a"], ["2e4a1e", "4e7a2c", "7aa444"]),
}


def _lum(r: int, g: int, b: int) -> float:
    return 0.299 * r + 0.587 * g + 0.114 * b


def _ramp_at(stops: list, t: float) -> tuple:
    t = max(0.0, min(1.0, t))
    n = len(stops) - 1
    i = min(int(t * n), n - 1)
    f = t * n - i
    a, b = hx(stops[i]), hx(stops[i + 1])
    return tuple(int(a[k] + (b[k] - a[k]) * f) for k in range(3))


_ranges: dict = {}


def class_ranges(variant: str) -> dict:
    """Brightness range of each class over the four base views (the ramp's ends)."""
    if variant not in _ranges:
        rng = {"body": [255, 0], "accent": [255, 0]}
        for view in VIEWS:
            img = Image.open(os.path.join(SRC, variant, f"base_{view}.png")).convert("RGBA")
            for r, g, b, a in img.getdata():
                if a == 0:
                    continue
                c = _class(variant, r, g, b)
                if c == "keep":
                    continue
                lum = _lum(r, g, b)
                rng[c][0] = min(rng[c][0], lum)
                rng[c][1] = max(rng[c][1], lum)
        _ranges[variant] = rng
    return _ranges[variant]


def recolor_ramp(img: Image.Image, variant: str, ramps: tuple) -> Image.Image:
    body, accent = ramps
    ranges = class_ranges(variant)
    out = img.convert("RGBA").copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            c = _class(variant, r, g, b)
            if c == "keep":
                continue
            lo, hi = ranges[c]
            t = (_lum(r, g, b) - lo) / max(1, hi - lo)
            px[x, y] = _ramp_at(body if c == "body" else accent, t) + (a,)
    return out


def recolor(img: Image.Image, variant: str, element: str) -> Image.Image:
    if variant == "teal":
        return recolor_ramp(img, variant, TEAL_RAMPS[element])
    if element == "fire":
        return img.convert("RGBA").copy()
    if element == "earth":
        return recolor_hue(img, variant, HUE_EARTH)
    return recolor_ramp(img, variant, RAMPS[element])


# --- Head details -----------------------------------------------------------------------
# Palettes: K outline, 1 light, 2 mid, 3 dark, S stem.
PAL = {
    "fire": {"1": "fffbe0", "2": "ffd84a", "3": "ff9a1e", "K": "8a2a0e"},
    "water": {"1": "eaffff", "2": "6ad8f8", "3": "2c6cc8", "K": "0e0c34"},
    "air": {"1": "ffffff", "2": "bff4ff", "3": "6ab8d0", "K": "10302a"},
    "sprout": {"1": "d0f080", "2": "8ac040", "3": "4a8030", "K": "14240c", "S": "6a5a3a"},
}
# Top of the head (x, y) in base-view coordinates: details stand on it.
ANCHOR = {
    "red": {"south": (14, 10), "north": (14, 10), "east": (19, 10), "west": (12, 10)},
    "teal": {"south": (13, 8), "north": (14, 6), "east": (20, 9), "west": (9, 9)},
}

FLAME = [  # red: one flame, it stands on the head's top outline
    ["...K...", "..K1K..", "..K1K..", ".K121K.", ".K121K.", "K12321K", "K23332K"],
    [".......", "....K..", "...K1K.", "..K12K.", ".K121K.", "K12221K", "K23332K"],
    [".......", ".......", ".K...K.", "K1K.K1K", "K12K21K", "K12221K", "K23332K"],
    [".......", "..K....", ".K1K...", ".K21K..", ".K121K.", "K12221K", "K23332K"],
    ["...1...", ".......", "...K...", "..K1K..", ".K121K.", "K12321K", "K23332K"],
    ["....1..", ".......", "..K.K..", ".K1K1K.", ".K121K.", "K12321K", "K23332K"],
]
SMALL_FLAME = [  # teal: three of these make the crown
    ["..K..", ".K1K.", ".K1K.", "K121K", ".K3K."],
    ["...K.", "..K1K", ".K12K", "K121K", ".K3K."],
    [".....", ".K.K.", "K1K1K", "K121K", ".K3K."],
    [".K...", "K1K..", "K21K.", "K121K", ".K3K."],
    ["..1..", "..K..", ".K1K.", "K121K", ".K3K."],
    [".....", "..K..", ".K1K.", "K121K", ".K3K."],
]
BUBBLES = [  # (dx, dy from the head top, 3 = ring, 1 = dot)
    [(0, -3, 3)],
    [(0, -5, 3), (-3, -2, 1)],
    [(1, -7, 3), (-3, -4, 3)],
    [(0, -9, 1), (2, -9, 1), (-2, -6, 3), (2, -3, 1)],
    [(-3, -8, 3), (3, -5, 3)],
    [(-3, -10, 1), (-1, -10, 1), (3, -7, 1), (0, -3, 1)],
]
_FEATHERS_OPEN = ["K.........K", "1K.......K1", "K1K.....K1K", ".K1K...K1K.", "..K1K.K1K..", "...K2K2K..."]
_FEATHERS_MID = [".K.......K.", "K1K.....K1K", ".K1K...K1K.", ".K11K.K11K.", "..K1K.K1K..", "...K2K2K..."]
_FEATHERS_UP = ["...........", "KK.......KK", "K1KK...KK1K", ".K11K.K11K.", "..K1K.K1K..", "...K2K2K..."]
FEATHERS = [_FEATHERS_OPEN, _FEATHERS_MID, _FEATHERS_UP, _FEATHERS_MID, _FEATHERS_OPEN, _FEATHERS_OPEN]
WIND = [[(-7, -6), (-6, -6), (-5, -7)], [(-4, -7), (-3, -7), (-2, -8)], [(-1, -8), (0, -8), (1, -9)],
        [(2, -8), (3, -8), (4, -9)], [(5, -7), (6, -7), (7, -8)], []]
SPROUT = [
    ["K...K", "1K.K1", "K1S1K", ".KSK.", "..S.."],
    [".K..K", "K1KK1", ".K1SK", "..SK.", "..S.."],
    ["..K..", ".K1KK", ".K1S1", "..SKK", "..S.."],
    ["K..K.", "1KK1K", "KS1K.", ".KS..", "..S.."],
    ["K...K", "1K.K1", "K1S1K", ".KSK.", "..S.."],
    ["K...K", "1K.K1", "K1S1K", ".KSK.", "..S.."],
]


def _put(lay: Image.Image, x: int, y: int, colour: str) -> None:
    if 0 <= x < lay.width and 0 <= y < lay.height:
        lay.putpixel((x, y), hx(colour) + (255,))


def _put_rows(lay: Image.Image, rows: list, pal: dict, x0: int, y0: int) -> None:
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch != ".":
                _put(lay, x0 + i, y0 + j, pal[ch])


def _shear(rows: list, trail: int) -> list:
    """Side views: the shape leans back (trail -1 = left, +1 = right), more at the top."""
    h, w, pad = len(rows), len(rows[0]), 3
    out = []
    for j, row in enumerate(rows):
        s = trail * ((h - 1 - j) // 3)
        line = ["."] * (w + 2 * pad)
        for i, ch in enumerate(row):
            line[i + pad + s] = ch
        out.append("".join(line))
    return out


def _side(view: str) -> bool:
    return view in ("east", "west")


def _trail(view: str) -> int:
    return -1 if view == "east" else 1


def draw_flame(lay, ax, ay, view, k):
    pal = PAL["fire"]
    # close the head's top outline under the flame (the base view has gaps there)
    for dx in range(-2, 3):
        _put(lay, ax + dx + (-1 if view == "east" else 1 if view == "west" else 0), ay, pal["K"])
    rows = FLAME[k % 6]
    if _side(view):
        rows = _shear(rows, _trail(view))
        _put_rows(lay, rows, pal, ax - len(rows[0]) // 2 + _trail(view), ay - len(rows))
    else:
        _put_rows(lay, rows, pal, ax - len(rows[0]) // 2, ay - len(rows))


def _small_flame(lay, x, y, view, k):
    rows = SMALL_FLAME[k % 6]
    if _side(view):
        rows = _shear(rows, _trail(view))
    _put_rows(lay, rows, PAL["fire"], x - len(rows[0]) // 2, y - len(rows) + 1)


def draw_crown(lay, ax, ay, view, k):
    if _side(view):
        step = -3 if view == "east" else 3
        spots = [(0, 0, 0), (step, 1, 2), (2 * step, 2, 4)]
    else:
        spots = [(-3, 1, 2), (0, 0, 0), (3, 1, 4)]
    for dx, dy, phase in spots[::-1]:  # the tallest flame is drawn last, in front
        _small_flame(lay, ax + dx, ay - 1 + dy, view, k + phase)


def draw_bubbles(lay, ax, ay, view, k):
    pal = PAL["water"]
    for dx, dy, size in BUBBLES[k % 6]:
        if _side(view):
            dx += _trail(view) * (-dy // 4)  # bubbles drift back
        x, y = ax + dx, ay + dy
        if size == 1:
            _put(lay, x, y, pal["1"])
            continue
        for ox, oy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
            _put(lay, x + ox, y + oy, pal["2"])
        for ox, oy in [(-1, -1), (1, -1), (-1, 1), (1, 1)]:
            _put(lay, x + ox, y + oy, pal["K"])
        _put(lay, x, y - 1, pal["1"])


def draw_feathers(lay, ax, ay, view, k):
    pal = PAL["air"]
    rows = FEATHERS[k % 6]
    h = len(rows)
    if _side(view):
        rows = _shear(rows, _trail(view))
    _put_rows(lay, rows, pal, ax - len(rows[0]) // 2, ay - h + 1)
    for dx, dy in WIND[k % 6]:
        _put(lay, ax + (-dx if view == "east" else dx), ay + dy, pal["2"])


def draw_sprout(lay, ax, ay, view, k):
    rows = SPROUT[k % 6]
    if _side(view):
        rows = _shear(rows, _trail(view))
    _put_rows(lay, rows, PAL["sprout"], ax - len(rows[0]) // 2, ay - len(rows))


DETAIL = {
    "red": {"fire": draw_flame, "water": draw_bubbles, "air": draw_feathers, "earth": draw_sprout},
    "teal": {"fire": draw_crown, "water": draw_bubbles, "air": draw_feathers, "earth": draw_sprout},
}


# --- Frames -----------------------------------------------------------------------------

def load_cycle(variant: str, view: str) -> list:
    paths = glob.glob(os.path.join(SRC, variant, f"{view}_*.png"))
    paths.sort(key=lambda p: int(re.findall(r"_(\d+)\.png$", p)[0]))
    return [Image.open(p).convert("RGBA") for p in paths]


def head_offset(variant: str, view: str, frame: Image.Image) -> tuple:
    """Where the base view's origin lies in this frame: the head pixels match there."""
    base = Image.open(os.path.join(SRC, variant, f"base_{view}.png")).convert("RGBA")
    ax, ay = ANCHOR[variant][view]
    box = [(x, y) for y in range(ay, ay + 7) for x in range(ax - 4, ax + 5)
           if 0 <= x < 32 and base.getpixel((x, y))[3]]
    o = (frame.width - 32) // 2
    best = None
    for dy in range(-4, 4):
        for dx in range(-2, 3):
            score = 0
            for x, y in box:
                fx, fy = x + o + dx, y + o + dy
                q = frame.getpixel((fx, fy)) if 0 <= fx < frame.width and 0 <= fy < frame.height else (0, 0, 0, 0)
                p = base.getpixel((x, y))
                score += sum(abs(p[i] - q[i]) for i in range(4))
            if best is None or score < best[0]:
                best = (score, dx, dy)
    return best[1] + o, best[2] + o


def element_cycle(variant: str, view: str, element: str) -> list:
    out = []
    for k, frame in enumerate(load_cycle(variant, view)):
        ox, oy = head_offset(variant, view, frame)
        img = recolor(frame, variant, element)
        lay = Image.new("RGBA", (32 + 2 * PAD, 32 + 2 * PAD))
        ax, ay = ANCHOR[variant][view]
        DETAIL[variant][element](lay, ax + PAD, ay + PAD, view, k)
        big = Image.new("RGBA", (img.width + 2 * PAD, img.height + 2 * PAD))
        big.alpha_composite(img, (PAD, PAD))
        big.alpha_composite(lay, (ox, oy))
        # 40x40 frame with the base view's centre at its centre (as import_dragons.py)
        x0 = PAD + (frame.width - 32) // 2 - (CANVAS - 32) // 2
        out.append(big.crop((x0, x0, x0 + CANVAS, x0 + CANVAS)))
    return out


def write_strip(frames: list, path: str) -> None:
    strip = Image.new("RGBA", (CANVAS * len(frames), CANVAS))
    for i, frame in enumerate(frames):
        strip.alpha_composite(frame, (i * CANVAS, 0))
    strip.save(path)


def write_frames_tres(prefix: str, counts: dict, fps: dict, path: str) -> None:
    views = list(NAMES.items())
    lines = [f'[gd_resource type="SpriteFrames" load_steps={1 + len(views) + sum(counts.values())} format=3]', ""]
    for k, (_, name) in enumerate(views):
        lines.append(f'[ext_resource type="Texture2D" path="{RES}/{prefix}_fly_{name}.png" id="s{k}"]')
    lines.append("")
    for k, (view, name) in enumerate(views):
        for i in range(counts[view]):
            lines += [f'[sub_resource type="AtlasTexture" id="{name}{i}"]', f'atlas = ExtResource("s{k}")',
                      f"region = Rect2({i * CANVAS}, 0, {CANVAS}, {CANVAS})", ""]
    blocks = []
    for view, name in views:
        frames = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("%s%d")\n}' % (name, i)
                           for i in range(counts[view]))
        blocks.append('{\n"frames": [%s],\n"loop": true,\n"name": &"fly_%s",\n"speed": %.1f\n}'
                      % (frames, name, fps[view]))
    lines += ["[resource]", "animations = [%s]" % ", ".join(blocks), ""]
    with open(path, "w", encoding="utf-8", newline="\n") as file:
        file.write("\n".join(lines))


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    for variant in FPS:
        for element in ELEMENTS:
            prefix = f"dragon_{variant}_{element}"
            counts = {}
            for view, name in NAMES.items():
                frames = element_cycle(variant, view, element)
                counts[view] = len(frames)
                write_strip(frames, os.path.join(OUT, f"{prefix}_fly_{name}.png"))
            write_frames_tres(prefix, counts, FPS[variant], os.path.join(OUT, f"{prefix}_frames.tres"))
            print(prefix, counts)


if __name__ == "__main__":
    main()
