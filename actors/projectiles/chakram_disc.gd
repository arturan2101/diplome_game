class_name ChakramDisc
extends Node2D
## The disc of a chakram in flight (stage 64): out along a line to its range or the first
## wall, then back to the wielder over everything in the way. Every enemy it touches is
## cut once on the way out and once on the way back, never through a wall. Each cut is a
## hit of the weapon (Weapon.make_hit), so rarity, level and critical hits count.

## Back in the hand; hits = the cuts that did damage on this throw.
signal returned(hits: int)

@export_flags_2d_physics var target_mask: int = 16
@export_flags_2d_physics var wall_mask: int = 1

var _weapon: ChakramWeapon = null
var _stats: ChakramWeaponData = null
var _direction: Vector2 = Vector2.RIGHT
var _left: float = 0.0
var _coming_back: bool = false
var _hits: int = 0
## Hurtboxes cut on this leg of the flight.
var _cut: Array[Hurtbox] = []


func setup(weapon: ChakramWeapon, stats: ChakramWeaponData, direction: Vector2) -> void:
	_weapon = weapon
	_stats = stats
	_direction = direction.normalized()
	_left = stats.throw_range
	# Cleared between sections together with arrows; the weapon then has it in hand again.
	add_to_group(Arrow.GROUP)
	if stats.disc_texture != null:
		var picture: StripSprite = StripSprite.new()
		picture.texture = stats.disc_texture
		picture.hframes = maxi(stats.disc_frames, 1)
		picture.fps = stats.disc_fps
		add_child(picture)


func is_coming_back() -> bool:
	return _coming_back


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_weapon):
		queue_free()
		return
	if _coming_back:
		_fly_back(delta)
	else:
		_fly_out(delta)
	_cut_targets()


func _fly_out(delta: float) -> void:
	var travel: float = minf(_stats.throw_speed * delta, _left)
	var to: Vector2 = global_position + _direction * travel
	var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, to, wall_mask)
	var wall: Dictionary = get_world_2d().direct_space_state.intersect_ray(ray)
	if not wall.is_empty():
		_turn_back()
		return
	global_position = to
	_left -= travel
	if _left <= 0.0:
		_turn_back()


func _turn_back() -> void:
	_coming_back = true
	_cut.clear()


func _fly_back(delta: float) -> void:
	var hand: Vector2 = _weapon.global_position
	var travel: float = _stats.return_speed * delta
	if global_position.distance_to(hand) <= _stats.catch_radius + travel:
		returned.emit(_hits)
		queue_free()
		set_physics_process(false)
		return
	global_position = global_position.move_toward(hand, travel)


func _cut_targets() -> void:
	for hurtbox: Hurtbox in AreaDamage.targets(get_world_2d().direct_space_state, global_position, _stats.cut_radius,
			target_mask, wall_mask):
		if hurtbox in _cut or hurtbox.lets_projectiles_through:
			continue
		_cut.append(hurtbox)
		var info: DamageInfo = _weapon.make_hit(_stats.damage)
		info.direction = global_position.direction_to(_weapon.global_position) if _coming_back else _direction
		if hurtbox.receive_hit(info):
			_hits += 1
