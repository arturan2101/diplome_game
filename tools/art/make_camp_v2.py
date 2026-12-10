"""Camp, batch 22: the backdrop around the camp map, a fuller cliff edge, the camp stations
(weapon rack, training dummy, mirror) and camp furnishing. Nature theme colours like
tools/art/make_camp.py (docs/art-style.md "Nature theme").

Parts (python tools/art/make_camp_v2.py <part> ...; no argument: all of them):
  backdrop   assets/art/tiles/camp_backdrop.png, 128x128, seamless: dark forest crowns
             seen from above, rocks and moss in the gaps; darker and calmer than the camp
             floor so the map edge reads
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


PARTS = {"backdrop": lambda: backdrop().save(f"{TILES}/camp_backdrop.png")}


def main():
    if sys.argv[1:2] == ["--mock"]:
        mock_backdrop(sys.argv[2])
        return
    for name in sys.argv[1:] or list(PARTS):
        PARTS[name]()
        print(name, "done")


if __name__ == "__main__":
    main()
