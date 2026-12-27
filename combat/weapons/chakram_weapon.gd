class_name ChakramWeapon
extends Weapon
## Chakram (stage 64): throws one spinning disc that comes back (ChakramDisc). While the
## button is held it throws again as soon as the disc is caught, aimed where the wielder
## looks then. The disc comes back also when the weapon was put away meanwhile.

## The disc left the hand (the hero's throw animation).
signal thrown

var _stats: ChakramWeaponData = null
var _is_holding: bool = false
var _aim: Vector2 = Vector2.RIGHT
var _disc: ChakramDisc = null
var _wait_left: float = 0.0


func setup(weapon_data: WeaponData, weapon_wielder: Node2D, damage_source_id: StringName = &"") -> void:
	super(weapon_data, weapon_wielder, damage_source_id)
	_stats = weapon_data as ChakramWeaponData
	if _stats == null:
		push_error("ChakramWeapon needs ChakramWeaponData: %s" % weapon_data)


func is_ranged() -> bool:
	return true


## Stops throwing on its own; a disc in flight comes back as usual.
func cancel_attack() -> void:
	_is_holding = false


## True while the disc is in the hand and may be thrown. A disc cleared with its section
## is in the hand again.
func has_disc() -> bool:
	return _wait_left <= 0.0 and (not is_instance_valid(_disc) or _disc.is_queued_for_deletion())


func _on_attack_pressed(direction: Vector2) -> void:
	if _stats == null:
		return
	_is_holding = true
	if not direction.is_zero_approx():
		_aim = direction
	if has_disc():
		_throw()


func _on_attack_released(_direction: Vector2) -> void:
	_is_holding = false


func _physics_process(delta: float) -> void:
	_wait_left = maxf(_wait_left - delta, 0.0)
	if _is_holding and is_active and _stats != null and has_disc():
		var player: Player = wielder as Player
		if player != null:
			_aim = player.get_look_direction()
		_throw()


func _throw() -> void:
	Sound.play_at(_stats.attack_sound, global_position)
	_disc = ChakramDisc.new()
	_disc.setup(self, _stats, _aim)
	_disc.returned.connect(_on_disc_returned)
	var scene: Node = get_tree().current_scene
	(scene if scene != null else get_tree().root).add_child(_disc)
	_disc.global_position = global_position
	thrown.emit()


func _on_disc_returned(hits: int) -> void:
	_disc = null
	_wait_left = _stats.catch_time / attack_speed_multiplier
	Sound.play_at(_stats.catch_sound, global_position)
	attack_performed.emit(0, hits)
