class_name StyleBosses
extends Resource
## The bosses of one floor style (stage 55, step 4): an intermediate boss in the arena
## of the style's first depth and a final one, drawn from a pool, in the arena of its
## last depth. Ids of the enemy catalog; an empty id or pool = no boss there.

## Floor style id (FloorStyleTable.style_at): &"ruins", &"fungal", &"flooded", ...
@export var style: StringName = &""
## The boss of the style's first depth; &"" = an ordinary arena there.
@export var intermediate_id: StringName = &""
## The pool of the style's last depth: one of them, each as likely, every time.
@export var final_ids: Array[StringName] = []
## The first time the run comes to this style (the first round of the styles) it may
## have its own bosses: the ruins open with the Ruins Warden alone.
@export var first_round_own: bool = false
@export var first_round_intermediate_id: StringName = &""
@export var first_round_final_ids: Array[StringName] = []


## The intermediate boss's id in the given round of the styles (0 = first time here).
func intermediate_in(round_index: int) -> StringName:
	return first_round_intermediate_id if first_round_own and round_index == 0 else intermediate_id


## The final pool in the given round of the styles.
func finals_in(round_index: int) -> Array[StringName]:
	return first_round_final_ids if first_round_own and round_index == 0 else final_ids
