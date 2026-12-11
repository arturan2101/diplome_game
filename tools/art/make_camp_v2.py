"""Camp, batch 22: the backdrop around the camp map, a fuller cliff edge, the camp stations
(weapon rack, training dummy, mirror) and camp furnishing. Nature theme colours like
tools/art/make_camp.py (docs/art-style.md "Nature theme").

Parts (python tools/art/make_camp_v2.py <part> ...; no argument: all of them):
  backdrop   assets/art/tiles/camp_backdrop.png, 128x128, seamless: dark forest crowns
             seen from above, rocks and moss in the gaps; darker and calmer than the camp
             floor so the map edge reads
  cliff      assets/art/tiles/camp_tiles_atlas.png slots 6-8 (slots 0-5 untouched): 6 cliff
             front with an overhanging grass lip and the shadow under it, 7 seamless grassy
             plateau top, 8 new: the side of a cliff that runs vertically, the edge towards the
             floor on the right (TileTheme.wall_side_tile, mirrored for a floor on the left)
  stations   assets/art/level/weapon_rack.png (32x32), training_dummy_camp.png (32x32 x 4,
             sway loop), mirror.png (32x48) and mirror_glint.png (32x48 x 4, laid over the
             mirror); the bottom row of each is the bottom of its cell
  furnishing assets/art/level/: crates_barrels.png 32x32, log_bench.png 32x16,
             lantern_post.png 16x32 x 4 (flicker), banner_pole.png 16x48 x 4 (waving flag),
             woodpile.png 32x16, cooking_pot.png 16x16 x 4 (steam), camp_rocks.png 16x16,
             camp_decor.png 8 x 16x16 (no collision)
"""
import math
import os
import random
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from make_batch15 import Canvas, PAL  # noqa: E402

# nature theme extras (docs/art-style.md "Nature theme")
EXTRA = {"Q": "#5a8a4a", "K": "#8ac060", "C": "#8a8466", "c": "#6a6656", "X": "#9a9470", "I": "#c8c088"}

TILES = "assets/art/tiles"
LEVEL = "assets/art/level"
N = 128


def _hex(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (255,)


class NCanvas(Canvas):
    """Canvas that also knows the nature theme extras."""

    def set(self, x, y, k):
        if k in EXTRA:
            x, y = int(x), int(y)
            if 0 <= x < self.w and 0 <= y < self.h:
                self.img.putpixel((x, y), _hex(EXTRA[k]))
            return
        super().set(x, y, k)


def _wd(a, b):
    d = abs(a - b) % N
    return min(d, N - d)


# ---------------------------------------------------------------- backdrop

def _lattice(seed, cells):
    r = random.Random(seed)
    return [[r.random() for _ in range(cells)] for _ in range(cells)]


def noise(x, y, cells, lat):
    """Smooth value noise with period N (lat is a cells x cells lattice)."""
    fx, fy = x * cells / N, y * cells / N
    x0, y0 = int(math.floor(fx)), int(math.floor(fy))
    tx, ty = fx - x0, fy - y0
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
    a = lat[y0 % cells][x0 % cells]
    b = lat[y0 % cells][(x0 + 1) % cells]
    cc = lat[(y0 + 1) % cells][x0 % cells]
    d = lat[(y0 + 1) % cells][(x0 + 1) % cells]
    return (a * (1 - tx) + b * tx) * (1 - ty) + (cc * (1 - tx) + d * tx) * ty


def _wrap(v):
    return (v + N / 2) % N - N / 2


def backdrop():
    """Dark forest crowns from above. Each crown is a cluster of round lobes, lit from the
    top-left (a lighter rim on that side, a dark rim lower right), textured with leaf clumps
    from a fine noise; the gaps between crowns are deep shadow with grey rocks and a little
    moss. Seamless: every distance and the noise wrap at 128."""
    c = NCanvas(N, N)
    rnd = random.Random(2212)
    fine, mid = _lattice(1, 32), _lattice(2, 8)
    for y in range(N):
        for x in range(N):
            v = noise(x, y, 8, mid)
            k = "d" if v < 0.35 else "k"
            if v > 0.72 and noise(x, y, 32, fine) > 0.6:
                k = "n"   # moss on the forest floor
            c.set(x, y, k)
    rocks = [(rnd.uniform(0, N), rnd.uniform(0, N), rnd.uniform(4, 7)) for _ in range(16)]
    for rx, ry, rr in rocks:
        for y in range(int(ry - rr - 3), int(ry + rr + 4)):
            for x in range(int(rx - rr - 3), int(rx + rr + 4)):
                dx, dy = _wrap(x - rx), _wrap(y - ry)
                wob = 1 + 0.18 * math.sin(math.atan2(dy, dx) * 3 + rx)
                d = math.hypot(dx / rr, dy / (rr * 0.75)) / wob
                if d <= 1:
                    lit = -(dx / rr + dy / rr)
                    k = "e" if lit > 0.55 else "F" if lit > -0.3 else "f"
                    if d > 0.8 and lit < -0.2:
                        k = "s"
                    if lit > 0.3 and noise(x, y, 32, fine) > 0.62:
                        k = "N"   # moss cap
                    c.set(x % N, y % N, k)
                elif d <= 1.3 and dy > 0 and dx > -rr * 0.5:
                    c.set(x % N, y % N, "o")
    crowns = []
    for _ in range(40):
        cx, cy, r = rnd.uniform(0, N), rnd.uniform(0, N), rnd.uniform(8, 13)
        lobes = [(cx, cy, r)]
        for _ in range(rnd.randint(4, 6)):
            a = rnd.uniform(0, 2 * math.pi)
            lobes.append((cx + math.cos(a) * r * 0.62, cy + math.sin(a) * r * 0.62, r * rnd.uniform(0.42, 0.62)))
        crowns.append((cy, cx, lobes, r))
    crowns.sort()
    for cy0, cx0, lobes, r in crowns:
        span = int(r * 1.9)
        for y in range(int(cy0) - span, int(cy0) + span):
            for x in range(int(cx0) - span, int(cx0) + span):
                best = None
                for lx, ly, lr in lobes:
                    dx, dy = _wrap(x - lx), _wrap(y - ly)
                    d = math.hypot(dx, dy) / lr
                    if d <= 1 and (best is None or d < best[0]):
                        best = (d, dx / lr, dy / lr)
                if best is None:
                    for lx, ly, lr in lobes:   # cast shadow, lower right
                        if math.hypot(_wrap(x - lx - 2), _wrap(y - ly - 3)) <= lr:
                            c.set(x % N, y % N, "o")
                            break
                    continue
                d, nx, ny = best
                lit = -(nx + ny) * 0.7 + (noise(x, y, 32, fine) - 0.5) * 0.9
                if lit > 0.7:
                    k = "Q" if noise(x + 7, y + 3, 32, fine) > 0.72 else "N"
                elif lit > 0.25:
                    k = "N"
                elif lit > -0.45:
                    k = "n"
                else:
                    k = "g"
                if d > 0.9 and lit < 0:
                    k = "g"
                c.set(x % N, y % N, k)
    return c.img


def mock_backdrop(path):
    """Preview: the backdrop around a small camp map (grass, cliff top row), 3x zoom."""
    sys.path.insert(0, os.path.dirname(__file__))
    bd = backdrop()
    atlas = Image.open(f"{TILES}/camp_tiles_atlas.png").convert("RGBA")
    tile = lambda i: atlas.crop((i * 16, 0, i * 16 + 16, 16))  # noqa: E731
    W, H = 320, 224
    im = Image.new("RGBA", (W, H))
    for y in range(0, H, N):
        for x in range(0, W, N):
            im.paste(bd, (x, y))
    x0, y0, cols, rows = 64, 48, 12, 8
    for ty in range(rows):
        for tx in range(cols):
            if ty == 0:
                t = tile(7)
            elif ty == 1:
                t = tile(6)
            else:
                t = tile((0, 0, 0, 1, 0, 4)[(tx * 3 + ty * 5) % 6])
            im.paste(t, (x0 + tx * 16, y0 + ty * 16))
    im.resize((W * 3, H * 3), Image.NEAREST).save(path)


# ---------------------------------------------------------------- cliff edge

def _camp():
    import make_camp  # noqa: F401  (adds the nature colours to make_world_props.P)
    return make_camp


def plateau(seed=55):
    """Slot 7: the top of the cliff, seamless in every direction (no rim): rock overgrown
    with moss and grass, darker and rougher than the camp floor so the step reads: patches of
    dark moss, grass tufts, grey-brown stones breaking through."""
    mc = _camp()
    rng = random.Random(seed)
    lat = [[rng.random() for _ in range(4)] for _ in range(4)]
    g = mc.Grid(16, 16)
    for y in range(16):
        for x in range(16):
            fx, fy = x / 4, y / 4
            x0, y0 = int(fx), int(fy)
            tx, ty = fx - x0, fy - y0
            v = (lat[y0 % 4][x0 % 4] * (1 - tx) + lat[y0 % 4][(x0 + 1) % 4] * tx) * (1 - ty) + \
                (lat[(y0 + 1) % 4][x0 % 4] * (1 - tx) + lat[(y0 + 1) % 4][(x0 + 1) % 4] * tx) * ty
            g.set(x, y, "N" if v < 0.38 else "G")
    for _ in range(7):
        x, y = rng.randrange(16), rng.randrange(16)
        if g.get(x, y) == "G":
            g.set(x, y, "V")
    for pts in (((2, 3, "X"), (3, 3, "w"), (2, 4, "v"), (3, 4, "v"), (4, 4, "w"), (3, 5, "n"), (4, 5, "n")),
                ((11, 10, "X"), (12, 10, "v"), (11, 11, "n"))):          # stones breaking through
        for x, y, k in pts:
            g.set(x, y, k)
    return g


def _blocks(g, y0, y1, splits):
    """A band of rock blocks between rows y0..y1, split at the x in splits (wrapping): a light
    top row and left column, a dark lower right, cracks between the blocks."""
    edges = sorted(splits)
    for x in range(16):
        start = max([e for e in edges if e <= x] or [edges[-1] - 16])
        nxt = min([e for e in edges if e > x] or [edges[0] + 16])
        u = (x - start) / (nxt - start)
        for y in range(y0, y1 + 1):
            vv = (y - y0) / max(1, y1 - y0)
            k = "w"
            if x == start:
                k = "k"
            elif x == start + 1 or y == y0:
                k = "X"
            elif u + vv > 1.25:
                k = "v"
            if y == y1:
                k = "k"
            g.set(x, y, k)


FRONT_ROCKS = ((3, 6, 5.5, 4.0), (11, 5.5, 5.5, 3.6), (16, 11, 4.5, 3.8), (7, 11.5, 5.5, 3.6),
               (0, 11, 4.5, 3.8))


def cliff_front():
    """Slot 6: rows 0-1 the plateau's mossy lip (lit edge on row 0), moss hanging over rows
    2-3, a deep shadow under it, then the rock face as rounded boulders piled on each other
    (lit top-left, dark lower right, dark cracks between them), and the contact shadow on
    row 15. Seamless left to right (the boulders wrap)."""
    mc = _camp()
    g = mc.Grid(16, 16)
    g.rect(0, 2, 15, 14, "s")
    for cx, cy, rx, ry in FRONT_ROCKS:
        for y in range(16):
            for x in range(16):
                dx = (x + 0.5 - cx + 8) % 16 - 8
                dy = y + 0.5 - cy
                d = math.hypot(dx / rx, dy / ry)
                if d > 1:
                    continue
                lit = -(dx / rx * 0.8 + dy / ry)
                k = "X" if lit > 0.55 else "w" if lit > -0.35 else "v"
                if d > 0.86:
                    k = "k" if lit < 0.2 else "v"
                g.set(x, y, k)
    g.set(2, 4, "x")
    g.set(9, 4, "x")
    g.set(5, 9, "x")
    for x in range(16):
        g.set(x, 0, "V" if x % 5 else "G")
        g.set(x, 1, "G" if x % 3 else "N")
        hang = (1, 2, 1, 1, 2, 1, 1, 1, 2, 2, 1, 1, 2, 1, 1, 1)[x]
        for y in range(2, 2 + hang):
            g.set(x, y, "N")
        g.set(x, 2 + hang, "s")          # shadow under the lip
        g.set(x, 15, "o")
    return g


def cliff_side():
    """Slot 8: a cliff running vertically, floor on the right: the plateau, a lit grass lip at
    x 9, the rock of the cliff side (x 10-14, light, mid, dark, with cracks) and a dark foot at
    x 15. Seamless top to bottom."""
    g = plateau(55)
    for y in range(16):
        g.set(9, y, "V" if y % 4 else "G")
        g.set(10, y, "X")
        g.set(11, y, "w")
        g.set(12, y, "w")
        g.set(13, y, "v")
        g.set(14, y, "v")
        g.set(15, y, "s")
    for x, y in ((10, 5), (11, 5), (12, 6), (12, 12), (13, 12), (14, 13), (11, 9)):   # cracks
        g.set(x, y, "k")
        g.set(x, y + 1, "X" if x < 13 else "w")
    for y in (2, 8, 14):
        g.set(10, y, "N")                  # moss hanging over the edge
    return g


def apply_cliff():
    atlas = Image.open(f"{TILES}/camp_tiles_atlas.png").convert("RGBA")
    out = Image.new("RGBA", (16 * 9, 16))
    out.paste(atlas.crop((0, 0, 16 * 6, 16)), (0, 0))
    for i, t in ((6, cliff_front()), (7, plateau()), (8, cliff_side())):
        out.paste(t.image(), (i * 16, 0))
    out.save(f"{TILES}/camp_tiles_atlas.png")


def mock_cliff(path):
    """Preview: a camp clearing walled by cliffs 2-3 cells thick, over the backdrop."""
    atlas = Image.open(f"{TILES}/camp_tiles_atlas.png").convert("RGBA")
    tiles = {i: atlas.crop((i * 16, 0, i * 16 + 16, 16)) for i in range(6)}
    tiles[6], tiles[7], tiles[8] = cliff_front().image(), plateau().image(), cliff_side().image()
    mirrored = tiles[8].transpose(Image.FLIP_LEFT_RIGHT)
    W, H = 16 * 16, 16 * 12
    im = Image.new("RGBA", (W, H))
    bd = backdrop()
    for y in range(0, H, N):
        for x in range(0, W, N):
            im.paste(bd, (x, y))
    wall = lambda x, y: x < 3 or x > 12 or y < 3 or (y > 9 and not 6 <= x <= 9) or y > 10  # noqa: E731
    for ty in range(12):
        for tx in range(16):
            if tx in (0, 15) or ty in (0, 11):
                continue
            if not wall(tx, ty):
                t = tiles[(0, 0, 1, 0, 4, 0, 0)[(tx * 3 + ty * 5) % 7]]
            elif not wall(tx, ty + 1):
                t = tiles[6]
            elif not wall(tx + 1, ty):
                t = tiles[8]
            elif not wall(tx - 1, ty):
                t = mirrored
            else:
                t = tiles[7]
            im.paste(t, (tx * 16, ty * 16))
    im.resize((W * 3, H * 3), Image.NEAREST).save(path)


# ---------------------------------------------------------------- stations

def _line(g, pts, key):
    for x, y in pts:
        g.set(x, y, key)


def outline_outer(g, key="o", inner=None):
    """Outline only the outer silhouette: empty pixels reachable from the frame border that
    touch a filled pixel. Holes inside (the gaps of a rack) stay see-through; with inner set,
    the holes' rims get that colour instead (a softer edge)."""
    outside, stack = set(), [(x, y) for x in range(g.w) for y in (0, g.h - 1)] + \
        [(x, y) for y in range(g.h) for x in (0, g.w - 1)]
    while stack:
        x, y = stack.pop()
        if (x, y) in outside or not (0 <= x < g.w and 0 <= y < g.h) or g.get(x, y) != ".":
            continue
        outside.add((x, y))
        stack += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    edge = [(x, y) for y in range(g.h) for x in range(g.w) if g.get(x, y) == "." and any(
        g.get(x + dx, y + dy) not in (".", "d", key) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
    for x, y in edge:
        if (x, y) in outside:
            g.set(x, y, key)
        elif inner:
            g.set(x, y, inner)


def weapon_rack():
    """A wooden weapon rack (32x32, the bottom row is the bottom of the cell): two posts, a
    top beam with three pegs and a lower shelf; from the pegs hang a sword, a bow and a
    crossbow, a spear leans on the right post, two daggers lie on the shelf. Outlined
    outside only, so the grass shows between the weapons."""
    mc = _camp()
    g = mc.Grid(32, 32)
    for x0 in (2, 26):                                   # posts
        g.rect(x0, 7, x0 + 2, 28, "B")
        g.rect(x0, 7, x0, 28, "c")
        g.rect(x0 + 2, 7, x0 + 2, 28, "b")
        g.rect(x0 - 1, 28, x0 + 3, 29, "b")
        g.rect(x0 - 1, 28, x0 + 3, 28, "B")
    g.rect(1, 5, 30, 5, "c")                             # top beam
    g.rect(1, 6, 30, 7, "B")
    g.rect(1, 8, 30, 8, "b")
    g.rect(3, 23, 27, 23, "c")                           # lower shelf
    g.rect(3, 24, 27, 24, "b")
    for px in (7, 13, 20):                               # pegs
        g.set(px, 9, "b")
    # sword on the left peg: pommel, grip, crossguard, blade
    g.set(7, 10, "Y")
    _line(g, ((7, 11), (7, 12)), "b")
    _line(g, ((5, 13), (6, 13), (7, 13), (8, 13), (9, 13)), "Y")
    _line(g, ((5, 13), (9, 13)), "y")
    for y in range(14, 22):
        g.set(6, y, "W")
        g.set(7, y, "m")
        g.set(8, y, "T")
    g.set(7, 22, "m")
    # bow on the second peg: the string straight, the limbs bulging to the right
    for y in range(10, 23):
        t = (y - 10) / 12
        bx = 11 + int(round(3 * math.sin(math.pi * t)))
        g.set(bx, y, "c" if t < 0.5 else "B")
        g.set(bx + 1, y, "b")
        if bx > 11:
            g.set(11, y, "m")
    _line(g, ((14, 15), (14, 16), (14, 17)), "u")       # grip wrap
    # crossbow on the third peg: stock down, the steel prod across, the string under it
    for y in range(10, 21):
        g.set(19, y, "B")
        g.set(20, y, "b")
    g.set(19, 10, "c")
    for x in range(15, 24):
        g.set(x, 12, "T" if 16 <= x <= 22 else "e")
    g.set(15, 13, "e")
    g.set(23, 13, "e")
    for x in range(16, 23):
        g.set(x, 14, "m")
    g.set(21, 17, "e")
    # two daggers lying on the shelf
    for x0, y0 in ((4, 22), (12, 22)):
        _line(g, ((x0, y0), (x0 + 1, y0)), "b")
        g.set(x0 + 2, y0, "Y")
        for x in range(x0 + 3, x0 + 7):
            g.set(x, y0, "W" if x < x0 + 6 else "m")
    # spear standing between the crossbow and the right post: pale ash shaft, steel head
    # above the beam
    for y in range(4, 30):
        g.set(24, y, "X")
        g.set(25, y, "v")
    _line(g, ((24, 0), (25, 0), (23, 1), (24, 1), (25, 1), (26, 1), (24, 2), (25, 2)), "m")
    _line(g, ((24, 0), (24, 1), (24, 2)), "W")
    _line(g, ((24, 3), (25, 3)), "Y")
    outline_outer(g)
    g.rect(1, 31, 30, 31, "d")
    return g


DUMMY_SWAY = (0, 1, 0, -1)   # px the top leans per frame (a gentle sway)


def training_dummy(frame):
    """A straw training dummy on a pole (32x32, 4 frames loop): a burlap head with stitched
    eyes, a straw body tied with rope, a crossbar for arms and a round wooden shield strapped
    on its left arm. It sways from the foot of the pole: the higher the row, the further it
    leans (DUMMY_SWAY)."""
    mc = _camp()
    base = mc.Grid(32, 32)
    base.rect(15, 6, 16, 29, "B")                        # pole
    base.rect(15, 6, 15, 29, "c")
    base.rect(12, 28, 19, 29, "b")                       # foot block
    base.rect(12, 28, 19, 28, "B")
    base.rect(6, 12, 25, 13, "B")                        # crossbar arms
    base.rect(6, 12, 25, 12, "c")
    for y in range(32):                                  # straw body
        for x in range(32):
            dx, dy = (x + 0.5 - 16) / 6.2, (y + 0.5 - 17) / 7.5
            if dx * dx + dy * dy <= 1:
                k = "x" if dx + dy * 0.5 < -0.35 else "X" if dx + dy * 0.5 < 0.45 else "w"
                if x % 3 == 0 and (y + x) % 4 and k != "w":
                    k = "X" if k == "x" else "w"         # straw strands
                base.set(x, y, k)
    for x in range(11, 22):                              # rope ties
        base.set(x, 14, "b" if x % 2 else "B")
        base.set(x, 20, "b" if x % 2 else "B")
    for y in range(24, 27):                              # straw sticking out at the bottom
        for x in (13, 15, 17, 19):
            if y - 24 < 1 + (x % 3):
                base.set(x, y, "X")
    for y in range(32):                                  # burlap head
        for x in range(32):
            dx, dy = (x + 0.5 - 16) / 4.2, (y + 0.5 - 6) / 4.2
            if dx * dx + dy * dy <= 1:
                base.set(x, y, "X" if dx + dy < -0.4 else "w" if dx + dy < 0.6 else "v")
    _line(base, ((14, 5), (13, 6), (14, 6), (15, 6)), "b")   # stitched cross eyes, a seam mouth
    _line(base, ((18, 5), (17, 6), (18, 6), (19, 6)), "b")
    _line(base, ((14, 8), (15, 8), (16, 8), (17, 8), (18, 8)), "b")
    for y in range(32):                                  # shield on the left arm
        for x in range(32):
            d = math.hypot(x + 0.5 - 8, y + 0.5 - 17)
            if d <= 5:
                k = "T" if d > 4 else "c" if (x + y) % 6 < 3 else "B"
                if d > 4 and x + y > 25:
                    k = "e"
                base.set(x, y, k)
    _line(base, ((7, 16), (8, 16), (7, 17), (8, 17)), "m")    # boss
    base.set(7, 16, "W")
    g = mc.Grid(32, 32)
    lean = DUMMY_SWAY[frame]
    for y in range(32):
        off = int(round(lean * max(0, 27 - y) / 14)) if y < 27 else 0
        for x in range(32):
            k = base.get(x, y)
            if k != ".":
                g.set(x + off, y, k)
    g.outline()
    g.rect(9, 31, 22, 31, "d")
    return g


def mirror():
    """A full-length mirror (32x48, the bottom row is the bottom of the cell): a carved wooden
    frame with an arched top, gold trim and a crest, dark blue glass with a soft sheen and two
    still highlights, on two carved legs."""
    mc = _camp()
    g = mc.Grid(32, 48)
    cx = 15.5

    def inside(x, y, shrink):
        if y < 4 + shrink or y > 41 - shrink:
            return False
        hw = 11 - shrink
        if y < 15:                                       # arched top
            top = 4 + shrink
            r = hw
            cy = top + r
            if y < cy and math.hypot(x + 0.5 - cx, y + 0.5 - cy) > r:
                return False
        return abs(x + 0.5 - cx) <= hw
    for y in range(48):
        for x in range(32):
            if inside(x, y, 0):
                g.set(x, y, "B")
                if not inside(x, y, 1):
                    g.set(x, y, "c" if x + 0.5 < cx else "b")
                elif not inside(x, y, 2):
                    g.set(x, y, "Y" if (x + y) % 4 else "y")   # gold trim
                elif inside(x, y, 3):
                    t = (y - 7) / 33
                    k = "j"
                    if (x - 6) + (y - 8) * 0.35 < 7 * (1 - t) + 3 and (x + y) % 2 == 0:
                        k = "l"                             # sheen on the upper left
                    g.set(x, y, k)
    for x, y in ((8, 14), (9, 13), (10, 12), (11, 11), (9, 16), (10, 15)):   # still highlights
        g.set(x, y, "L")
    _line(g, ((22, 33), (23, 32)), "l")
    # carved crest on top
    _line(g, ((14, 1), (15, 1), (16, 1), (17, 1), (13, 2), (14, 2), (17, 2), (18, 2), (15, 0), (16, 0)), "Y")
    _line(g, ((15, 2), (16, 2), (15, 3), (16, 3)), "R")
    # legs and feet
    for x0 in (7, 22):
        g.rect(x0, 42, x0 + 2, 45, "B")
        g.rect(x0, 42, x0, 45, "c")
        g.rect(x0 - 1, 45, x0 + 3, 46, "b")
    g.rect(6, 41, 25, 41, "b")
    g.outline()
    g.rect(5, 47, 26, 47, "d")
    return g


def mirror_glint(frame):
    """The glint on the mirror (32x48, 4 frames, laid over mirror.png): a bright diagonal
    streak sweeping across the glass from the upper left to the lower right; frame 3 only a
    sparkle at the top."""
    mc = _camp()
    full = mirror()
    g = mc.Grid(32, 48)
    pos = (13, 22, 31, None)[frame]
    for y in range(48):
        for x in range(32):
            if full.get(x, y) not in ("j", "l", "L"):
                continue
            if pos is not None:
                u = x + (y - 8) * 0.6 - pos
                if 0 <= u < 2:
                    g.set(x, y, "W")
                elif 2 <= u < 3:
                    g.set(x, y, "L")
    if frame == 3:
        _line(g, ((22, 9), (21, 10), (22, 10), (23, 10), (22, 11)), "L")
        g.set(22, 10, "W")
    return g


# ---------------------------------------------------------------- furnishing

def _ellipse(g, cx, cy, rx, ry, key_fn):
    for y in range(g.h):
        for x in range(g.w):
            dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            if dx * dx + dy * dy <= 1:
                k = key_fn(x, y, dx, dy)
                if k:
                    g.set(x, y, k)


def _crate(g, x0, y0, w, h):
    """A wooden crate seen from the front-top: a lit top face, a front of planks with a dark
    cross brace."""
    g.rect(x0, y0, x0 + w - 1, y0 + 2, "u")              # top face
    g.rect(x0, y0 + 2, x0 + w - 1, y0 + 2, "c")
    g.rect(x0, y0 + 3, x0 + w - 1, y0 + h - 1, "c")      # front
    for x in range(x0 + 3, x0 + w - 1, 3):
        g.rect(x, y0 + 3, x, y0 + h - 1, "B")
    g.rect(x0, y0 + 3, x0 + w - 1, y0 + 3, "B")
    g.rect(x0, y0 + h - 1, x0 + w - 1, y0 + h - 1, "b")
    g.rect(x0, y0 + 3, x0, y0 + h - 1, "B")
    g.rect(x0 + w - 1, y0 + 3, x0 + w - 1, y0 + h - 1, "b")
    for i in range(w - 2):                               # the brace
        g.set(x0 + 1 + i, y0 + 4 + int(i * (h - 6) / (w - 3)), "b")


def _barrel(g, x0, y0, w, h):
    """An upright barrel: a lit round lid, staves shaded left to right, two iron hoops."""
    for y in range(y0 + 2, y0 + h):
        bulge = 1 if y0 + 4 <= y <= y0 + h - 4 else 0
        for x in range(x0 - bulge, x0 + w + bulge):
            u = (x - x0 + bulge) / (w + 2 * bulge)
            g.set(x, y, "u" if u < 0.2 else "c" if u < 0.6 else "B" if u < 0.85 else "b")
    for y in (y0 + 4, y0 + h - 3):
        for x in range(x0 - 1, x0 + w + 1):
            if g.get(x, y) != ".":
                g.set(x, y, "S" if x < x0 + w * 0.6 else "e")
    _ellipse(g, x0 + w / 2, y0 + 2, w / 2, 2, lambda x, y, dx, dy: "c" if dx * dx + dy * dy > 0.5 else "u")


def crates_barrels():
    """Crates and barrels (32x32): two stacked crates on the left, a barrel and a small
    barrel lying beside it on the right, a sack leaning on the crates."""
    mc = _camp()
    g = mc.Grid(32, 32)
    _crate(g, 2, 7, 13, 11)                              # upper crate
    _crate(g, 1, 17, 15, 13)                             # lower crate
    _barrel(g, 19, 14, 9, 16)
    _ellipse(g, 15.5, 26.5, 3.6, 3.5, lambda x, y, dx, dy: "X" if dx + dy < -0.3 else "w" if dx + dy < 0.6 else "v")
    _line(g, ((14, 23), (15, 23), (16, 23)), "b")       # the sack's tie
    g.outline()
    g.rect(1, 31, 29, 31, "d")
    return g


def log_bench():
    """A log bench (32x16): a split log lying on two short stumps, the cut ends showing
    rings, the flat seat lit."""
    mc = _camp()
    g = mc.Grid(32, 16)
    for x0 in (5, 23):                                   # stump legs
        g.rect(x0, 10, x0 + 3, 13, "B")
        g.rect(x0, 10, x0, 13, "c")
    g.rect(2, 5, 29, 6, "u")                             # flat seat top
    g.rect(2, 7, 29, 9, "c")                             # bark side
    g.rect(2, 10, 29, 10, "B")
    for x in range(4, 28, 5):
        g.set(x, 8, "B")
        g.set(x + 1, 9, "b")
    for x0 in (1, 30):                                   # cut ends with rings
        g.rect(x0, 5, x0, 10, "x")
        g.set(x0, 7, "y")
    g.outline()
    g.rect(2, 15, 29, 15, "d")
    return g


LANTERN_FLAME = (("Z", "Y", 0), ("Y", "Z", 1), ("Z", "Z", 0), ("Y", "Y", -1))


def lantern_post(frame):
    """A lantern post (16x32, 4 frames, flicker loop): a wooden post with an arm, an iron
    lantern hanging from it, a flame inside that flickers and a warm halo of glass."""
    mc = _camp()
    g = mc.Grid(16, 32)
    g.rect(3, 4, 4, 29, "B")                             # post
    g.rect(3, 4, 3, 29, "c")
    g.rect(2, 28, 6, 29, "b")
    g.rect(3, 4, 11, 5, "B")                             # arm
    g.rect(3, 4, 11, 4, "c")
    g.set(10, 6, "e")                                    # hook
    g.rect(8, 7, 12, 7, "e")                             # lantern cap
    g.rect(9, 6, 11, 6, "S")
    g.rect(8, 8, 12, 13, "y")                            # glass
    g.rect(8, 8, 8, 13, "e")
    g.rect(12, 8, 12, 13, "e")
    g.rect(8, 14, 12, 14, "e")
    core, outer, up = LANTERN_FLAME[frame]
    g.rect(9, 9, 11, 13, "Y")
    _line(g, ((10, 10 - up), (10, 11), (10, 12)), core)
    g.set(10, 11, "W")
    g.set(9 + (frame % 2) * 2, 12, outer)
    g.outline()
    for x, y in ((7, 10), (13, 11), (10, 15)) if frame % 2 == 0 else ((7, 11), (13, 10), (10, 15), (14, 9)):
        g.set(x, y, "Y")                                 # light thrown out of the glass
    g.rect(2, 31, 7, 31, "d")
    return g


def banner_pole(frame):
    """A banner pole (16x48, 4 frames, the flag waves): a tall pole with a gold finial and a
    red pennant with a gold emblem, its free end rippling (a wave travels along it)."""
    mc = _camp()
    g = mc.Grid(16, 48)
    g.rect(2, 3, 3, 45, "B")
    g.rect(2, 3, 2, 45, "c")
    g.rect(1, 44, 5, 45, "b")
    _line(g, ((2, 1), (3, 1), (2, 2), (3, 2)), "Y")
    g.set(2, 0, "Z")
    for x in range(4, 15):                               # the flag, top edge y 4, 14 tall
        t = (x - 4) / 10
        wave = int(round(math.sin(t * 5 - frame * math.pi / 2) * 1.6 * t))
        top = 4 + wave
        bottom = 19 - int(t * 4) + wave                  # it narrows to the tip
        if x >= 13 and (x - 13) % 2 == 0:
            bottom -= 2                                  # a swallow-tail notch
        for y in range(top, bottom + 1):
            shade = math.cos(t * 5 - frame * math.pi / 2)
            g.set(x, y, "q" if shade > 0.4 else "R" if shade > -0.4 else "r")
        g.set(x, bottom, "Y")
    for x, y in ((6, 9), (7, 8), (8, 9), (7, 10), (7, 11)):   # emblem (a small sun cross)
        w = int(round(math.sin(((x - 4) / 10) * 5 - frame * math.pi / 2) * 1.6 * (x - 4) / 10))
        g.set(x, y + w, "Y")
    g.outline()
    g.rect(1, 47, 6, 47, "d")
    return g


def woodpile():
    """A woodpile (32x16): logs stacked in a low pyramid (4, 3, 2), their cut ends facing us
    (bark rim, pale face, a dark heart), dark gaps between them, an axe stuck in the top."""
    mc = _camp()
    g = mc.Grid(32, 16)
    rows = [(13, (5, 11, 17, 23)), (8, (8, 14, 20)), (3, (11, 17))]
    for cy, xs in rows:                                  # dark wood behind the ends
        g.rect(xs[0] - 2, cy - 2, xs[-1] + 3, cy + 2, "b")
    for cy, xs in rows:
        for cx in xs:
            _ellipse(g, cx + 0.5, cy + 0.5, 2.9, 2.6,
                     lambda x, y, dx, dy: "B" if dx * dx + dy * dy > 0.62 else "x" if dx + dy < 0.1 else "X")
            g.set(cx, cy, "y")
    g.rect(14, 0, 14, 1, "b")                            # the axe in the top log
    _line(g, ((15, 0), (16, 0), (15, 1), (16, 1), (17, 1)), "T")
    g.set(17, 0, "m")
    g.outline()
    g.rect(2, 15, 28, 15, "d")
    return g


def cooking_pot(frame):
    """A cooking pot (16x16, 4 frames loop): a black iron pot on three stones over embers,
    a stew inside, steam curling up."""
    mc = _camp()
    g = mc.Grid(16, 16)
    _ellipse(g, 8, 10.5, 5.5, 3.8, lambda x, y, dx, dy: "e" if dx + dy < -0.5 else "f" if dx + dy < 0.5 else "s")
    _ellipse(g, 8, 8, 4.5, 1.6, lambda x, y, dx, dy: "c" if dx * dx + dy * dy < 0.5 else "B")
    g.rect(3, 7, 3, 8, "S")
    g.rect(13, 7, 13, 8, "S")
    for x, k in ((2, "w"), (7, "v"), (12, "w")):         # stones
        g.set(x, 14, k)
        g.set(x + 1, 14, "v")
    _line(g, ((5, 14), (6, 14), (9, 14), (10, 14)), "q")  # embers
    g.set(8 + (frame % 2), 14, "Y")
    g.outline()
    for i in range(3):                                   # two puffs of steam rising and curling
        y = 5 - ((frame + i * 2) % 6)
        x = 7 + int(round(math.sin((y + i) * 1.3)))
        if y < 0:
            continue
        g.set(x, y, "W" if y > 3 else "m")
        g.set(x + 1, y, "m" if y > 2 else "T")
        if y > 1:
            g.set(x, y - 1, "m")
    return g


def camp_rocks():
    """Two rocks with moss (16x16): a big one and a small one in front of it."""
    mc = _camp()
    g = mc.Grid(16, 16)
    _ellipse(g, 7, 8, 5.5, 4.5, lambda x, y, dx, dy: "N" if dy < -0.55 and dx < 0.3 else "X" if dx + dy < -0.4 else "w" if dx + dy < 0.5 else "v")
    _ellipse(g, 11.5, 12, 3, 2.4, lambda x, y, dx, dy: "X" if dx + dy < -0.3 else "w" if dx + dy < 0.5 else "v")
    g.outline()
    g.rect(2, 15, 14, 15, "d")
    return g


def camp_decor():
    """Small decor (8 x 16x16, no collision): 0 tall grass, 1 fern, 2 flowers (red and
    yellow), 3 blue flowers, 4 a few mushrooms, 5 one big red mushroom, 6 pebbles, 7 a cut
    stump. Low and soft: grass and flowers without an outline, the stump and mushrooms with
    one."""
    mc = _camp()
    out = []
    g = mc.Grid(16, 16)                                  # 0 tall grass: dark base, light blades
    for x, h, lean in ((4, 6, -1), (6, 9, 0), (7, 7, 1), (9, 10, 0), (10, 7, 1), (12, 8, 1)):
        for i in range(h):
            y = 14 - i
            xx = x + (lean if i > h * 0.6 else 0)
            g.set(xx, y, "n" if i < 2 else "N" if i < h * 0.5 else "V" if i < h - 1 else "x")
    out.append(g)
    g = mc.Grid(16, 16)                                  # 1 fern: dark fronds with light tips
    for side in (-1, 1):
        for i in range(1, 7):
            x, y = 8 + side * i, 12 - int(i * 0.7)
            g.set(x, y, "N")
            g.set(x, y - 1, "V" if i > 3 else "N")
            g.set(x, y + 1, "n")
    g.rect(8, 7, 8, 14, "n")
    _line(g, ((8, 6), (8, 5)), "V")
    out.append(g)
    g = mc.Grid(16, 16)                                  # 2 flowers
    for (x, y, k) in ((4, 8, "q"), (9, 6, "Y"), (12, 9, "q"), (7, 11, "Y")):
        g.set(x, y + 1, "G")
        g.set(x, y + 2, "N")
        _line(g, ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)), k)
        g.set(x, y, "Z" if k == "q" else "q")
    out.append(g)
    g = mc.Grid(16, 16)                                  # 3 blue flowers
    for (x, y) in ((5, 7), (10, 9), (7, 12)):
        g.set(x, y + 1, "G")
        g.set(x, y + 2, "N")
        _line(g, ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)), "l")
        g.set(x, y, "W")
    out.append(g)
    g = mc.Grid(16, 16)                                  # 4 three brown mushrooms
    for (x, y, w) in ((4, 9, 2), (9, 11, 3), (12, 6, 2)):
        g.rect(x, y + 1, x, y + 3, "W")
        g.rect(x + 1, y + 1, x + 1, y + 2, "m") if w > 2 else None
        _line(g, [(x + d, y) for d in range(-w, w + 1)], "c")
        _line(g, [(x + d, y - 1) for d in range(-w + 1, w)], "u")
        g.set(x - w + 1, y - 1, "x")
    g.outline()
    out.append(g)
    g = mc.Grid(16, 16)                                  # 5 big red mushroom
    g.rect(7, 9, 8, 13, "W")
    g.rect(8, 9, 8, 13, "m")
    _ellipse(g, 8, 7.5, 5, 3.2, lambda x, y, dx, dy: "q" if dx + dy < -0.2 else "R" if dy < 0.6 else "r")
    for x, y in ((6, 6), (9, 5), (10, 8), (5, 8)):
        g.set(x, y, "W")
    g.outline()
    out.append(g)
    g = mc.Grid(16, 16)                                  # 6 pebbles
    for (x, y, w) in ((2, 5, 3), (9, 3, 2), (5, 10, 2), (11, 9, 3)):
        g.rect(x, y, x + w - 1, y, "x")
        g.rect(x, y + 1, x + w - 1, y + 1, "w")
        g.set(x + w - 1, y + 1, "v")
        g.rect(x, y + 2, x + w - 1, y + 2, "v")
    g.outline("n")
    out.append(g)
    g = mc.Grid(16, 16)                                  # 7 stump
    g.rect(4, 8, 11, 13, "B")
    g.rect(4, 8, 5, 13, "c")
    g.rect(10, 8, 11, 13, "b")
    _ellipse(g, 8, 7.5, 4.5, 2.2, lambda x, y, dx, dy: "x" if dx * dx + dy * dy < 0.45 else "X")
    g.set(8, 7, "y")
    _line(g, ((3, 13), (12, 13), (2, 14), (13, 14)), "b")   # roots
    g.outline()
    g.set(4, 6, "V")
    g.set(4, 5, "G")
    out.append(g)
    return out


def mock_props(path, items):
    """Preview: props on a strip of camp grass, 5x."""
    atlas = Image.open(f"{TILES}/camp_tiles_atlas.png").convert("RGBA")
    grass = atlas.crop((0, 0, 16, 16))
    W = sum(i.width for i in items) + 8 * (len(items) + 1)
    H = max(i.height for i in items) + 16
    im = Image.new("RGBA", (W, H))
    for y in range(0, H, 16):
        for x in range(0, W, 16):
            im.paste(grass, (x, y))
    x = 8
    for it in items:
        im.alpha_composite(it, (x, H - 8 - it.height))
        x += it.width + 8
    im.resize((W * 5, H * 5), Image.NEAREST).save(path)


def _strip(imgs):
    w, h = imgs[0].size
    out = Image.new("RGBA", (w * len(imgs), h))
    for i, im in enumerate(imgs):
        out.paste(im, (i * w, 0))
    return out


def apply_stations():
    weapon_rack().image().save(f"{LEVEL}/weapon_rack.png")
    _strip([training_dummy(i).image() for i in range(4)]).save(f"{LEVEL}/training_dummy_camp.png")
    mirror().image().save(f"{LEVEL}/mirror.png")
    _strip([mirror_glint(i).image() for i in range(4)]).save(f"{LEVEL}/mirror_glint.png")


def apply_furnishing():
    crates_barrels().image().save(f"{LEVEL}/crates_barrels.png")
    log_bench().image().save(f"{LEVEL}/log_bench.png")
    _strip([lantern_post(i).image() for i in range(4)]).save(f"{LEVEL}/lantern_post.png")
    _strip([banner_pole(i).image() for i in range(4)]).save(f"{LEVEL}/banner_pole.png")
    woodpile().image().save(f"{LEVEL}/woodpile.png")
    _strip([cooking_pot(i).image() for i in range(4)]).save(f"{LEVEL}/cooking_pot.png")
    camp_rocks().image().save(f"{LEVEL}/camp_rocks.png")
    _strip([d.image() for d in camp_decor()]).save(f"{LEVEL}/camp_decor.png")


PARTS = {"backdrop": lambda: backdrop().save(f"{TILES}/camp_backdrop.png"), "cliff": apply_cliff,
         "stations": apply_stations, "furnishing": apply_furnishing}


def main():
    if sys.argv[1:2] == ["--mock"]:
        mock_backdrop(sys.argv[2])
        return
    if sys.argv[1:2] == ["--mock-stations"]:
        items = [weapon_rack().image()] + [training_dummy(i).image() for i in range(4)]
        m = mirror().image()
        items.append(m)
        for i in range(4):
            mm = m.copy()
            mm.alpha_composite(mirror_glint(i).image())
            items.append(mm)
        mock_props(sys.argv[2], items)
        return
    if sys.argv[1:2] == ["--mock-furnishing"]:
        items = [crates_barrels().image(), log_bench().image(), woodpile().image(), camp_rocks().image()]
        items += [lantern_post(i).image() for i in range(4)] + [banner_pole(i).image() for i in range(4)]
        items += [cooking_pot(i).image() for i in range(4)] + [d.image() for d in camp_decor()]
        mock_props(sys.argv[2], items)
        return
    if sys.argv[1:2] == ["--mock-cliff"]:
        mock_cliff(sys.argv[2])
        return
    for name in sys.argv[1:] or list(PARTS):
        PARTS[name]()
        print(name, "done")


if __name__ == "__main__":
    main()
