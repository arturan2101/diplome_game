"""Make a generated picture tile seamlessly (batch 23 backdrops).

PixelLab draws pictures that do not wrap. This takes a picture larger than the target
(e.g. 160x160 for a 128x128 tile) and wraps it with a minimum-error cut, like image
quilting: the extra columns on the right continue the picture past the tile's right edge,
so they can stand in for its first columns; a cut that meanders top to bottom through the
overlap (where the two versions differ least) decides which version each pixel takes.
Then the same for the rows. No pixel is blended or invented: every pixel comes from the
source, so the palette stays exact.

Usage (from the project root):
  python tools/art/make_seamless.py <source.png> <out.png> [--size 128] [--crop x,y]
    --crop x,y   take the source from this corner (default 0,0); it needs size + overlap
                 pixels to the right and below
"""
import sys

from PIL import Image


def _dist(a, b):
    return sum((p - q) ** 2 for p, q in zip(a[:3], b[:3]))


def _cut(cost, rows, ov):
    """Minimum path top to bottom through cost[y][x] (x < ov), one column per row, moving
    at most one column between rows. Returns the column of every row."""
    acc = [row[:] for row in cost]
    back = [[0] * ov for _ in range(rows)]
    for y in range(1, rows):
        for x in range(ov):
            best, bx = None, x
            for px in (x - 1, x, x + 1):
                if 0 <= px < ov and (best is None or acc[y - 1][px] < best):
                    best, bx = acc[y - 1][px], px
            acc[y][x] += best
            back[y][x] = bx
    x = min(range(ov), key=lambda i: acc[rows - 1][i])
    path = [0] * rows
    for y in range(rows - 1, -1, -1):
        path[y] = x
        x = back[y][x]
    return path


def wrap_x(img, n):
    """img (w >= n + 2, any height) -> n wide, the left and right edges joining."""
    w, h = img.size
    ov = w - n
    px = img.load()
    cost = [[_dist(px[x, y], px[x + n, y]) for x in range(ov)] for y in range(h)]
    path = _cut(cost, h, ov)
    out = Image.new("RGBA", (n, h))
    op = out.load()
    for y in range(h):
        for x in range(n):
            op[x, y] = px[x + n, y] if x < path[y] else px[x, y]
    return out


def seamless(img, n=128):
    a = wrap_x(img, n)
    b = wrap_x(a.transpose(Image.TRANSPOSE), n).transpose(Image.TRANSPOSE)
    return b


def main():
    args = sys.argv[1:]
    n, crop = 128, (0, 0)
    if "--size" in args:
        i = args.index("--size")
        n = int(args[i + 1])
        del args[i:i + 2]
    if "--crop" in args:
        i = args.index("--crop")
        crop = tuple(int(v) for v in args[i + 1].split(","))
        del args[i:i + 2]
    src = Image.open(args[0]).convert("RGBA")
    src = src.crop((crop[0], crop[1], src.width, src.height))
    seamless(src, n).save(args[1])


if __name__ == "__main__":
    main()
