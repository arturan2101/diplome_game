class_name Player
extends CharacterBody2D
## Player character: top-down movement, two weapon slots, one basic skill and attacks
## with the active weapon. Reads only Input Map actions, so keyboard, touch controls
## and the bot drive it the same way.

## Emitted when the player swaps to another weapon or gets a new one.
## For the HUD and telemetry (weapon usage).
signal weapon_changed(slot: int, data: WeaponData)
## Emitted when the thing the interact button would use changes (null = nothing near).
signal interaction_changed(target: Interactable)

## How many weapons the player can carry.
const WEAPON_SLOT_COUNT: int = 2
## Group the player is in; enemies find their target through it.
const GROUP: StringName = &"player"

## Maximum speed in pixels per second.
@export var move_speed: float = 90.0
## How quickly the player reaches full speed, in pixels per second squared.
@export var acceleration: float = 900.0
## How quickly the player stops when there is no input, in pixels per second squared.
@export var deceleration: float = 1200.0
## Weapons the player starts with, at most WEAPON_SLOT_COUNT. Chosen before the run.
@export var starting_weapons: Array[WeaponData] = []
## Basic skill for this run (dash or block). Chosen before the run.
@export var starting_skill: SkillData
## Health of the player. Its death is reported to GameManager.
@export var health: Health
## Area where enemy attacks hit the player. The shield guards it.
@export var hurtbox: Hurtbox
## Optional: makes the player react to spikes and pits.
@export var hazards: HazardReceiver
## Optional: camera that follows the player and stops at the edges of the Level.
@export var camera: Camera2D
## Physics layers of the hurtboxes auto-aim looks for (enemy_hurtbox).
@export_flags_2d_physics var aim_target_mask: int = 16
## Physics layers that hide a target from auto-aim (world).
@export_flags_2d_physics var aim_wall_mask: int = 1
## Things closer than this can be used with the interact button, in pixels.
@export var interact_radius: float = 20.0
## One step of Interactable.interact_priority counts as this many pixels nearer.
@export var interact_priority_step: float = 6.0

@export_group("Sounds (stage 46)")
## Ids of Sound: hurt, death, a weapon growing a level, a footstep every step_distance
## pixels walked.
@export var hurt_sound: StringName = &"player_hurt"
@export var death_sound: StringName = &"player_death"
@export var level_up_sound: StringName = &"weapon_level_up"
@export var step_sound: StringName = &"footstep_stone"
@export var step_distance: float = 22.0
@export_group("")
## Centre of an enemy's grip shown round the legs while slowed (show_slow_mark()): the
## 16x8 strip sits on the feet row of the 24x24 frame.
@export var slow_mark_offset: Vector2 = Vector2(0.0, 3.0)
## The skins of the camp's mirror (stage 56): the one worn (Progress.skin_id) dresses
## the hero when it comes into the game.
@export var skin_catalog: SkinCatalog = preload("res://progression/skins.tres")
## The hero's z_index (stage 57, the author's rule: no element effect covers the hero).
## The effects are drawn at z 1-2 (the near thorns over the enemies, blasts, falling
## rocks), so the hero stands over all of them; the enemies stay at 0, under them.
@export var draw_order: int = 3

## Bonuses of the camp's permanent skills (set by the game at the start of a run; all
## neutral by default): weapon damage, what health packs heal, the basic skill's
## cooldown, and the radius in which coins fly to the player.
var damage_bonus: float = 1.0
var heal_multiplier: float = 1.0
var skill_cooldown_multiplier: float = 1.0
var coin_magnet_radius: float = 0.0
## The elements' damage times this (after stage 49, set by the game every section: the
## base power times the enemies' health growth at this depth). 1 = the data's numbers.
var spell_power: float = 1.0
## Critical hits of the player's weapons (ExperimentConfig.arsenal, set by the game
## before the weapons are made). On: each weapon crits with its data's chance; off: never.
var critical_hits: bool = false

## Last non-zero movement direction (unit vector).
var facing: Vector2 = Vector2.RIGHT
## Weapon in the player's hands, null when unarmed.
var weapon: Weapon = null
## Basic skill, null if none was chosen.
var skill: Skill = null
## True while a skill carries the player over the ground (dash): hazards are ignored.
var is_airborne: bool = false
## What the interact button would use now, or null.
var interaction_target: Interactable = null
## The two spell slots (created in _ready; spells come from shrines and scrolls).
var spell_book: SpellBook = null
## Instance id of interaction_target, 0 = none. A freed object compares equal to null,
## so only the id notices that the target was taken or used up and is gone.
var _interaction_target_id: int = 0

## Weapon nodes by slot. Only the active one is visible and gets input;
## the other one's cooldown keeps running.
var _weapons: Array[Weapon] = []
var _active_slot: int = 0
var _aim_query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
var _aim_shape: CircleShape2D = CircleShape2D.new()
## Seconds left in which the next hit is a sure critical hit (after a parry).
var _sure_crit_left: float = 0.0
## Slowed by an enemy's grip (the drowned, stage 42): seconds left and the multiplier.
var _slow_left: float = 0.0
var _step_left: float = 0.0
var _slow_multiplier: float = 1.0
## Stage 55: something pulls the player along (a whirlpool, the Abyss Siren's song): this
## velocity is added to the walk while _drift_left lasts. A dash breaks free of it.
var _drift: Vector2 = Vector2.ZERO
var _drift_left: float = 0.0
## The grip round the legs (the drowned's seaweed, the mummy's bandages), made when first
## shown and hidden when the slow ends.
var _slow_mark: StripSprite = null
## The hero's own animations, kept when a skin dresses the sprite in others.
var _own_frames: SpriteFrames = null
## The attack and skill buttons were pressed and their release not passed on yet. A button
## let go while the game is paused (the shop, the pause menu, a boss's reward) sends no
## "just released" the player could see, so the release is noticed as "no longer held"
## (stage 62: the crossbow went on shooting by itself after a pause).
var _attack_down: bool = false
var _skill_down: bool = false


func _ready() -> void:
	# Top-down game: no floor or gravity, every collision is treated as a wall.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group(GROUP)
	z_index = draw_order
	_aim_query.shape = _aim_shape
	_aim_query.collision_mask = aim_target_mask
	_aim_query.collide_with_areas = true
	_aim_query.collide_with_bodies = false
	if health != null:
		health.died.connect(_on_died)
		health.damaged.connect(_on_hurt_sound)
	else:
		push_warning("Player has no Health assigned")
	if hurtbox != null:
		hurtbox.hit_blocked.connect(_on_hit_blocked_sound)
	if hazards != null:
		hazards.fall_started.connect(_on_fall_started)
		hazards.fall_ended.connect(_on_fall_ended)
	for weapon_data: WeaponData in starting_weapons:
		add_weapon(weapon_data)
	if starting_skill != null:
		set_skill(starting_skill)
	spell_book = SpellBook.new()
	spell_book.name = "SpellBook"
	spell_book.setup(self)
	# Effects around the player (the ring of the whirlwind) lie on the ground, under the player.
	spell_book.show_behind_parent = true
	add_child(spell_book)
	update_camera_limits()
	# Stage 56: the skin worn since the camp's mirror (only the look).
	if Progress.skin_id != &"" and skin_catalog != null:
		apply_skin(skin_catalog.get_by_id(Progress.skin_id))


func _physics_process(delta: float) -> void:
	_sure_crit_left = maxf(_sure_crit_left - delta, 0.0)
	_slow_left = maxf(_slow_left - delta, 0.0)
	_drift_left = maxf(_drift_left - delta, 0.0)
	if _slow_mark != null and _slow_mark.visible and not is_slowed():
		_slow_mark.visible = false
	_move(delta)
	_handle_skill_input()
	if Input.is_action_just_pressed("swap_weapon"):
		swap_weapon()
	_update_interaction()
	if Input.is_action_just_pressed("interact") and is_instance_valid(interaction_target):
		interaction_target.interact(self)
	_handle_attack_input()
	_handle_spell_input()


## Takes a weapon from the floor. With a free slot it goes there and nothing is
## returned. With both slots full it replaces the weapon in hand, which is returned
## so it can be left on the floor.
func pick_up_weapon(weapon_data: WeaponData) -> WeaponData:
	if _weapons.size() < WEAPON_SLOT_COUNT:
		add_weapon(weapon_data)
		return null
	var dropped: WeaponData = weapon.data
	var old_weapon: Weapon = weapon
	old_weapon.set_active(false)
	old_weapon.queue_free()
	var new_weapon: Weapon = _create_weapon(weapon_data)
	if new_weapon == null:
		return null
	_weapons[_active_slot] = new_weapon
	_activate_slot(_active_slot)
	weapon_changed.emit(_active_slot, weapon.data)
	return dropped


## Puts a weapon into the first free slot. Returns false if both slots are taken.
## The first weapon becomes the active one.
func add_weapon(weapon_data: WeaponData) -> bool:
	if _weapons.size() >= WEAPON_SLOT_COUNT:
		return false
	var new_weapon: Weapon = _create_weapon(weapon_data)
	if new_weapon == null:
		return false
	_weapons.append(new_weapon)
	if _weapons.size() == 1:
		_activate_slot(0)
	else:
		new_weapon.set_active(false)
	weapon_changed.emit(_active_slot, weapon.data)
	return true


## True if the player already carries a weapon with this id.
func has_weapon(weapon_id: StringName) -> bool:
	for carried: Weapon in _weapons:
		if carried.data.id == weapon_id:
			return true
	return false


## Data of the weapon in each slot, in slot order. For the HUD.
func get_weapon_slots() -> Array[WeaponData]:
	var slots: Array[WeaponData] = []
	for carried: Weapon in _weapons:
		slots.append(carried.data)
	return slots


func get_active_slot() -> int:
	return _active_slot


func _create_weapon(weapon_data: WeaponData) -> Weapon:
	if weapon_data == null or weapon_data.weapon_scene == null:
		push_error("Weapon %s has no weapon_scene" % weapon_data)
		return null
	var new_weapon: Weapon = weapon_data.weapon_scene.instantiate() as Weapon
	new_weapon.setup(weapon_data, self)
	new_weapon.damage_multiplier *= damage_bonus
	if critical_hits:
		new_weapon.crit_chance = weapon_data.get_crit_chance()
	add_child(new_weapon)
	return new_weapon


## Finds the nearest thing to interact with and reports when it changes.
func _update_interaction() -> void:
	var nearest: Interactable = null
	var nearest_score: float = INF
	for node: Node in get_tree().get_nodes_in_group(Interactable.GROUP):
		var thing: Interactable = node as Interactable
		if thing == null or thing.is_queued_for_deletion() or not thing.can_interact(self):
			continue
		var distance: float = global_position.distance_to(thing.global_position)
		if distance > interact_radius:
			continue
		# The nearest, each priority step counting as interact_priority_step pixels
		# nearer: the merchant wins over a weapon at his feet, but stepping onto a
		# spell lying next to him picks the spell up.
		var score: float = distance - thing.interact_priority * interact_priority_step
		if score <= nearest_score:
			nearest = thing
			nearest_score = score
	var nearest_id: int = nearest.get_instance_id() if nearest != null else 0
	if nearest_id != _interaction_target_id:
		_interaction_target_id = nearest_id
		interaction_target = nearest
		interaction_changed.emit(nearest)


## Walks at multiplier of its speed for this many seconds (the drowned's grip). The
## stronger slow wins while both last.
func slow(multiplier: float, seconds: float) -> void:
	if seconds <= 0.0:
		return
	if _slow_left <= 0.0 or multiplier < _slow_multiplier:
		_slow_multiplier = clampf(multiplier, 0.0, 1.0)
	_slow_left = maxf(_slow_left, seconds)


## Pulls the player with this velocity for a moment (stage 55); a stronger pull wins.
func drift(pull: Vector2, seconds: float) -> void:
	if _drift_left <= 0.0 or pull.length() >= _drift.length():
		_drift = pull
	_drift_left = maxf(_drift_left, seconds)


## The pull on the player now (zero when nothing pulls).
func get_drift() -> Vector2:
	return _drift if _drift_left > 0.0 else Vector2.ZERO


func is_slowed() -> bool:
	return _slow_left > 0.0


## Shows a grip round the legs (a looping strip) until the current slow ends.
func show_slow_mark(strip: Texture2D, frames: int, fps: float) -> void:
	if strip == null or not is_slowed():
		return
	if _slow_mark == null:
		_slow_mark = StripSprite.new()
		_slow_mark.name = "SlowMark"
		_slow_mark.position = slow_mark_offset
		add_child(_slow_mark)
	if _slow_mark.texture != strip:
		_slow_mark.texture = strip
		_slow_mark.hframes = maxi(frames, 1)
		_slow_mark.fps = fps
		_slow_mark.play_range(0, -1, true)
	_slow_mark.visible = true


## A new weapon damage bonus (stage 55: a boss's reward on top of the camp's skill):
## both weapons hit with it at once.
func set_damage_bonus(value: float) -> void:
	damage_bonus = value
	for slot_weapon: Weapon in _weapons:
		slot_weapon.damage_multiplier = slot_weapon.data.get_damage_multiplier() * damage_bonus
	if weapon != null:
		weapon_changed.emit(_active_slot, weapon.data)


## The weapon in hand gains a level (a whetstone, stage 42). False at its top level.
func raise_active_weapon_level() -> bool:
	if weapon == null or weapon.data.is_max_level():
		return false
	weapon.data = weapon.data.with_level(weapon.data.level + 1)
	weapon.damage_multiplier = weapon.data.get_damage_multiplier() * damage_bonus
	Sound.play(level_up_sound)
	weapon_changed.emit(_active_slot, weapon.data)
	return true


## The next hit within this many seconds is a sure critical hit (a successful parry).
func grant_sure_crit(seconds: float) -> void:
	_sure_crit_left = maxf(_sure_crit_left, seconds)


## True once if a sure critical hit is waiting; the weapon calls it for every hit.
func consume_sure_crit() -> bool:
	if _sure_crit_left <= 0.0:
		return false
	_sure_crit_left = 0.0
	return true


## Switches to the next weapon slot. With fewer than two weapons it does nothing.
func swap_weapon() -> void:
	if _weapons.size() < 2:
		return
	_activate_slot((_active_slot + 1) % _weapons.size())
	weapon_changed.emit(_active_slot, weapon.data)


## Drops every weapon and takes only this one (the camp's weapon rack, stage 56).
func replace_weapons(weapon_data: WeaponData) -> void:
	for carried: Weapon in _weapons:
		carried.set_active(false)
		carried.queue_free()
	_weapons.clear()
	_active_slot = 0
	weapon = null
	add_weapon(weapon_data)


## Dresses the hero in a skin (stage 56; null = the hero's own look). Only the look.
func apply_skin(skin: SkinData) -> void:
	var sprite: AnimatedSprite2D = get_node_or_null(^"Sprite") as AnimatedSprite2D
	if sprite == null:
		return
	if _own_frames == null:
		_own_frames = sprite.sprite_frames
	SkinCatalog.apply(skin, sprite, _own_frames)


## Replaces the basic skill with one built from skill_data.
func set_skill(skill_data: SkillData) -> void:
	if skill != null:
		skill.queue_free()
		skill = null
	if skill_data == null or skill_data.skill_scene == null:
		push_error("Skill %s has no skill_scene" % skill_data)
		return
	skill = skill_data.skill_scene.instantiate() as Skill
	skill.setup(skill_data, self)
	skill.cooldown_multiplier = skill_cooldown_multiplier
	add_child(skill)


## Direction to the nearest visible enemy within radius, or where the player faces.
## Spells aim with their own radius; radius 0 means "where the player faces".
func aim_direction(radius: float) -> Vector2:
	var target: Hurtbox = _find_aim_target(radius)
	if target == null:
		return facing
	return global_position.direction_to(target.global_position)


## The nearest visible enemy hurtbox within radius, or null. Spells that land on a
## spot (a lava pool, vines) aim at it.
func aim_target(radius: float) -> Hurtbox:
	return _find_aim_target(radius) if radius > 0.0 else null


## Where attacks, shots and the shield point: at the nearest visible enemy within the
## weapon's auto-aim radius, otherwise where the player last moved.
func get_look_direction() -> Vector2:
	var target: Hurtbox = _find_aim_target()
	if target == null:
		return facing
	return global_position.direction_to(target.global_position)


## Moves the player to a new place at once (start of a section).
func teleport(new_position: Vector2) -> void:
	global_position = new_position
	velocity = Vector2.ZERO
	if hazards != null:
		hazards.reset()
	update_camera_limits()
	if camera != null:
		camera.reset_smoothing()


## Switches player control off (section change) and back on.
func set_controls_enabled(enabled: bool) -> void:
	if not enabled:
		_stop_acting()
	elif not health.is_dead() and not (hazards != null and hazards.is_falling()):
		set_physics_process(true)


## Keeps the camera inside the Level the player stands on, if there is one.
func update_camera_limits() -> void:
	if camera == null or not is_inside_tree():
		return
	var level: Level = get_tree().get_first_node_in_group(Level.GROUP) as Level
	if level == null or level.grid == null:
		return
	var bounds: Rect2 = level.get_bounds()
	camera.limit_left = int(bounds.position.x)
	camera.limit_top = int(bounds.position.y)
	camera.limit_right = int(bounds.end.x)
	camera.limit_bottom = int(bounds.end.y)


## Called by skills that lift the player off the ground (dash).
func set_airborne(value: bool) -> void:
	is_airborne = value
	if hazards != null:
		hazards.suspended = value


func _move(delta: float) -> void:
	if skill != null:
		var forced_velocity: Vector2 = skill.get_forced_velocity()
		if not forced_velocity.is_zero_approx():
			# The skill moves the player (dash): input is ignored for its duration.
			velocity = forced_velocity
			facing = forced_velocity.normalized()
			move_and_slide()
			return
	# Length is at most 1, and below 1 when a joystick is only partly tilted.
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	# Weapon and skill can slow the player down (drawn bow, raised shield).
	var speed: float = move_speed
	if weapon != null:
		speed *= weapon.get_move_speed_multiplier()
	if skill != null:
		speed *= skill.get_move_speed_multiplier()
	if is_slowed():
		speed *= _slow_multiplier
	if input_dir != Vector2.ZERO:
		facing = input_dir.normalized()
		velocity = velocity.move_toward(input_dir * speed, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, deceleration * delta)
	var pull: Vector2 = get_drift()
	velocity += pull
	move_and_slide()
	velocity -= pull
	_step_sounds(delta)


## A soft footstep every step_distance pixels while walking.
func _step_sounds(delta: float) -> void:
	_step_left -= get_real_velocity().length() * delta
	if _step_left <= 0.0:
		_step_left = step_distance
		if get_real_velocity().length() > 1.0:
			Sound.play(step_sound)


func _handle_skill_input() -> void:
	if skill == null:
		return
	if Input.is_action_just_pressed("skill"):
		# Dash goes where the player is heading; without input, where they last moved.
		var heading: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		skill.press(heading if not heading.is_zero_approx() else facing)
		if skill.blocks_attacks() and weapon != null:
			weapon.cancel_attack()
		_skill_down = true
	if _skill_down and not Input.is_action_pressed("skill"):
		_skill_down = false
		skill.release()


func _handle_attack_input() -> void:
	if weapon == null or (skill != null and skill.blocks_attacks()):
		return
	if Input.is_action_just_pressed("attack"):
		weapon.try_attack(get_look_direction())
		_attack_down = true
	if _attack_down and not Input.is_action_pressed("attack"):
		_attack_down = false
		weapon.release_attack(get_look_direction())


## Spells follow the same rule as attacks: not while the shield is up.
func _handle_spell_input() -> void:
	if spell_book == null or (skill != null and skill.blocks_attacks()):
		return
	for slot in spell_book.slot_count:
		if Input.is_action_just_pressed(SpellBook.SLOT_ACTIONS[slot]):
			spell_book.cast(slot)


## Nearest enemy hurtbox within radius (by default the active weapon's auto-aim
## radius) that is not behind a wall, or null.
func _find_aim_target(radius: float = -1.0) -> Hurtbox:
	if radius < 0.0:
		radius = weapon.data.auto_aim_radius if weapon != null else 0.0
	if radius <= 0.0 or not is_inside_tree():
		return null
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	_aim_shape.radius = radius
	_aim_query.transform = Transform2D(0.0, global_position)
	var nearest: Hurtbox = null
	var nearest_distance: float = INF
	for result: Dictionary in space.intersect_shape(_aim_query):
		var candidate: Hurtbox = result["collider"] as Hurtbox
		# Not a target if it cannot be hurt now: dead, or a boss still asleep.
		if candidate == null or (candidate.health != null and (candidate.health.is_dead() or candidate.health.is_invulnerable())):
			continue
		var distance: float = global_position.distance_to(candidate.global_position)
		if distance >= nearest_distance:
			continue
		var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
				global_position, candidate.global_position, aim_wall_mask)
		if not space.intersect_ray(ray).is_empty():
			continue
		nearest = candidate
		nearest_distance = distance
	return nearest


## The player only reports its death; GameManager decides what happens next.
func _on_hurt_sound(info: DamageInfo) -> void:
	if not health.is_dead() and info.amount > 0:
		Sound.play(hurt_sound)


## The shield or the parry turned a hit aside.
func _on_hit_blocked_sound(_info: DamageInfo) -> void:
	if skill != null and skill.data != null:
		Sound.play(skill.data.block_sound)


func _on_died(info: DamageInfo) -> void:
	Sound.play(death_sound)
	_stop_acting()
	GameManager.report_player_death(info)


func _on_fall_started() -> void:
	_stop_acting()


func _on_fall_ended() -> void:
	if not health.is_dead():
		set_physics_process(true)


## Freezes the player: no movement, attacks or skill (death, falling into a pit).
func _stop_acting() -> void:
	if _interaction_target_id != 0:
		_interaction_target_id = 0
		interaction_target = null
		interaction_changed.emit(null)
	set_physics_process(false)
	velocity = Vector2.ZERO
	if weapon != null:
		weapon.cancel_attack()
	if skill != null:
		skill.cancel()
	if spell_book != null:
		spell_book.cancel_all()


func _activate_slot(slot: int) -> void:
	for i in _weapons.size():
		_weapons[i].set_active(i == slot)
	_active_slot = slot
	weapon = _weapons[slot]
