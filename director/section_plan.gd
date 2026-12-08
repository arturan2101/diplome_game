class_name SectionPlan
extends RefCounted
## What the director wants the next section to be. The director only fills this in;
## the generator (SectionBuilder) turns it into tiles and placements. Nothing here
## refers to the scene tree, so directors can be tested without the game.

## Phases of the tension wave (RuleDirector), the marker of the random mode, and the
## locked fight that ends a depth.
const PHASE_BUILD: StringName = &"build"
const PHASE_PEAK: StringName = &"peak"
const PHASE_REST: StringName = &"rest"
const PHASE_RANDOM: StringName = &"random"
const PHASE_ARENA: StringName = &"arena"

var section_index: int = 0
var depth: int = 0
## Tension phase this section belongs to (written to the log).
var phase: StringName = PHASE_BUILD
## Danger budget of the section, spent on enemy_mix and traps (written to the log).
var budget: int = 4
## Enemy type id -> number of spawns. One spawn of a pack enemy is the whole pack.
var enemy_mix: Dictionary = {&"skeleton": 2}
## Spike traps bought from the budget: trap id (SpikeTrapData.id) -> number of groups.
var traps: Dictionary = {}
## Combat rooms (0 or 1): a room of the path whose doors lock when the player walks
## in, its enemies coming in combat_waves waves.
var combat_rooms: int = 0
var combat_waves: int = 0
## How the generator may hide a secret room in this section (null = it may not).
## Not a decision of the director: the generator rolls for it with the section's RNG.
var secret_room: SecretRoomData = null
## Rooms on the main path from the entrance to the gate, 3-5 (an arena has 2).
var room_count: int = 3
## Side branches: dead-end treasure rooms hanging off the main path, 0-2.
var side_branches: int = 0
## Chests in the section, 0-2. They go into the side branches first.
var chests: int = 0
## Shrines with a spell choice (0 or 1).
var shrines: int = 0
## Last section of a depth: the doors of the final room lock behind the player and
## the gate opens only when every wave is dead.
var is_arena: bool = false
## Arena with the boss (Guardian of the Ruins) and an escort.
var is_boss: bool = false
## The boss chosen by DirectorSettings.boss_roster (stage 55, steps 4-5), &"" = the
## style's boss as before. Not logged on its own: the boss is in enemy_mix.
var boss_id: StringName = &""
## Action of the learned or exploring director (BanditActions index), -1 for the others.
var action: int = -1
## Features of the player the learned director decides by (BanditContext.FEATURE_NAMES).
var context: PackedFloat32Array = PackedFloat32Array()
## How many waves the enemies of an arena come in (1 or 2).
var waves: int = 1
## Tunnel width in tiles, 2-4 (doors are always 3 wide).
var corridor_width: int = 3
## How winding tunnels are: 0 = straight, 1 = wandering a lot.
var corridor_twist: float = 0.3
var health_packs: int = 1
## Number of coin pickups.
var coins: int = 6
## Share of cover slots that get cover, 0-1.
var cover_density: float = 0.5
## Move each cover off its template slot by up to one cell (full game tuning; not in
## to_dictionary(), so logs and the clean series stay as they were).
var cover_jitter: bool = false
## Room tags the director would like to see more often (e.g. cover, open, hazard).
var preferred_tags: Array[StringName] = []
## Room tags the director would like to see less often.
var avoided_tags: Array[StringName] = []


## Total number of enemy spawns in the plan.
func get_spawn_count() -> int:
	var total: int = 0
	for id: StringName in enemy_mix:
		total += int(enemy_mix[id])
	return total


## Plain data for logs and debugging.
func to_dictionary() -> Dictionary:
	return {
		"section": section_index,
		"depth": depth,
		"phase": String(phase),
		"budget": budget,
		"enemies": enemy_mix.duplicate(),
		"traps": traps.duplicate(),
		"combat_rooms": combat_rooms,
		"combat_waves": combat_waves,
		"rooms": room_count,
		"side_branches": side_branches,
		"chests": chests,
		"shrines": shrines,
		"arena": is_arena,
		"boss": is_boss,
		"action": action,
		"waves": waves,
		"corridor_width": corridor_width,
		"corridor_twist": corridor_twist,
		"health_packs": health_packs,
		"coins": coins,
		"cover_density": cover_density,
		"preferred_tags": preferred_tags.duplicate(),
		"avoided_tags": avoided_tags.duplicate(),
	}
