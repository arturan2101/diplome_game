"""Readable secret-wall cracks for every floor style: ruins, flooded, fire, fungal, sand.

The cracked tiles (slot 6 wall front, slot 7 wall top) of these styles were the ruins
crack recoloured: a thin dark zig-zag on dark bricks. There it gets lost among the
style's own wall details (fungal brown roots, the blue water trickle of flooded slot 8,
the orange lava crack of fire slot 8, which is brighter than the real one).

New crack, drawn over the style's plain wall (slot 3 front, slot 4 top):
  - pale and wide: a 1-2 px black core with a light lip on the left (#d8d4c4, light
    from the top-left) and a grey lip on the right (#9aa2ad), so it is a light shape
    on the dark bricks, unlike the dark or coloured lines of the decor;
  - one short side branch, a chipped corner of a brick;
  - rubble at the base of the wall front (rows 12-14): pale stones with dark sides,
    which no ordinary wall tile has.
The top tile gets a matching wide crack with loose chips around it.
Only the PNG atlases change; slot numbers and the code stay the same.

The sand temple uses its own sandstone colours for the lips and the rubble (SAND), so the
crack is not grey on yellow stone.
The generators that write the atlases call main() for their styles at the end
(make_secret_wall.py: ruins, make_depth_styles.py: flooded and fire,
make_biome_tiles.py: fungal and sand), so the thin old crack never comes back. Alone:
    python tools/art/make_secret_crack_styles.py
"""
from PIL import Image

T = 16
TILES = "assets/art/tiles"
STYLES = ("ruins", "flooded", "fire", "fungal", "sand")

COL = {
    "K": (8, 7, 11, 255),        # #08070b crack core
    "D": (23, 22, 31, 255),      # #17161f crack depth
    "L": (216, 212, 196, 255),   # #d8d4c4 lit lip / lit stone top
    "M": (154, 162, 173, 255),   # #9aa2ad grey lip / stone
    "S": (76, 78, 95, 255),      # #4c4e5f stone side in shadow
}

# Sand temple: lit lip #d8bc84, shaded lip #8a7048, stone side #4a3c2c (theme colours)
SAND = {"L": (216, 188, 132, 255), "M": (138, 112, 72, 255), "S": (74, 60, 44, 255)}

# Wall front: rows 0-4 are the wall cap, 5 its edge, 6-14 bricks, 15 the base line.
FRONT = [
    "................",
    "................",
    "........LK......",
    "........LKM.....",
    ".......LKKM.....",
    ".......LKM......",
    "......LKKM......",
    "......LKDM..LM..",
    ".......LKKLKKM..",
    "........LKKM....",
    ".........LKM....",
    "........LKKM....",
    "........LKM.....",
    "...LM..LKMM.....",
    "..LMSMLMSMLMS...",
    "................",
]

# Wall top: the light top face of the wall seen from above.
TOP = [
    "................",
    "................",
    "........M.......",
    ".......LKM......",
    "......LKKM......",
    "......LKDM..L...",
    ".......LKKM.....",
    "....LM..LKKLKM..",
    "...LKKM.LKDM....",
    "......LKKKM.....",
    ".......LKM...M..",
    "......LKKM......",
    "......LKM...LS..",
    ".....M.M........",
    "................",
    "................",
]


def overlay(tile, pattern, colours):
    out = tile.copy()
    px = out.load()
    for y, row in enumerate(pattern):
        for x, ch in enumerate(row):
            if ch != ".":
                px[x, y] = colours[ch]
    return out


def main(styles=STYLES):
    for style in styles:
        colours = dict(COL, **SAND) if style == "sand" else COL
        path = f"{TILES}/{style}_tiles_atlas.png"
        atlas = Image.open(path).convert("RGBA")
        front = atlas.crop((3 * T, 0, 4 * T, T))
        top = atlas.crop((4 * T, 0, 5 * T, T))
        atlas.paste(overlay(front, FRONT, colours), (6 * T, 0))
        atlas.paste(overlay(top, TOP, colours), (7 * T, 0))
        atlas.save(path)
    print("secret cracks redrawn:", ", ".join(styles))


if __name__ == "__main__":
    main()
