class_name SporePuff
extends Node2D
## The fungal puffball (stage 48, numbers in SporeTrapData): breathes on the floor;
## when the player comes within trigger_radius it bursts, and on the release frame of
## the burst a spore cloud (SpellZone) appears on it. Then it lies flat for regrow_time
## and breathes again. Walkable, no collision: only the cloud hurts.
## pick_cells() chooses where the puffballs of a section go (FloorTrapCells).

enum State { BREATHING, BURSTING, SPENT }

## Every puffball of the level (stage 52: the bot looks them up to walk round them).
const GROUP: StringName = &"spore_puffs"

var data: SporeTrapData = null
var state: State = State.BREATHING
var _sprite: AnimatedSprite2D = null
var _released: bool = false
var _regrow_left: float = 0.0


## A new puffball at a world position, added to parent.
static func spawn(parent: Node, at: Vector2, trap: SporeTrapData) -> SporePuff:
	var puff: SporePuff = SporePuff.new()
	puff.data = trap
	parent.add_child(puff)
	puff.global_position = at
	return puff


## Cells for the puffballs of a section (see FloorTrapCells).
static func pick_cells(layout: SectionLayout, trap: SporeTrapData, rng: RandomNumberGenerator) -> Array[Vector2i]:
	return FloorTrapCells.pick(layout, trap.per_section, trap.min_spacing, trap.clearance, rng)


func _ready() -> void:
	add_to_group(GROUP)
	if data.frames != null and data.frames.has_animation(data.breathe_animation):
		_sprite = AnimatedSprite2D.new()
		_sprite.sprite_frames = data.frames
		_sprite.frame_changed.connect(_on_frame_changed)
		_sprite.animation_finished.connect(_on_burst_finished)
		add_child(_sprite)
		_breathe()


func _physics_process(delta: float) -> void:
	match state:
		State.BREATHING:
			var player: Node2D = get_tree().get_first_node_in_group(Player.GROUP) as Node2D
			if player != null and player.global_position.distance_to(global_position) <= data.trigger_radius:
				burst()
		State.SPENT:
			_regrow_left -= delta
			if _regrow_left <= 0.0:
				_breathe()


## Bursts now (the player came close): the cloud comes out on the release frame.
func burst() -> void:
	if state != State.BREATHING:
		return
	state = State.BURSTING
	_released = false
	if _sprite == null or not data.frames.has_animation(data.burst_animation):
		_release()
		_on_burst_finished()
		return
	_sprite.play(data.burst_animation)


func _on_frame_changed() -> void:
	if state == State.BURSTING and _sprite.animation == data.burst_animation and _sprite.frame >= data.release_frame:
		_release()


func _release() -> void:
	if _released:
		return
	_released = true
	Sound.play_at(data.burst_sound, global_position)
	if data.cloud != null:
		SpellZone.spawn(get_parent(), global_position, data.cloud, 1, self, data.id, data.target_mask, data.wall_mask)


func _on_burst_finished() -> void:
	if state != State.BURSTING:
		return
	_release()
	state = State.SPENT
	_regrow_left = data.regrow_time


func _breathe() -> void:
	state = State.BREATHING
	if _sprite != null:
		_sprite.play(data.breathe_animation)
		# Puffballs side by side do not breathe in step.
		_sprite.frame = absi(hash(global_position)) % maxi(data.frames.get_frame_count(data.breathe_animation), 1)
