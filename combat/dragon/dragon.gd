class_name Dragon
extends Node2D
## The dragon companion (stage 60, ExperimentConfig.dragon_core): roams about the hero on
## arcs of its own (stage 70, DragonFlight), or walks if its look does (stage 72,
## DragonWalk), cannot be hurt (no hurtbox), collects essence orbs (EssenceOrb) into its four bars
## (DragonEssence) and breathes by itself at the nearest enemy: the spell of the element
## it holds, at its bar's level and power, or the fused spell during a fusion. The
## breaths are the game's own spells (Spell nodes, children of the dragon, cast with the
## hero as caster, so the hero's spell power and the damage reports work as for spells;
## they start from the dragon: Spell.origin_node). Numbers in DragonConfig.
## Look: the flight loop of DragonConfig.frames where it flies, or at the target right after
## a breath (4 directions, a real left view), a flight shadow on the floor; without frames a placeholder diamond in
## the breathed element's colour.

## Every breath and the damage it does (the telemetry counts them as spell uses).
signal breath_cast(spell_id: StringName)
signal breath_damage(spell_id: StringName, amount: int)

const GROUP: StringName = &"dragon"
## The breath aims this far when the spell has no auto-aim radius of its own (an aura).
const DEFAULT_REACH: float = 72.0
const FLY_DOWN: StringName = &"fly_down"
const FLY_RIGHT: StringName = &"fly_right"
const FLY_UP: StringName = &"fly_up"
const FLY_LEFT: StringName = &"fly_left"
## The loops of a dragon on its paws, by the flight loop of the same view.
const WALK_LOOPS: Dictionary = {FLY_DOWN: &"walk_down", FLY_RIGHT: &"walk_right", FLY_UP: &"walk_up", FLY_LEFT: &"walk_left"}
const IDLE_LOOPS: Dictionary = {FLY_DOWN: &"idle_down", FLY_RIGHT: &"idle_right", FLY_UP: &"idle_up", FLY_LEFT: &"idle_left"}

var config: DragonConfig = null
var essence: DragonEssence = null
var player: Player = null
## One Spell node per spell breathed so far (each keeps its own cooldown).
var _spells: Dictionary = {}
var _age: float = 0.0
## The switch action was held last frame (a press switches once, on its first frame).
var _switch_held: bool = false
## The flight loop (null without frames: the placeholder is drawn).
var sprite: AnimatedSprite2D = null
## The element breathed last frame (index), for the flash of a change; -1 = none yet.
var _shown_element: int = -1
## The fused spell whose grown look the dragon wears (null = the small dragon), the aura
## behind it, and the seconds left of the flash before the look changes.
var _grown_spell: SpellData = null
var _aura: StripSprite = null
var _swap_left: float = 0.0
## Where it flies; the way it looks, the seconds until it may turn again, and the seconds
## left of looking at the breath's target.
var flight: DragonFlight = null
var _view: Vector2 = Vector2.DOWN
var _view_left: float = 0.0
var _look_left: float = 0.0
## A breath is ready, but the target is out of its sight or reach: it hurries to the hero.
var _hurrying: bool = false


func _init() -> void:
	add_to_group(GROUP)


## Ties the dragon to the hero with this config (fresh bars from config.start_fill).
func setup(hero: Player, dragon_config: DragonConfig) -> void:
	player = hero
	config = dragon_config
	essence = DragonEssence.new(config)
	flight = DragonFlight.new(config.flight, config.grown_flight)
	z_index = hero.draw_order - 1
	if config.frames != null:
		sprite = AnimatedSprite2D.new()
		sprite.name = "Sprite"
		sprite.sprite_frames = config.frames
		sprite.centered = true
		add_child(sprite)
		sprite.play(FLY_DOWN)


func _ready() -> void:
	if player != null:
		if config.walks():
			flight = DragonWalk.new(config.walk, config.grown_walk, get_tree().get_first_node_in_group(Level.GROUP) as Level)
		_snap()


## Puts the dragon next to the hero at once (a new section) and stops lasting breaths.
func snap_to_player() -> void:
	cancel()
	if player != null and is_instance_valid(player):
		_snap()


func _snap() -> void:
	flight.snap_to(player.global_position)
	global_position = flight.position
	_hurrying = false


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
	_update_growth(delta)
	_fly(delta)
	_update_sprite()
	_flash_on_change()
	essence.update(delta)
	if player.health.is_dead() or GameManager.is_run_over:
		_hurrying = false
		return
	_read_switch()
	_breathe()


## One step of the flight, and the way the dragon looks: along its flight, but it turns
## only for a clearly stronger axis and not again at once, so the views do not flicker on
## the arcs.
func _fly(delta: float) -> void:
	flight.growth = move_toward(flight.growth, 1.0 if is_grown() else 0.0, delta / maxf(config.growth_time, delta))
	flight.advance(player.global_position, delta, config.carry_roam_scale if _carries_effect() else 1.0, _hurrying)
	global_position = flight.position
	var lift: Vector2 = Vector2(0.0, -flight.body_lift())
	if sprite != null:
		sprite.position = lift
	if _aura != null:
		_aura.position = lift
	_look_left = maxf(_look_left - delta, 0.0)
	_view_left = maxf(_view_left - delta, 0.0)
	if _look_left > 0.0 or _view_left > 0.0 or flight.velocity.length() < config.turn_speed:
		return
	var wanted: Vector2 = turned_view(_view, flight.velocity, config.turn_ratio)
	if wanted != _view:
		_view = wanted
		_view_left = config.view_time


## The view (one of the four directions) for this velocity, coming from the current view:
## the other axis takes over only when it is ratio times stronger.
static func turned_view(current: Vector2, motion: Vector2, ratio: float) -> Vector2:
	var across: float = absf(motion.x) * (ratio if current.x != 0.0 else 1.0)
	var along: float = absf(motion.y) * (ratio if current.y != 0.0 else 1.0)
	if across >= along:
		return Vector2(signf(motion.x), 0.0) if motion.x != 0.0 else current
	return Vector2(0.0, signf(motion.y))


## True while a breath that moves with the dragon goes on (a ring of wind, a cloud).
func _carries_effect() -> bool:
	for spell: Spell in _spells.values():
		if spell.is_active():
			return true
	return false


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


## The flight loop of the current view, in the look of the breathed element; tinted in
## turn towards the two fusing colours.
func _update_sprite() -> void:
	if sprite == null:
		return
	var grown: SpriteFrames = config.fusion_frames_for(_grown_spell.id) if _grown_spell != null else null
	var wanted: SpriteFrames = grown if grown != null else config.frames_for(essence.breath_index())
	if wanted != null and sprite.sprite_frames != wanted:
		_swap_frames(wanted)
	var animation: StringName = _loop()
	if sprite.animation != animation and sprite.sprite_frames.has_animation(animation):
		sprite.play(animation)
	var tint: Color = Color.WHITE
	if essence.is_fusing() and grown == null:
		var pair: Array[StringName] = essence.fusion_pair()
		var turn: int = int(_age * 6.0) % 2
		tint = Color.WHITE.lerp(config.color_of(config.index_of(pair[turn])), config.fusion_tint)
	sprite.modulate = tint
	# On its paws it steps as fast as it goes.
	var walking: bool = flight.walk_speed() > 0.0 and not flight.is_flying() and flight.is_moving()
	sprite.speed_scale = clampf(flight.velocity.length() / flight.walk_speed(), 0.5, config.max_pace) if walking else 1.0


## The loop of the current view: flying, or for one on its paws walking or standing (the
## flight loop while the art has no other).
func _loop() -> StringName:
	var flying: StringName = animation_for(_view)
	if flight.is_flying():
		return flying
	var grounded: StringName = WALK_LOOPS[flying] if flight.is_moving() else IDLE_LOOPS[flying]
	return grounded if sprite.sprite_frames.has_animation(grounded) else flying


## A fusion begins or ends: a flash over the dragon, and under its second frame the
## dragon grows up (its grown look and aura of the fused spell) or shrinks back.
func _update_growth(delta: float) -> void:
	var wanted: SpellData = essence.fusion_spell()
	if wanted == _grown_spell:
		_swap_left = 0.0
		return
	if _swap_left <= 0.0:
		_swap_left = config.fusion_swap_delay
		var colors: SpellData = wanted if wanted != null else _grown_spell
		StripSprite.spawn(self, _body(), config.fusion_flash_for(colors.id), config.fusion_flash_frames, config.fusion_flash_fps)
	_swap_left -= delta
	if _swap_left > 0.0:
		return
	_grown_spell = wanted
	if _aura != null:
		_aura.queue_free()
		_aura = null
	var strip: Texture2D = config.fusion_aura_for(wanted.id) if wanted != null else null
	if strip == null:
		return
	_aura = StripSprite.new()
	_aura.name = "Aura"
	_aura.texture = strip
	_aura.hframes = maxi(config.fusion_aura_frames, 1)
	_aura.fps = config.fusion_aura_fps
	add_child(_aura)
	# Behind the dragon, over its shadow.
	move_child(_aura, 0)


## True while the dragon wears the grown look of a fusion.
func is_grown() -> bool:
	return _grown_spell != null


## The middle of the picture, where the flashes play.
func _body() -> Vector2:
	return global_position + Vector2(0.0, -flight.body_lift())


## A flash of the new element behind the dragon when it breathes another one (stage 63);
## none for the first element of a run or while two fuse.
func _flash_on_change() -> void:
	var index: int = essence.breath_index()
	if index == _shown_element or essence.is_fusing():
		return
	var first: bool = _shown_element < 0
	_shown_element = index
	if first or index < 0:
		return
	var flash: StripSprite = StripSprite.spawn(self, _body(), config.switch_texture_of(index),
			config.switch_frames, config.switch_fps)
	if flash != null:
		flash.show_behind_parent = true


## Puts on another look and keeps the animation, frame and progress (the element
## looks have the same loops), so the wings do not jump.
func _swap_frames(wanted: SpriteFrames) -> void:
	var animation: StringName = sprite.animation
	var frame: int = sprite.frame
	var progress: float = sprite.frame_progress
	sprite.sprite_frames = wanted
	if not wanted.has_animation(animation):
		return
	sprite.play(animation)
	sprite.set_frame_and_progress(mini(frame, wanted.get_frame_count(animation) - 1), progress)


## The flight loop of a facing: the stronger axis picks one of the four views.
static func animation_for(facing: Vector2) -> StringName:
	if absf(facing.x) >= absf(facing.y):
		return FLY_LEFT if facing.x < 0.0 else FLY_RIGHT
	return FLY_UP if facing.y < 0.0 else FLY_DOWN


## Breathes the current spell at the enemy nearest to the hero, if it is ready. The dragon
## itself has to see the target and have it in reach; if not (it roams over walls), it
## hurries to the hero, who does.
func _breathe() -> void:
	_hurrying = false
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
	if not _can_reach(target, reach):
		_hurrying = true
		return
	var direction: Vector2 = global_position.direction_to(target.global_position)
	if direction.is_zero_approx():
		direction = player.facing
	if spell.try_cast(direction):
		_view = turned_view(_view, direction, 1.0)
		_look_left = config.look_time


## The target is within reach of the dragon with no wall between. The ray goes from the
## target to the dragon: one that starts inside a wall would not notice that wall.
func _can_reach(target: Hurtbox, reach: float) -> bool:
	if global_position.distance_to(target.global_position) > reach:
		return false
	var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
			target.global_position, global_position, player.aim_wall_mask)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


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
	_draw_shadow()
	if sprite != null:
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


## The flight shadow: a flat dark ellipse on the floor under the dragon.
func _draw_shadow() -> void:
	var size: Vector2 = flight.shadow_size()
	if size.x <= 0.0:
		return
	draw_set_transform(Vector2(0.0, flight.shadow_drop()), 0.0, Vector2(1.0, size.y / size.x))
	draw_circle(Vector2.ZERO, size.x * 0.5, config.shadow_color)
	draw_set_transform(Vector2.ZERO)
