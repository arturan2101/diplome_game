"""Batch 19, the four final bosses from PixelLab, finished like the batch 15 bosses
(tools/art/finish_biome_bosses.py, tools/art/finish_warden.py: scale 0.6, palette snap,
1 px #08070b outline, #0f0e14 shadow, feet at (48, 92) on a 96x96 canvas in every frame).

  Abyss Siren  0e782f94-c056-442c-9015-091a6a6ebcf8 "abyss_siren_v3" (v3, 96 px, high
               top-down). v3 custom animations, 4 directions (death: south):
               idle 4, walk 6, beam 8, whirlpool 8, summon 6, roar 8, hurt 4, death 8,
               song 8 (added for the code's own attacks: hand to the chest 1-3, the hood
               flares and the arms spread on 4, held 5-7)
  Flame Smith d9f37af9-cf48-4038-a312-6188045dcdd4 "flame_smith_v3" (same settings): v3
               idle, walk, hammer, throw, rings; skeleton-v3 moves for summon_sk
               (raise_weapon), roar_sk (power_up), hurt_sk (hit, down and up views only:
               its side views smear) and death_sk (fall_forward); the v3 summon, roar and
               death were too weak. throw_south_v2: the first south throw hardly moved.
  Drowned King 441ce4b9-1df5-42f2-94b0-f96ffb00628a "drowned_king_dark_v3" (same settings;
               the author asked for a darker king with blackened gold, so the first
               concept 603f3b17-... is not used): v3 idle, walk, anchor, wave, geyser;
               anchor_south_v2 / anchor_north_v2 (the first anchor throw hardly moved
               from the front and turned sideways from the back); skeleton-v3 summon_sk
               (arms_overhead), roar_sk (power_up), hurt_sk (hit; its frame 0 is a smear,
               so it is left out) and death_sk (fall_forward).
  Ifrit        1863effe-3f66-4792-a81e-d4f508dc06eb "ifrit_lean_v3" (same settings; the
               author's choice after five concepts): all v3. A floating body with a fire
               tail: v3 often grew legs, lost the tail, darkened the body or turned the
               side views to the viewer, so beam, meteor, wheel, roar and summon were
               generated again per direction ("<anim>_v2", the ZIP folder may carry a
               "-<group>" suffix) with the tail, the colours and the facing spelled out,
               and ORDER keeps only the good frames. HOVER lifts him above his shadow.

Batch 20:
  Ghost Knight 955c36f1-4752-487d-9349-82a7ab3d0a38 "ghost_knight_skeleton_v3" (same settings;
               the author's choice: a skeleton knight whose bones show, made ghostly in
               post): v3 idle, walk, charge (+ charge_north_v2), blades, hurt; skeleton-v3
               roar_sk (power_up), summon_sk (raise_weapon), death_sk (fall_forward).
               ghost_feet dissolves the feet into mist in every strip; vanish / appear
               are built here from the idle (no PixelLab clip).

PixelLab's v3 clips do not keep the frame numbers asked for in the prompt (the thrust of a
beam comes on frame 5, 6 or 7 depending on the direction), so ORDER picks the source
frames for each game frame: the attacks always come out as wind-up 1-3 (hold 3), strike 4,
5-7 back, as in docs/art-assets.md. A source frame may be used twice (a hold) and the
recovery may reuse the wind-up frames backwards.

Usage (from the project root), with the get_character download ZIP:
    python tools/art/finish_final_bosses.py siren=<zip>
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import finish_warden as fw  # noqa: E402
from finish_biome_bosses import lift  # noqa: E402

FPS = {"idle": 6.0, "walk": 10.0, "summon": 8.0, "roar": 10.0, "hurt": 12.0, "death": 10.0,
       "beam": 10.0, "whirlpool": 10.0, "hammer": 10.0, "throw": 10.0, "rings": 10.0,
       "anchor": 10.0, "wave": 10.0, "geyser": 10.0, "meteor": 10.0, "wheel": 10.0,
       "charge": 10.0, "blades": 10.0, "vanish": 10.0, "appear": 10.0,
       "song": 10.0, "dash": 12.0}

# key -> (file id, {game anim: source anim name or {direction: source name}})
BOSSES = {
    "siren": ("abyss_siren", {
        "idle": "idle", "walk": "walk",
        "beam": {"south": "beam_south_v2", "east": "beam", "north": "beam", "west": "beam"},
        "whirlpool": "whirlpool", "summon": "summon", "roar": "roar", "hurt": "hurt",
        "song": "song",
    }),
    "smith": ("flame_smith", {
        "idle": "idle", "walk": "walk", "hammer": "hammer",
        "throw": {"south": "throw_south_v2", "east": "throw", "north": "throw", "west": "throw"},
        "rings": "rings", "summon": "summon_sk", "roar": "roar_sk",
        "hurt": {"south": "hurt_sk", "east": "hurt", "north": "hurt_sk", "west": "hurt"},
    }),
    "king": ("drowned_king", {
        "idle": "idle", "walk": "walk",
        "anchor": {"south": "anchor_south_v2", "east": "anchor", "north": "anchor_north_v2", "west": "anchor"},
        "wave": "wave", "geyser": "geyser", "summon": "summon_sk", "roar": "roar_sk", "hurt": "hurt_sk",
    }),
    "ifrit": ("ifrit", {
        "idle": {"south": "idle", "east": "idle", "north": "idle", "west": "idle_v2"},
        "walk": {"south": "walk", "east": "walk_v2", "north": "walk", "west": "walk_v2-644f46fb"},
        "beam": {"south": "beam_v2-e5712b83", "east": "beam_v2-c9e4c9dc", "north": "beam", "west": "beam_v2"},
        "meteor": {"south": "meteor_v2-7271d1f7", "east": "meteor_v2-a8c7e15f", "north": "meteor_v2-dc347d73",
                   "west": "meteor_v2"},
        "wheel": {"south": "wheel", "east": "wheel_v2-34b8106d", "north": "wheel", "west": "wheel_v2"},
        "summon": {"south": "summon", "east": "summon_v2-9bd9c23b", "north": "summon", "west": "summon_v2"},
        "roar": {"south": "roar_v2-5b8d3a73", "east": "roar_v2-56cc3c30", "north": "roar_v2-4ec1e1bd", "west": "roar_v2"},
        "hurt": "hurt",
    }),
    "knight": ("ghost_knight", {
        "idle": "idle", "walk": "walk",
        "charge": {"south": "charge", "east": "charge", "north": "charge_north_v2", "west": "charge"},
        "blades": "blades", "summon": "summon_sk", "roar": "roar_sk", "hurt": "hurt",
    }),
}
# Source animation of the death strip (south only).
DEATH = {"smith": "death_sk", "king": "death_sk", "knight": "death_sk"}

# (key, anim) -> {direction: [source frame for game frame 0, 1, ...]}; missing = as is.
ORDER = {
    # beam: trident drawn back (wind-up), thrust held 4-6, 7 back
    ("siren", "beam"): {"south": [0, 1, 2, 2, 4, 5, 7, 1], "east": [0, 1, 2, 4, 7, 7, 7, 1],
                        "north": [0, 1, 3, 5, 6, 7, 7, 1], "west": [0, 1, 2, 4, 6, 7, 7, 1]},
    # whirlpool: trident spun overhead 1-3, stabbed into the floor on 4
    ("siren", "whirlpool"): {"south": [0, 1, 2, 3, 5, 6, 7, 0], "east": [0, 1, 2, 3, 6, 7, 7, 0],
                             "north": [0, 2, 3, 4, 6, 7, 7, 0], "west": [0, 1, 2, 3, 6, 7, 7, 0]},
    # roar: the clips burst only on their last two frames
    ("siren", "roar"): {"south": [0, 1, 3, 5, 6, 7, 7, 6], "east": [0, 2, 4, 5, 6, 7, 7, 6],
                        "north": [0, 2, 3, 4, 6, 7, 7, 6], "west": [0, 2, 3, 5, 6, 7, 7, 6]},
    # hammer: lifted overhead 1-3, slammed into the floor on 4 (west: frame 3 is a smear)
    ("smith", "hammer"): {"south": [0, 2, 3, 3, 4, 5, 6, 7], "west": [0, 1, 2, 2, 4, 5, 6, 7]},
    # throw: the glowing bar cocked back 1-3, arm forward on 4 (the code spawns the ingot);
    # south: the bar raised overhead, then the empty hand drops (its own throw was a smear)
    ("smith", "throw"): {"south": [0, 3, 4, 5, 1, 1, 2, 0], "east": [0, 2, 4, 5, 7, 7, 7, 0],
                         "north": [0, 2, 3, 4, 6, 6, 7, 0], "west": [0, 1, 2, 2, 3, 5, 6, 0]},
    # rings: hammer swung low behind the hip 1-3, smashed down beside the feet on 4
    ("smith", "rings"): {"east": [0, 1, 2, 2, 3, 6, 6, 7], "north": [0, 1, 2, 2, 3, 4, 5, 1],
                         "west": [0, 1, 2, 2, 4, 5, 6, 7]},
    # summon: raise 1, hold 2-4, lower 5 (the skeleton clip ends with the arm up)
    ("smith", "summon"): {"south": [0, 2, 3, 4, 5, 2], "east": [0, 2, 3, 4, 5, 2],
                          "north": [0, 1, 2, 3, 4, 1], "west": [0, 1, 2, 2, 2, 1]},
    # roar: north frame 6 smudges the hammer
    ("smith", "roar"): {"north": [0, 1, 2, 3, 4, 5, 5, 7]},
    # anchor: swung back / whirled 1-3, hurled on 4 (the code spawns the anchor and chain)
    ("king", "anchor"): {"south": [0, 2, 4, 5, 6, 6, 1, 0], "east": [0, 2, 3, 4, 5, 6, 7, 1],
                         "north": [0, 1, 2, 3, 5, 6, 7, 0], "west": [0, 2, 3, 4, 5, 6, 6, 0]},
    # wave: anchor heaved up 1-3, slammed into the floor on 4
    ("king", "wave"): {"south": [0, 1, 2, 3, 5, 6, 6, 7], "east": [0, 1, 2, 4, 5, 6, 6, 7],
                       "north": [0, 1, 2, 2, 5, 6, 6, 7], "west": [0, 1, 2, 4, 5, 6, 6, 7]},
    # geyser: free hand raised 1-3, swept down at the floor on 4
    ("king", "geyser"): {"south": [0, 2, 3, 4, 6, 6, 7, 0], "east": [0, 2, 4, 5, 6, 7, 7, 0],
                         "north": [0, 1, 2, 4, 6, 6, 7, 0], "west": [0, 2, 3, 4, 6, 7, 7, 0]},
    # summon: the side clips start with the arms forward, so they start on the rest pose
    ("king", "summon"): {"south": [0, 1, 2, 3, 3, 4], "east": [5, 1, 2, 3, 3, 4], "west": [5, 1, 2, 3, 3, 4]},
    ("king", "hurt"): {d: [1, 2, 2, 3] for d in ("south", "east", "north", "west")},
    # beam: hands drawn to the chest 1-3, the body glowing white-hot on the held frame 3
    # (down), a white flash bursting from the palms on 4 (spawn fire_beam), 5-6 the
    # palms thrust forward; the author asked to keep these flashes
    ("ifrit", "beam"): {"south": [0, 2, 4, 5, 6, 7, 7, 0], "east": [0, 2, 3, 5, 6, 7, 7, 0],
                        "north": [0, 2, 3, 5, 6, 7, 7, 0], "west": [0, 1, 3, 4, 5, 6, 7, 0]},
    # meteor: fire grows over the raised hands 1-3, thrown up on 4 (spawn meteor)
    ("ifrit", "meteor"): {"south": [0, 1, 2, 4, 5, 6, 7, 0], "east": [0, 2, 4, 5, 6, 6, 3, 0],
                          "north": [0, 1, 2, 4, 5, 6, 7, 0], "west": [0, 2, 3, 4, 5, 6, 7, 0]},
    # wheel: curled up, arms crossed 1-3, flung wide on 4 (spawn the rotating beams)
    ("ifrit", "wheel"): {"south": [0, 2, 3, 5, 7, 7, 6, 0], "east": [0, 2, 3, 4, 6, 6, 5, 0],
                         "north": [0, 2, 3, 5, 6, 7, 7, 0], "west": [0, 1, 2, 4, 6, 6, 5, 0]},
    # death: frames 1-3 of the clip stand on legs, so he sinks straight from the hover
    ("ifrit", "death"): {"south": [0, 0, 0, 4, 5, 6, 7, 7]},
    # hurt: the side clips grow legs on frames 2-3
    ("ifrit", "hurt"): {"east": [0, 1, 1, 0], "west": [0, 1, 1, 0]},
    # roar: curl 0-3, burst 4-7
    ("ifrit", "roar"): {"south": [0, 2, 3, 5, 6, 7, 7, 6], "east": [0, 2, 3, 5, 6, 7, 7, 6],
                        "north": [0, 2, 3, 4, 5, 6, 7, 7], "west": [0, 1, 2, 3, 5, 6, 6, 5]},
    # charge: crouched with the sword drawn back 1-3, the lunge 4-6 (the code moves him)
    ("knight", "charge"): {"east": [0, 3, 4, 5, 7, 7, 7, 0], "north": [0, 2, 3, 4, 6, 7, 7, 0],
                           "west": [0, 2, 3, 5, 6, 7, 7, 0]},
    # blades: sword cocked over the shoulder 1-3, the sweep on 4 (spawn the ghost_blade fan);
    # the side clips turn to the viewer at the end, so those frames are left out
    ("knight", "blades"): {"south": [0, 2, 3, 4, 6, 7, 7, 0], "east": [0, 1, 2, 4, 5, 5, 5, 0],
                           "north": [0, 1, 2, 3, 5, 6, 7, 0], "west": [0, 1, 2, 2, 3, 4, 4, 0]},
    # summon: the skeleton clips do not start at rest; raise 1, hold 2-4, lower 5
    ("knight", "summon"): {"south": [0, 2, 3, 4, 5, 1], "east": [0, 1, 2, 2, 2, 1],
                           "north": [0, 1, 2, 3, 4, 0], "west": [0, 2, 3, 4, 5, 1]},
}

# Floor-range colours lifted on the bodies (see finish_biome_bosses.py).
LIFT = {
    "siren": {(52, 52, 66): (30, 63, 106), (63, 64, 80): (58, 122, 192), (76, 78, 95): (58, 122, 192),
              (42, 41, 53): (30, 63, 106)},
    # chain belt, trousers, hammer shade: lights up to steel, shadows below the floor
    "smith": {(76, 78, 95): (118, 122, 140), (63, 64, 80): (93, 96, 114), (52, 52, 66): (31, 30, 41),
              (42, 41, 53): (23, 22, 31)},
    "king": {},
    "ifrit": {(76, 78, 95): (118, 122, 140), (63, 64, 80): (93, 96, 114), (52, 52, 66): (31, 30, 41),
              (42, 41, 53): (23, 22, 31)},
    # ghostly: the dark and middle greys of the cape and the armour turn cold blue and teal,
    # the light greys and the bones stay, so the skeleton keeps showing
    "knight": {(93, 96, 114): (42, 168, 160), (76, 78, 95): (58, 122, 192), (63, 64, 80): (58, 122, 192),
               (52, 52, 66): (30, 63, 106), (42, 41, 53): (30, 63, 106)},
}


# Hovering bosses: the lowest pixel of the body sits this many rows above the feet row,
# while the shadow stays on rows 91-93 under (48, 92). The death strip is not lifted
# (the body falls to the floor).
HOVER = {"ifrit": 6}


BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
SHADOW = (15, 14, 20)
MIST = [(42, 168, 160), (122, 192, 240), (154, 240, 224)]


def _cells(strip):
    return [strip.crop((i * fw.F, 0, (i + 1) * fw.F, fw.F)) for i in range(strip.width // fw.F)]


def _join(cells):
    out = fw.Image.new("RGBA", (fw.F * len(cells), fw.F))
    for i, c in enumerate(cells):
        out.paste(c, (i * fw.F, 0))
    return out


def ghost_feet(strip, rows=10):
    """Ghost Knight: the lowest `rows` rows of the body dissolve into mist, an ordered
    checker that thins out downwards, the kept pixels turned pale cyan. The shadow stays."""
    cells = []
    for cell in _cells(strip):
        px = cell.load()
        body = [y for y in range(fw.F) for x in range(fw.F) if px[x, y][3] and px[x, y][:3] != SHADOW]
        bottom = max(body) if body else 0
        for y in range(bottom - rows + 1, bottom + 1):
            d = (y - (bottom - rows + 1)) / rows  # 0 .. 1 downwards
            for x in range(fw.F):
                p = px[x, y]
                if not p[3] or p[:3] == SHADOW:
                    continue
                if BAYER[y % 4][x % 4] / 16 < d * 0.9:
                    px[x, y] = (0, 0, 0, 0)
                elif d > 0.3 and p[:3] != (8, 7, 11):
                    px[x, y] = MIST[(x + y) % 3] + (255,)
        brighten_head(cell)
        aura(cell, len(cells))
        cells.append(cell)
    return _join(cells)


HEAD_ROWS = 13
HEAD_MAP = {(42, 168, 160): (118, 122, 140), (118, 122, 140): (154, 162, 173), (154, 162, 173): (216, 212, 196)}


def brighten_head(cell):
    """The ghost tint makes the skull under the helm hard to see: in the top HEAD_ROWS rows of
    the body the teal goes back to grey and the light greys step up one shade (steel to
    bone), so the face reads."""
    px = cell.load()
    rows = [y for y in range(fw.F) for x in range(fw.F) if px[x, y][3] and px[x, y][:3] != SHADOW]
    if not rows:
        return
    top = min(rows)
    for y in range(top, min(top + HEAD_ROWS, fw.F)):
        for x in range(fw.F):
            p = px[x, y]
            if p[3] and p[:3] in HEAD_MAP:
                px[x, y] = HEAD_MAP[p[:3]] + (255,)


def aura(cell, frame):
    """A wide soft ghost aura round the silhouette: three rings outside the outline that
    thin out (solid teal, a half checker of teal, a sparse pale-cyan scatter whose pattern
    shifts every frame), plus wisps of mist rising off the top of the body. The shadow
    rows are left alone."""
    px = cell.load()

    def ring(filled):
        out = []
        for y in range(fw.F):
            for x in range(fw.F):
                if px[x, y][3]:
                    continue
                if any(0 <= x + dx < fw.F and 0 <= y + dy < fw.F and (x + dx, y + dy) in filled
                       for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    out.append((x, y))
        return out
    body = {(x, y) for y in range(fw.F) for x in range(fw.F) if px[x, y][3] and px[x, y][:3] != SHADOW}
    r1 = ring(body)
    r2 = ring(body | set(r1))
    r3 = ring(body | set(r1) | set(r2))
    for x, y in r1:
        px[x, y] = MIST[0] + (255,)
    for x, y in r2:
        if (x + y + frame) % 2 == 0:
            px[x, y] = MIST[0] + (255,)
    for x, y in r3:
        if BAYER[(y + frame) % 4][x % 4] < 4:
            px[x, y] = MIST[1] + (255,)
    # wisps rising from the top: short broken streaks above the highest body pixel of a few
    # columns, drifting up 1 px per frame
    tops = {}
    for x, y in body:
        tops[x] = min(y, tops.get(x, fw.F))
    for x in sorted(tops):
        if (x * 7 + 3) % 9 != 0:
            continue
        y0 = tops[x] - 4 - frame % 3
        for k, y in enumerate(range(y0 - 4, y0)):
            if 0 <= y < fw.F and not px[x, y][3] and k % 2 == 0:
                px[x, y] = (MIST[1] if k < 2 else MIST[0]) + (255,)


def vanish(idle_strip):
    """Ghost Knight vanish, 6 frames: 0 as the idle, 1-3 dissolving (an ordered checker eats
    25 / 55 / 85 % of the body, what is left fades to pale cyan mist; the shadow goes on 3),
    4-5 fully invisible. Appear = the same strip backwards."""
    base = _cells(idle_strip)[0]
    cells = [base.copy()]
    for step, gone in ((1, 0.25), (2, 0.55), (3, 0.85)):
        c = base.copy()
        px = c.load()
        for y in range(fw.F):
            for x in range(fw.F):
                p = px[x, y]
                if not p[3]:
                    continue
                if p[:3] == SHADOW:
                    if step == 3:
                        px[x, y] = (0, 0, 0, 0)
                    continue
                if BAYER[y % 4][x % 4] / 16 < gone:
                    px[x, y] = (0, 0, 0, 0)
                elif step >= 2 or (step == 1 and p[:3] in {(8, 7, 11), (23, 22, 31)}):
                    px[x, y] = MIST[(x * 3 + y) % 3] + (255,)
        cells.append(c)
    cells += [fw.Image.new("RGBA", (fw.F, fw.F)), fw.Image.new("RGBA", (fw.F, fw.F))]
    return _join(cells)


DASH_BACK = {"down": (0, -1), "up": (0, 1), "right": (-1, 0), "left": (1, 0)}
TRAIL = [(250, 216, 96), (224, 154, 32), (232, 90, 58), (168, 42, 48)]


def dash(walk_strip, short):
    """Ifrit dash, 4 frames loop, built from the walk: the body leans into the move (1 px
    shift forward) and a fire trail streams behind it: three copies of the silhouette
    shifted back by 5, 10 and 15 px in gold, orange and red, thinning out (ordered
    checker), the pattern moving every frame. The shadow stays under the body."""
    bx, by = DASH_BACK[short]
    cells = []
    for i, base in enumerate(_cells(walk_strip)[:4]):
        px = base.load()
        body = [(x, y) for y in range(fw.F) for x in range(fw.F) if px[x, y][3] and px[x, y][:3] != SHADOW]
        out = fw.Image.new("RGBA", (fw.F, fw.F))
        opx = out.load()
        for x in range(fw.F):  # shadow first
            for y in range(fw.F):
                if px[x, y][3] and px[x, y][:3] == SHADOW:
                    opx[x, y] = px[x, y]
        for step, keep in ((3, 0.25), (2, 0.5), (1, 0.8)):
            d = 5 * step
            for x, y in body:
                tx, ty = x + bx * d, y + by * d
                if 0 <= tx < fw.F and 0 <= ty < fw.F and BAYER[(ty + i) % 4][(tx + i * 2) % 4] / 16 < keep:
                    opx[tx, ty] = TRAIL[step] + (255,)
        for x, y in body:  # the body itself, nudged forward 1 px
            tx, ty = x - bx, y - by
            if 0 <= tx < fw.F and 0 <= ty < fw.F:
                opx[tx, ty] = px[x, y]
        cells.append(out)
    return _join(cells)


# Extra work on finished strips: key -> function(strip) applied to every strip but death.
POST = {"knight": ghost_feet}


def pick(frames, order):
    return [frames[i] for i in order] if order else frames


def place(frames, short, hover=0):
    """finish_warden.place, but with the body raised by hover rows above its shadow."""
    if not hover:
        return fw.place(frames, short)
    shadow = fw.shadow_layer(short)
    keep_shadow, keep_y = fw.shadow_layer, fw.FEET_Y
    fw.shadow_layer = lambda _s: fw.Image.new("RGBA", (fw.F, fw.F))
    fw.FEET_Y = keep_y - hover
    try:
        body = fw.place(frames, short)
    finally:
        fw.shadow_layer, fw.FEET_Y = keep_shadow, keep_y
    out = fw.Image.new("RGBA", body.size)
    for i in range(body.width // fw.F):
        out.paste(shadow, (i * fw.F, 0))
    out.alpha_composite(body)
    return out


def main():
    args = dict(a.split("=", 1) for a in sys.argv[1:])
    fw.FPS = FPS
    fw.LOOP = {"idle", "walk", "dash"}
    for key, zip_path in args.items():
        name, anims = BOSSES[key]
        frames = fw.load(zip_path)
        for anim, source in anims.items():
            for direction, short in fw.DIRS.items():
                src = source[direction] if isinstance(source, dict) else source
                f = frames.get((src, direction))
                if not f:
                    print("missing", name, anim, direction)
                    continue
                f = pick(f, ORDER.get((key, anim), {}).get(direction))
                strip = lift(place(f, short, HOVER.get(key, 0)), LIFT[key])
                if key in POST:
                    strip = POST[key](strip)
                strip.save(os.path.join(fw.SRC, f"{name}_{anim}_{short}.png"))
                if key == "ifrit" and anim == "walk":
                    dash(strip, short).save(os.path.join(fw.SRC, f"{name}_dash_{short}.png"))
                if key == "knight" and anim == "idle":
                    v = vanish(strip)
                    v.save(os.path.join(fw.SRC, f"{name}_vanish_{short}.png"))
                    _join(_cells(v)[::-1]).save(os.path.join(fw.SRC, f"{name}_appear_{short}.png"))
        death = frames.get((DEATH.get(key, "death"), "south"))
        if death:
            death = pick(death, ORDER.get((key, "death"), {}).get("south"))
            lift(fw.place(death, "down"), LIFT[key]).save(os.path.join(fw.SRC, f"{name}_death.png"))
        else:
            print("missing", name, "death")
        fw.NAME = name
        fw.write_frames()
        print(name, "finished")


if __name__ == "__main__":
    main()
