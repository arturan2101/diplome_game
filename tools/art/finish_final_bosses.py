"""Batch 19, the four final bosses from PixelLab, finished like the batch 15 bosses
(tools/art/finish_biome_bosses.py, tools/art/finish_warden.py: scale 0.6, palette snap,
1 px #08070b outline, #0f0e14 shadow, feet at (48, 92) on a 96x96 canvas in every frame).

  Abyss Siren  0e782f94-c056-442c-9015-091a6a6ebcf8 "abyss_siren_v3" (v3, 96 px, high
               top-down). v3 custom animations, 4 directions (death: south):
               idle 4, walk 6, beam 8, whirlpool 8, summon 6, roar 8, hurt 4, death 8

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
       "beam": 10.0, "whirlpool": 10.0}

# key -> (file id, {game anim: source anim name or {direction: source name}})
BOSSES = {
    "siren": ("abyss_siren", {
        "idle": "idle", "walk": "walk",
        "beam": {"south": "beam_south_v2", "east": "beam", "north": "beam", "west": "beam"},
        "whirlpool": "whirlpool", "summon": "summon", "roar": "roar", "hurt": "hurt",
    }),
}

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
}

# Floor-range colours lifted on the bodies (see finish_biome_bosses.py).
LIFT = {
    "siren": {(52, 52, 66): (30, 63, 106), (63, 64, 80): (58, 122, 192), (76, 78, 95): (58, 122, 192),
              (42, 41, 53): (30, 63, 106)},
}


def pick(frames, order):
    return [frames[i] for i in order] if order else frames


def main():
    args = dict(a.split("=", 1) for a in sys.argv[1:])
    fw.FPS = FPS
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
                lift(fw.place(f, short), LIFT[key]).save(os.path.join(fw.SRC, f"{name}_{anim}_{short}.png"))
        death = frames.get(("death", "south"))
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
