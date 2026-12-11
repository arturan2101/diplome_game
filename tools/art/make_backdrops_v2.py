"""Backdrops v2 for the ruins, fungal and sand styles (batch 23): 128x128, seamless, in the
manner of the fire and flooded v2 backdrops - looking down into the depth below the level,
not a flat wall. They replace the flat 64x64 backdrops of batch 16 under the same names,
so the themes need no change.

  ruins   a dark abyss; far below broken columns, masonry blocks, slabs, dust; no glow
  fungal  a dark cave; roots and mycelium hang into the depth; far below dim teal and
          purple glowing mushrooms and spores
  sand    a dark pit; thin streams of falling sand; far below the tops of a buried
          sandstone temple; light dust

Rules: mean brightness 15-25 (fire v2 ~16, flooded v2 ~18), well below the style's floor
(~50); low contrast, no outline; colours from the 32-colour palette plus the style's extras
(docs/art-style.md), keys of tools/art/make_batch15.py PAL.

Usage (from the project root):
  python tools/art/make_backdrops_v2.py --mock <out.png>   preview: each backdrop tiled 2x2
                                                           with a piece of its room on top
  python tools/art/make_backdrops_v2.py --apply            write assets/art/tiles/<style>_backdrop.png
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
from make_batch15 import Canvas  # noqa: E402
from PIL import Image, ImageStat  # noqa: E402

N = 128
TILES = "assets/art/tiles"

from make_camp_v2 import _lattice, _wrap, noise  # noqa: E402  (periodic value noise)


def _w(c, x, y, k):
    c.set(int(math.floor(x)) % N, int(math.floor(y)) % N, k)


def _base(c, seed, keys, cuts, cells=8):
    """Depth: value noise (period N, no diagonal bands); keys[0] where it is highest."""
    lat = _lattice(seed, cells)
    for y in range(N):
        for x in range(N):
            v = noise(x, y, cells, lat)
            k = keys[-1]
            for key, cut in zip(keys, cuts):
                if v > cut:
                    k = key
                    break
            c.set(x, y, k)


def _box(c, cx, cy, ln, wd, ang, shade):
    """A rotated rectangle centred on (cx, cy): shade(u, v, ln, wd) gives the key for local
    coordinates (u along 0..ln, v across 0..wd) or None; a 1 px shadow falls lower right."""
    ca, sa = math.cos(ang), math.sin(ang)
    r = int(max(ln, wd)) + 3
    for y in range(int(cy) - r, int(cy) + r + 1):
        for x in range(int(cx) - r, int(cx) + r + 1):
            dx, dy = _wrap(x + 0.5 - cx), _wrap(y + 0.5 - cy)
            u, v = dx * ca + dy * sa + ln / 2, -dx * sa + dy * ca + wd / 2
            if 0 <= u < ln and 0 <= v < wd:
                k = shade(u, v, ln, wd)
                if k:
                    _w(c, x, y, k)
            else:  # shadow: the shape moved 1 px down-right covers this pixel
                dx2, dy2 = dx - 1, dy - 1
                u2, v2 = dx2 * ca + dy2 * sa + ln / 2, -dx2 * sa + dy2 * ca + wd / 2
                if 0 <= u2 < ln and 0 <= v2 < wd:
                    _w(c, x, y, "o")


def _lit_side(u, v, ln, wd, ang):
    """-1 on the edge facing the top-left, 1 on the far edge, 0 inside."""
    ca, sa = math.cos(ang), math.sin(ang)
    near = []
    if v < 1:
        near.append((sa, -ca))      # local -v normal in screen space
    if v >= wd - 1:
        near.append((-sa, ca))
    if u < 1:
        near.append((-ca, -sa))
    if u >= ln - 1:
        near.append((ca, sa))
    if not near:
        return 0
    s = sum(nx + ny for nx, ny in near)
    return -1 if s < -0.2 else 1 if s > 0.2 else 0


def _block(c, x0, y0, w, top, front, keys):
    """A block seen from above at the usual 3/4 angle: a top face (`top` rows, lit edge on the
    top and left), a front face (`front` rows) under it, a shadow right and below.
    keys = (lit edge, top face, dark edge, front face, front bottom)."""
    lit, face, dark, fr, bottom = keys
    for yy in range(top):
        for xx in range(w):
            k = lit if yy == 0 or xx == 0 else dark if xx == w - 1 else face
            _w(c, x0 + xx, y0 + yy, k)
    for yy in range(front):
        for xx in range(w):
            _w(c, x0 + xx, y0 + top + yy, bottom if yy == front - 1 else fr)
    for yy in range(1, top + front + 1):  # shadow on the right
        _w(c, x0 + w, y0 + yy, "o")
    for xx in range(1, w + 1):            # and below
        _w(c, x0 + xx, y0 + top + front, "o")


def _drum(c, x0, y0, ln, rows, rnd, vertical=False):
    """A fallen column piece: a cylinder lying along x (or y), shaded across with fluting,
    a lighter end face and a broken far end."""
    for t in range(ln):
        for r, k in enumerate(rows):
            if t >= ln - 2 and rnd.random() < 0.5:  # broken end
                continue
            kk = "F" if t == 0 and 0 < r < len(rows) - 1 else k
            x, y = (x0 + r, y0 + t) if vertical else (x0 + t, y0 + r)
            _w(c, x, y, kk)
    for t in range(1, ln + 1):
        x, y = (x0 + len(rows), y0 + t) if vertical else (x0 + t, y0 + len(rows))
        _w(c, x, y, "o")


def _stump(c, cx, cy, r, keys):
    """A standing broken pillar seen from above: a disc lit on the top-left, a shadow."""
    lit, face, dark = keys
    for dy in range(-r - 1, r + 3):
        for dx in range(-r - 1, r + 3):
            d = math.hypot(dx, dy)
            if d <= r:
                side = dx + dy
                k = lit if d > r - 1 and side < 0 else dark if d > r - 1 and side > 0 else face
                _w(c, cx + dx, cy + dy, k)
            elif math.hypot(dx - 1.5, dy - 1.5) <= r:
                _w(c, cx + dx, cy + dy, "o")


def ruins():
    """Dark abyss under the ruins: near-black depth in large soft patches; far below fallen
    column pieces (fluted cylinders with a broken end), masonry blocks and slabs (top face,
    front face, shadow), broken pillar stumps, rubble and dust. All dark greys, no glow."""
    c = Canvas(N, N)
    _base(c, 31, ("k", "d", "o"), (0.6, 0.34), cells=4)
    rnd = random.Random(53)
    stone = ("f", "5", "g", "g", "k")
    for x, y, w, top, front in ((10, 14, 10, 5, 3), (70, 8, 7, 4, 2), (100, 60, 12, 6, 2), (34, 70, 8, 4, 3),
                                (60, 104, 14, 5, 1), (8, 100, 6, 3, 2), (88, 34, 5, 3, 2), (46, 40, 6, 3, 1)):
        _block(c, x, y, w, top, front, stone)
        if w >= 10:  # a crack across the top
            for t in range(top):
                _w(c, x + w // 2 + (t % 2), y + t, "k")
    rows = ("f", "5", "g", "5", "g", "k")
    _drum(c, 40, 20, 14, rows, rnd)
    _drum(c, 58, 22, 8, rows, rnd)
    _drum(c, 14, 44, 11, rows, rnd, vertical=True)
    _drum(c, 76, 76, 12, rows, rnd)
    _drum(c, 112, 90, 9, rows, rnd, vertical=True)
    for cx, cy, r in ((30, 112, 4), (118, 20, 3), (64, 60, 3), (96, 112, 4)):
        _stump(c, cx, cy, r, ("f", "5", "g"))
    for _ in range(70):  # rubble
        x, y = rnd.uniform(0, N), rnd.uniform(0, N)
        _w(c, x, y, rnd.choice("g5"))
        if rnd.random() < 0.3:
            _w(c, x + 1, y + 1, "o")
    for _ in range(30):  # dust
        _w(c, rnd.uniform(0, N), rnd.uniform(0, N), rnd.choice("gk5"))
    return c.img


def fungal():
    """Dark cave under the mushroom grove: near-black depth; far below islands of dark earth
    with clusters of glowing mushrooms (teal and purple caps, a bright top, a dim halo) and
    spores rising from them; nearer, roots hang into the depth (2 px, lit on the top-left,
    branching) with pale mycelium threads between them."""
    c = Canvas(N, N)
    _base(c, 41, ("k", "d", "o"), (0.66, 0.34), cells=4)
    rnd = random.Random(61)
    spots = [(rnd.uniform(0, N), rnd.uniform(0, N)) for _ in range(13)]
    for x, y in spots:  # a mound of dark earth under each cluster, far below
        for dy in range(-3, 4):
            for dx in range(-6, 7):
                if (dx / 6) ** 2 + (dy / 3) ** 2 <= 1:
                    _w(c, x + dx, y + dy + 1, "1" if dy < 1 else "g")
    clusters = []
    for x, y in spots:
        clusters += [(x + rnd.randint(-4, 4), y + rnd.randint(-1, 1)) for _ in range(rnd.randint(1, 3))]
    for x, y in clusters:
        teal = rnd.random() < 0.55
        halo, dark, light, core = ("n", "a", "x", "A") if teal else ("h", "h", "H", "p")
        big = rnd.random() < 0.35
        w = 2 if big else 1
        for dx in range(-w - 2, w + 3):  # halo
            for dy in (-2, -1, 0, 1):
                if abs(dx) + abs(dy) * 2 <= w + 3 and c.get((int(x) + dx) % N, (int(y) + dy) % N) in "odkg1":
                    _w(c, x + dx, y + dy, halo if (dx + dy) % 2 == 0 else c.get((int(x) + dx) % N, (int(y) + dy) % N))
        for dx in range(-w, w + 1):  # cap
            _w(c, x + dx, y, dark)
            if abs(dx) < w or w == 1:
                _w(c, x + dx, y - 1, light)
        _w(c, x, y - 1, core if big else light)
        _w(c, x, y + 1, "2")  # stem
        for _ in range(3):  # spores
            _w(c, x + rnd.randint(-5, 5), y - rnd.randint(3, 9), dark if rnd.random() < 0.7 else light)
    for _ in range(7):  # roots: 2 px wavy lines hanging across the view, with rootlets
        x0, y0 = rnd.uniform(0, N), rnd.uniform(0, N)
        ln, ph, amp = rnd.randint(30, 70), rnd.uniform(0, math.tau), rnd.uniform(1.5, 3)
        drift = rnd.uniform(-0.25, 0.25)
        for t in range(ln):
            x = x0 + drift * t + amp * math.sin(t / 9 + ph)
            thin = t > ln - 10
            _w(c, x, y0 + t, "B" if not thin and t % 5 == 0 else "b")
            if not thin:
                _w(c, x + 1, y0 + t, "1")
            if t % 13 == 6:  # rootlet
                side = 1 if (t // 13) % 2 else -1
                for k in range(1, 5):
                    _w(c, x + side * k, y0 + t + k * 0.7, "b" if k < 3 else "1")
    for _ in range(18):  # mycelium threads
        x0, y0 = rnd.uniform(0, N), rnd.uniform(0, N)
        ang = rnd.uniform(0, math.pi)
        for t in range(rnd.randint(5, 12)):
            if t % 4 != 3:
                _w(c, x0 + math.cos(ang) * t, y0 + math.sin(ang) * t, "2")
    return c.img


def _ziggurat(c, x0, y0, w, h, steps, rnd):
    """A buried stepped temple seen from above: each step a sandstone terrace (top face lit
    on the top and left, dark on the right), the riser of the next step visible under it,
    sand drifted into the corners, a small shrine with a dark door and a dull gold cap."""
    for s_ in range(steps):
        x, y, ww, hh = x0 + s_ * 3, y0 + s_ * 3, w - s_ * 6, h - s_ * 6
        if ww < 6 or hh < 5:
            break
        _block(c, x, y, ww, hh - 2, 2, ("8", "7", "6", "6", "o"))
        for _ in range(ww // 3):  # sand drifts on the terrace
            _w(c, x + rnd.randint(1, ww - 2), y + rnd.randint(1, 2), "8")
        _w(c, x + 1, y + 1, "9")
    sx, sy = x0 + w // 2 - 3, y0 + h // 2 - 3
    _block(c, sx, sy, 6, 3, 3, ("9", "8", "7", "7", "6"))
    _w(c, sx + 2, sy + 4, "o")
    _w(c, sx + 3, sy + 4, "o")
    _w(c, sx + 2, sy + 5, "o")
    _w(c, sx + 3, sy + 5, "o")
    _w(c, sx + 2, sy, "y")
    _w(c, sx + 3, sy, "y")


def _pyramidion(c, cx, cy, r):
    """An obelisk tip seen from above: four faces, the top and left ones lit, a gold cap."""
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            if max(abs(dx), abs(dy)) > r:
                continue
            if abs(dx) == abs(dy):
                k = "7"
            elif abs(dy) > abs(dx):
                k = "8" if dy < 0 else "6"
            else:
                k = "8" if dx < 0 else "6"
            _w(c, cx + dx, cy + dy, k)
    for t in range(-r + 1, r + 2):
        _w(c, cx + r + 1, cy + t, "o")
        _w(c, cx + t, cy + r + 1, "o")
    _w(c, cx, cy, "y")


def sand():
    """Dark pit under the sand temple: warm near-black depth; far below the tops of a buried
    temple in sandstone - a stepped terrace with a shrine, obelisk tips, pillar stumps -
    lit on the top-left with shadows; thin broken streams of falling sand; light dust."""
    c = Canvas(N, N)
    _base(c, 51, ("6", "d", "o"), (0.84, 0.36), cells=4)
    rnd = random.Random(71)
    _ziggurat(c, 12, 16, 34, 26, 3, rnd)
    _ziggurat(c, 76, 78, 26, 20, 2, rnd)
    _pyramidion(c, 100, 26, 4)
    _pyramidion(c, 30, 92, 3)
    for cx, cy, r in ((60, 56, 3), (70, 52, 2), (118, 64, 3), (12, 70, 2), (52, 118, 3), (90, 118, 2)):
        _stump(c, cx, cy, r, ("8", "7", "6"))
    for _ in range(10):  # falling sand: thin broken streams (wrap top to bottom)
        x, y0 = rnd.randrange(N), rnd.randrange(N)
        ln = rnd.randint(14, 36)
        for t in range(ln):
            if (t * 7 + x) % 9 < 2:
                continue
            _w(c, x, y0 + t, "9" if t < 2 else "8" if t < ln * 0.5 else "7")
    for _ in range(40):  # dust
        _w(c, rnd.uniform(0, N), rnd.uniform(0, N), rnd.choice("677"))
    return c.img


STYLES = {"ruins": ruins, "fungal": fungal, "sand": sand}


def room(style, back):
    """A piece of the style's room over the backdrop tiled 2x2 (256x256): wall tops (slot 4),
    a wall front row (slot 3), floor (slot 0) - to check that floor and walls read."""
    atlas = Image.open(f"{TILES}/{style}_tiles_atlas.png").convert("RGBA")
    tile = [atlas.crop((i * 16, 0, i * 16 + 16, 16)) for i in range(10)]
    img = Image.new("RGBA", (256, 256))
    for y in (0, 128):
        for x in (0, 128):
            img.paste(back, (x, y))
    for ty in range(4, 12):
        for tx in range(4, 12):
            if ty in (4, 5) or tx in (4, 11):
                t = tile[4]
            elif ty == 6:
                t = tile[3]
            else:
                t = tile[0]
            img.paste(t, (tx * 16, ty * 16), t)
    return img


def mock(out):
    parts = []
    for name, fn in STYLES.items():
        back = fn()
        mean = ImageStat.Stat(back.convert("L")).mean[0]
        print(name, "mean", round(mean, 1))
        parts.append(room(name, back).resize((512, 512), Image.NEAREST))
    sheet = Image.new("RGBA", (512 * len(parts) + 8 * (len(parts) - 1), 512), (255, 255, 255, 255))
    for i, p in enumerate(parts):
        sheet.paste(p, (i * 520, 0))
    sheet.save(out)


def main():
    if sys.argv[1:2] == ["--mock"]:
        mock(sys.argv[2])
    elif sys.argv[1:] == ["--apply"]:
        for name, fn in STYLES.items():
            img = fn()
            assert 15 <= ImageStat.Stat(img.convert("L")).mean[0] <= 25, name
            img.save(f"{TILES}/{name}_backdrop.png")
        print("backdrops v2 written:", ", ".join(f"{n}_backdrop.png" for n in STYLES))
    else:
        print(__doc__)


if __name__ == "__main__":
    main()
