class_name Sandbox
extends Node2D
## The proving ground (stage 59): a place to try the arsenal and the elements, opened
## from the main menu's "Proving ground" button (shown with "Everything unlocked").
## First its setup screen (SandboxSetupScreen): weapons, skill, elements, enemies, boss.
## Then two rooms joined by a corridor: in the first, waves of the chosen enemies come
## (with spawn warnings) whenever the room is clear; in the second the chosen boss
## sleeps until the player walks in, then the doors seal until it falls. After it falls
## a new one is waiting the next time the player comes back from the first room.
## Not a run: no director, no generator, no telemetry (nothing is written to the logs).
## On death (without the immortal hero) the ground starts again with the same setup.

const PLAYER_SCENE: PackedScene = preload("res://actors/player/player.tscn")
const HUD_SCENE: PackedScene = preload("res://ui/hud.tscn")
const PAUSE_SCENE: PackedScene = preload("res://ui/pause_menu.tscn")
const ENEMY_SCENE: PackedScene = preload("res://actors/enemies/enemy.tscn")
const MARKER_SCENE: PackedScene = preload("res://actors/enemies/spawn_marker.tscn")
const DEFAULT_THEME: TileTheme = preload("res://level/ruins_theme.tres")
const FLOOR_STYLES: FloorStyleTable = preload("res://level/floor_styles.tres")
const SCENE_PATH: String = "res://tools/sandbox/sandbox.tscn"
const MENU_SCENE: String = "res://ui/main_menu.tscn"
const RUN_SEED: int = 5900
const DRAGON_CONFIG: DragonConfig = preload("res://combat/dragon/dragon_config.tres")

## The map: the first room (waves), the corridor, the arena (boss); cells.
const MAP_SIZE: Vector2i = Vector2i(61, 20)
const WAVE_ROOM: Rect2i = Rect2i(1, 3, 28, 14)
const CORRIDOR: Rect2i = Rect2i(29, 9, 7, 3)
const ARENA: Rect2i = Rect2i(36, 1, 24, 18)
## Low cover in the first room (top-left cells of 2 x 1 blocks), to try line of sight.
const COVER: Array[Vector2i] = [Vector2i(9, 6), Vector2i(9, 13), Vector2i(19, 6), Vector2i(19, 13)]
const START_CELL: Vector2i = Vector2i(3, 10)

## Seconds between a cleared room and the next wave; a wave's spawn warning.
@export var wave_delay: float = 2.5
@export var warning_time: float = 1.0
## A wave never comes closer than this to the player, in cells.
@export var spawn_distance: int = 6
## The arena seals when the player is this many cells inside it.
@export var arena_trigger_depth: int = 2
## The immortal hero heals to full this long after the last hit.
@export var immortal_heal_delay: float = 2.0
## Seconds between death and the restart.
@export var restart_delay: float = 2.0

## Set to start at once with SandboxSetup.last (a restart), without the setup screen.
static var skip_setup: bool = false

var level: Level = null
var player: Player = null
var hud: Hud = null
var setup: SandboxSetup = null
var _screen: SandboxSetupScreen = null
var _contents: Node2D = null
var _boss: Enemy = null
var _servants: Array[Enemy] = []
var _sealed: bool = false
var _wave_left: float = 0.0
var _markers: int = 0
var _waves: int = 0
var _since_hit: float = 0.0
var _config_before: ExperimentConfig = null
var _telemetry_before: bool = true
## The dragon companion and its bar buttons (stage 60), null unless chosen.
var dragon: Dragon = null
var dragon_panel: SandboxDragonPanel = null


func _ready() -> void:
	get_tree().paused = false
	_config_before = GameManager.config
	_telemetry_before = Telemetry.write_enabled
	if skip_setup and SandboxSetup.last != null:
		skip_setup = false
		start(SandboxSetup.last)
		return
	_screen = SandboxSetupScreen.new()
	add_child(_screen)
	_screen.started.connect(start)
	_screen.back_requested.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))


func _exit_tree() -> void:
	GameManager.config = _config_before
	Telemetry.write_enabled = _telemetry_before
	if GameManager.player_died.is_connected(_on_player_died):
		GameManager.player_died.disconnect(_on_player_died)


## Builds the ground for this setup and puts the player at the start.
func start(chosen: SandboxSetup) -> void:
	setup = chosen
	SandboxSetup.last = chosen
	if _screen != null:
		_screen.queue_free()
		_screen = null
	Telemetry.write_enabled = false
	# The full game: elements, the arsenal, critical hits.
	GameManager.config = GameManager.load_config("full")
	if setup.dragon:
		GameManager.config = GameManager.config.duplicate() as ExperimentConfig
		GameManager.config.dragon_core = true
	GameManager.start_run(RUN_SEED)
	level = Level.new()
	level.name = "Level"
	add_child(level)
	level.set_theme(_theme_for(SandboxSetup.enemy_data(setup.boss_id)))
	level.build(LevelGrid.from_text(map_text()))
	_contents = Node2D.new()
	_contents.name = "Contents"
	level.add_child(_contents)
	player = PLAYER_SCENE.instantiate() as Player
	add_child(player)
	player.teleport(level.cell_center(START_CELL))
	setup.equip(player)
	player.health.damaged.connect(func(_info: DamageInfo) -> void: _since_hit = 0.0)
	hud = HUD_SCENE.instantiate() as Hud
	add_child(hud)
	hud.bind_player(player)
	hud.show_place("Proving ground")
	if setup.dragon:
		_make_dragon()
	add_child(PAUSE_SCENE.instantiate())
	GameManager.player_died.connect(_on_player_died)
	_place_boss()
	_wave_left = 0.5
	hud.show_banner("Proving ground")
	Sound.play_music(&"combat")


## The dragon beside the hero, its bars in the HUD and the buttons that set them.
func _make_dragon() -> void:
	dragon = Dragon.new()
	dragon.name = "Dragon"
	var config: DragonConfig = DRAGON_CONFIG
	if not config.looks.is_empty():
		config = DRAGON_CONFIG.duplicate() as DragonConfig
		config.frames = config.looks[clampi(setup.dragon_look, 0, config.looks.size() - 1)]
	dragon.setup(player, config)
	add_child(dragon)
	hud.bind_dragon(dragon)
	dragon_panel = SandboxDragonPanel.new()
	add_child(dragon_panel)
	dragon_panel.bind(dragon)


## The map as text ('#' wall, '.' floor, '%' cover): the wave room, the corridor, the arena.
static func map_text() -> String:
	var rows: Array[PackedStringArray] = []
	for y in MAP_SIZE.y:
		var row: PackedStringArray = []
		for x in MAP_SIZE.x:
			row.append("#")
		rows.append(row)
	for rect: Rect2i in [WAVE_ROOM, CORRIDOR, ARENA]:
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				rows[y][x] = "."
	for corner: Vector2i in COVER:
		rows[corner.y][corner.x] = "%"
		rows[corner.y][corner.x + 1] = "%"
	var lines: PackedStringArray = []
	for row: PackedStringArray in rows:
		lines.append("".join(row))
	return "\n".join(lines)


## The corridor's cells at the arena's wall: walls while the arena is sealed.
static func arena_doors() -> Array[Vector2i]:
	var doors: Array[Vector2i] = []
	for y in range(CORRIDOR.position.y, CORRIDOR.end.y):
		doors.append(Vector2i(CORRIDOR.end.x - 1, y))
	return doors


## The boss's own floor style (the Tide Warden's flooded halls...), else the ruins.
func _theme_for(boss_data: EnemyData) -> TileTheme:
	if boss_data != null and boss_data.floor_style != &"":
		for theme: TileTheme in FLOOR_STYLES.themes:
			if theme.style_id == boss_data.floor_style:
				return theme
	return DEFAULT_THEME


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	if setup.immortal:
		_since_hit += delta
		if _since_hit >= immortal_heal_delay and player.health.hp < player.health.max_hp:
			player.health.heal(player.health.max_hp)
	var cell: Vector2i = level.cell_at(player.global_position)
	if _boss == null and WAVE_ROOM.has_point(cell):
		_place_boss()
	if not _sealed and _boss != null and ARENA.grow(-arena_trigger_depth).has_point(cell):
		_seal()
	_update_waves(delta, cell)


## A new wave whenever the first room is clear (and the player is not in the arena).
func _update_waves(delta: float, player_cell: Vector2i) -> void:
	if setup.enemy_ids.is_empty() or _sealed or _markers > 0 or not wave_enemies().is_empty():
		return
	_wave_left -= delta
	if _wave_left > 0.0:
		return
	_wave_left = wave_delay
	_send_wave(player_cell)


## The first room's enemies still alive (not the boss or its servants).
func wave_enemies() -> Array[Enemy]:
	var found: Array[Enemy] = []
	if _contents == null:
		return found
	for child: Node in _contents.get_children():
		var enemy: Enemy = child as Enemy
		if enemy != null and not enemy.is_queued_for_deletion() and enemy != _boss and not _servants.has(enemy) \
				and not enemy.health.is_dead():
			found.append(enemy)
	return found


## setup.wave_size enemies of the chosen types in turn (a pack type brings its pack),
## each after a spawn warning on a free cell of the first room away from the player.
func _send_wave(player_cell: Vector2i) -> void:
	_waves += 1
	hud.show_banner("Wave %d" % _waves)
	Sound.play(&"enemy_spawn")
	var cells: Array[Vector2i] = _spawn_cells(player_cell)
	var placed: int = 0
	var turn: int = 0
	while placed < setup.wave_size and not cells.is_empty():
		var enemy_data: EnemyData = SandboxSetup.enemy_data(setup.enemy_ids[turn % setup.enemy_ids.size()])
		turn += 1
		if enemy_data == null:
			continue
		var pack: int = mini(maxi(enemy_data.pack_min, 1), setup.wave_size - placed)
		var cell: Vector2i = cells.pop_back()
		var marker: SpawnMarker = MARKER_SCENE.instantiate() as SpawnMarker
		marker.cell = cell
		marker.start(warning_time)
		marker.expired.connect(_on_marker_expired.bind(enemy_data, pack))
		_contents.add_child(marker)
		_contents.move_child(marker, 0)
		marker.global_position = level.cell_center(cell)
		_markers += 1
		placed += pack


## Floor cells of the first room at least spawn_distance from the player, shuffled.
func _spawn_cells(player_cell: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(WAVE_ROOM.position.y + 1, WAVE_ROOM.end.y - 1):
		for x in range(WAVE_ROOM.position.x + 1, WAVE_ROOM.end.x - 1):
			var cell: Vector2i = Vector2i(x, y)
			if level.grid.is_floor(cell) and absi(cell.x - player_cell.x) + absi(cell.y - player_cell.y) >= spawn_distance:
				cells.append(cell)
	# GameManager's stream: the ground never uses the global random functions.
	for i in range(cells.size() - 1, 0, -1):
		var j: int = GameManager.rng.randi_range(0, i)
		var swap: Vector2i = cells[i]
		cells[i] = cells[j]
		cells[j] = swap
	return cells


func _on_marker_expired(marker: SpawnMarker, enemy_data: EnemyData, pack: int) -> void:
	_markers -= 1
	for cell: Vector2i in level.free_floor_cells_near(level.cell_center(marker.cell), pack):
		_contents.add_child(spawn_enemy(enemy_data, cell))


## An enemy of this type on this cell, at the first depth's strength, not yet added.
func spawn_enemy(enemy_data: EnemyData, cell: Vector2i) -> Enemy:
	var scene: PackedScene = enemy_data.scene if enemy_data.scene != null else ENEMY_SCENE
	var enemy: Enemy = scene.instantiate() as Enemy
	enemy.data = enemy_data
	enemy.position = level.to_local(level.cell_center(cell))
	enemy.defeated.connect(_on_enemy_defeated)
	return enemy


## The chosen boss asleep in the middle of the arena.
func _place_boss() -> void:
	var boss_data: EnemyData = SandboxSetup.enemy_data(setup.boss_id)
	if boss_data == null:
		return
	_boss = spawn_enemy(boss_data, level.nearest_floor_cell(ARENA.get_center()))
	_boss.make_dormant()
	var guardian: Guardian = _boss as Guardian
	if guardian != null:
		guardian.summon_requested.connect(_on_summon_requested)
		guardian.phase_changed.connect(func(_phase: int) -> void:
			hud.show_banner("%s calls its servants!" % boss_data.display_name))
	_contents.add_child(_boss)


func get_boss() -> Enemy:
	return _boss


func is_sealed() -> bool:
	return _sealed


func _seal() -> void:
	_sealed = true
	level.set_cells(arena_doors(), LevelGrid.Cell.WALL)
	_boss.awaken()
	hud.show_boss(_boss)
	hud.show_banner("%s awakens" % _boss.data.display_name)
	var stats: GuardianData = _boss.data as GuardianData
	Sound.play_music(stats.boss_music if stats != null else &"combat")


## The boss calls servants next to itself, while fewer than its limit are alive.
func _on_summon_requested(guardian: Guardian, count: int) -> void:
	var stats: GuardianData = guardian.data as GuardianData
	var servant: EnemyData = SandboxSetup.enemy_data(stats.summon_id)
	if servant == null:
		return
	var wanted: int = mini(count, stats.summon_max_alive - _servants.size())
	if wanted <= 0:
		return
	for cell: Vector2i in level.free_floor_cells_near(guardian.global_position, wanted):
		var summoned: Enemy = spawn_enemy(servant, cell)
		_servants.append(summoned)
		# Deferred: the request may come from inside a physics callback.
		_contents.add_child.call_deferred(summoned)


func _on_enemy_defeated(enemy: Enemy) -> void:
	_drop_essence(enemy)
	_servants.erase(enemy)
	if enemy != _boss:
		return
	_boss = null
	_sealed = false
	for servant: Enemy in _servants:
		if is_instance_valid(servant):
			if servant.is_inside_tree():
				servant.queue_free()
			else:
				servant.tree_entered.connect(servant.queue_free)
	_servants.clear()
	level.set_cells(arena_doors(), LevelGrid.Cell.FLOOR)
	hud.hide_boss()
	hud.show_banner("%s has fallen. Go back for another" % enemy.data.display_name)
	Sound.play_music(&"combat")


## With the dragon a fallen enemy drops its essence (as in a run; the boss's servants
## count as summoned).
func _drop_essence(enemy: Enemy) -> void:
	if dragon == null or enemy.data == null:
		return
	var amount: float = DRAGON_CONFIG.essence_for(enemy.data, _servants.has(enemy))
	if amount > 0.0:
		var style: StringName = level.theme.style_id if level.theme != null else &""
		EssenceOrb.spawn(_contents, enemy.global_position, DRAGON_CONFIG.element_for(enemy.data.id, style), amount, DRAGON_CONFIG)


## Without the immortal hero: the ground starts again with the same setup.
func _on_player_died(_killing_blow: DamageInfo) -> void:
	hud.show_banner("You fell. Again...")
	await get_tree().create_timer(restart_delay).timeout
	if not is_inside_tree():
		return
	skip_setup = true
	get_tree().change_scene_to_file(SCENE_PATH)
