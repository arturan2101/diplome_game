"""Heavy steps for the walk-down strip of the three wardens.

The PixelLab walk south (warden_walk_down.png) only sways the shield: the legs stay
still and the boss glides. This script keeps each frame's upper body (arms, shield,
sash) and redraws the legs as a heavy two-step cycle, 6 frames at 10 fps:

    0 contact   both feet down, body sinks 1 px, dust at the foot that just landed
    1 lift R    the right foot (screen right) rises 2 px, weight shifts left 1 px
    2 pass R    the right foot is 3 px up, the body rises 1 px
    3 contact   both feet down, body sinks 1 px, dust at the right foot
    4 lift L    the left foot rises 2 px, weight shifts right 1 px
    5 pass L    the left foot is 3 px up, the body rises 1 px

A raised foot is the same leg with a shorter shin: the knee stays, shin rows under it
are dropped and the foot moves up, so the leg looks bent towards the viewer. The planted foot always keeps
its lowest pixel on row 92, so the feet point stays (48, 92). The frame size (96x96)
and count (6) do not change, so the *_frames.tres files need no update.

The tide and molten variants are then rebuilt from the new strip with the recolour of
tools/art/make_elemental_wardens.py (walk_down only, nothing else is touched).
The walk-up strips already step and are left as they are.

Run from the project root: python tools/art/fix_warden_walk.py
"""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from finish_warden import shadow_layer  # noqa: E402
import make_elemental_wardens as ew  # noqa: E402

F = 96
SRC = "assets/art/enemies"
SHADOW = (15, 14, 20)
SHADOW_TOP = 89          # the floor shadow ellipse lies on rows 89-93
LEG_TOP = 84             # rows 84-92: shins and feet, below the sash and the fists
FILL_TOP = 82            # rows 82-83 of the thighs are copied under the body too, so a
                         # body raised by 1 px does not open a gap above the knees
KNEE = 86                # rows 84-85 stay (knee); shin rows from 86 are dropped when a foot rises
FEET_Y = 92
DUST = ((118, 122, 140, 255), (93, 96, 114, 255))   # #767a8c, #5d6072

# (lifted leg, lift px, body dy, body dx, dust under leg)
CYCLE = [
    (None, 0, 1, 0, "L"),
    ("R", 2, 0, -1, None),
    ("R", 3, -1, -1, None),
    (None, 0, 1, 0, "R"),
    ("L", 2, 0, 1, None),
    ("L", 3, -1, 1, None),
]


def leg_of(x, y):
    """Which leg the pixel belongs to, or None (upper body, sash tip, shield, fists)."""
    if y < FILL_TOP:
        return None
    if (35 if y < LEG_TOP else 34) <= x <= 46:
        return "L"
    # rows 84-86: the shield's lower rim starts at x 62
    if 51 <= x <= (61 if y <= 86 else 63):
        return "R"
    return None


def split(frame):
    upper = Image.new("RGBA", (F, F))
    legs = {"L": Image.new("RGBA", (F, F)), "R": Image.new("RGBA", (F, F))}
    src = frame.load()
    for y in range(F):
        for x in range(F):
            p = src[x, y]
            # the floor shadow (rows 89-93) is redrawn; the same colour higher up is the
            # body's darkest shading and stays
            if not p[3] or (p[:3] == SHADOW and y >= SHADOW_TOP):
                continue
            side = leg_of(x, y)
            if side:
                legs[side].putpixel((x, y), p)
            if not side or y < LEG_TOP:
                upper.putpixel((x, y), p)
    return upper, legs


def raise_leg(leg, lift):
    """Move the foot up by lift px: the knee stays, lift rows of the shin under it are
    dropped, so the leg looks bent towards the viewer and stays attached."""
    out = Image.new("RGBA", (F, F))
    src = leg.load()
    for y in range(FILL_TOP, FEET_Y + 1 - lift):
        for x in range(F):
            p = src[x, y if y < KNEE else y + lift]
            if p[3]:
                out.putpixel((x, y), p)
    return out


def dust(cell, leg):
    box = leg.getbbox()
    if not box:
        return
    outer = box[0] - 2 if leg is not None and box[0] < 48 else box[2] + 1
    step = -1 if outer < 48 else 1
    for k, (dx, dy) in enumerate(((0, 0), (step, -1), (step * 2, 0), (step * 3, -2))):
        cell.putpixel((outer + dx, FEET_Y - 1 + dy), DUST[k % 2])


def fill_pinholes(cell, top=76):
    """PixelLab left single transparent pixels between the sash, the thighs and the
    shins; with the body moving over the legs they show as specks of floor. A
    transparent pixel with opaque figure pixels on all four sides gets the darkest of them."""
    px = cell.load()
    for y in range(top, FEET_Y):
        for x in range(1, F - 1):
            if px[x, y][3]:
                continue
            around = [px[x + dx, y + dy] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
            if all(p[3] for p in around):
                px[x, y] = min(around, key=sum)


def build(strip_path):
    im = Image.open(strip_path).convert("RGBA")
    frames = [im.crop((i * F, 0, (i + 1) * F, F)) for i in range(im.width // F)]
    assert len(frames) == len(CYCLE), (strip_path, len(frames))
    out = Image.new("RGBA", (F * len(frames), F))
    for i, (frame, (lifted, lift, dy, dx, dust_leg)) in enumerate(zip(frames, CYCLE)):
        upper, legs = split(frame)
        # The body moves at most 1 px up: the thigh rows FILL_TOP..LEG_TOP-1 under it
        # cover exactly that, a bigger lift would open a transparent row above the knees.
        assert dy >= -1, dy
        cell = shadow_layer("down")
        for side in ("L", "R"):
            leg = raise_leg(legs[side], lift) if side == lifted else legs[side]
            cell.alpha_composite(leg)
        cell.alpha_composite(upper.transform((F, F), Image.AFFINE, (1, 0, -dx, 0, 1, -dy)))
        fill_pinholes(cell)
        if dust_leg:
            dust(cell, legs[dust_leg])
        out.paste(cell, (i * F, 0))
    return out


def already_fixed(strip_path):
    """Frame 2 has the right foot raised once the script has run: do not raise it twice."""
    frame = Image.open(strip_path).convert("RGBA").crop((2 * F, 0, 3 * F, F))
    box = split(frame)[1]["R"].getbbox()
    return box is not None and box[3] - 1 < FEET_Y


def main():
    if already_fixed(f"{SRC}/warden_walk_down.png"):
        print("warden_walk_down.png already has steps (rerun finish_warden.py to start over);"
              " rebuilding the tide and molten strips only")
    else:
        build(f"{SRC}/warden_walk_down.png").save(f"{SRC}/warden_walk_down.png")
    frames = ew.load_frames(f"{SRC}/warden_walk_down.png")
    for kind in ("tide", "molten"):
        out = []
        for i, f in enumerate(frames):
            v = ew.variant_frame(kind, f, "walk", "down", i)
            fill_pinholes(v, top=1)   # the recolour can leave a lone hole anywhere on the body
            out.append(v)
        ew.save_strip(out, f"{SRC}/{kind}_warden_walk_down.png")
    print("warden walk_down rebuilt (warden, tide, molten)")


if __name__ == "__main__":
    main()
