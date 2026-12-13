"""Element effects v3 (2026-12-12): reworked element looks made in the PixelLab VFX
editor (vfx_workbench, free: no generations), picked by the author from several variants.

Each effect was exported from the editor ("My effects" on pixellab.ai keeps the editable
version). The export is a grid PNG + JSON; this script downloads it, puts every frame on
a fixed canvas so the anchor is where the game expects it, and writes a horizontal strip.

Output, assets/art/fx/:
  water_splash_l1.png   water, level 1: three splashes in a line, one after another
  water_splash_l2.png   water, level 2: four splashes in a diamond, the last one bigger
  ice_spikes_l3.png     water, level 3 (ice): ice spikes break out at the level 2 points
                        all three: 10 frames of 56x32, 14 fps, play once; the caster is at
                        the left edge, middle row (0, 16); the effect points right
  wind_tornado_l1.png   air (whirlwind), level 1: a thin, low funnel of wind streaks
  wind_tornado_l2.png   level 2: taller, a dust ring at the base, leaves in the wind
  wind_tornado_l3.png   level 3: tallest and densest, stones carried in the funnel
                        all three: 8 frames of 64x64, 12 fps, loop; the caster's feet at
                        (32, 50); the near side of the funnel passes in front of the
                        caster, so draw it over the player
  quicksand_l1.png      earth + air (replaces the sandstorm), level 1: a small patch of
                        quicksand, dark sinking middle, sand bubbles pop, grains slide in
  quicksand_l2.png      level 2: bigger, more bubbles
  quicksand_l3.png      level 3: biggest, stones sink into the middle
                        all three: 12 frames of 64x40, 12 fps, loop; flat on the floor,
                        centre (32, 20); patch radius 20 / 27 / 29 px across, flattened 0.55
  steam_orb.png         fire + water (steam), the projectile: a small hot core with a tail
                        of steam puffs, 4 frames of 24x16, 12 fps, loop; flies right, core
                        centre (16, 8)
  steam_burst_l1.png    steam, level 1: the burst: an orange shock ring, a cloud of boiling
                        pink-white steam thrown out, water drops
  steam_burst_l2.png    level 2: bigger cloud, more drops
  steam_burst_l3.png    level 3: biggest, a second ring, bubbles rising
                        all three: 10 frames of 80x68, 14 fps, play once (empty from frame 9);
                        impact point (40, 36); ring radius 22 / 30 / 33 px across, flattened 0.55
  fire_spark_l1.png     fire (the fireball), the projectile for levels 1 and 2: a white-hot
                        spark with a tail of cooling sparks
  fire_spark_l3.png     level 3: bigger, more sparks
                        both: 8 frames of 46x26, 12 fps, loop; flies right, core (34, 13)
  fire_burst_l1.png     fire, level 1: the blast: a hot flash at the hit point, a round
                        shock ring, sparks thrown out and cooling, a scorch mark on the
                        floor 8 px under the hit point
  fire_burst_l2.png     level 2: x1.25, more sparks
  fire_burst_l3.png     level 3: x1.5, even more sparks, a bigger scorch
                        all three: 12 frames of 104x88, 14 fps, play once; the hit point
                        (where the ball pops, at its flight height) at (52, 32); ring
                        radius at its biggest about 12 / 14 / 17 px, sparks reach up to
                        32 / 41 / 49 px from the hit point; frames 11-12 only the scorch
  plasma_orb_l1.png     fire + air (plasma), level 1: ball lightning, a violet orb with a
                        white-hot core, thin arcs snapping out of it, sparks circling
  plasma_orb_l2.png     level 2: x1.17
  plasma_orb_l3.png     level 3: x1.35, two more arcs, more sparks
                        all three: 6 frames of 40x40, 12 fps, loop; orb centre (20, 20);
                        halo radius about 8 / 9.5 / 11 px, arcs reach 11 / 13 / 15 px;
                        round, so no turning is needed (it flies through enemies)
  lava_waves_l1.png     fire + earth (lava; also the pool the meteor and the volcanic
                        lightning leave), level 1: thick molten rings roll out from the
                        centre one after another, a white-hot crest in front, a dark crust
                        cooling and crumbling behind, glowing cracks pulse from the centre,
                        a flash at the centre as each ring is born, splashes and embers
  lava_waves_l2.png     level 2: x1.2 of level 1
  lava_waves_l3.png     level 3: x1.4 of level 1
                        all three: 12 frames of 60x48, 10 fps, loop, a new ring every
                        0.6 s; flat on the floor, centre (the caster's feet) at (30, 28);
                        rings reach a half-width of about 19 / 23 / 27 px (flattened 0.5);
                        embers rise up to 27 px above the centre; draw under every actor
  lightning_bolt.png    water + air (chain lightning, the bolt between two points): a
                        white-hot yellow bolt with a soft glow, two strands, short branches
                        that jump every frame, sparks along it, then it thins and breaks up
                        (the author's choice from three variants, recoloured yellow)
                        5 frames of 64x24, 16 fps (the game fits them into the bolt time),
                        once; it runs from (0, 12) to (63, 12): stretch and turn it between
                        each two points like lightning.png
  lightning_zap.png     the flash where it hits an enemy: a white flash and a ring, jagged
                        arcs snapping out and cooling, sparks; 10 frames of 58x40, 18 fps,
                        once; centred on the enemy (the hit point is the frame centre)
  storm_cloud_smoke.png lightning + steam (the storm cloud over the caster): a dark smoky
                        thundercloud with ragged edges whose texture drifts sideways, rain
                        under it, yellow flashes and short arcs inside it twice a loop
                        (the author's choice from three cloud styles); 12 frames of 56x40,
                        10 fps, loop; cloud centre (the pivot) at (28, 17); the body is
                        about 45 px wide and 20 px tall, rain falls to 20 px below the
                        centre; draw it under the player
  stone_spike_l1_back.png / stone_spike_l1_front.png
                        earth (stone spikes), level 1: jagged stone spikes break out of
                        cracked ground with rock chunks and dust, hold, crumble to rubble
  stone_spike_l2_*      level 2: x1.2, taller, more chunks
  stone_spike_l3_*      level 3: x1.4, glowing hot cracks run out from under the spikes
                        all six: 18 frames of 64x48, 16 fps, play once (empty from frame 18);
                        the spike point on the floor at (32, 36); one unit is about
                        30 / 38 / 46 px wide, so space them 18 / 20 / 22 px apart along
                        the line (the old 16x24 spike used 12). Two layers each: _back
                        (the far spikes, dust, cracks) under every actor, _front (the
                        near spikes) over enemies but never over the player
  volcanic_bolt.png     volcanic lightning (lava + lightning), the bolt between two points:
                        the chain lightning in lava colours with a gold core; 5 frames of
                        64x24, 16 fps, play once; runs from (0, 12) to (63, 12)
  volcanic_zap.png      its hit on every enemy struck: 10 frames of 58x40, 18 fps, play
                        once; hit point at the frame centre (29, 20)
  vines_field_l1.png    water + earth (vines), level 1: a field of vines crawling out from the cast
                        point over the floor, a bramble ring of thorns, leaves and pink and
                        blue flowers at the edge; 18 frames of 128x128, 12 fps, play once
                        and hold the last frame; centre (the pivot) at (64, 64), radius 56
  vines_field_l2.png    level 2: 144x144, centre (72, 72), radius 64
  vines_field_l3.png    level 3: 160x160, centre (80, 80), radius 72
                        one layer each, on the floor under every actor
  vines_grab_s_back.png / vines_grab_s_front.png
                        the vines tying up one rooted enemy, small (beetles): 8 frames of
                        18x8, feet (the pivot) at (9, 4)
  vines_grab_m_*        medium (24 px enemies): 20x17, feet at (10, 13)
  vines_grab_l_*        large (golem, bosses): 44x26, feet at (21, 22), thicker, two flowers
                        all six: 12 fps, play once and hold the last frame (frame 0 is
                        empty); _back under the enemy, _front over it but under the player
  element3_frames.tres  SpriteFrames with all of the above (names = file names)

Sources (pixel tools image id, export name, anchor in the export canvas):
  water_splash_l1  d9428889-74f5-4879-ba5d-af0eadde3887  water-splash-l1      (1, 9)
                   My effects e6b5ef6c-813c-47a0-a003-28c0add27cd6
  water_splash_l2  7c283781-5afe-40c9-bd22-d9bf20e1d666  water-splash-l2      (1, 15)
                   My effects 78f9c071-ee61-4b60-ad9c-5247e08456c5
  ice_spikes_l3    e25da118-b5c4-4254-869a-8e1e6e890922  water-ice-spikes-l3  (0, 16)
                   My effects 6431a53d-cd09-4ae2-8fe3-e6dce40f803f
Water parts: water_splash x0.28-0.38 and ice_spikes x0.3-0.36, staggered in time.
  wind_tornado_l1  8af3b8d8-a38f-486f-964e-0fe401487e2e  wind-tornado-l1  (32, 50)
                   My effects 21716bf2-1293-42bd-859e-c910a1aafd2d
  wind_tornado_l2  7bdd2f94-92fb-47da-bbb2-0da31b1ea667  wind-b-tornado   (32, 50)
                   My effects d9f58a10-00fd-4e3b-a6fb-59b6af9fb19f
  wind_tornado_l3  66972f49-99a1-4e03-9b96-fb95b4c7433f  wind-tornado-l3  (32, 50)
                   My effects 2c0b58fb-552e-447a-8097-64dce2cacb23
Wind: own layers, orbit particles climbing a widening funnel (streaks, leaves, stones).
  quicksand_l1     11bf036d-d954-4d34-9ac0-974a8bdd657d  quicksand-l1     (32, 20)
                   My effects f31014ce-24ea-46f9-9004-2f154209d479
  quicksand_l2     81e2dcef-7666-438a-b676-c16512c24719  quicksand-c-bog  (32, 20)
                   My effects 5b916239-134e-44f6-9da4-979ad9332778
  quicksand_l3     b48592d2-d84a-412e-a85f-0d9859a867d0  quicksand-l3     (32, 20)
                   My effects 33df1d98-1c0b-43c1-b79e-5c2cb0f9c83b
  steam_orb        62adb66a-6b53-40b1-8c91-dc127bece7f6  steam-orb             (12, 8)
                   My effects a549fd36-5519-4e36-9ffc-3fa546ed07e4
  steam_burst_l1   89a8af92-52e9-4202-a0f7-f94bcd693c7d  steam-burst-l1        (36, 32)
                   My effects b184cff5-433b-48c9-8554-b46877dc11a6
  steam_burst_l2   9d691d3b-4611-4889-b68d-e4620e24de17  steam-c-boiling-ring  (36, 32)
                   My effects 2fc0ce4a-ba69-4aff-8528-52f3a661cfd9
  steam_burst_l3   7e08c83d-4d7f-4a3f-854c-44a09206ab6e  steam-burst-l3        (38, 36)
                   My effects 8412a237-6aec-4dc4-8334-c4436606c574
Steam: own layers, a hot ring, a puffs burst, droplets (and on level 3 a second ring and
bubbles); the orb is two glows with a trail of steam dots.
  fire_spark_l1    283ccab3-43aa-48fc-9840-f2031e2aa02f  fire-c-spark   (33, 9)
                   My effects b686291b-1232-4963-9075-348476658220
  fire_spark_l3    4026c0bd-5c7f-4c93-ac49-d31dc56663aa  fire-spark-l3  (34, 13)
                   My effects c2a48b3b-1935-4407-838e-21af0e349056
  fire_burst_l1    80fa74db-182a-4f50-adfa-e7ebff01154f  fire-spark-burst-l1  (35, 22)
                   My effects 0334ef5f-eb63-4aef-b752-5f01857cafee
  fire_burst_l2    c92b89fd-bcc3-484a-b4b4-d149f5f7ce91  fire-spark-burst-l2  (43, 27)
                   My effects 91481371-1e47-4bff-b2ce-17d9ed3d9b47
  fire_burst_l3    5bb47e57-7e4f-4251-9c91-abd997bdead5  fire-spark-burst-l3  (51, 32)
                   My effects e031c496-326e-4e6a-9e4b-9f75c2f51de4
Fire: the spark is own layers (a hard glow core, glints, travelling streak sparks that
cool); the burst is parts flash_burst + cooling_sparks + scorch_mark (moved 8 px down).
  stone_spike_l1   12ac7584-0225-4e62-8f8d-bb59dbc0a3e7  stone-a-spikes (game pack)
                   My effects 418ebfd7-1cba-4150-abaa-710a36c7d09b
  stone_spike_l2   54afbb2b-1e37-45cf-bdb9-bbb29cf2cbd6  stone-spikes-l2 (game pack)
                   My effects 3bd7545a-72eb-40d0-8065-b9aee2a4a530
  stone_spike_l3   158fe573-6321-4d5b-ba30-26d9f0171a8f  stone-spikes-l3 (game pack)
                   My effects e9078483-2bba-4908-a9e2-0ffad18ef4b1
  plasma_orb_l1    c91288d5-53d1-4d22-b3f3-608c70f06064  plasma-b-ball-lightning  (16, 16)
                   My effects fbb9566f-5510-41d2-bcc7-baafb04b51a2
  plasma_orb_l2    582c7c73-5700-43dc-8414-1f5d7fbc500a  plasma-orb-l2  (16, 14)
                   My effects 644b295c-784a-4a27-980c-c8cdd6048fee
  plasma_orb_l3    730122f2-576a-46f9-9bff-6b25424bc65a  plasma-orb-l3  (18, 17)
                   My effects 2db9965c-dc01-4e3a-adbf-75cd438152ce
  lava_waves_l1    343e3617-4381-4d03-970c-0d45a3ce644a  lava-waves-l1  (23, 21)
                   My effects 664c14e0-6f8e-4830-a0ac-0541fdb4fe8d
  lava_waves_l2    ff0547ec-b914-421b-90f5-77c2747507a7  lava-waves-l2  (27, 26)
                   My effects 52de05e1-60d8-480b-a756-cc25976cbe24
  lava_waves_l3    0bb77f21-3bad-4b55-b98f-0260129416b8  lava-waves-c   (31, 30)
                   My effects 28a44650-e905-4822-843b-cb61824da3e9
Lava: own layers; each ring is a shape line on a formula curve (radius grows with ease-out,
a slight wobble) in two phases, plus a hot crest line and a crust line on their own ramps,
bolt cracks, a core glow, splash and ember particles; levels 1-2 = level 3 scaled 0.7 / 0.85.
  lightning_bolt   694746cb-50f6-4490-8192-3a31d1829d38  lightning-a-yellow      (32, 12)
                   My effects 3e55ade7-cd10-4a74-86f0-4a47ed026287
  lightning_zap    617b497d-de5c-4068-9943-844d8ddfe932  lightning-a-hit-yellow  (20, 16)
                   My effects 5965b27f-2aab-4a2a-8171-423ef07ce49e
Lightning: own layers, one bolt layer with a soft edge (width 1.5 -> 0.75, flicker 1) and
a thinner second strand, sparkles along a line; the zap is part zap_hit x0.7 in the yellow ramp.
  volcanic_bolt    9e104f31-f75e-4bbe-94ec-e4ac5e775f44  volcanic-bolt  (32, 12)
                   My effects 05e8e7c2-a74e-4b35-bde6-9bdd4ed45a2b
  volcanic_zap     534d86be-2a9b-4c0f-af0a-8648a1b6e76e  volcanic-zap   (20, 16)
                   My effects 9afd565b-053f-467c-bb8a-1c901247bbfb
Volcanic lightning: the lightning_bolt / lightning_zap recipes with the lava ramp
(#2a0804 #b0300a #e8641a #ffa830 #ffe070), the core gold instead of white.
  storm_cloud_smoke 2a24f5d1-9076-4119-bd22-0b9d5c10d9d1  storm-style-smoke  (32, 16)
                   My effects a6ce39c4-e126-4599-b72a-8d49f2e9b177
Storm cloud: own layers; the body is a shape on a formula curve (flat underside, wobbling
top) filled with smoke (grain 4, erosion 0.7, flow 8 px a loop), streak rain falling, glows
and small bolts in the yellow lightning ramp in two life windows.
Plasma: own layers, two hard glows (halo, core), bolt layers flickering in turn (no
outline, their own lighter ramp), sparkles orbiting with depth.
Stone spikes: part earth_spike x0.32-0.44 (height 1.5-1.6), level 3 plus ground_cracks
in fire colours; the part's back and front rocks give the behind / front clips.
  vines_field_l1   23bfda37-5fe2-471f-a56a-760f645403aa  vines-field-l1  (64, 64)
                   My effects 2961da93-2c66-46bb-95dd-147e5fba0041
  vines_field_l2   50ff2cce-e030-4c86-8a03-043ab1fdb2a5  vines-field-l2  (72, 72)
                   My effects e0be944b-d859-494b-9ae6-4578ec099ebc
  vines_field_l3   1468eb43-ad1b-4b9e-858d-77dfaadc9f5e  vines-field-l3  (80, 80)
                   My effects 3bb88e5b-15a2-440c-a003-e3fd3caf0c6f
Vines field: own layers; open formula curves revealed over time (two bramble curves along
the ring, five inner vines winding outward), thorn triangles, leaf polygons along the
vines, leaf particles, image flowers.
  vines_grab_s     3351e780-d5a7-4938-aa59-00a7af8faafd  vines-grab-s (game pack)
                   My effects db29b48e-d37a-4957-a4c0-783da2818741
  vines_grab_m     57e353f6-5939-4ee7-b207-0c26a7678994  vines-grab-m (game pack)
                   My effects 21c12ae1-3089-4950-bc0e-f243a00290a0
  vines_grab_l     4d5e7939-1668-4e8c-8d32-3c0975c5d622  vines-grab-l (game pack)
                   My effects 1d1c1bba-ab30-4fed-860d-9ec1839eb1a6
Vines grab: own layers; crossing tendrils from the ground with depth auto (the editor's
game pack splits them into "behind" and "front" clips, placed here at anchor + offset),
leaf polygons, image buds / flowers.
Quicksand: own layers, two noise discs (sand, dark middle), popping bubbles with a ring,
grains (and on level 3 stones) drawn into the middle.

Run from the project root: python tools/art/import_vfx.py
"""
import io
import json
import os
import tempfile
import urllib.request
import zipfile

from PIL import Image

OUT = "assets/art/fx"
URL = "https://api.pixellab.ai/mcp/pixel-tools/{id}/{name}.{ext}"

# name: (image id, export name, anchor in the export, anchor in the output, canvas w, h, fps, loop)
EFFECTS = {
    "water_splash_l1": ("d9428889-74f5-4879-ba5d-af0eadde3887", "water-splash-l1", (1, 9), (0, 16), 56, 32, 14.0, False),
    "water_splash_l2": ("7c283781-5afe-40c9-bd22-d9bf20e1d666", "water-splash-l2", (1, 15), (0, 16), 56, 32, 14.0, False),
    "ice_spikes_l3": ("e25da118-b5c4-4254-869a-8e1e6e890922", "water-ice-spikes-l3", (0, 16), (0, 16), 56, 32, 14.0, False),
    "wind_tornado_l1": ("8af3b8d8-a38f-486f-964e-0fe401487e2e", "wind-tornado-l1", (32, 50), (32, 50), 64, 64, 12.0, True),
    "wind_tornado_l2": ("7bdd2f94-92fb-47da-bbb2-0da31b1ea667", "wind-b-tornado", (32, 50), (32, 50), 64, 64, 12.0, True),
    "wind_tornado_l3": ("66972f49-99a1-4e03-9b96-fb95b4c7433f", "wind-tornado-l3", (32, 50), (32, 50), 64, 64, 12.0, True),
    "quicksand_l1": ("11bf036d-d954-4d34-9ac0-974a8bdd657d", "quicksand-l1", (32, 20), (32, 20), 64, 40, 12.0, True),
    "quicksand_l2": ("81e2dcef-7666-438a-b676-c16512c24719", "quicksand-c-bog", (32, 20), (32, 20), 64, 40, 12.0, True),
    "quicksand_l3": ("b48592d2-d84a-412e-a85f-0d9859a867d0", "quicksand-l3", (32, 20), (32, 20), 64, 40, 12.0, True),
    "steam_orb": ("62adb66a-6b53-40b1-8c91-dc127bece7f6", "steam-orb", (12, 8), (12, 8), 24, 16, 12.0, True),
    "steam_burst_l1": ("89a8af92-52e9-4202-a0f7-f94bcd693c7d", "steam-burst-l1", (36, 32), (40, 36), 80, 68, 14.0, False),
    "steam_burst_l2": ("9d691d3b-4611-4889-b68d-e4620e24de17", "steam-c-boiling-ring", (36, 32), (40, 36), 80, 68, 14.0, False),
    "steam_burst_l3": ("7e08c83d-4d7f-4a3f-854c-44a09206ab6e", "steam-burst-l3", (38, 36), (40, 36), 80, 68, 14.0, False),
    "fire_spark_l1": ("283ccab3-43aa-48fc-9840-f2031e2aa02f", "fire-c-spark", (33, 9), (34, 13), 46, 26, 12.0, True),
    "fire_spark_l3": ("4026c0bd-5c7f-4c93-ac49-d31dc56663aa", "fire-spark-l3", (34, 13), (34, 13), 46, 26, 12.0, True),
    "fire_burst_l1": ("80fa74db-182a-4f50-adfa-e7ebff01154f", "fire-spark-burst-l1", (35, 22), (52, 32), 104, 88, 14.0, False),
    "fire_burst_l2": ("c92b89fd-bcc3-484a-b4b4-d149f5f7ce91", "fire-spark-burst-l2", (43, 27), (52, 32), 104, 88, 14.0, False),
    "fire_burst_l3": ("5bb47e57-7e4f-4251-9c91-abd997bdead5", "fire-spark-burst-l3", (51, 32), (52, 32), 104, 88, 14.0, False),
    "plasma_orb_l1": ("c91288d5-53d1-4d22-b3f3-608c70f06064", "plasma-b-ball-lightning", (16, 16), (20, 20), 40, 40, 12.0, True),
    "plasma_orb_l2": ("582c7c73-5700-43dc-8414-1f5d7fbc500a", "plasma-orb-l2", (16, 14), (20, 20), 40, 40, 12.0, True),
    "plasma_orb_l3": ("730122f2-576a-46f9-9bff-6b25424bc65a", "plasma-orb-l3", (18, 17), (20, 20), 40, 40, 12.0, True),
    "lava_waves_l1": ("343e3617-4381-4d03-970c-0d45a3ce644a", "lava-waves-l1", (23, 21), (30, 28), 60, 48, 10.0, True),
    "lava_waves_l2": ("ff0547ec-b914-421b-90f5-77c2747507a7", "lava-waves-l2", (27, 26), (30, 28), 60, 48, 10.0, True),
    "lava_waves_l3": ("0bb77f21-3bad-4b55-b98f-0260129416b8", "lava-waves-c", (31, 30), (30, 28), 60, 48, 10.0, True),
    "lightning_bolt": ("694746cb-50f6-4490-8192-3a31d1829d38", "lightning-a-yellow", (32, 12), (32, 12), 64, 24, 16.0, False),
    "lightning_zap": ("617b497d-de5c-4068-9943-844d8ddfe932", "lightning-a-hit-yellow", (20, 16), (29, 20), 58, 40, 18.0, False),
    "storm_cloud_smoke": ("2a24f5d1-9076-4119-bd22-0b9d5c10d9d1", "storm-style-smoke", (32, 16), (28, 17), 56, 40, 10.0, True),
    "volcanic_bolt": ("9e104f31-f75e-4bbe-94ec-e4ac5e775f44", "volcanic-bolt", (32, 12), (32, 12), 64, 24, 16.0, False),
    "volcanic_zap": ("534d86be-2a9b-4c0f-af0a-8648a1b6e76e", "volcanic-zap", (20, 16), (29, 20), 58, 40, 18.0, False),
    "vines_field_l1": ("23bfda37-5fe2-471f-a56a-760f645403aa", "vines-field-l1", (64, 64), (64, 64), 128, 128, 12.0, False),
    "vines_field_l2": ("50ff2cce-e030-4c86-8a03-043ab1fdb2a5", "vines-field-l2", (72, 72), (72, 72), 144, 144, 12.0, False),
    "vines_field_l3": ("1468eb43-ad1b-4b9e-858d-77dfaadc9f5e", "vines-field-l3", (80, 80), (80, 80), 160, 160, 12.0, False),
}

# Two-layer effects from the editor's game pack (behind / front of the sprite).
# name: (image id, export name, anchor in the output, canvas w, h, fps, loop, frames kept)
PACKS = {
    "vines_grab_s": ("3351e780-d5a7-4938-aa59-00a7af8faafd", "vines-grab-s", (9, 4), 18, 8, 12.0, False, 8),
    "vines_grab_m": ("57e353f6-5939-4ee7-b207-0c26a7678994", "vines-grab-m", (10, 13), 20, 17, 12.0, False, 8),
    "vines_grab_l": ("4d5e7939-1668-4e8c-8d32-3c0975c5d622", "vines-grab-l", (21, 22), 44, 26, 12.0, False, 8),
}
PACKS.update({
    "stone_spike_l1": ("12ac7584-0225-4e62-8f8d-bb59dbc0a3e7", "stone-a-spikes", (32, 36), 64, 48, 16.0, False, 18),
    "stone_spike_l2": ("54afbb2b-1e37-45cf-bdb9-bbb29cf2cbd6", "stone-spikes-l2", (32, 36), 64, 48, 16.0, False, 18),
    "stone_spike_l3": ("158fe573-6321-4d5b-ba30-26d9f0171a8f", "stone-spikes-l3", (32, 36), 64, 48, 16.0, False, 18),
})
PACK_CLIPS = {"behind": "back", "front": "front"}


def download(image_id, name, folder):
    paths = {}
    for ext in ("png", "json"):
        path = os.path.join(folder, f"{name}.{ext}")
        urllib.request.urlretrieve(URL.format(id=image_id, name=name, ext=ext), path)
        paths[ext] = path
    return paths


def place(png, js, src, dst, w, h):
    """Frames of the export on a w x h canvas with the anchor moved from src to dst."""
    dx, dy = dst[0] - src[0], dst[1] - src[1]
    sheet = Image.open(png).convert("RGBA")
    frames = json.load(open(js, encoding="utf-8"))["frames"]
    frames = frames if isinstance(frames, list) else list(frames.values())
    strip = Image.new("RGBA", (w * len(frames), h))
    for i, f in enumerate(frames):
        r, o = f["frame"], f["spriteSourceSize"]
        piece = sheet.crop((r["x"], r["y"], r["x"] + r["w"], r["y"] + r["h"]))
        cell = Image.new("RGBA", (w, h))
        cell.paste(piece, (o["x"] + dx, o["y"] + dy), piece)
        strip.alpha_composite(cell, (i * w, 0))
    return strip, len(frames)


def pack_strips(image_id, export, dst, w, h, keep, folder):
    """The behind / front clips of a game pack as strips of the first `keep` frames."""
    zip_path = os.path.join(folder, f"{export}-game.zip")
    urllib.request.urlretrieve(URL.format(id=image_id, name=f"{export}-game", ext="zip"), zip_path)
    out = {}
    with zipfile.ZipFile(zip_path) as pack:
        manifest = json.loads(pack.read("manifest.json"))
        for clip in manifest["clips"]:
            if clip["name"] not in PACK_CLIPS:
                continue
            fw, fh = clip["frame"]["w"], clip["frame"]["h"]
            x, y = dst[0] + clip["offset"]["x"], dst[1] + clip["offset"]["y"]
            assert x >= 0 and y >= 0 and x + fw <= w and y + fh <= h, f"{export} {clip['name']} cut off"
            frames = []
            for sheet in clip["sheets"]:
                image = Image.open(io.BytesIO(pack.read(sheet["file"]))).convert("RGBA")
                for k in range(sheet["frames"]):
                    cx, cy = (k % sheet["columns"]) * fw, (k // sheet["columns"]) * fh
                    frames.append(image.crop((cx, cy, cx + fw, cy + fh)))
            strip = Image.new("RGBA", (w * keep, h))
            for i in range(keep):
                j = i - clip["start_frame"]
                if 0 <= j < len(frames):
                    strip.alpha_composite(frames[j], (i * w + x, y))
            out[PACK_CLIPS[clip["name"]]] = strip
    return out


def frames_tres(entries, path):
    """Same layout as make_elements2.frames_tres."""
    lines = [f'[gd_resource type="SpriteFrames" load_steps={1 + len(entries) + sum(e[3] for e in entries)} format=3]', ""]
    for name, _, _, _, _ in entries:
        lines.append(f'[ext_resource type="Texture2D" path="res://{OUT}/{name}.png" id="{name}"]')
    lines.append("")
    for name, w, h, count, _ in entries:
        for i in range(count):
            lines += [f'[sub_resource type="AtlasTexture" id="{name}_{i}"]', f'atlas = ExtResource("{name}")',
                      f"region = Rect2({i * w}, 0, {w}, {h})", ""]
    blocks = []
    for name, _, _, count, (speed, loop) in entries:
        fr = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("%s_%d")\n}' % (name, i) for i in range(count))
        blocks.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %s\n}'
                      % (fr, "true" if loop else "false", name, speed))
    lines += ["[resource]", "animations = [" + ", ".join(blocks) + "]", ""]
    with open(path, "w", encoding="utf-8", newline="\n") as file:
        file.write("\n".join(lines))


def main():
    entries = []
    with tempfile.TemporaryDirectory() as tmp:
        for name, (image_id, export, src, dst, w, h, fps, loop) in EFFECTS.items():
            paths = download(image_id, export, tmp)
            strip, count = place(paths["png"], paths["json"], src, dst, w, h)
            strip.save(f"{OUT}/{name}.png")
            entries.append((name, w, h, count, (fps, loop)))
            print(f"{name}: {count} x {w}x{h}")
        for name, (image_id, export, dst, w, h, fps, loop, keep) in PACKS.items():
            for layer, strip in pack_strips(image_id, export, dst, w, h, keep, tmp).items():
                strip.save(f"{OUT}/{name}_{layer}.png")
                entries.append((f"{name}_{layer}", w, h, keep, (fps, loop)))
                print(f"{name}_{layer}: {keep} x {w}x{h}")
    frames_tres(entries, f"{OUT}/element3_frames.tres")
    print("element3_frames.tres written")


if __name__ == "__main__":
    main()
