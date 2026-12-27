class_name ActorSpriteAnimator
extends AnimatedSprite2D
## Visual only: picks "<idle|walk>_<down|up|left|right>" from the parent body's
## velocity and plays one-shot actions over them: "attack_<dir>" (an enemy's attack,
## or a player's attack), "hurt_<dir>" when the parent's
## Health takes damage, and "death" when it dies. An enemy is freed when it dies, so its
## death plays on a copy left on the ground (a heap of bones for the skeleton), which
## goes up in a puff (corpse_effect) when its time is over.
## A player's attack plays the weapon's own animation (WeaponData.attack_animation), or
## "attack" for a skin without it. The war hammer's first frames follow its wind-up and the
## rest is the blow; the chakram plays its throw as the disc leaves the hand (stage 64).
## The player also shows lasting actions: "dash_<dir>" during a dash, "block_<dir>"
## while the shield is up (it rises and holds), and "bow_<dir>" while drawing the bow
## (frames 0-3 follow the draw, 4-5 play on release).
## An enemy's attack (stage 41): with EnemyData.attack_strike_frame the frames before it
## are the wind-up, spread over the windup and held on the last, and the blow plays when
## the enemy reports `struck`; a cut-short windup drops it. The boss names its attack
## animation (slam, throw, wave) and also roars ("roar") going into its second phase and
## raises a fist ("summon") when it calls servants.
## An enemy can hold a pose instead (Enemy.get_pose(), stage 48: the vine lurker hidden
## in the floor); an actor without "walk_<dir>" moves with its idle (a flier).
## Never changes movement or combat. Animations missing from sprite_frames are skipped.

## Frames of the bow strip: drawing (0 .. BOW_DRAW_FRAMES - 1), then the release.
const BOW_DRAW_FRAMES: int = 4
## Frame of the hammer strip with the blow (the ones before it are the wind-up), and of
## the chakram strip with the hand empty.
const HEAVY_STRIKE_FRAME: int = 2
const THROW_FRAME: int = 2
## The corpse's puff is drawn once bigger per this many pixels of the corpse's frame
## width (1x up to a 48 px golem, 2x for the 64 px Warden, 3x for the 96 px bosses).
const CORPSE_EFFECT_STEP: int = 32

## Below this speed (pixels per second) the actor counts as standing.
@export var walk_threshold: float = 5.0
## Length of the player's attack and of any hurt animation, in seconds.
@export var attack_time: float = 0.25
@export var hurt_time: float = 0.18
## Seconds a corpse stays on the ground after its death animation, then fades.
@export var corpse_time: float = 4.0
@export var corpse_fade_time: float = 0.3
## Puff the corpse goes up in when it fades (a strip played once), or null. Drawn
## bigger over a big body: one size per CORPSE_EFFECT_STEP pixels of its frame.
@export var corpse_effect: Texture2D = preload("res://assets/art/fx/death_poof.png")
@export var corpse_effect_frames: int = 4
@export var corpse_effect_fps: float = 12.0
## Spark over the actor when it takes damage (a strip played once), or null.
@export var hit_effect: Texture2D = preload("res://assets/art/fx/hit_spark.png")
@export var hit_effect_frames: int = 3
## The damage of each hit floats up as a number: white over enemies, red over the player.
@export var show_damage_numbers: bool = true
@export var enemy_damage_color: Color = Color("#f4f0e0")
@export var player_damage_color: Color = Color("#e85a3a")
## A critical hit's number: golden and bigger.
@export var crit_damage_color: Color = Color("#ffd24a")
@export var crit_number_scale: float = 1.4
## Height of the number above the actor's centre.
@export var damage_number_height: float = 14.0
## Seconds the boss's summon gesture lasts.
@export var summon_time: float = 0.75
## Burst of bits when an enemy dies (bone chips for the skeleton).
@export var death_particle_color: Color = Color("#d8d4c4")
@export var death_particles: int = 10

var _direction: String = "down"
var _body: CharacterBody2D
var _action_left: float = 0.0
var _was_winding_up: bool = false
var _weapon: Weapon = null
## The bow was drawn last frame (its release plays when the drawing stops).
var _bow_drawn: bool = false
## The heavy weapon wound up last frame (its blow plays when the hit window opens).
var _heavy_wound: bool = false
## The enemy's wind-up being shown (held before its strike frame), &"" when none.
var _windup_animation: StringName = &""
var _strike_frame: int = -1


func _ready() -> void:
	_body = get_parent() as CharacterBody2D
	if _body == null:
		return
	var health: Health = _body.get("health") as Health
	if health != null:
		health.damaged.connect(_on_damaged)
		health.died.connect(_on_died)
	if _body.has_signal("weapon_changed"):
		_body.connect("weapon_changed", _on_weapon_changed.unbind(2))
		_on_weapon_changed.call_deferred()
	var enemy: Enemy = _body as Enemy
	if enemy != null:
		enemy.struck.connect(_on_struck)
	var boss: Guardian = _body as Guardian
	if boss != null:
		boss.phase_changed.connect(_on_phase_changed)
		boss.summon_requested.connect(_on_summon_requested.unbind(2))


func _process(delta: float) -> void:
	if _body == null or sprite_frames == null:
		return
	var enemy: Enemy = _body as Enemy
	if enemy != null and enemy.get_pose() != &"":
		var pose: String = String(enemy.get_pose())
		# Turned to the player once, as the pose starts (it does not restart while held).
		if not String(animation).begins_with(pose):
			_face(_to_player())
		if _hold_pose(pose, enemy.get_pose_frame()):
			return
	if enemy != null:
		var winding: bool = enemy.state == Enemy.State.WINDUP
		if winding and not _was_winding_up:
			_face(enemy.velocity if enemy.velocity.length() > walk_threshold else _to_player())
			_start_windup(enemy)
		_was_winding_up = winding
		if not winding:
			_windup_animation = &""
		elif _windup_animation != &"":
			# Hold the wind-up: its frames follow the windup, the last one waits for the blow.
			frame = mini(int(enemy.get_windup_progress() * _strike_frame), _strike_frame - 1)
			_action_left = 0.0
			return
	var player: Player = _body as Player
	if player != null and _show_player_pose(player):
		return
	if _action_left > 0.0:
		_action_left -= delta
		return
	var v: Vector2 = _body.velocity
	var moving: bool = v.length() > walk_threshold
	if moving:
		_face(v)
	var anim: StringName = StringName(("walk_" if moving else "idle_") + _direction)
	# A flier has no walk (stage 48: the spore bat's idle is its flight).
	if moving and not sprite_frames.has_animation(anim):
		anim = StringName("idle_" + _direction)
	if (anim != animation or not is_playing()) and sprite_frames.has_animation(anim):
		play(anim)


## The player's lasting actions. True if one is shown this frame.
func _show_player_pose(player: Player) -> bool:
	var skill: Skill = player.skill
	if skill != null and skill.is_active():
		if skill is DashSkill:
			_face(player.velocity)
			return _hold_pose("dash")
		if skill is ParrySkill:
			# Its own pose (batch 14), else the weapon held up like the shield.
			_face(player.get_look_direction())
			return _hold_pose("parry") or _hold_pose("block")
		if skill is BlockSkill:
			_face(player.get_look_direction())
			return _hold_pose("block")
	if _show_heavy_attack(player):
		return true
	var bow: BowWeapon = player.weapon as BowWeapon
	var progress: float = bow.get_draw_progress() if bow != null else 0.0
	if progress > 0.0:
		_face(player.get_look_direction())
		var anim: StringName = StringName("bow_" + _direction)
		if not sprite_frames.has_animation(anim):
			return false
		if animation != anim:
			animation = anim
		pause()
		frame = mini(int(progress * BOW_DRAW_FRAMES), BOW_DRAW_FRAMES - 1)
		_bow_drawn = true
		_action_left = 0.0
		return true
	if _bow_drawn:
		_bow_drawn = false
		var release: StringName = StringName("bow_" + _direction)
		if sprite_frames.has_animation(release) and sprite_frames.get_frame_count(release) > BOW_DRAW_FRAMES:
			animation = release
			frame = BOW_DRAW_FRAMES
			play()
			_action_left = float(sprite_frames.get_frame_count(release) - BOW_DRAW_FRAMES) / sprite_frames.get_animation_speed(release)
	return false


## An enemy's attack: held wind-up frames with a strike frame, or the whole animation
## stretched over the windup without one.
func _start_windup(enemy: Enemy) -> void:
	var action: String = enemy.get_attack_animation()
	var anim: StringName = StringName(action + "_" + _direction)
	var strike: int = enemy.data.attack_strike_frame
	if strike <= 0 or not sprite_frames.has_animation(anim) or strike >= sprite_frames.get_frame_count(anim):
		play_action(action, enemy.data.windup)
		return
	_windup_animation = anim
	_strike_frame = strike
	animation = anim
	pause()
	frame = 0


## The blow: the rest of the attack animation from its strike frame, at its own speed.
func _on_struck() -> void:
	if _windup_animation == &"" or not sprite_frames.has_animation(_windup_animation):
		return
	var enemy: Enemy = _body as Enemy
	if enemy != null and enemy.get_pose_frame() >= 0:
		# The pattern holds the boss in its wind-up (stage 55): the blow plays later.
		_windup_animation = &""
		return
	var anim: StringName = _windup_animation
	_windup_animation = &""
	animation = anim
	frame = _strike_frame
	play()
	_action_left = float(sprite_frames.get_frame_count(anim) - _strike_frame) / maxf(sprite_frames.get_animation_speed(anim), 1.0)


## The boss roars going into its second phase, for as long as it stands still for it.
func _on_phase_changed(_phase: int) -> void:
	_face(_to_player())
	play_action("roar", (_body as Guardian).get_roar_time())


## The boss raises a fist when it calls servants (not over its roar or an attack).
func _on_summon_requested() -> void:
	var enemy: Enemy = _body as Enemy
	if _action_left > 0.0 or (enemy != null and enemy.state == Enemy.State.WINDUP):
		return
	play_action((_body as Guardian).get_summon_animation() if _body is Guardian else "summon", summon_time)


## Plays "<action>_<dir>" (or "<action>" without directions: the scarab's burrow) once
## and stays on its last frame while the action lasts. With held_frame (stage 55) it
## stands still on that frame instead; let go, it plays on from there.
func _hold_pose(action: String, held_frame: int = -1) -> bool:
	var anim: StringName = StringName(action + "_" + _direction)
	if not sprite_frames.has_animation(anim):
		anim = StringName(action)
	if not sprite_frames.has_animation(anim):
		return false
	var last: int = sprite_frames.get_frame_count(anim) - 1
	if held_frame >= 0:
		if animation != anim:
			animation = anim
		pause()
		frame = mini(held_frame, last)
	elif animation != anim:
		play(anim)
	elif not is_playing() and frame < last:
		play()
	_action_left = 0.0
	return true


## Plays "<action>_<dir>" (or "<action>") once, stretched to last the given seconds.
func play_action(action: String, seconds: float) -> void:
	var anim: StringName = StringName(action + "_" + _direction)
	if not sprite_frames.has_animation(anim):
		anim = StringName(action)
	if not sprite_frames.has_animation(anim):
		return
	var frames: int = sprite_frames.get_frame_count(anim)
	var base_speed: float = sprite_frames.get_animation_speed(anim)
	play(anim, (frames / base_speed) / maxf(seconds, 0.01))
	_action_left = seconds


func _face(v: Vector2) -> void:
	if v.is_zero_approx():
		return
	if absf(v.x) > absf(v.y):
		_direction = "right" if v.x > 0.0 else "left"
	else:
		_direction = "down" if v.y > 0.0 else "up"


func _to_player() -> Vector2:
	var player: Node2D = get_tree().get_first_node_in_group(Player.GROUP) as Node2D
	return _body.global_position.direction_to(player.global_position) if player != null else Vector2.ZERO


func _on_weapon_changed() -> void:
	if _weapon != null and is_instance_valid(_weapon) and _weapon.attack_performed.is_connected(_on_attack):
		_weapon.attack_performed.disconnect(_on_attack)
		if _weapon is ChakramWeapon:
			(_weapon as ChakramWeapon).thrown.disconnect(_on_thrown)
	_weapon = _body.get("weapon") as Weapon
	if _weapon != null:
		_weapon.attack_performed.connect(_on_attack)
		if _weapon is ChakramWeapon:
			(_weapon as ChakramWeapon).thrown.connect(_on_thrown)


## The war hammer: raised with the wind-up, then the blow. True while it is raised.
func _show_heavy_attack(player: Player) -> bool:
	var heavy: MeleeWeapon = player.weapon as MeleeWeapon
	if heavy != null and heavy.is_winding_up():
		_face(player.get_look_direction())
		_heavy_wound = true
		var raised: int = mini(int(heavy.get_windup_progress() * HEAVY_STRIKE_FRAME), HEAVY_STRIKE_FRAME - 1)
		return _hold_pose(_attack_action(heavy), raised)
	if _heavy_wound:
		_heavy_wound = false
		# A blow cancelled in its wind-up is not shown.
		if heavy != null and heavy.is_striking():
			_play_from(_attack_action(heavy), HEAVY_STRIKE_FRAME)
	return false


## The weapon's own animation, or the plain attack when this skin has none.
func _attack_action(weapon: Weapon) -> String:
	var action: String = String(weapon.data.attack_animation)
	return action if sprite_frames.has_animation(StringName(action + "_" + _direction)) else "attack"


## Plays the rest of "<action>_<dir>" from a frame on, at its own speed.
func _play_from(action: String, from: int) -> void:
	var anim: StringName = StringName(action + "_" + _direction)
	if not sprite_frames.has_animation(anim):
		return
	var frames: int = sprite_frames.get_frame_count(anim)
	play(anim)
	frame = mini(from, frames - 1)
	_action_left = float(frames - frame) / maxf(sprite_frames.get_animation_speed(anim), 1.0)


func _on_thrown() -> void:
	var player: Player = _body as Player
	if player != null:
		_face(player.get_look_direction())
		_play_from(_attack_action(_weapon), THROW_FRAME)


func _on_attack(_step: int, _hits: int) -> void:
	var player: Player = _body as Player
	if player != null:
		# The bow has its own draw and release.
		if _weapon is BowWeapon and sprite_frames.has_animation(StringName("bow_" + _direction)):
			return
		# The chakram showed its throw, the hammer its blow already.
		if _weapon is ChakramWeapon or (_weapon is MeleeWeapon and (_weapon as MeleeWeapon).has_windup()):
			return
		_face(player.get_look_direction())
		# Each weapon names its own attack (the spear thrusts, the daggers stab).
		if _weapon != null and _weapon.data != null:
			play_action(_attack_action(_weapon), attack_time)
			return
	play_action("attack", attack_time)


func _on_damaged(info: DamageInfo) -> void:
	StripSprite.spawn(_body.get_parent(), _body.global_position + offset * 0.5, hit_effect, hit_effect_frames)
	if show_damage_numbers:
		var color: Color = player_damage_color if _body is Player else enemy_damage_color
		if info.is_critical:
			color = crit_damage_color
		var number: DamageNumber = DamageNumber.spawn(_body.get_parent(),
				_body.global_position + Vector2(0.0, -damage_number_height), info.amount, color)
		if number != null and info.is_critical:
			number.scale = Vector2.ONE * crit_number_scale
	if _body is Enemy and (_body as Enemy).state == Enemy.State.WINDUP:
		return
	# The boss's roar is not cut by a hit.
	if _body is Guardian and (_body as Guardian).is_roaring():
		return
	play_action("hurt", hurt_time)


func _on_died(_info: DamageInfo) -> void:
	if not sprite_frames.has_animation(&"death"):
		return
	if _body is Enemy:
		_leave_corpse()
	else:
		play(&"death")
		_action_left = INF


## A copy of this sprite on the ground plays the death and stays a while.
func _leave_corpse() -> void:
	var holder: Node = _body.get_parent()
	if holder == null:
		return
	var corpse: AnimatedSprite2D = AnimatedSprite2D.new()
	corpse.sprite_frames = sprite_frames
	corpse.offset = offset
	corpse.scale = scale
	corpse.position = _body.position
	ActorSpriteAnimator.lay_down.call_deferred(holder, corpse)
	var bits: CPUParticles2D = CPUParticles2D.new()
	bits.position = _body.position + offset
	bits.one_shot = true
	bits.explosiveness = 1.0
	bits.amount = death_particles
	bits.lifetime = 0.6
	bits.spread = 180.0
	bits.initial_velocity_min = 30.0
	bits.initial_velocity_max = 70.0
	bits.gravity = Vector2(0, 160)
	bits.damping_min = 40.0
	bits.damping_max = 60.0
	bits.color = death_particle_color
	bits.emitting = true
	holder.add_child.call_deferred(bits)
	bits.finished.connect(bits.queue_free)
	corpse.ready.connect(func() -> void:
		corpse.play(&"death")
		# Made now, hidden, and set off by the corpse's own tween: this animator is freed
		# with its enemy long before then.
		var puff: StripSprite = make_corpse_effect(corpse, corpse_effect, corpse_effect_frames, corpse_effect_fps)
		var fade: Tween = corpse.create_tween()
		fade.tween_interval(corpse_time)
		if puff != null:
			fade.tween_callback(puff.show)
			fade.tween_callback(puff.play_range.bind(0))
		fade.tween_property(corpse, "modulate:a", 0.0, corpse_fade_time)
		fade.tween_callback(corpse.queue_free))


## Adds something that lies on the floor to the section's things, drawn before them all:
## over the floor tiles, under the actors. A negative z_index would hide it under the
## tiles (stage 66: that is how every corpse was invisible).
static func lay_down(holder: Node, thing: Node2D) -> void:
	if not is_instance_valid(holder) or holder.is_queued_for_deletion():
		thing.queue_free()
		return
	if thing.get_parent() == null:
		holder.add_child(thing)
	holder.move_child(thing, 0)


## The puff a corpse goes up in: put over its middle, bigger over a big body, hidden
## and still until play_range(0) (then it frees itself). Null without a picture.
static func make_corpse_effect(corpse: AnimatedSprite2D, strip: Texture2D, frames: int, fps: float) -> StripSprite:
	if strip == null or corpse.get_parent() == null:
		return null
	var width: float = 0.0
	var texture: Texture2D = corpse.sprite_frames.get_frame_texture(corpse.animation, corpse.frame)
	if texture != null:
		width = texture.get_width() * absf(corpse.scale.x)
	var size: float = float(maxi(1, floori(width / CORPSE_EFFECT_STEP)))
	var puff: StripSprite = StripSprite.new()
	puff.texture = strip
	puff.hframes = maxi(frames, 1)
	puff.fps = fps
	puff.looping = false
	puff.autoplay = false
	puff.free_when_done = true
	puff.visible = false
	puff.scale = Vector2(size, size)
	corpse.get_parent().add_child(puff)
	puff.global_position = corpse.global_position + corpse.offset * corpse.scale * 0.5
	return puff
