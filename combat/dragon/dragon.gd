class_name Dragon
extends Node2D
## The dragon companion (stage 60, ExperimentConfig.dragon_core): flies beside the hero,
## cannot be hurt (no hurtbox), collects essence orbs (EssenceOrb) into its four bars
## (DragonEssence) and breathes by itself at the nearest enemy: the spell of the element
## it holds, at its bar's level and power, or the fused spell during a fusion. The
## breaths are the game's own spells (Spell nodes, children of the dragon, cast with the
## hero as caster, so the hero's spell power and the damage reports work as for spells;
## they start from the dragon: Spell.origin_node). Numbers in DragonConfig.
## Placeholder look: a diamond with wings in the colour of the breathed element.

## Every breath and the damage it does (the telemetry counts them as spell uses).
signal breath_cast(spell_id: StringName)
signal breath_damage(spell_id: StringName, amount: int)

const GROUP: StringName = &"dragon"
## The breath aims this far when the spell has no auto-aim radius of its own (an aura).
const DEFAULT_REACH: float = 72.0

var config: DragonConfig = null
var essence: DragonEssence = null
var player: Player = null
## One Spell node per spell breathed so far (each keeps its own cooldown).
var _spells: Dictionary = {}
var _age: float = 0.0
## The switch action was held last frame (a press switches once, on its first frame).
var _switch_held: bool = false


func _init() -> void:
	add_to_group(GROUP)


## Ties the dragon to the hero with this config (fresh bars from config.start_fill).
func setup(hero: Player, dragon_config: DragonConfig) -> void:
	player = hero
	config = dragon_config
	essence = DragonEssence.new(config)
	z_index = hero.draw_order - 1


func _ready() -> void:
	if player != null:
		global_position = _follow_point()


## Puts the dragon next to the hero at once (a new section) and stops lasting breaths.
func snap_to_player() -> void:
	cancel()
	if player != null and is_instance_valid(player):
		global_position = _follow_point()


## Stops lasting breaths (a section ends, the hero falls).
func cancel() -> void:
	for spell: Spell in _spells.values():
		spell.cancel()


## Essence of an element into the bars (an orb reached the dragon).
func collect(element: StringName, amount: float) -> void:
	if essence != null:
		essence.add_essence(element, amount)


## Switches the breath to the next element (the HUD's button, the bot). True if it did.
func try_switch() -> bool:
	return essence != null and essence.try_switch()


func _physics_process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if player == null or not is_instance_valid(player) or essence == null:
		return
	global_position = global_position.lerp(_follow_point(), 1.0 - exp(-config.follow_rate * delta))
	essence.update(delta)
	if player.health.is_dead() or GameManager.is_run_over:
		return
	_read_switch()
	_breathe()


## The switch action (key Q, the HUD's button, the bot): one switch per press. Read as
## "held now, not held last frame" rather than is_action_just_pressed, so a press made
## by a node that runs after the dragon in the same frame is not missed.
func _read_switch() -> void:
	if not InputMap.has_action(DragonEssence.SWITCH_ACTION):
		return
	var held: bool = Input.is_action_pressed(DragonEssence.SWITCH_ACTION)
	if held and not _switch_held:
		try_switch()
	_switch_held = held


func _follow_point() -> Vector2:
	var offset: Vector2 = config.follow_offset
	# Behind the hero's back.
	if player.facing.x < 0.0:
		offset.x = -offset.x
	return player.global_position + offset


## Breathes the current spell at the nearest visible enemy, if it is ready.
func _breathe() -> void:
	var breath: Dictionary = essence.breath()
	if breath.is_empty():
		return
	var spell: Spell = _spell_for(breath["spell"])
	spell.level = int(breath["level"])
	spell.power_scale = float(breath["power"])
	spell.cooldown_scale = config.breath_cooldown_scale
	if not spell.is_ready():
		return
	var reach: float = spell.data.auto_aim_radius if spell.data.auto_aim_radius > 0.0 else DEFAULT_REACH
	var target: Hurtbox = player.aim_target(reach)
	if target == null:
		return
	var direction: Vector2 = global_position.direction_to(target.global_position)
	if direction.is_zero_approx():
		direction = player.facing
	spell.try_cast(direction)


## The Spell node of this spell, made on its first breath.
func _spell_for(spell_data: SpellData) -> Spell:
	if _spells.has(spell_data):
		return _spells[spell_data]
	var spell: Spell = spell_data.spell_scene.instantiate() as Spell
	spell.setup(spell_data, player)
	spell.origin_node = self
	spell.cast_performed.connect(func(spell_id: StringName) -> void: breath_cast.emit(spell_id))
	spell.damage_dealt.connect(func(spell_id: StringName, amount: int) -> void: breath_damage.emit(spell_id, amount))
	add_child(spell)
	_spells[spell_data] = spell
	return spell


## The spells breathed so far (for tests).
func get_spell(spell_data: SpellData) -> Spell:
	return _spells.get(spell_data) as Spell


func _draw() -> void:
	if config == null or essence == null:
		return
	var size: float = config.dragon_size
	var index: int = essence.breath_index()
	var color: Color = config.color_of(index) if index >= 0 else Color(0.6, 0.6, 0.6)
	if essence.is_fusing():
		# The two fusing colours take turns.
		var pair: Array[StringName] = essence.fusion_pair()
		var turn: int = int(_age * 6.0) % 2
		color = config.color_of(config.index_of(pair[turn]))
	var flap: float = sin(_age * 10.0) * size * 0.4
	draw_colored_polygon(PackedVector2Array([Vector2(-size * 2.0, -flap), Vector2(0.0, -size * 0.3), Vector2(-size * 0.6, size * 0.4)]), color.darkened(0.3))
	draw_colored_polygon(PackedVector2Array([Vector2(size * 2.0, -flap), Vector2(0.0, -size * 0.3), Vector2(size * 0.6, size * 0.4)]), color.darkened(0.3))
	draw_colored_polygon(PackedVector2Array([Vector2(0.0, -size), Vector2(size * 0.6, 0.0), Vector2(0.0, size), Vector2(-size * 0.6, 0.0)]), color)
	draw_circle(Vector2(0.0, -size * 0.5), size * 0.15, Color.BLACK)
