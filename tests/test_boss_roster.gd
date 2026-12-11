extends TestCase
## Headless test for stage 55, steps 4-5: with ExperimentConfig.intermediate_bosses the
## director takes the boss of each depth's arena from director/boss_roster.tres: an
## intermediate boss on a floor style's first depth, a final one from a pool on its
## last, the ruins with bosses of their own the first time. The pool is drawn from the
## section's own boss stream (the same seed, the same boss; the section itself is drawn
## as without it), each boss as likely every time. The boss shows in the log's enemy mix.

const DEPTHS: int = 20


func run() -> void:
	_test_same_as_before()
	_test_roles()
	_test_pool()
	_test_plan()
	check(not (GameManager.load_config("clean") as ExperimentConfig).intermediate_bosses
			and not (GameManager.load_config("clean_soft") as ExperimentConfig).intermediate_bosses
			and (GameManager.load_config("full") as ExperimentConfig).intermediate_bosses,
			"on in the full game, off in the clean series and the playtest")


## The roster as shipped (stage 55, step 7): the ruins with only the Warden the first
## time, then the Warden before the Ghost Knight; the fungal and sand floors with their
## new intermediate bosses before the Mother and the Pharaoh; the flooded and fire floors
## with their Warden first and a final boss of two after.
func _test_same_as_before() -> void:
	var director: Director = GameManager.make_director()
	check(director.settings.boss_roster != null, "the full game uses the roster")
	var table: FloorStyleTable = director.settings.floor_styles
	var roster: BossRoster = director.settings.boss_roster
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var lap: int = table.depths_per_style * table.themes.size()
	var ruins: Array[StringName] = [roster.boss_id_at(0, table, rng), roster.boss_id_at(1, table, rng),
			roster.boss_id_at(lap, table, rng), roster.boss_id_at(lap + 1, table, rng)]
	check(ruins == ([&"", &"guardian", &"guardian", &"ghost_knight"] as Array[StringName]),
			"the ruins: the Warden alone the first time, then the Warden and the Ghost Knight (%s)" % [ruins])
	var fungal: int = _first_depth(table, &"fungal")
	var sand: int = _first_depth(table, &"sand")
	check(roster.boss_id_at(fungal, table, rng) == &"mold_slime" and roster.boss_id_at(fungal + 1, table, rng) == &"mycelium_mother"
			and roster.boss_id_at(sand, table, rng) == &"sand_scorpion" and roster.boss_id_at(sand + 1, table, rng) == &"sun_pharaoh",
			"fungal: the Mold Slime, then the Mother; sand: the Sand Scorpion, then the Pharaoh")
	var flooded: StyleBosses = director.settings.boss_roster.for_style(&"flooded")
	var fire: StyleBosses = director.settings.boss_roster.for_style(&"fire")
	check(flooded.intermediate_id == &"tide_warden" and flooded.final_ids == ([&"abyss_siren", &"drowned_king"] as Array[StringName])
			and fire.intermediate_id == &"molten_warden" and fire.final_ids == ([&"flame_smith", &"ifrit"] as Array[StringName]),
			"flooded: the Tide Warden, then the Abyss Siren or the Drowned King; fire: the Molten Warden, then the Flame Smith or the Ifrit")
	var known: bool = true
	for entry: StyleBosses in director.settings.boss_roster.styles:
		for id: StringName in [entry.intermediate_id, entry.first_round_intermediate_id] + Array(entry.final_ids) \
				+ Array(entry.first_round_final_ids):
			known = known and (id == &"" or director.catalog.get_by_id(id) != null)
	check(known, "every boss of the roster is in the enemy catalog")


func _test_roles() -> void:
	var table: FloorStyleTable = GameManager.floor_style_table()
	var roster: BossRoster = _roster()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var lap: int = table.depths_per_style * table.themes.size()
	var ruins_first: Array[StringName] = [roster.boss_id_at(0, table, rng), roster.boss_id_at(1, table, rng)]
	var ruins_later: Array[StringName] = [roster.boss_id_at(lap, table, rng), roster.boss_id_at(lap + 1, table, rng)]
	check(ruins_first == ([&"", &"guardian"] as Array[StringName]), "the first time in the ruins: only the Warden, at the end (%s)" % [ruins_first])
	check(ruins_later == ([&"guardian", &"ghost"] as Array[StringName]), "later rounds: the Warden first, then the final boss (%s)" % [ruins_later])
	var fungal: int = _first_depth(table, &"fungal")
	check(roster.boss_id_at(fungal, table, rng) == &"sporeling" and roster.boss_id_at(fungal + 1, table, rng) == &"mycelium_mother",
			"another style: its intermediate boss on the first depth, its final one on the last")
	var sand: int = _first_depth(table, &"sand")
	check(roster.boss_id_at(sand, table, rng) == &"", "no intermediate boss: an ordinary arena")


func _test_pool() -> void:
	var table: FloorStyleTable = GameManager.floor_style_table()
	var roster: BossRoster = _roster()
	var flooded_end: int = _first_depth(table, &"flooded") + table.depths_per_style - 1
	var director: Director = GameManager.make_director()
	director.settings = director.settings.duplicate() as DirectorSettings
	director.settings.boss_roster = roster
	var counts: Dictionary = {}
	var repeat: bool = true
	for run_seed in 200:
		var state: PlayerState = _state(run_seed, flooded_end)
		var first: StringName = roster.boss_id_at(flooded_end, table, director.boss_rng(state))
		repeat = repeat and roster.boss_id_at(flooded_end, table, director.boss_rng(_state(run_seed, flooded_end))) == first
		counts[first] = int(counts.get(first, 0)) + 1
	check(repeat, "the same seed always brings the same final boss")
	check(counts.size() == 2 and int(counts.get(&"tide_warden", 0)) > 70 and int(counts.get(&"molten_warden", 0)) > 70,
			"both bosses of the pool come, about as often (%s)" % [counts])


func _test_plan() -> void:
	var table: FloorStyleTable = GameManager.floor_style_table()
	var with_roster: Director = GameManager.make_director()
	with_roster.settings = with_roster.settings.duplicate() as DirectorSettings
	with_roster.settings.boss_roster = _roster()
	var without: Director = GameManager.make_director()
	without.settings = without.settings.duplicate() as DirectorSettings
	without.settings.boss_roster = null
	var fungal: int = _first_depth(table, &"fungal")
	var plan: SectionPlan = with_roster.new_plan(_state(7, fungal))
	with_roster.finish_arena(plan, RandomNumberGenerator.new())
	check(plan.is_boss and plan.boss_id == &"sporeling" and plan.enemy_mix.get(&"sporeling", 0) >= 1 and plan.waves == 1,
			"the first depth's arena holds its boss, logged in the enemy mix")
	check(not plan.to_dictionary().has("boss_id"), "the log keeps its keys")
	var a: Dictionary = with_roster.new_plan(_state(7, fungal + 1)).to_dictionary()
	var b: Dictionary = without.new_plan(_state(7, fungal + 1)).to_dictionary()
	check(a == b, "picking a boss draws nothing from the section's generator")


## A roster for the test: the ruins as the author planned (the Warden alone the first
## time, then intermediate before a final boss; a ghost stands in for the Ghost Knight),
## the fungal floors with an intermediate boss, the flooded with a pool of two.
func _roster() -> BossRoster:
	var ruins: StyleBosses = StyleBosses.new()
	ruins.style = &"ruins"
	ruins.intermediate_id = &"guardian"
	ruins.final_ids = [&"ghost"] as Array[StringName]
	ruins.first_round_own = true
	ruins.first_round_final_ids = [&"guardian"] as Array[StringName]
	var fungal: StyleBosses = StyleBosses.new()
	fungal.style = &"fungal"
	fungal.intermediate_id = &"sporeling"
	fungal.final_ids = [&"mycelium_mother"] as Array[StringName]
	var flooded: StyleBosses = StyleBosses.new()
	flooded.style = &"flooded"
	flooded.final_ids = [&"tide_warden", &"molten_warden"] as Array[StringName]
	var sand: StyleBosses = StyleBosses.new()
	sand.style = &"sand"
	sand.final_ids = [&"sun_pharaoh"] as Array[StringName]
	var roster: BossRoster = BossRoster.new()
	roster.styles = [ruins, fungal, flooded, sand] as Array[StyleBosses]
	return roster


func _first_depth(table: FloorStyleTable, style: StringName) -> int:
	var depth: int = 0
	while table.style_at(depth) != style:
		depth += 1
	return depth


func _state(run_seed: int, depth: int) -> PlayerState:
	var state: PlayerState = PlayerState.new()
	state.depth = depth
	state.section_index = depth * 4 + 3
	state.is_depth_end = true
	state.rng = RandomNumberGenerator.new()
	state.rng.seed = hash([run_seed, state.section_index])
	return state
