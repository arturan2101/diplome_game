class_name FallingStone
extends Node2D
## A loose stone in the ceiling of the ruins (stage 54, numbers in FallingStoneData):
## nothing shows until the player comes within trigger_radius; then the fall starts on
## this spot (a SpellZone: dust and a growing shadow for impact_delay, then the hit)
## and leaves rubble. Once only. The hit has no source node, so a shield does not stop
## it (like the spikes and pits); a dash's invulnerability does. The bots read the
## falling zone like a boss's falling rock (BotFloorDangers).

var data: FallingStoneData
## True once it has fallen (or is falling).
var is_spent: bool = false


## A new hidden stone over a world position, added to parent.
static func spawn(parent: Node, at: Vector2, stone: FallingStoneData) -> FallingStone:
	var trap: FallingStone = FallingStone.new()
	trap.data = stone
	parent.add_child(trap)
	trap.global_position = at
	return trap


## Cells for the stones of a section (see FloorTrapCells).
static func pick_cells(layout: SectionLayout, stone: FallingStoneData, rng: RandomNumberGenerator) -> Array[Vector2i]:
	return FloorTrapCells.pick(layout, stone.per_section, stone.min_spacing, stone.clearance, rng)


func _physics_process(_delta: float) -> void:
	if is_spent:
		return
	var player: Node2D = get_tree().get_first_node_in_group(Player.GROUP) as Node2D
	if player != null and player.global_position.distance_to(global_position) <= data.trigger_radius:
		fall()


## Sets it off now: the warning, then the hit, then rubble.
func fall() -> void:
	if is_spent:
		return
	is_spent = true
	set_physics_process(false)
	Sound.play_at(data.trigger_sound, global_position)
	if data.drop == null or get_parent() == null:
		return
	var zone: SpellZone = SpellZone.spawn(get_parent(), global_position, data.drop, 1, null, data.id,
			data.target_mask, data.wall_mask)
	zone.damage_dealt.connect(_on_landed, CONNECT_ONE_SHOT)


func _on_landed(_dealt: int) -> void:
	if data.frames == null or not data.frames.has_animation(data.rubble_animation) or get_parent() == null:
		return
	var rubble: EffectSprite = EffectSprite.spawn(get_parent(), global_position, data.frames, data.rubble_animation,
			data.rubble_time)
	rubble.fade_time = minf(1.0, data.rubble_time)
	# On the floor, under the actors.
	ActorSpriteAnimator.lay_down(get_parent(), rubble)
