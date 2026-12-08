"""Fire floor style, version 2 (an experiment, not wired in): columnar basalt.

The fire ruins stand on cooled lava that cracked into hexagonal basalt columns. Floor,
wall tops and wall fronts are drawn from that idea instead of being the ruins tiles
recoloured (tools/art/make_depth_styles.py, version 1). Same slot layout as every style
atlas (docs/art-assets.md): 0-2 floor (0 plain, 1 a glowing seam, 2 a cracked ash cell),
3 wall front, 4 wall top, 5 cover block, 6 cracked wall front, 7 cracked wall top,
8 wall front with a lava seam, 9 wall side (= the wall top, which repeats seamlessly).

Backdrops, 128x128, seamless:
  chasm   looking down into a dark chasm: smoke, faint lava rivers far below, embers
  columns the tops of basalt columns at many heights with lava glowing in the gaps

Readability rules kept: floor values stay in the floor range (#2a2935 ... #4c4e5f, with
the warm earth #3a3029 / #4a3e33 for ash), wall tops lighter, wall fronts darker, glows
only as thin accents.

Rounds 2-5 tried other floors and walls (SETS: A-E, F1-F4); the author chose F2: ash dunes
on the floor (warm dark ash in the earth browns of the fungal theme, wind ripples,
smouldering embers, now and then a charred bone), black-grey rock walls (ash_top /
ash_front: calm grey plates with pores on top, a black face with frozen lava drips), and
the chasm backdrop.

Usage:
  python tools/art/make_fire_v2.py --apply    write the chosen set to
      assets/art/tiles/fire_tiles_atlas.png and fire_backdrop.png (128x128 now) and the
      fire floor plate (row 2 of assets/art/ui/floor_plates.png)
  python tools/art/make_fire_v2.py <out dir>  write every experiment there
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
from make_batch15 import Canvas  # noqa: E402
from PIL import Image  # noqa: E402

T = 16
# keys of tools/art/make_batch15.py PAL: 5 #2a2935, f #343442, F #3f4050, e #4c4e5f,
# s #5d6072, T #767a8c, m #9aa2ad; warm ash 1 #2e2622, 2 #3a3029, 3 #4a3e33
LIGHTER = {"5": "f", "f": "F", "F": "e", "2": "3", "1": "2", "e": "s", "s": "T", "T": "m"}
DARKER = {"f": "5", "F": "f", "2": "1", "3": "2", "e": "F", "s": "e", "T": "s", "5": "g"}


def voronoi(seed, count):
    """`count` cell centres in a 16x16 tile that wraps (seamless)."""
    rnd = random.Random(seed)
    return [(rnd.uniform(0, T), rnd.uniform(0, T)) for _ in range(count)]


def _wrap_d(ax, ay, bx, by):
    dx = min(abs(ax - bx), T - abs(ax - bx))
    dy = min(abs(ay - by), T - abs(ay - by))
    return math.hypot(dx, dy)


def basalt_cells(c, seed, count, tones, seam, rows=T, y0=0):
    """Irregular basalt column tops (wrapped Voronoi cells): each cell one tone, a 1 px
    seam one step darker where two cells meet, lit on the side facing the top-left."""
    pts = voronoi(seed, count)
    for y in range(y0, y0 + rows):
        for x in range(T):
            ds = sorted((_wrap_d(x + 0.5, y + 0.5, px, py), i) for i, (px, py) in enumerate(pts))
            (d0, i0), (d1, _) = ds[0], ds[1]
            tone = tones[i0 % len(tones)]
            if d1 - d0 < 0.9:
                k = seam
            else:
                px_, py_ = pts[i0]
                lit = (x + 0.5 - px_) + (y + 0.5 - py_)  # negative: towards the top-left
                k = LIGHTER.get(tone, tone) if lit < -4 else DARKER.get(tone, tone) if lit > 5 else tone
            c.set(x, y, k)


def hex_cell(x, y, size=8):
    """Offset rows of size x size cells, period 2*size: (cell id, u, v) for a pixel."""
    r = (y // size) % 2
    xx = (x + (size // 2) * r) % (2 * size)
    return (r, xx // size), xx % size, y % size


def basalt(c, tones, seam="g", size=8, y0=0, rows=T):
    """Hexagon-like basalt column tops: each cell one tone, lit on the top-left, shaded on
    the bottom-right, dark seams between them with bevelled corners."""
    for y in range(y0, y0 + rows):
        for x in range(T):
            cell, u, v = hex_cell(x, y, size)
            tone = tones[(cell[0] * 2 + cell[1]) % len(tones)]
            if u == size - 1 or v == size - 1 or (u == 0 and v == 0):
                k = seam
            elif u == 0 or v == 0:
                k = LIGHTER.get(tone, tone)
            elif u == size - 2 or v == size - 2:
                k = DARKER.get(tone, tone)
            else:
                k = tone
            c.set(x, y, k)


def floor(variant):
    c = Canvas(T, T)
    basalt_cells(c, 21 + variant, 4, [("f", "2", "f", "F"), ("2", "f", "F", "f"), ("f", "F", "2", "1")][variant],
                 seam="5")
    rnd = random.Random(10 + variant)
    for _ in range(3):  # ash grains
        c.set(rnd.randrange(T), rnd.randrange(T), "3")
    if variant == 1:  # one seam glows: lava still alive below
        for x in range(2, 9):
            c.set(x, 7, "r")
        c.set(4, 7, "R")
        c.set(5, 7, "q")
        c.set(6, 7, "R")
    if variant == 2:  # a cracked cell full of ash with two embers
        for x, y in ((9, 2), (10, 3), (10, 4), (11, 5), (12, 5)):
            c.set(x, y, "k")
        c.set(10, 2, "q")
        c.set(12, 4, "R")
    return c.img


def wall_top(cracked=False):
    c = Canvas(T, T)
    basalt_cells(c, 40, 4, ["s", "T", "s", "T"], seam="e")
    if cracked:
        for x, y in ((3, 2), (4, 3), (4, 4), (5, 5), (6, 5), (7, 6), (7, 7), (8, 8), (9, 9)):
            c.set(x, y, "e")
    return c.img


def wall_front(seam=False, cracked=False):
    """Top face (rows 0-4, basalt tops like the wall top), a lip, then the front: vertical
    faces of basalt columns 4 px wide, darker than the floor, lit on the left edge,
    uneven column ends; contact shadow on the bottom row."""
    c = Canvas(T, T)
    basalt_cells(c, 40, 4, ["s", "T", "s", "T"], seam="e", rows=5)
    for x in range(T):
        c.set(x, 5, "e" if x % 4 else "s")
    for x in range(T):
        col, u = x // 4, x % 4
        for y in range(6, 15):
            k = "5" if u == 0 else "k" if u == 3 else "g"
            if y == 6 + (col * 3) % 3 and u != 3:  # uneven column heads
                k = "f"
            c.set(x, y, k)
        c.set(x, 15, "o")
    if seam:  # lava creeping down a joint
        for y in range(6, 15):
            c.set(7, y, "R" if y % 3 else "q")
        c.set(7, 9, "Y")
        c.set(6, 12, "r")
    if cracked:
        for x, y in ((9, 7), (10, 8), (10, 9), (11, 10), (12, 11), (12, 12), (13, 13)):
            c.set(x, y, "o")
        for x, y in ((11, 8), (13, 12)):
            c.set(x, y, "5")
    return c.img


def cover():
    """A single basalt column stump: hex top, short front, shadow."""
    c = Canvas(T, T)
    for y in range(2, 8):
        for x in range(3, 13):
            k = "T" if y == 2 or x == 3 else "e" if x == 12 or y == 7 else "s"
            c.set(x, y, k)
    for y in range(8, 14):
        for x in range(3, 13):
            c.set(x, y, "5" if x == 3 else "k" if x in (7, 12) else "g")
    for x in range(4, 13):
        c.set(x, 14, "d")
    c.set(8, 10, "R")
    c.set(8, 11, "q")
    c.outline(skip=("d",))
    return c.img


def atlas():
    tiles = [floor(0), floor(1), floor(2), wall_front(), wall_top(), cover(), wall_front(cracked=True),
             wall_top(cracked=True), wall_front(seam=True), wall_top()]
    out = Canvas(T * len(tiles), T).img
    for i, t in enumerate(tiles):
        out.paste(t, (i * T, 0))
    return out


# ------------------------------------------------------------------ round 2: three sets
# A  calm basalt floor  + volcanic tuff walls with frozen lava drips
# B  lava crust floor   + forge iron walls (riveted plates, a red-hot seam)
# C  obsidian floor     + obsidian walls with violet sheen and glowing veins


def floor_calm(variant):
    """Basalt cells as before, calmer: grey tones only (no brown blotches), the seam one
    step darker; the warm ash only as grains."""
    c = Canvas(T, T)
    basalt_cells(c, 21 + variant, 4, [("f", "F", "f", "f"), ("f", "f", "F", "f"), ("F", "f", "f", "f")][variant],
                 seam="5")
    rnd = random.Random(10 + variant)
    for _ in range(4):
        c.set(rnd.randrange(T), rnd.randrange(T), rnd.choice("23"))
    if variant == 1:
        for x in range(3, 9):
            c.set(x, 6 + (x % 3 == 0), "r")
        c.set(5, 6, "q")
    if variant == 2:
        for x, y in ((9, 3), (10, 4), (11, 4), (12, 5)):
            c.set(x, y, "k")
        c.set(11, 4, "R")
    return c.img


def _wave(x, y, k, ph):
    return math.sin((x / T) * math.tau + (y / T) * math.tau * k + ph)


def floor_crust(variant):
    """Cooled lava crust: dark and smooth, ropy flow lines curving across (seamless), hairline
    fissures; variant 1 has a fissure still glowing, variant 2 a blistered bubble."""
    c = Canvas(T, T)
    for y in range(T):
        for x in range(T):
            w = _wave(x, y * 2, 1, variant * 1.3) + 0.6 * _wave(y, x, 2, variant)
            k = "F" if w > 1.0 else "5" if w < -1.1 else "f"
            c.set(x, y, k)
    for x in range(T):  # a hairline fissure
        y = int(9 + 2 * math.sin((x / T) * math.tau + variant)) % T
        c.set(x, y, "5" if variant != 1 else ("R" if x % 4 else "q"))
    if variant == 2:
        for x, y in ((5, 3), (6, 3), (4, 4), (7, 4), (5, 5), (6, 5)):
            c.set(x, y, "e")
        c.set(5, 4, "5")
        c.set(6, 4, "r")
    return c.img


def floor_obsidian(variant):
    """Obsidian plates: darker glassy cells with a bright glint stroke on the upper left of
    each plate and ash collected in the seams."""
    c = Canvas(T, T)
    basalt_cells(c, 60 + variant, 3, ["5", "f", "5"], seam="3")
    pts = voronoi(60 + variant, 3)
    for px_, py_ in pts:
        for t in range(3):
            c.set((px_ - 3 + t) % T, (py_ - 2 - t * 0.5) % T, "e" if t else "s")
    if variant == 1:
        c.set(4, 11, "H")
        c.set(5, 11, "h")
    if variant == 2:
        for x in range(8, 13):
            c.set(x, 12, "q" if x == 10 else "r")
    return c.img


def tuff_top(cracked=False):
    """Volcanic tuff: red-brown rock plates, clearly lighter than the floor."""
    c = Canvas(T, T)
    basalt_cells(c, 41, 4, ["B", "c", "B", "B"], seam="b")
    if cracked:
        for x, y in ((3, 3), (4, 4), (5, 4), (6, 5), (7, 6), (8, 7), (9, 7)):
            c.set(x, y, "b")
    return c.img


def tuff_front(variant=0):
    """Tuff top (rows 0-4), a dark lip, then a near-black rock face with frozen lava drips
    running down: dull red streaks with an orange core here and there (variant 1 has one
    still glowing, variant 2 is cracked); contact shadow on the bottom row."""
    c = Canvas(T, T)
    basalt_cells(c, 41, 4, ["B", "c", "B", "B"], seam="b", rows=5)
    for x in range(T):
        c.set(x, 5, "b")
    for y in range(6, 15):
        for x in range(T):
            c.set(x, y, "g" if (x * 7 + y * 3) % 11 else "5")
    for x0, length in ((2, 5), (6, 8), (11, 4), (14, 7)):  # drips from the lip
        for y in range(6, 6 + length):
            c.set(x0, y, "r")
        c.set(x0, 6 + length, "r")
        c.set(x0 + 1, 6, "r")
    if variant == 1:
        for y in range(6, 14):
            c.set(6, y, "q" if y % 3 else "Y")
    if variant == 2:
        for x, y in ((9, 8), (10, 9), (10, 10), (11, 11), (12, 12)):
            c.set(x, y, "o")
    for x in range(T):
        c.set(x, 15, "o")
    return c.img


def iron_top(cracked=False):
    """Forge iron: steel plates 8x8 with rivets in the corners, light grey (lighter than the
    floor), a soot stain; cracked: a split plate."""
    c = Canvas(T, T)
    for y in range(T):
        for x in range(T):
            u, v = x % 8, y % 8
            k = "e" if u == 7 or v == 7 else "T" if (u == 0 or v == 0) else "s"
            if (u, v) in ((1, 1), (5, 1), (1, 5), (5, 5)):
                k = "m"
            c.set(x, y, k)
    c.set(11, 10, "e")
    c.set(12, 11, "e")
    if cracked:
        for x, y in ((2, 9), (3, 10), (3, 11), (4, 12), (5, 13)):
            c.set(x, y, "5")
    return c.img


def iron_front(variant=0):
    """Iron plates on top, a riveted lip, a dark iron face with vertical ribs and a red-hot
    seam across (variant 1: the seam glows bright, variant 2: a plate torn)."""
    c = Canvas(T, T)
    for y in range(5):
        for x in range(T):
            c.set(x, y, "T" if y == 0 else "s" if y < 4 else "e")
    for x in range(T):
        c.set(x, 5, "m" if x % 4 == 1 else "e")
    for y in range(6, 15):
        for x in range(T):
            k = "5" if x % 4 == 0 else "g"
            if y == 10:
                k = "R" if variant != 1 else ("Y" if x % 3 else "q")
            if y == 11:
                k = "r"
            c.set(x, y, k)
    if variant == 2:
        for x, y in ((9, 7), (10, 7), (10, 8), (11, 8), (11, 9)):
            c.set(x, y, "o")
    for x in range(T):
        c.set(x, 15, "o")
    return c.img


def obsidian_top(cracked=False):
    """Obsidian with a violet sheen: grey plates (lighter than the floor) with violet glints
    and a glowing violet-red vein."""
    c = Canvas(T, T)
    basalt_cells(c, 42, 3, ["s", "T", "s"], seam="h")
    for x, y in ((3, 3), (4, 2), (11, 9), (12, 8)):
        c.set(x, y, "H")
    if cracked:
        for x, y in ((6, 6), (7, 7), (8, 7), (9, 8), (10, 9)):
            c.set(x, y, "h")
    return c.img


def obsidian_front(variant=0):
    """Obsidian top, a violet lip, a glassy black face with tall glints and a glowing vein
    (variant 1 brighter, variant 2 cracked)."""
    c = Canvas(T, T)
    basalt_cells(c, 42, 3, ["s", "T", "s"], seam="h", rows=5)
    for x in range(T):
        c.set(x, 5, "h")
    for y in range(6, 15):
        for x in range(T):
            c.set(x, y, "k" if (x // 5) % 2 else "g")
        c.set(2, y, "e" if y < 9 else "g")
        c.set(12, y, "s" if y < 8 else "k")
    vein = [(7, 6), (7, 7), (8, 8), (8, 9), (7, 10), (7, 11), (8, 12), (8, 13)]
    for x, y in vein:
        c.set(x, y, "H" if variant != 1 else "q")
    if variant == 1:
        for x, y in vein[::3]:
            c.set(x, y, "Y")
    if variant == 2:
        for x, y in ((10, 7), (11, 8), (11, 9), (12, 10)):
            c.set(x, y, "o")
    for x in range(T):
        c.set(x, 15, "o")
    return c.img


def floor_obsidian2(variant):
    """Obsidian plates, round 3: every variant shares one plate layout (so plates join across
    cells whatever variant lies next to it) and the same tones; the seams are dark warm ash
    with a few lighter grains; a glint stroke on each plate. Variants differ only in a
    detail: 1 a violet glint, 2 a glowing ember crack."""
    c = Canvas(T, T)
    basalt_cells(c, 61, 3, ["5", "f", "5"], seam="1")
    pts = voronoi(61, 3)
    for px_, py_ in pts:
        for t in range(3):
            c.set((px_ - 3 + t) % T, (py_ - 2 - t * 0.5) % T, "e" if t else "s")
    for x, y in ((3, 12), (12, 5)):
        if c.get(x, y) == "1":
            c.set(x, y, "3")
    if variant == 1:
        c.set(9, 11, "H")
        c.set(10, 11, "h")
    if variant == 2:
        for x in range(4, 9):
            c.set(x, 8 + (x % 2), "r")
        c.set(6, 9, "q")
    return c.img


def tuff_top2(cracked=False):
    """Volcanic tuff, round 3: calmer: three big plates in two close browns, soft seams,
    dark pumice pores instead of strong light and shade."""
    c = Canvas(T, T)
    pts = voronoi(43, 3)
    for y in range(T):
        for x in range(T):
            ds = sorted((_wrap_d(x + 0.5, y + 0.5, px, py), i) for i, (px, py) in enumerate(pts))
            (d0, i0), (d1, _) = ds[0], ds[1]
            k = "b" if d1 - d0 < 0.8 else ("B" if i0 != 1 else "c")
            if k != "b" and (x * 5 + y * 3 + i0) % 13 == 0:
                k = "b"  # pores
            c.set(x, y, k)
    if cracked:
        for x, y in ((3, 3), (4, 4), (5, 4), (6, 5), (7, 6), (8, 7), (9, 7)):
            c.set(x, y, "b")
        c.set(6, 5, "r")
    return c.img


def tuff_front2(variant=0):
    """Tuff top (rows 0-4) as tuff_top2, a light tuff lip, a near-black rock face with bold
    frozen lava drips hanging from the lip (dark red with an orange core on the longest);
    variant 1: one drip still glowing yellow-orange, variant 2: cracked."""
    c = Canvas(T, T)
    top = tuff_top2()
    c.img.paste(top.crop((0, 0, T, 5)), (0, 0))
    for x in range(T):
        c.set(x, 5, "c" if x % 5 else "B")
    for y in range(6, 15):
        for x in range(T):
            c.set(x, y, "g" if (x * 7 + y * 3) % 11 else "5")
    for x0, length, core in ((1, 4, False), (5, 8, True), (10, 5, False), (13, 7, True)):
        for y in range(6, 6 + length):
            c.set(x0, y, "R" if core and 7 <= y < 5 + length else "r")
            c.set(x0 + 1, y, "r" if y < 6 + length // 2 else c.get(x0 + 1, y))
        c.set(x0, 6 + length, "r")
        if core:
            c.set(x0, 8, "q")
    if variant == 1:
        for y in range(6, 14):
            c.set(5, y, "q" if y % 3 else "Y")
        c.set(5, 14, "R")
    if variant == 2:
        for x, y in ((8, 7), (8, 8), (9, 9), (9, 10), (10, 11)):
            c.set(x, y, "o")
    for x in range(T):
        c.set(x, 15, "o")
    return c.img


def ash_top(cracked=False):
    """Black-grey rock (round 4, the author's choice): the calm tuff_top2 plates in two dark
    greys (still lighter than the floor), soft seams and pores one step darker."""
    c = Canvas(T, T)
    pts = voronoi(43, 3)
    for y in range(T):
        for x in range(T):
            ds = sorted((_wrap_d(x + 0.5, y + 0.5, px, py), i) for i, (px, py) in enumerate(pts))
            (d0, i0), (d1, _) = ds[0], ds[1]
            k = "e" if d1 - d0 < 0.8 else ("s" if i0 != 1 else "T")
            if k != "e" and (x * 5 + y * 3 + i0) % 13 == 0:
                k = "e"
            c.set(x, y, k)
    if cracked:
        for x, y in ((3, 3), (4, 4), (5, 4), (6, 5), (7, 6), (8, 7), (9, 7)):
            c.set(x, y, "F")
        c.set(6, 5, "r")
    return c.img


def ash_front(variant=0):
    """ash_top on rows 0-4, a grey lip, the black rock face with the frozen lava drips of
    tuff_front2."""
    c = Canvas(T, T)
    c.img.paste(tuff_front2(variant), (0, 0))
    c.img.paste(ash_top().crop((0, 0, T, 5)), (0, 0))
    for x in range(T):
        c.set(x, 5, "s" if x % 5 else "e")
    return c.img


def floor_crust2(variant):
    """Lava crust, round 5: the ropy flow lines of floor_crust; the glowing fissure only on
    variant 1 and in a different place from the dark hairline of variant 2, variant 0 has
    none (so the glow is rare and not a pattern)."""
    c = Canvas(T, T)
    for y in range(T):
        for x in range(T):
            w = _wave(x, y * 2, 1, 0.0) + 0.6 * _wave(y, x, 2, 0.0)
            c.set(x, y, "F" if w > 1.0 else "5" if w < -1.1 else "f")
    if variant == 1:
        for x in range(3, 12):
            c.set(x, int(6 + 1.5 * math.sin(x * 0.9)), "R" if x % 3 else "q")
    if variant == 2:
        for x in range(1, 9):
            c.set(x, int(12 + math.sin(x * 1.3)), "5")
    return c.img


def floor_ash(variant):
    """Ash dunes: warm dark ash ground (earth browns), soft wind ripples, smouldering embers;
    variant 1 a bigger ember, variant 2 a charred bone."""
    c = Canvas(T, T)
    for y in range(T):
        for x in range(T):
            w = math.sin((x / T) * math.tau + (y / T) * math.tau * 2) + 0.4 * math.sin((y / T) * math.tau * 3)
            c.set(x, y, "3" if w > 1.05 else "1" if w < -0.9 else "2")
    rnd = random.Random(70 + variant)
    for _ in range(2):
        c.set(rnd.randrange(T), rnd.randrange(T), "R")
    if variant == 1:
        for x, y in ((7, 8), (8, 8), (7, 9)):
            c.set(x, y, "q")
        c.set(8, 9, "r")
    if variant == 2:
        for x in range(4, 10):
            c.set(x, 11 - (x > 7), "m")
        c.set(4, 10, "w")
        c.set(9, 9, "w")
    return c.img


def floor_grate(variant):
    """Forge floor: dark iron plates 8x8 with bolts; variant 1 a grate over glowing lava,
    variant 2 a scorched plate."""
    c = Canvas(T, T)
    for y in range(T):
        for x in range(T):
            u, v = x % 8, y % 8
            c.set(x, y, "5" if u == 7 or v == 7 else "F" if (u == 0 or v == 0) else "f")
            if (u, v) in ((1, 1), (5, 5)):
                c.set(x, y, "e")
    if variant == 1:
        for y in range(9, 15):
            for x in range(1, 7):
                c.set(x, y, ("q" if (x + y) % 3 else "R") if y % 2 else "k")
    if variant == 2:
        for x, y in ((10, 2), (11, 3), (12, 3), (11, 4), (12, 5), (13, 4)):
            c.set(x, y, "5")
    return c.img


def floor_flag(variant):
    """Scorched flagstones: big irregular dark stones (2 per tile, shared layout), soot
    stains, a glowing crack on variant 1, ash on variant 2."""
    c = Canvas(T, T)
    basalt_cells(c, 90, 2, ["f", "F"], seam="5")
    rnd = random.Random(80 + variant)
    for _ in range(4):
        c.set(rnd.randrange(T), rnd.randrange(T), "5")
    if variant == 1:
        for x, y in ((4, 4), (5, 5), (6, 5), (7, 6), (8, 7)):
            c.set(x, y, "R")
        c.set(6, 5, "q")
    if variant == 2:
        for x, y in ((10, 10), (11, 10), (10, 11), (12, 11)):
            c.set(x, y, "3")
    return c.img


SETS = {
    "A": (floor_calm, tuff_top, tuff_front),
    "B": (floor_crust, iron_top, iron_front),
    "C": (floor_obsidian, obsidian_top, obsidian_front),
    "D": (floor_obsidian2, tuff_top2, tuff_front2),
    "E": (floor_obsidian, ash_top, ash_front),
    "F1": (floor_crust2, ash_top, ash_front),
    "F2": (floor_ash, ash_top, ash_front),
    "F3": (floor_grate, ash_top, ash_front),
    "F4": (floor_flag, ash_top, ash_front),
}


def atlas_set(name):
    fl, top, front = SETS[name]
    tiles = [fl(0), fl(1), fl(2), front(0), top(), cover(), front(2), top(cracked=True), front(1), top()]
    out = Canvas(T * len(tiles), T).img
    for i, t in enumerate(tiles):
        out.paste(t, (i * T, 0))
    return out


N = 128


def _wrap_noise(x, y, seed, freqs=(1, 2, 4)):
    v = 0.0
    for i, f in enumerate(freqs):
        a = (x / N) * math.tau * f
        b = (y / N) * math.tau * f
        v += (math.sin(a + seed * 1.7 + i) * math.cos(b + seed * 0.9 - i) + math.sin(a + b + seed + i * 2)) / (i + 1)
    return v


def backdrop_chasm():
    """Looking down into a chasm beside the ruins: near-black depth with drifting smoke
    (two dark greys), a few dim lava rivers far below (dark red, a thin orange core in
    places) and scattered embers. Seamless 128x128; mean brightness close to the old one."""
    c = Canvas(N, N)
    for y in range(N):
        for x in range(N):
            n = _wrap_noise(x, y, 3)
            c.set(x, y, "k" if n > 1.1 else "d" if n > -0.3 else "o")
    rnd = random.Random(7)
    for r in range(3):  # rivers: periodic sine curves across the tile
        amp, ph, yb = rnd.uniform(6, 14), rnd.uniform(0, math.tau), rnd.uniform(0, N)
        k = rnd.choice((1, 2))
        for x in range(N):
            y = yb + amp * math.sin(x / N * math.tau * k + ph) + 4 * math.sin(x / N * math.tau * 3 + ph * 2)
            for w in (-1, 0, 1):
                c.set(x, (y + w) % N, "r")
            if (x + r * 17) % 23 < 6:
                c.set(x, y % N, "R")
            if (x + r * 31) % 47 < 2:
                c.set(x, y % N, "q")
    for _ in range(40):
        c.set(rnd.randrange(N), rnd.randrange(N), rnd.choice("rrRq"))
    return c.img


def backdrop_columns():
    """The tops of basalt columns at many heights beyond the walls: big dark hexagons
    (16 px) in three dark tones lit on the top-left, black gaps, and lava glowing in a few
    of the gaps. Seamless 128x128."""
    c = Canvas(N, N)
    rnd = random.Random(11)
    tones = {}
    for y in range(N):
        for x in range(N):
            r = (y // 16) % 8
            xx = (x + 8 * (r % 2)) % N
            cell = (r, xx // 16)
            u, v = xx % 16, y % 16
            if cell not in tones:
                tones[cell] = rnd.choice(("g", "5", "g", "k"))
            tone = tones[cell]
            lava_gap = (cell[0] * 3 + cell[1] * 5) % 7 == 0
            if u >= 14 or v >= 14 or (u + v < 2):
                k = ("R" if (u + v) % 5 else "q") if lava_gap and (u == 14 or v == 14) else "o"
                if lava_gap and (u == 15 or v == 15):
                    k = "r"
            elif u == 0 or v == 0:
                k = {"g": "5", "5": "f", "k": "g"}[tone]
            elif u == 13 or v == 13:
                k = {"g": "k", "5": "g", "k": "d"}[tone]
            else:
                k = tone
            c.set(x, y, k)
    return c.img


# The author's choice (2026-12-08): ash dunes floor, black-grey rock walls with frozen lava
# drips, the chasm backdrop.
def floor_plate():
    """The fire style's floor plate (row 2 of ui/floor_plates.png, 64x16) in the v2 look:
    a grey rock rim like the wall tops, a black rock face like the wall fronts, frozen lava
    drips hanging at both ends (outside the title area x 12-51, y 5-10), an ash band with
    embers along the bottom, ember diamonds as the end ornaments."""
    c = Canvas(64, 16)
    for y in range(2, 14):
        for x in range(2, 62):
            if x in (2, 61) and y in (2, 13):
                continue
            k = "g"
            if y == 2 or x == 2:
                k = "T"
            elif y == 3:
                k = "s"
            elif y in (12, 13) or x == 61:
                k = "2" if y == 12 else "1"
            c.set(x, y, k)
    for x in range(3, 61):  # grey lip under the rim, ash ripples
        c.set(x, 4, "e")
        if x % 6 in (1, 2):
            c.set(x, 12, "3")
    for x0, length in ((3, 4), (11, 6), (52, 5), (60, 3)):  # drips at both ends, clear of the ornaments
        for y in range(5, 5 + length):
            c.set(x0, y, "r")
        c.set(x0, 5 + length, "r")
        if length >= 5:
            c.set(x0, 6, "R")
            c.set(x0, 7, "q")
    for x in (16, 27, 39, 48):  # short drips inside, only on the lip row
        c.set(x, 5, "r")
    for x, k in ((14, "R"), (23, "q"), (35, "R"), (44, "q"), (57, "R")):  # embers in the ash
        c.set(x, 13, k)
    for cx in (7, 56):  # end ornaments: an ember diamond (as the other plates)
        for dx, dy in ((0, -2), (-1, -1), (0, -1), (1, -1), (-2, 0), (-1, 0), (1, 0), (2, 0), (-1, 1), (0, 1),
                       (1, 1), (0, 2)):
            c.set(cx + dx, 8 + dy, "q")
        c.set(cx, 8, "Z")
        c.set(cx - 1, 7, "Z")
    c.outline()
    return c.img


CHOSEN = "F2"


def main():
    if sys.argv[1:] == ["--apply"]:
        atlas_set(CHOSEN).save("assets/art/tiles/fire_tiles_atlas.png")
        backdrop_chasm().save("assets/art/tiles/fire_backdrop.png")
        plates = Image.open("assets/art/ui/floor_plates.png").convert("RGBA")
        plates.paste(Image.new("RGBA", (64, 16)), (0, 32))
        plates.paste(floor_plate(), (0, 32))
        plates.save("assets/art/ui/floor_plates.png")
        print("fire style v2 applied: fire_tiles_atlas.png, fire_backdrop.png, floor_plates.png row 2")
        return
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out, exist_ok=True)
    atlas().save(os.path.join(out, "fire_tiles_atlas.png"))
    for name in SETS:
        atlas_set(name).save(os.path.join(out, f"fire_tiles_atlas_{name}.png"))
    backdrop_chasm().save(os.path.join(out, "fire_backdrop_chasm.png"))
    backdrop_columns().save(os.path.join(out, "fire_backdrop_columns.png"))
    print("fire v2 written to", out)


if __name__ == "__main__":
    main()
