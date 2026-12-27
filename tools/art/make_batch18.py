"""Batch 18: new weapons, the shockwave skill, the dragon's nest, essence orbs, run boons
and the dragon's HUD pieces. Drawn in code with the 32-colour palette and the helpers of
make_world_props.py, make_combat_fx.py and make_ui_icons.py.

- War hammer: assets/art/weapons/hammer_{common,rare,legendary}.png (16x16);
  swing assets/art/fx/hammer_swing.png (64x64 x3, faces right, reach 28, 200 degrees);
  slam assets/art/fx/hammer_slam.png (80x80 x6, a dust ring over floor cracks, radius 36).
- Chakram: assets/art/weapons/chakram_{common,rare,legendary}.png (16x16);
  spinning projectile assets/art/weapons/chakram_spin.png (16x16 x4, the disc is 12 px).
- Shockwave skill: assets/art/ui/icon_shockwave.png (16x16);
  assets/art/fx/shockwave.png (112x112 x6, radius 52).
- Dragon nest: assets/art/level/dragon_nest_egg.png (32x32 x4, the egg rocks),
  dragon_nest_empty.png (32x32).
- Essence orbs: assets/art/pickups/essence_{fire,water,air,earth}.png (12x12 x4).
- Element switch flash: assets/art/fx/dragon_switch_{fire,water,air,earth}.png (48x48 x5).
- Run boons: assets/art/ui/boon_icons.png (16x16 x5: life steal, thorns, second wind,
  haste, swiftness); shop icon assets/art/ui/icon_essence_vial.png (16x16).
- HUD: assets/art/ui/dragon_ring.png (44x44, empty sockets), dragon_ring_fill.png and
  dragon_ring_glow.png (44x44 x4: fire, water, air, earth quarters), dragon_portraits.png
  (24x24, columns fire, water, air, earth; rows red, teal,
  wyvern, frill, beast, serpent), icon_dragon_switch.png (16x16).
Run from the project root: python tools/art/make_batch18.py
"""
import math
import os
import random
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_combat_fx import CRACKS, _rock  # noqa: E402
from make_ui_icons import line  # noqa: E402
from make_world_props import Grid, draw, slash, strip  # noqa: E402

UI, FX, WEAPONS = "assets/art/ui", "assets/art/fx", "assets/art/weapons"
LEVEL, PICKUPS, DRAGON = "assets/art/level", "assets/art/pickups", "assets/art/characters/dragon"
ELEMENTS = ["fire", "water", "air", "earth"]
# Palette keys of an element: white core, light, mid, dark.
ELEMENT_KEYS = {"fire": ("U", "Z", "q", "R"), "water": ("U", "L", "l", "j"),
                "air": ("U", "A", "a", "N"), "earth": ("U", "u", "c", "B")}
# Rarity accents: (light, mid, dark).
RARITY = {"common": ("U", "m", "S"), "rare": ("L", "l", "j"), "legendary": ("Z", "Y", "y")}


def paste_strip(frames):
    w, h = frames[0].size
    img = Image.new("RGBA", (w * len(frames), h))
    for i, frame in enumerate(frames):
        img.paste(frame, (w * i, 0))
    return img


def polar(c, radius, angle):
    return int(math.floor(c + math.cos(angle) * radius)), int(math.floor(c + math.sin(angle) * radius))


# --- War hammer -------------------------------------------------------------------------

def hammer(rarity):
    light, mid, dark = RARITY[rarity]
    g = Grid(16, 16)
    line(g, 2, 13, 9, 6, "B")
    line(g, 3, 13, 9, 7, "b")
    g.set(2, 13, mid)
    # The head lies across the handle: u runs along the head, v along the handle.
    for y in range(16):
        for x in range(16):
            u = ((x - 9.5) + (y - 5.5)) / math.sqrt(2)
            v = ((x - 9.5) - (y - 5.5)) / math.sqrt(2)
            if abs(u) > 4.6 or abs(v) > 2.5:
                continue
            if abs(u) > 3.2:            # the two striking faces
                key = "U" if u < 0 else "m"
            elif abs(u) < 1.1:          # the band in the rarity colour
                key = light if v > 0.6 else mid if v > -1.2 else dark
            else:
                key = "m" if v > 0.6 else "T" if v > -1.2 else "S"
            g.set(x, y, key)
    g.outline()
    return g.image()


def ring_wave(size, radii, keys, fade_keys, cracks=None, rocks=0, thick=4.0):
    """A ring running out from the centre; it breaks into arcs in the last frames.
    keys: (edge, middle, inner). cracks: (crack colour, faded colour) in the floor."""
    c = size / 2.0
    frames = []
    last = len(radii) - 1
    for i, radius in enumerate(radii):
        g = Grid(size, size)
        edge, middle, inner = keys if i < last - 1 else fade_keys
        t = thick if i < last - 1 else thick * 0.6
        gap = 0.0 if i < last - 2 else (0.25, 0.45, 0.7)[i - last + 2]
        for y in range(size):
            for x in range(size):
                dx, dy = x + 0.5 - c, y + 0.5 - c
                r = math.hypot(dx, dy)
                turn = (math.atan2(dy, dx) + math.pi) / math.tau * 10.0
                # Every arc tapers towards its ends.
                share = abs((turn + 0.15 * i) % 1.0 - 0.5) * 2.0
                if share > 1.0 - gap:
                    continue
                width = t * (1.0 if gap == 0.0 else max(0.35, 1.0 - share))
                if radius - width <= r <= radius:
                    g.set(x, y, edge if r > radius - 1.2 else middle if r > radius - width * 0.6 else inner)
        for k in range(rocks if i else 0):
            a = k * math.tau / rocks + 0.3
            x, y = polar(c, min(radius + 2, size / 2 - 4), a)
            _rock(g, x - 1, y - 1)
        g.outline()
        if cracks:
            floor_cracks(g, c, radius - t - 1, cracks[0] if i < last - 1 else cracks[1])
        frames.append(g.image())
    return paste_strip(frames)


def floor_cracks(g, c, reach, key):
    for a, share, bend in CRACKS:
        length = reach * share
        for step in range(2, int(length)):
            a2 = a + (bend * 0.35 if step > length * 0.5 else 0.0)
            zig = 0.9 if (step // 4) % 2 else -0.9
            x = int(round(c + math.cos(a2) * step - math.sin(a2) * zig))
            y = int(round(c + math.sin(a2) * step + math.cos(a2) * zig))
            if g.get(x, y) == ".":
                g.set(x, y, key)
            if step < length * 0.4 and g.get(x + 1, y) == ".":
                g.set(x + 1, y, key)


# --- Chakram ----------------------------------------------------------------------------

def chakram(rarity, turn=0.0, radius=6.6):
    """A flat ring with four curved blades; four-fold symmetry, so a quarter turn loops."""
    light, mid, dark = RARITY[rarity]
    g = Grid(16, 16)
    for y in range(16):
        for x in range(16):
            dx, dy = x - 7.5, y - 7.5
            r = math.hypot(dx, dy)
            a = (math.atan2(dy, dx) - turn) / math.tau * 4.0 + r * 0.05
            tooth = (a % 1.0)
            reach = radius - 2.2 * tooth
            if r > reach or r < 2.1:
                continue
            if r < 3.4:
                key = dark if dx + dy > 0 else mid
            elif r > reach - 1.3:
                key = "U" if dx + dy < 2 else "m"
            else:
                key = light if dx + dy < 0 else mid
            g.set(x, y, key)
    g.outline()
    return g.image()


# --- Shockwave skill --------------------------------------------------------------------

def icon_shockwave():
    g = Grid(16, 16)
    for y in range(16):
        for x in range(16):
            r = math.hypot(x - 7.5, y - 7.5)
            sector = abs(((math.atan2(y - 7.5, x - 7.5) / math.tau * 4.0) + 0.5) % 1.0 - 0.5)
            if r <= 1.6:
                g.set(x, y, "U")
            elif 3.0 <= r <= 4.3:
                g.set(x, y, "L")
            elif 5.5 <= r <= 7.0 and sector < 0.34:
                g.set(x, y, "l" if x + y > 15 else "L")
    g.outline()
    return g.image()


# --- Dragon nest ------------------------------------------------------------------------

EGG = """
....WWWW....
...WUUWWW...
..WUUWWWWm..
..WUWWWRRm..
.WUWWWWRRmm.
.WUWaaWWWmm.
.WWWaaWWWWm.
.WWWWWWWWmm.
.WWRWWWaamm.
.mWRRWWaamm.
..mWWWWWmm..
..mmWWWmmm..
...mmmmmm...
"""
SHELL_BACK = """
.oo......oo..
.WWo.oo.oWm..
.WUWoWWoWWmm.
.WUWWWWWWWmm.
.WUWRRWWWamm.
.WWWRRWWaamm.
..WWWWWWWmm..
"""


def _nest(content, shift=0, content_y=5):
    rng = random.Random(18)
    g = Grid(32, 32)
    cx, cy = 15.5, 24.0
    # Contact shadow on the bottom rows, then the bowl.
    for x in range(4, 28):
        g.set(x, 31, "d")
    for y in range(32):
        for x in range(32):
            d = ((x - cx) / 13.2) ** 2 + ((y - cy) / 7.0) ** 2
            if d <= 1.0:
                g.set(x, y, "B" if y < cy + 1 else "b")
    # Dark hollow.
    for y in range(32):
        for x in range(32):
            if ((x - cx) / 9.0) ** 2 + ((y - 20.5) / 3.4) ** 2 <= 1.0:
                g.set(x, y, "k")
    # Straw lining.
    for _ in range(16):
        x, y = rng.randint(8, 22), rng.randint(19, 23)
        if g.get(x, y) == "k":
            g.set(x, y, "y")
            g.set(x + 1, y, "Y" if rng.random() < 0.4 else "y")
    if content:
        rows = content.strip("\n").splitlines()
        body = Grid(32, 32)
        for j, row in enumerate(rows):
            for i, key in enumerate(row):
                if key != ".":
                    lean = shift if j < len(rows) // 2 else 0
                    body.set(10 + i + lean, content_y + j + 3, key)
        body.outline()
        for y in range(32):
            for x in range(32):
                if body.get(x, y) != ".":
                    g.set(x, y, body.get(x, y))
    # The front rim goes over the content; twigs lie along it.
    for y in range(22, 32):
        for x in range(32):
            d = ((x - cx) / 13.2) ** 2 + ((y - cy) / 7.0) ** 2
            hollow = ((x - cx) / 9.0) ** 2 + ((y - 20.5) / 3.4) ** 2
            if d <= 1.0 and hollow > 1.0:
                g.set(x, y, "B" if y < 26 else "b")
    for _ in range(34):
        a = rng.uniform(0.0, math.tau)
        x0 = cx + math.cos(a) * 11.0
        y0 = cy + math.sin(a) * 5.2
        slope = rng.choice([-0.5, 0.0, 0.5])
        key = rng.choice(["c", "B", "b", "c", "y"])
        for s in range(rng.randint(3, 6)):
            x, y = int(round(x0 + s - 2)), int(round(y0 + slope * (s - 2)))
            if g.get(x, y) in ("B", "b", "c", "y") and ((x - cx) / 9.0) ** 2 + ((y - 20.5) / 3.4) ** 2 > 1.0:
                g.set(x, y, key)
    # A few loose twigs stick out.
    for x, y, key in ((2, 21, "B"), (1, 20, "c"), (29, 22, "B"), (30, 21, "c"), (3, 27, "b"), (28, 27, "b")):
        g.set(x, y, key)
    g.outline()
    return g.image()


# --- Essence orbs and the switch flash --------------------------------------------------

def essence_orb(element, k):
    core, light, mid, dark = ELEMENT_KEYS[element]
    g = Grid(12, 12)
    radius = (3.4, 3.8, 3.4, 3.0)[k]
    for y in range(12):
        for x in range(12):
            dx, dy = x - 5.5, y - 5.5
            r = math.hypot(dx, dy)
            if r > radius:
                continue
            lit = math.hypot(dx + 1.0, dy + 1.0)
            g.set(x, y, core if lit < 1.2 else light if lit < 2.4 else mid if lit < 3.8 else dark)
    g.outline()
    # Two sparks circle the orb.
    for turn in (0.0, math.pi):
        a = turn + k * math.pi / 4 - 0.6
        g.set(int(round(5.5 + math.cos(a) * 5.4)), int(round(5.5 + math.sin(a) * 5.4)), light)
    return g.image()


def flash_frames(size, keys_a, keys_b, scale=1.0):
    """A burst that hides a change of look: a star, a full disc, then a torn ring and motes.
    The two halves of the motes take the two colours."""
    c = size / 2.0
    rng = random.Random(7)
    motes = [(rng.uniform(0, math.tau), rng.uniform(0.75, 1.1), rng.random()) for _ in range(int(16 * scale))]
    frames = []
    for i in range(5):
        g = Grid(size, size)
        big = 16.0 * scale
        for y in range(size):
            for x in range(size):
                dx, dy = x + 0.5 - c, y + 0.5 - c
                r = math.hypot(dx, dy)
                a = math.atan2(dy, dx)
                keys = keys_a if math.sin(a * 2.0 + 0.6) > 0 else keys_b
                if i == 0:
                    ray = big * (0.35 + 0.55 * abs(math.cos(a * 2.0)) ** 6)
                    if r < ray:
                        g.set(x, y, keys[0] if r < ray * 0.55 else keys[1])
                elif i == 1:
                    edge = big * (0.95 + 0.07 * math.sin(a * 8.0))
                    if r < edge:
                        g.set(x, y, keys[0] if r < edge * 0.68 else keys[1] if r < edge * 0.87 else keys[2])
                elif i == 2:
                    edge = big * (1.15 + 0.06 * math.sin(a * 8.0))
                    if edge * 0.66 < r < edge:
                        g.set(x, y, keys[0] if r < edge * 0.76 else keys[1] if r < edge * 0.9 else keys[2])
                elif i == 3:
                    edge = big * 1.28
                    if edge * 0.9 < r < edge and math.sin(a * 6.0) > -0.2:
                        g.set(x, y, keys[1] if math.sin(a * 6.0) > 0.4 else keys[2])
        if i >= 2:
            for n, (a, far, twinkle) in enumerate(motes):
                keys = keys_a if n % 2 else keys_b
                x, y = polar(c, big * far * (0.9 + 0.1 * i), a)
                if i == 4 and twinkle < 0.45:
                    continue
                g.set(x, y, keys[1])
                if i < 4 and twinkle > 0.5:
                    g.set(x + 1, y, keys[2])
        frames.append(g.image())
    return frames


# --- Icons ------------------------------------------------------------------------------

LIFE_STEAL = """
................
..oooo....oooo..
.oRRRRo..oRRRRo.
oRqqRRRooRRRRRRo
oRqZqRRRRRRRRRRo
oRqqRRRRRRRRRRRo
oRRRRRRRRRRRRRRo
.oRoooooooooRRo.
..oUUoRRRRoUUo..
..oWUoRRRRoUWo..
...oWoRRRRoWo...
...oWoRRRRoWo...
....o.oRRo.o....
.......oo.......
.......qR.......
.......oo.......
"""
THORNS = """
.......oo.......
......oUWo......
..oo..oWWo..oo..
.oUWooNNNNooWUo.
.oWWNNNnnNNNWWo.
..oNNNooooNNNo..
..oNNo....oNNo..
oooNno....onNooo
UWWNno....onNWWU
oooNno....onNooo
..oNNo....oNNo..
..oNNNooooNNNo..
.oWWNNNnnNNNWWo.
.oUWooNNNNooWUo.
..oo..oWWo..oo..
.......oo.......
"""
SECOND_WIND = """
................
.oo..........oo.
oUUo..oooo..oUUo
oUWWooqRRqooWWUo
oWUWUoqqRRoUWUWo
.oWWUWoRRoWUWWo.
.oUWWUooooUWWUo.
..oWWooqqooWWo..
...oooqqRRooo...
.....oqRRRo.....
.....oRRRRo.....
......oRRo......
.....o.oo.o.....
....oLo..oLo....
.....oLLLLo.....
......oooo......
"""
HASTE = """
................
....oooooo......
...oYZZZZYo.....
..oYWUUUUWYo....
.oYWUUoUUUWYo...
.oZUUUoUUUUZo...
.oZUUUoUUUUZooo.
.oZUUUooooUZoLo.
.oZUUUUUUUUZoLLo
.oYWUUUUUUWYolLL
..oYWUUUUWYoolLo
...oYZZZZYoolLo.
....ooooooolo.o.
..........oo....
................
................
"""
SWIFTNESS = """
................
.ooo..oooooo....
oUUWo.oBccBo....
.oWUWooBcBBo....
oUUUWWoBcBBo....
.oWWUWoBcBBo....
oUUWWooBcBBo....
.oWWo.oBcBBoo...
..oo.oBBcBBBBoo.
.....oBcBBBBBcBo
.....oBBBBBBBBBo
.....obbbbbbbbbo
.....oYYYYYYYYYo
......ooooooooo.
................
................
"""
VIAL = """
......oooo......
.....oBccBo.....
......oBBo......
.....oWUUWo.....
......oUWo......
......oUWo......
.....oUWWmo.....
....oUWWWWmo....
...oUqqWLLWmo...
...oqqZLLUllo...
..oUqZqLUlllmo..
..oWccAAAlammo..
..oWcuAAaaammo..
...occuuaamoo...
....oooooooo....
................
"""
DRAGON_SWITCH = """
................
.....oooooo.....
...ooUUUUUUoo...
..oUUooooooUUo..
..oUo..qq..oUo..
.oUo..qZZq.ooo..
.oUo..qqqqoUUUUo
.oo.ll....ooUUo.
..olLLl.aa..oo..
.oUoollaAAa.ooo.
oUUUUo.aaaa.oUo.
.oooo..cc...oUo.
..oUo.cuuc.oUo..
..oUUoooooooUo..
...ooUUUUUUoo...
.....oooooo.....
"""


# --- HUD ring and portraits -------------------------------------------------------------

RING = 44
# Quarter centres: fire on top, water right, earth at the bottom, air left (clockwise
# fire, water, earth, air is the switch order seen on a compass; the strip keeps the
# config's order fire, water, air, earth).
QUARTER = {"fire": -90.0, "water": 0.0, "earth": 90.0, "air": 180.0}


def _ring_pixels(inner, outer):
    c = (RING - 1) / 2.0
    for y in range(RING):
        for x in range(RING):
            dx, dy = x - c, y - c
            r = math.hypot(dx, dy)
            if inner <= r <= outer:
                yield x, y, r, math.degrees(math.atan2(dy, dx))


def _in_quarter(angle, element, half):
    return abs((angle - QUARTER[element] + 180.0) % 360.0 - 180.0) <= half


def dragon_ring():
    g = Grid(RING, RING)
    c = (RING - 1) / 2.0
    for y in range(RING):
        for x in range(RING):
            if math.hypot(x - c, y - c) <= 15.0:
                g.set(x, y, "k")
    for x, y, r, angle in _ring_pixels(14.5, 21.0):
        lit = x + y < RING - 1
        g.set(x, y, "T" if lit and r > 19.8 else "S" if lit else "e" if r > 19.8 else "f")
    for element in ELEMENTS:
        for x, y, _, angle in _ring_pixels(15.8, 19.4):
            if _in_quarter(angle, element, 38.0):
                g.set(x, y, "o")
    for deg in (45, 135, 225, 315):     # gold studs between the sockets
        a = math.radians(deg)
        x, y = int(round(c + math.cos(a) * 17.6)), int(round(c + math.sin(a) * 17.6))
        for dx, dy, key in ((0, 0, "Z"), (1, 0, "Y"), (0, 1, "Y"), (-1, 0, "Y"), (0, -1, "Y")):
            g.set(x + dx, y + dy, key)
    g.outline()
    return g.image()


def dragon_ring_fill(element, glow):
    core, light, mid, dark = ELEMENT_KEYS[element]
    g = Grid(RING, RING)
    if glow:
        for x, y, r, angle in _ring_pixels(14.6, 20.6):
            if _in_quarter(angle, element, 42.0) and not (15.8 <= r <= 19.4 and _in_quarter(angle, element, 38.0)):
                g.set(x, y, core)
        return g.image()
    for x, y, r, angle in _ring_pixels(15.8, 19.4):
        if _in_quarter(angle, element, 38.0):
            g.set(x, y, light if r > 18.2 else mid if r > 16.8 else dark)
    return g.image()


# Head crop (x, y) of the first fly_down frame, 24x24, detail included.
# Row order = the order of the dragons in the game; wyvern to serpent: make_dragon_new.py.
PORTRAIT_AT = {"red": (6, 1), "teal": (5, 2), "wyvern": (14, 15), "frill": (16, 12), "beast": (13, 14),
               "serpent": (15, 11)}


def dragon_portraits():
    sheet = Image.new("RGBA", (24 * 4, 24 * len(PORTRAIT_AT)))
    for row, look in enumerate(PORTRAIT_AT):
        x0, y0 = PORTRAIT_AT[look]
        for col, element in enumerate(ELEMENTS):
            src = Image.open(f"{DRAGON}/dragon_{look}_{element}_fly_down.png").convert("RGBA")
            head = src.crop((x0, y0, x0 + 24, y0 + 24))
            # Round it off so it sits inside the ring's 30 px window.
            for y in range(24):
                for x in range(24):
                    if math.hypot(x - 11.5, y - 11.5) > 13.2:
                        head.putpixel((x, y), (0, 0, 0, 0))
            sheet.paste(head, (col * 24, row * 24))
    return sheet


def main():
    for rarity in RARITY:
        hammer(rarity).save(f"{WEAPONS}/hammer_{rarity}.png")
        chakram(rarity).save(f"{WEAPONS}/chakram_{rarity}.png")
    paste_strip([chakram("common", k * math.tau / 16, 6.2) for k in range(4)]).save(f"{WEAPONS}/chakram_spin.png")
    slash(64, 28, 200, 9.0, ("U", "m", "T")).save(f"{FX}/hammer_swing.png")
    ring_wave(80, [9, 17, 25, 31, 35, 36], ("U", "W", "c"), ("m", "T", "e"), ("k", "s"), 10, 5.0).save(
        f"{FX}/hammer_slam.png")
    icon_shockwave().save(f"{UI}/icon_shockwave.png")
    ring_wave(112, [14, 25, 35, 43, 49, 52], ("U", "L", "l"), ("L", "l", "j"), None, 0, 6.0).save(
        f"{FX}/shockwave.png")
    paste_strip([_nest(EGG, s) for s in (0, -1, 0, 1)]).save(f"{LEVEL}/dragon_nest_egg.png")
    _nest(SHELL_BACK, 0, 11).save(f"{LEVEL}/dragon_nest_empty.png")
    for element in ELEMENTS:
        keys = ELEMENT_KEYS[element]
        paste_strip([essence_orb(element, k) for k in range(4)]).save(f"{PICKUPS}/essence_{element}.png")
        paste_strip(flash_frames(48, keys, keys)).save(f"{FX}/dragon_switch_{element}.png")
    strip([LIFE_STEAL, THORNS, SECOND_WIND, HASTE, SWIFTNESS], 16, 16).save(f"{UI}/boon_icons.png")
    draw(VIAL, 16, 16).save(f"{UI}/icon_essence_vial.png")
    draw(DRAGON_SWITCH, 16, 16).save(f"{UI}/icon_dragon_switch.png")
    dragon_ring().save(f"{UI}/dragon_ring.png")
    paste_strip([dragon_ring_fill(e, False) for e in ELEMENTS]).save(f"{UI}/dragon_ring_fill.png")
    paste_strip([dragon_ring_fill(e, True) for e in ELEMENTS]).save(f"{UI}/dragon_ring_glow.png")
    dragon_portraits().save(f"{UI}/dragon_portraits.png")


if __name__ == "__main__":
    main()
