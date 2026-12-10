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


PARTS = {"backdrop": lambda: backdrop().save(f"{TILES}/camp_backdrop.png"), "cliff": apply_cliff}


def main():
    if sys.argv[1:2] == ["--mock"]:
        mock_backdrop(sys.argv[2])
        return
    if sys.argv[1:2] == ["--mock-cliff"]:
        mock_cliff(sys.argv[2])
        return
    for name in sys.argv[1:] or list(PARTS):
        PARTS[name]()
        print(name, "done")


if __name__ == "__main__":
    main()
