class_name MeleeWeapon
extends Weapon
## Melee weapon with a combo, such as the sword. Each step damages every Hurtbox inside
## an arc in front of the wielder: each target at most once per step, never through walls.
## Steps come from MeleeWeaponData.combo; a step with knockback pushes targets away. A
## heavy step (the war hammer, stage 64) winds up first and may stun whom it hits.

## Number of segments used to draw the placeholder arc.
const ARC_SEGMENTS: int = 12

## Physics layers of the hurtboxes this weapon can damage (enemy_hurtbox).
@export_flags_2d_physics var target_mask: int = 16
## Physics layers that block hits (world).
@export_flags_2d_physics var wall_mask: int = 1
## The "breakable" layer (cracked walls, obstacles): hits there do not count for
## accuracy (stage 47).
@export_flags_2d_physics var breakable_mask: int = 32
## Colour of the placeholder swing arc.
@export var arc_color: Color = Color(1.0, 1.0, 1.0, 0.5)

var _stats: MeleeWeaponData = null
var _query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
var _reach_shape: CircleShape2D = CircleShape2D.new()
## Step being performed now, its index, and the index the next press starts.
var _step: MeleeAttackStep = null
var _step_index: int = 0
var _next_step_index: int = 0
var _swing_direction: Vector2 = Vector2.RIGHT
## Seconds left of the current step's wind-up (0 for steps without one).
var _windup_left: float = 0.0
## Seconds left in the current hit window.
var _active_left: float = 0.0
## Seconds until a new step may start: hit window + recovery (+ pause after the last step).
var _busy_left: float = 0.0
## Seconds since the weapon became ready; longer than combo_window resets the combo.
var _idle_time: float = 0.0
var _has_buffered_press: bool = false
var _buffered_direction: Vector2 = Vector2.RIGHT
## Picture of the current swing (MeleeAttackStep.slash), created when first needed.
var _slash: Sprite2D = null
## Hurtboxes already touched by the current step (each is tried once).
var _hit_this_step: Array[Hurtbox] = []
## How many of them accepted the damage; reported for accuracy.
var _hits_landed: int = 0


func setup(weapon_data: WeaponData, weapon_wielder: Node2D, damage_source_id: StringName = &"") -> void:
	super(weapon_data, weapon_wielder, damage_source_id)
	_stats = weapon_data as MeleeWeaponData
	if _stats == null or _stats.combo.is_empty():
		push_error("MeleeWeapon needs MeleeWeaponData with at least one combo step: %s" % weapon_data)
		_stats = null
		return
	# The query asks the physics engine which hurtboxes are inside a circle of radius reach.
	_query.shape = _reach_shape
	_query.collision_mask = target_mask
	_query.collide_with_areas = true
	_query.collide_with_bodies = false


## Stops the swing: no more hits from it and no buffered press; the combo starts over.
## Damage already dealt stays, and the busy time keeps running, so swapping weapons
## back and forth cannot skip it.
func cancel_attack() -> void:
	if _windup_left > 0.0:
		# The blow never fell: a swing with no hits.
		_windup_left = 0.0
		attack_performed.emit(_step_index, 0)
	if _active_left > 0.0:
		_active_left = 0.0
		# Report the interrupted swing with the hits it managed to land.
		attack_performed.emit(_step_index, _hits_landed)
		_update_slash()
		queue_redraw()
	_has_buffered_press = false
	_next_step_index = 0


func get_move_speed_multiplier() -> float:
	return _stats.windup_move_multiplier if _stats != null and _windup_left > 0.0 else 1.0


func is_winding_up() -> bool:
	return _windup_left > 0.0


## How far the wind-up has gone (0..1; 0 when there is none).
func get_windup_progress() -> float:
	if _windup_left <= 0.0:
		return 0.0
	return clampf(1.0 - _windup_left * attack_speed_multiplier / _step.windup, 0.0, 1.0)


## True if the current step is a heavy one with a wind-up.
func has_windup() -> bool:
	return _step != null and _step.windup > 0.0


## True while the current step can hit.
func is_striking() -> bool:
	return _active_left > 0.0


func _on_attack_pressed(direction: Vector2) -> void:
	if _stats == null or direction.is_zero_approx():
		return
	if _busy_left > 0.0:
		# Remember one press, and only near the end, so mashing does not run the combo by itself.
		if _busy_left <= _stats.buffer_window:
			_has_buffered_press = true
			_buffered_direction = direction
		return
	_start_step(direction)


func _physics_process(delta: float) -> void:
	if _windup_left > 0.0:
		_windup_left -= delta
		if _windup_left <= 0.0:
			_open_hit_window()
	if _active_left > 0.0:
		# Checked every frame of the hit window, so targets that walk into the arc are hit too.
		_hit_targets_in_arc()
		_active_left -= delta
		_update_slash()
		if _active_left <= 0.0:
			attack_performed.emit(_step_index, _hits_landed)
			queue_redraw()
	if _busy_left > 0.0:
		_busy_left -= delta
		if _busy_left <= 0.0 and _has_buffered_press:
			_has_buffered_press = false
			_start_step(_buffered_direction)
	else:
		_idle_time += delta


func _draw() -> void:
	if _active_left <= 0.0 or _step == null or _step.slash != null or _step.ground_effect != null:
		return
	# A blow all round (the Mycelium Mother's spore burst) is a disc: the arc polygon
	# would close on its own start and fail to triangulate.
	if _step.arc_degrees >= 360.0:
		draw_circle(Vector2.ZERO, _step.reach, arc_color)
		return
	var half_arc: float = deg_to_rad(_step.arc_degrees) * 0.5
	var start_angle: float = _swing_direction.angle() - half_arc
	var points: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
	for i in ARC_SEGMENTS + 1:
		var angle: float = start_angle + 2.0 * half_arc * i / ARC_SEGMENTS
		points.append(Vector2.from_angle(angle) * _step.reach)
	draw_colored_polygon(points, arc_color)


func _start_step(direction: Vector2) -> void:
	if _idle_time > _stats.combo_window:
		_next_step_index = 0
	_step_index = _next_step_index
	_step = _stats.combo[_step_index]
	var is_last_step: bool = _step_index == _stats.combo.size() - 1
	_next_step_index = 0 if is_last_step else _step_index + 1
	_swing_direction = direction.normalized()
	_windup_left = _step.windup / attack_speed_multiplier
	_busy_left = (_step.windup + _step.duration + _step.recovery) / attack_speed_multiplier
	if is_last_step:
		_busy_left += _stats.combo_end_cooldown / attack_speed_multiplier
	_idle_time = 0.0
	_reach_shape.radius = _step.reach
	_hit_this_step.clear()
	_hits_landed = 0
	if _windup_left <= 0.0:
		_open_hit_window()


## The blow falls: from now on the step hits (at once, or after its wind-up).
func _open_hit_window() -> void:
	_windup_left = 0.0
	_active_left = _step.duration / attack_speed_multiplier
	var is_last_step: bool = _step_index == _stats.combo.size() - 1
	var sound: StringName = _stats.finisher_sound if is_last_step and _stats.finisher_sound != &"" else _stats.attack_sound
	Sound.play_at(sound, global_position)
	if _step.ground_effect != null:
		var burst: StripSprite = StripSprite.spawn_on_floor(wielder.get_parent(), global_position, _step.ground_effect,
				_step.ground_effect_frames, _step.ground_effect_fps)
		if burst != null:
			burst.scale = Vector2.ONE * (_step.reach / maxf(_step.ground_effect_reach, 1.0))
	_update_slash()
	queue_redraw()


## Shows the frame of the swing picture for how far the hit window has gone.
func _update_slash() -> void:
	var showing: bool = _active_left > 0.0 and _step != null and _step.slash != null
	if not showing:
		if _slash != null:
			_slash.visible = false
		return
	if _slash == null:
		_slash = Sprite2D.new()
		_slash.name = "Slash"
		add_child(_slash)
	if _slash.texture != _step.slash:
		_slash.texture = _step.slash
		_slash.hframes = maxi(_step.slash_frames, 1)
	var total: float = _step.duration / attack_speed_multiplier
	var progress: float = clampf(1.0 - _active_left / maxf(total, 0.001), 0.0, 0.999)
	_slash.frame = int(progress * _slash.hframes)
	_slash.rotation = _swing_direction.angle()
	_slash.scale = Vector2.ONE * (_step.reach / maxf(_step.slash_reach, 1.0))
	_slash.flip_v = _step.slash_flip
	# The pivot of the picture sits on the wielder; rotation and scale turn around it.
	var frame_size: Vector2 = Vector2(_slash.texture.get_width() / float(_slash.hframes), _slash.texture.get_height())
	_slash.offset = Vector2.ZERO if _step.slash_centered else frame_size * 0.5 - _step.slash_pivot
	_slash.visible = true


func _hit_targets_in_arc() -> void:
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	_query.transform = Transform2D(0.0, global_position)
	for result: Dictionary in space.intersect_shape(_query):
		var hurtbox: Hurtbox = result["collider"] as Hurtbox
		if hurtbox == null or hurtbox in _hit_this_step:
			continue
		if not _is_in_arc(hurtbox.global_position):
			continue
		if not _has_line_of_sight(space, hurtbox):
			continue
		_hit_this_step.append(hurtbox)
		var push_direction: Vector2 = (hurtbox.global_position - global_position).normalized()
		if push_direction.is_zero_approx():
			push_direction = _swing_direction
		var info: DamageInfo = make_hit(_step.damage, push_direction * _step.knockback)
		info.direction = push_direction
		# Only enemies count for accuracy: walls and obstacles are not targets.
		if hurtbox.receive_hit(info) and hurtbox.collision_layer & breakable_mask == 0:
			_hits_landed += 1
			if _step.stun > 0.0:
				var enemy: Enemy = hurtbox.get_parent() as Enemy
				if enemy != null and not enemy.health.is_dead():
					enemy.stun(_step.stun, push_direction * _step.knockback)


func _is_in_arc(target_position: Vector2) -> bool:
	var to_target: Vector2 = target_position - global_position
	# A blow all round hits everyone: straight behind, angle_to() rounds to just over PI.
	if to_target.is_zero_approx() or _step.arc_degrees >= 360.0:
		return true
	return absf(_swing_direction.angle_to(to_target)) <= deg_to_rad(_step.arc_degrees) * 0.5


## True if no wall lies on the straight line from the wielder to the target (for a
## target inside an obstacle: no wall before the obstacle itself).
func _has_line_of_sight(space: PhysicsDirectSpaceState2D, hurtbox: Hurtbox) -> bool:
	var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
			global_position, hurtbox.global_position, wall_mask)
	var hit: Dictionary = space.intersect_ray(ray)
	if hit.is_empty():
		return true
	return hurtbox.solid_rect.has_area() and hurtbox.solid_rect.grow(1.0).has_point(hit["position"])
