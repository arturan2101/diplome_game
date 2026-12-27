class_name BotPlayer
extends Node
## Plays the game instead of a person, for headless runs and (later) for training the
## learned director. It "presses" the same Input Map actions as the keyboard and the
## touch controls, so the player script does not know the difference.
## Behaviour: walk along the grid path to the nearest enemy and attack it; get out of
## the way of telegraphed attacks (step aside, dash or raise the shield); walk out of
## and round lava, spore clouds and puffballs (BotFloorDangers); pick up a
## health pack when hurt; take a weapon from the floor while a slot is free; when no
## enemies are left, walk to the gate. How well it does all this comes from a
## BotProfile (weak, mid, strong); its random choices come from GameManager.make_bot_rng().

const MOVE_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
## Launch argument: --bot (mid bot) or --bot=weak|mid|strong.
const BOT_ARG: String = "--bot"
const PROFILES_DIR: String = "res://tools/bots"

const DEFAULT_PROFILE: BotProfile = preload("res://tools/bots/mid.tres")
## An enemy closer than its attack range plus this margin is a threat when it winds up.
const THREAT_MARGIN: float = 16.0
## Shields stay up at most this long when blocking a windup, in seconds.
const BLOCK_HOLD_TIME: float = 0.7
## If the bot gets no closer to its goal than this (pixels) within PROGRESS_TIME
## seconds, it takes a short random detour (stuck on a corner or another body).
const PROGRESS_DISTANCE: float = 8.0
const PROGRESS_TIME: float = 3.0
const DETOUR_TIME: float = 0.8
const DETOUR_DIRECTIONS: int = 8
## Seconds the bot tries to reach one coin or chest before leaving it alone.
const LOOT_TIME: float = 10.0
## Extra pixels of safe floor wanted beyond the end of a dodge.
const DODGE_SAFETY_MARGIN: float = 8.0
## A dodge out of an area attack (the golem's slam) lasts until it lands plus this.
const AREA_DODGE_MARGIN: float = 0.15
## The current goal (enemy or health pack) stays the goal unless another one is
## closer by more than this many pixels of walking.
const KEEP_GOAL_MARGIN: float = 16.0
## Timed spikes: the bot decides at most this far (pixels) before the first spiked cell,
## and keeps this much time (seconds) clear before and after its crossing.
## A shield skeleton is attacked from the side: the bot walks this far beside it when it
## stands within SHIELD_FRONT_DEGREES of where the shield faces.
const FLANK_DISTANCE: float = 20.0
const SHIELD_FRONT_DEGREES: float = 70.0
## A melee weapon shorter than the profile's attack distance (the daggers) is swung from
## this much inside its reach; the sword reaches far enough, so nothing changes for it.
const MELEE_REACH_MARGIN: float = 2.0
## With the parry, the bot presses when the blow is this share of the window away.
const PARRY_TIMING: float = 0.5
const SPIKE_LOOKAHEAD: float = 24.0
const SPIKE_SAFETY: float = 0.1
## Boss patterns (stage 50): the bot steps out when a hazard it has read will hurt its
## spot within HAZARD_HORIZON seconds (body radius HAZARD_MARGIN), looks for a new spot
## every ESCAPE_RECHECK seconds, and does not walk on into a hazard due within
## HAZARD_AHEAD_TIME seconds HAZARD_AHEAD pixels ahead. With a dash ready it dashes out
## of a hazard due within HAZARD_DASH_TIME it cannot walk out of in time.
const HAZARD_HORIZON: float = 0.9
const HAZARD_MARGIN: float = 8.0
const ESCAPE_RECHECK: float = 0.1
const HAZARD_AHEAD: float = 16.0
const HAZARD_AHEAD_TIME: float = 0.6
const HAZARD_DASH_TIME: float = 0.25

## The run this bot plays.
@export var game: Game
@export var profile: BotProfile
## Seconds between path recalculations.
@export var repath_interval: float = 0.25
## A waypoint closer than this counts as reached, in pixels.
@export var waypoint_reach: float = 5.0

var _rng: RandomNumberGenerator = null
var _path: PackedVector2Array = PackedVector2Array()
var _path_index: int = 0
var _repath_time_left: float = 0.0
var _walk_straight: bool = false
var _is_attack_held: bool = false
var _attack_held_time: float = 0.0
## The enemy being fought, and the time since it became the target (reaction).
var _target: Enemy = null
var _target_time: float = 0.0
var _retarget_time_left: float = 0.0
var _pack_goal: HealthPack = null
## The coin or chest it walks to once nobody is left to fight, how long already, and the
## ones it gave up on (stage 65; only in series with a merchant to spend coins at).
var _loot_goal: Pickup = null
var _loot_time: float = 0.0
var _loot_given_up: Dictionary = {}
## Windups already decided on: enemy instance id -> true.
var _seen_windups: Dictionary = {}
## Enemy instance id -> seconds since its windup was first seen.
var _windup_seen_time: Dictionary = {}
var _dodge_time_left: float = 0.0
## Dodging out of an area attack: its enemy, and the distance where the bot is out of the
## circle and waits (instead of walking on, maybe into a pit).
var _dodge_from: Enemy = null
var _dodge_clear_distance: float = 0.0
var _dodge_direction: Vector2 = Vector2.ZERO
var _block_time_left: float = 0.0
## With the parry: the melee enemy whose blow the bot waits for, to press in time.
var _parry_target: Enemy = null
var _skill_pressed_last_frame: bool = false
## Spell slot actions pressed this frame, released on the next one.
var _spells_pressed: Array[StringName] = []
## The dragon switch is held this frame (released on the next).
var _dragon_pressed: bool = false
var _hesitation_left: float = 0.0
var _jitter_angle: float = 0.0
var _jitter_time_left: float = 0.0
var _progress_time: float = 0.0
## True while the bot stands before timed spikes, waiting for its moment.
var _waiting_for_spikes: bool = false
## This approach's misjudgement of the spikes' timing (seconds), drawn once per wait.
var _spike_error: float = 0.0
var _spike_error_drawn: bool = false
var _progress_distance: float = INF
## Boss hazards: instance id -> seconds the bot has seen it; the ones it has read and
## walks out of; the spot it is heading for (INF = none) and when to look again.
var _hazard_seen: Dictionary = {}
var _hazard_known: Array[BossHazard] = []
var _escape_spot: Vector2 = Vector2.INF
var _escape_check_left: float = 0.0
## Lava, clouds and puffballs on the floor (stage 52).
var _floor_dangers: BotFloorDangers = BotFloorDangers.new()


## The profile asked for on the command line, or null if no bot was asked for.
static func profile_from_command_line() -> BotProfile:
	for arg: String in OS.get_cmdline_user_args():
		if arg == BOT_ARG:
			return DEFAULT_PROFILE
		if arg.begins_with(BOT_ARG + "="):
			return load_profile(arg.trim_prefix(BOT_ARG + "="))
	return null


## The profile tools/bots/<name>.tres, or the mid one if there is no such file.
static func load_profile(profile_name: String) -> BotProfile:
	var path: String = PROFILES_DIR.path_join(profile_name + ".tres")
	if ResourceLoader.exists(path):
		return load(path) as BotProfile
	push_warning("Unknown bot profile '%s', using mid" % profile_name)
	return DEFAULT_PROFILE


func _ready() -> void:
	if profile == null:
		profile = DEFAULT_PROFILE
	_rng = GameManager.make_bot_rng()


func _exit_tree() -> void:
	_release_everything()


func _physics_process(delta: float) -> void:
	var player: Player = game.player
	if player == null or not player.is_physics_processing() or player.health.is_dead():
		_release_everything()
		return
	_update_target(player, delta)
	_read_hazards(delta)
	if _floor_dangers.update(get_tree(), player.hurtbox.collision_layer, delta, profile.reaction_time,
			profile.pattern_read_chance, _rng):
		_repath_time_left = 0.0
	_handle_skill(player, delta)
	var noticed: Enemy = _target if _target_time >= profile.reaction_time else null
	var stand_still: bool = _handle_attack(player, noticed, delta)
	_handle_spells(player, noticed)
	_handle_dragon()
	_move(player, _movement_direction(player, noticed, delta, stand_still))
	_handle_interact(player)


## One line about what the bot is doing, for reports of stuck simulations.
func debug_state() -> String:
	var player: Player = game.player
	var target: String = "none"
	if is_instance_valid(_target):
		target = "%s at %d px" % [_target.data.id, roundi(player.global_position.distance_to(_target.global_position))]
	var next: String = "-"
	if _path_index < _path.size():
		next = str(game.level.cell_at(_path[_path_index]))
	return "target %s, path %d points (next %s), straight %s, dodge %.1f s, block %.1f s, hesitation %.1f s" % [
			target, _path.size(), next, _walk_straight, _dodge_time_left, _block_time_left, _hesitation_left]


# --- choosing what to do -------------------------------------------------

func _update_target(player: Player, delta: float) -> void:
	# A killed target is freed at the end of a frame; a freed object must not be kept.
	if not is_instance_valid(_target):
		_target = null
	var nearest: Enemy = _target
	_retarget_time_left -= delta
	if _retarget_time_left <= 0.0 or not is_instance_valid(_target) or _target.health.is_dead():
		_retarget_time_left = repath_interval
		nearest = _nearest_reachable_enemy(player)
	if nearest != _target:
		_target = nearest
		_target_time = 0.0
	else:
		_target_time += delta


## Where to walk this frame: dodge first, then a health pack when hurt, then the
## noticed enemy, else the gate. Zero = stand still.
func _movement_direction(player: Player, enemy: Enemy, delta: float, stand_still: bool) -> Vector2:
	var escape: Vector2 = _hazard_escape(player, delta)
	if escape != Vector2.INF:
		return escape
	var out: Vector2 = _floor_dangers.way_out(game.level, player.global_position, player.hurtbox.collision_layer)
	if out != Vector2.INF:
		return out
	if _dodge_time_left > 0.0:
		_dodge_time_left -= delta
		if is_instance_valid(_dodge_from) and player.global_position.distance_to(_dodge_from.global_position) >= _dodge_clear_distance:
			return Vector2.ZERO
		return _dodge_direction
	if _hesitation_left > 0.0:
		_hesitation_left -= delta
		return Vector2.ZERO
	if _rng.randf() < profile.hesitation_chance * delta:
		_hesitation_left = profile.hesitation_time
	if stand_still:
		return Vector2.ZERO
	var goal: Vector2 = _choose_goal(player, enemy)
	_check_progress(player, goal, delta)
	# A bow user that likes distance steps back from a close enemy.
	if enemy != null and not enemy.is_dormant and player.weapon != null and player.weapon.is_ranged() and profile.bow_keep_distance > 0.0 \
			and player.global_position.distance_to(enemy.global_position) < profile.bow_keep_distance:
		return _keep_off_floor_dangers(player, enemy.global_position.direction_to(player.global_position))
	return _keep_off_floor_dangers(player, _keep_off_hazards(player, _jitter(_direction_along_path(player, goal, delta), delta)))


## True if the player stands where the skeleton's shield faces.
func _is_before_shield(player: Player, shielded: ShieldSkeleton) -> bool:
	var from_enemy: Vector2 = shielded.global_position.direction_to(player.global_position)
	return absf(shielded.shield_direction.angle_to(from_enemy)) <= deg_to_rad(SHIELD_FRONT_DEGREES)


## Only a fully drawn arrow breaks the shield it is aimed at (stage 68).
func _must_draw_fully(player: Player, enemy: Enemy) -> bool:
	var bow: BowWeapon = player.weapon as BowWeapon
	var shielded: ShieldSkeleton = enemy as ShieldSkeleton
	return bow != null and shielded != null and _is_before_shield(player, shielded) and bow.get_draw_progress() < 1.0


## True if a shot from here would end on a shield. The chakram cuts from behind on its way
## back and a fully drawn bow breaks the guard, so nothing stops them.
func _shield_stops(player: Player, enemy: Enemy) -> bool:
	var shielded: ShieldSkeleton = enemy as ShieldSkeleton
	return shielded != null and not player.weapon is ChakramWeapon and not player.weapon is BowWeapon and not shielded.is_stunned() \
			and _is_before_shield(player, shielded)


# --- boss patterns -------------------------------------------------------

## Notices the boss hazards whose warning shows; each one, after the reaction time, is
## read (walked out of) with pattern_read_chance, else ignored.
func _read_hazards(delta: float) -> void:
	# A plain loop over Variants: a typed filter fails on an entry already freed.
	var still_known: Array[BossHazard] = []
	for entry: Variant in _hazard_known:
		if is_instance_valid(entry) and not (entry as BossHazard).is_queued_for_deletion():
			still_known.append(entry as BossHazard)
	_hazard_known = still_known
	for node: Node in get_tree().get_nodes_in_group(BossHazard.GROUP):
		var hazard: BossHazard = node as BossHazard
		if hazard == null or hazard.age < hazard.start_delay:
			continue
		var id: int = hazard.get_instance_id()
		var seen: float = float(_hazard_seen.get(id, 0.0))
		if seen < 0.0:
			continue
		seen += delta
		_hazard_seen[id] = seen
		if seen >= profile.reaction_time:
			# Decided once: read, or ignored for good (marked negative).
			if _rng.randf() < profile.pattern_read_chance:
				_hazard_known.append(hazard)
			_hazard_seen[id] = -1.0
	if _hazard_known.is_empty() and get_tree().get_nodes_in_group(BossHazard.GROUP).is_empty():
		_hazard_seen.clear()


## The way out of a read hazard that will hurt the bot's spot soon, or Vector2.INF when
## it is safe (or nowhere is: then it fights on). Dashes out when it is too late to walk.
func _hazard_escape(player: Player, delta: float) -> Vector2:
	if _hazard_known.is_empty():
		_escape_spot = Vector2.INF
		return Vector2.INF
	var here: Vector2 = player.global_position
	if not BossHazard.threat_at(get_tree(), here, HAZARD_MARGIN, 0.0, HAZARD_HORIZON, _hazard_known):
		_escape_spot = Vector2.INF
		_escape_check_left = 0.0
		return Vector2.INF
	# Looks again every ESCAPE_RECHECK seconds (also after finding nothing).
	_escape_check_left -= delta
	if _escape_check_left <= 0.0:
		_escape_check_left = ESCAPE_RECHECK
		_escape_spot = HazardEscape.find_spot(game.level, get_tree(), here, player.move_speed, HAZARD_MARGIN,
				_hazard_known, _rng.randf() * TAU, HAZARD_HORIZON)
	if _escape_spot == Vector2.INF:
		return Vector2.INF
	var direction: Vector2 = here.direction_to(_escape_spot)
	var distance: float = here.distance_to(_escape_spot)
	if player.skill is DashSkill and player.skill.is_ready() and distance > player.move_speed * HAZARD_DASH_TIME 			and BossHazard.threat_at(get_tree(), here, HAZARD_MARGIN, 0.0, HAZARD_DASH_TIME, _hazard_known) 			and _rng.randf() < profile.skill_use_chance:
		Input.action_press(&"skill")
		_skill_pressed_last_frame = true
	return direction


## Stops instead of walking on into a read hazard that is about to strike just ahead.
func _keep_off_hazards(player: Player, direction: Vector2) -> Vector2:
	if _hazard_known.is_empty() or direction.is_zero_approx():
		return direction
	var ahead: Vector2 = player.global_position + direction.normalized() * HAZARD_AHEAD
	if BossHazard.threat_at(get_tree(), ahead, HAZARD_MARGIN, 0.0, HAZARD_AHEAD_TIME, _hazard_known):
		return Vector2.ZERO
	return direction


## Stops before stepping into lava, a cloud or a puffball it has read (stage 52),
## unless the bot is not looking where it goes this time (hazard_blind_chance).
func _keep_off_floor_dangers(player: Player, direction: Vector2) -> Vector2:
	if _walk_straight:
		return direction
	return _floor_dangers.hold(player.global_position, direction, player.hurtbox.collision_layer)


func _check_progress(player: Player, goal: Vector2, delta: float) -> void:
	if _waiting_for_spikes:
		# Standing before spikes on purpose is not being stuck.
		_progress_time = 0.0
		return
	var distance: float = player.global_position.distance_to(goal)
	if distance < _progress_distance - PROGRESS_DISTANCE or distance <= profile.melee_attack_distance:
		_progress_distance = distance
		_progress_time = 0.0
		return
	_progress_time += delta
	if _progress_time < PROGRESS_TIME:
		return
	_progress_time = 0.0
	_progress_distance = INF
	# A short detour in a random direction that does not lead over a hazard.
	var start_angle: float = _rng.randf() * TAU
	for i in DETOUR_DIRECTIONS:
		var direction: Vector2 = Vector2.from_angle(start_angle + TAU * i / DETOUR_DIRECTIONS)
		if _is_safe_line(player.global_position, direction, player.move_speed * DETOUR_TIME):
			_dodge_direction = direction
			_dodge_time_left = DETOUR_TIME
			return


func _choose_goal(player: Player, enemy: Enemy) -> Vector2:
	if float(player.health.hp) / float(player.health.max_hp) < profile.heal_below:
		if not is_instance_valid(_pack_goal) or _pack_goal.is_queued_for_deletion() or _retarget_time_left == repath_interval:
			_pack_goal = _nearest_reachable_health_pack(player)
		if _pack_goal != null:
			return _pack_goal.global_position
	if enemy != null:
		return _approach_point(player, enemy)
	if GameManager.config.merchant_glade and _target == null:
		var loot: Pickup = _find_loot(player)
		if loot != null:
			return loot.global_position
	return game.gate.global_position if game.gate != null else player.global_position


## Where to walk to fight an enemy: at it, or past a shield to the skeleton's side.
func _approach_point(player: Player, enemy: Enemy) -> Vector2:
	var shielded: ShieldSkeleton = enemy as ShieldSkeleton
	if shielded == null:
		return enemy.global_position
	var from_enemy: Vector2 = enemy.global_position.direction_to(player.global_position)
	if not _is_before_shield(player, shielded):
		return enemy.global_position
	var side: Vector2 = shielded.shield_direction.orthogonal()
	if side.dot(from_enemy) < 0.0:
		side = -side
	return enemy.global_position + side * FLANK_DISTANCE


## Dodging telegraphed attacks: each windup is decided once, after the reaction time.
func _handle_skill(player: Player, delta: float) -> void:
	if _skill_pressed_last_frame and not (player.skill is BlockSkill and _block_time_left > 0.0):
		Input.action_release(&"skill")
		_skill_pressed_last_frame = false
	if _block_time_left > 0.0:
		_block_time_left -= delta
		if _block_time_left <= 0.0:
			Input.action_release(&"skill")
			_skill_pressed_last_frame = false
	if _parry_target != null:
		_time_parry(player)
	for enemy: Enemy in game.get_enemies():
		var id: int = enemy.get_instance_id()
		if enemy.state != Enemy.State.WINDUP:
			_windup_seen_time.erase(id)
			_seen_windups.erase(id)
			continue
		if _seen_windups.has(id):
			continue
		var distance: float = player.global_position.distance_to(enemy.global_position)
		if distance > enemy.get_windup_reach() + THREAT_MARGIN:
			continue
		_windup_seen_time[id] = float(_windup_seen_time.get(id, 0.0)) + delta
		if _windup_seen_time[id] < profile.reaction_time:
			continue
		_seen_windups[id] = true
		if _rng.randf() < profile.dodge_chance:
			_dodge(player, enemy)


func _dodge(player: Player, enemy: Enemy) -> void:
	var away: Vector2 = enemy.global_position.direction_to(player.global_position)
	var side: Vector2 = away.orthogonal() * (1.0 if _rng.randf() < 0.5 else -1.0)
	# Arrows fly along the line to the player: step across it instead.
	var is_ranged: bool = enemy.is_windup_ranged()
	# Out of a melee swing: back and to the side leaves both its reach and its arc.
	var wanted: Array[Vector2] = [(away + side).normalized(), (away - side).normalized(), away, side, -side]
	if is_ranged:
		wanted = [side, -side, away]
	# Out of a circle around the enemy: straight away, and stay out until it lands.
	var is_area: bool = enemy.is_windup_area()
	if is_area:
		wanted = [away, (away + side).normalized(), (away - side).normalized(), side, -side]
	var uses_skill: bool = player.skill != null and player.skill.is_ready() and _rng.randf() < profile.skill_use_chance
	if uses_skill and player.skill is ParrySkill:
		# A melee blow is parried standing still; arrows and area slams are walked out of.
		if not enemy.is_windup_ranged() and not enemy.is_windup_area():
			_parry_target = enemy
			_dodge_time_left = 0.0
			return
		uses_skill = false
	if uses_skill and player.skill is ShockwaveSkill:
		# Only an enemy inside the ring is pushed and stunned.
		uses_skill = player.global_position.distance_to(enemy.global_position) <= (player.skill.data as ShockwaveSkillData).radius
	var duration: float = profile.dodge_time
	if is_area:
		duration = maxf(duration, enemy.get_windup_time_left() + AREA_DODGE_MARGIN)
	if is_ranged:
		# Stay off the line until the arrow has flown past: the rest of the windup plus its flight.
		var bow: BowWeaponData = enemy.weapon.data as BowWeaponData if enemy.weapon != null else null
		if bow != null:
			duration += enemy.data.windup + player.global_position.distance_to(enemy.global_position) / bow.arrow_speed
	# The bot walks that way for the whole dodge; a dash adds its own distance on top.
	var reach: float = player.move_speed * duration + DODGE_SAFETY_MARGIN
	if uses_skill and player.skill is DashSkill:
		reach += (player.skill.data as DashSkillData).distance
	elif uses_skill and player.skill is TeleportSkill:
		reach += (player.skill.data as TeleportSkillData).distance
	_dodge_from = null
	if is_area:
		# Only the way out of the circle must be safe: past its edge the bot waits.
		_dodge_from = enemy
		_dodge_clear_distance = enemy.get_windup_reach() + DODGE_SAFETY_MARGIN
		reach = maxf(_dodge_clear_distance - player.global_position.distance_to(enemy.global_position), 0.0) + DODGE_SAFETY_MARGIN
	_dodge_direction = Vector2.ZERO
	for direction: Vector2 in wanted:
		if _is_safe_line(player.global_position, direction, reach):
			_dodge_direction = direction
			break
	if _dodge_direction.is_zero_approx() and not player.skill is BlockSkill:
		# Nowhere safe to go: better take the hit than jump into a pit.
		return
	_dodge_time_left = duration
	if not uses_skill:
		return
	Input.action_press(&"skill")
	_skill_pressed_last_frame = true
	if player.skill is BlockSkill:
		# Stand and hold the shield towards the attacker instead of running.
		_dodge_time_left = 0.0
		_block_time_left = BLOCK_HOLD_TIME


## Presses the parry when the awaited blow is about to land; forgets it if the enemy
## stopped winding up.
func _time_parry(player: Player) -> void:
	if not is_instance_valid(_parry_target) or _parry_target.state != Enemy.State.WINDUP or player.skill == null:
		_parry_target = null
		return
	var window: float = (player.skill.data as ParrySkillData).window
	if _parry_target.get_windup_time_left() <= window * PARRY_TIMING and player.skill.is_ready():
		Input.action_press(&"skill")
		_skill_pressed_last_frame = true
		_parry_target = null


## Presses or releases the attack action. Returns true if the bot should stand still
## (drawing the bow).
func _handle_attack(player: Player, enemy: Enemy, delta: float) -> bool:
	# A sleeping boss is only walked to (that seals its arena), never hit.
	if enemy == null or enemy.is_dormant or player.weapon == null or _block_time_left > 0.0:
		_set_attack(false)
		return false
	var distance: float = player.global_position.distance_to(enemy.global_position)
	if player.weapon.is_ranged():
		if _shield_stops(player, enemy):
			# Arrows into the shield do nothing: walk round it instead (stage 67).
			_set_attack(false)
			return false
		if distance <= profile.bow_attack_distance and _can_see(player, enemy):
			_attack_held_time += delta
			if _is_attack_held and _attack_held_time >= profile.bow_hold_time and not _must_draw_fully(player, enemy):
				_set_attack(false)
			elif not _is_attack_held:
				_set_attack(true)
			return true
		_set_attack(false)
		return false
	# Melee: tap the button every other frame while the enemy is in reach;
	# a careless bot sometimes swings from too far.
	var reach: float = profile.melee_attack_distance
	var melee: MeleeWeaponData = player.weapon.data as MeleeWeaponData
	if melee != null and not melee.combo.is_empty():
		reach = minf(reach, melee.combo[0].reach - MELEE_REACH_MARGIN)
	var in_reach: bool = distance <= reach or (distance <= reach * 2.0 and _rng.randf() < profile.miss_chance)
	_set_attack(in_reach and not _is_attack_held)
	return false


## Casts one ready spell per frame at the noticed enemy when it is in the spell's
## reach and in sight (the slot's action is pressed for one frame, like a player tap).
func _handle_spells(player: Player, enemy: Enemy) -> void:
	_release_spells()
	if enemy == null or enemy.is_dormant or player.spell_book == null or _block_time_left > 0.0:
		return
	var distance: float = player.global_position.distance_to(enemy.global_position)
	for slot in player.spell_book.slot_count:
		var spell: Spell = player.spell_book.get_spell(slot)
		if spell == null or not spell.is_ready():
			continue
		var aim: float = spell.data.auto_aim_radius
		var reach: float = aim * profile.spell_aim_share if aim > 0.0 else profile.spell_near_distance
		if distance <= reach and _can_see(player, enemy):
			var action: StringName = SpellBook.SLOT_ACTIONS[slot]
			Input.action_press(action)
			_spells_pressed.append(action)
			return


## The dragon (stage 60): keeps the strongest element. When the switch is ready and
## another bar at the first level is fuller than the breathed one, presses the switch
## (one frame); the switch goes to the next element in order, so with three usable
## bars it may take two switches to reach the fullest.
func _handle_dragon() -> void:
	if _dragon_pressed:
		Input.action_release(DragonEssence.SWITCH_ACTION)
		_dragon_pressed = false
		return
	if game.dragon == null or not is_instance_valid(game.dragon) or game.dragon.essence == null:
		return
	var essence: DragonEssence = game.dragon.essence
	if not essence.can_switch():
		return
	var current: int = essence.breath_index()
	var fullest: int = essence.fullest_index()
	if fullest < 0 or fullest == current:
		return
	if current >= 0 and essence.fills[fullest] <= essence.fills[current] + DragonEssence.EPSILON:
		return
	Input.action_press(DragonEssence.SWITCH_ACTION)
	_dragon_pressed = true


func _release_spells() -> void:
	for action: StringName in _spells_pressed:
		Input.action_release(action)
	_spells_pressed.clear()


# --- moving --------------------------------------------------------------

func _direction_along_path(player: Player, goal: Vector2, delta: float) -> Vector2:
	_repath_time_left -= delta
	if _repath_time_left <= 0.0:
		_repath_time_left = repath_interval
		# Not looking where it goes: straight at the goal, over whatever lies there.
		_walk_straight = _rng.randf() < profile.hazard_blind_chance
		_path = PackedVector2Array() if _walk_straight else _find_path(player, goal)
		_path_index = 1
	while _path_index < _path.size() and player.global_position.distance_to(_path[_path_index]) <= waypoint_reach:
		_path_index += 1
	_waiting_for_spikes = _path_index < _path.size() and _must_wait_for_spikes(player)
	if _waiting_for_spikes:
		return Vector2.ZERO
	if _path_index < _path.size():
		return player.global_position.direction_to(_path[_path_index])
	if player.global_position.distance_to(goal) > waypoint_reach:
		var direction: Vector2 = player.global_position.direction_to(goal)
		# The path ends at the edge when the goal hangs over a pit (stage 48: a spore bat
		# flying over it): wait there instead of walking in after it.
		var ahead: Vector2 = player.global_position + direction * minf(player.global_position.distance_to(goal),
				float(game.level.theme.tile_size) * 0.5)
		if not _walk_straight and game.level.cell_type_at(ahead) == LevelGrid.Cell.PIT:
			return Vector2.ZERO
		return direction
	return Vector2.ZERO


## The grid path to the goal round the floor dangers it has read (stage 52); the plain
## path if there is no way round them (the goal stands in one: it waits at the edge).
func _find_path(player: Player, goal: Vector2) -> PackedVector2Array:
	var avoid: Array[Vector2i] = _floor_dangers.avoid_cells(game.level, player.hurtbox.collision_layer)
	if not avoid.is_empty():
		var round_them: PackedVector2Array = game.level.find_path(player.global_position, goal, avoid)
		if not round_them.is_empty():
			return round_them
	return game.level.find_path(player.global_position, goal)


## Before stepping onto timed spikes the bot waits until every spiked cell ahead on its
## path stays down while it walks over it (plus a safety margin). It never stops on the
## spikes themselves. A careless bot misjudges the moment by up to spike_timing_error.
func _must_wait_for_spikes(player: Player) -> bool:
	var level: Level = game.level
	if level.grid.get_cell(level.cell_at(player.global_position)) == LevelGrid.Cell.SPIKES_TIMED:
		_spike_error_drawn = false
		return false
	var speed: float = maxf(player.move_speed, 1.0)
	var half_cell: float = level.theme.tile_size * 0.5
	var walked: float = 0.0
	var from: Vector2 = player.global_position
	var crossing: Array[Array] = []
	for i in range(_path_index, _path.size()):
		var point: Vector2 = _path[i]
		walked += from.distance_to(point)
		from = point
		var cell: Vector2i = level.cell_at(point)
		if level.grid.get_cell(cell) == LevelGrid.Cell.SPIKES_TIMED:
			crossing.append([cell, maxf(walked - half_cell * 2.0, 0.0) / speed, (walked + half_cell * 2.0) / speed])
		elif not crossing.is_empty() or walked > SPIKE_LOOKAHEAD + half_cell * 2.0:
			break
	if crossing.is_empty() or float(crossing[0][1]) * speed > SPIKE_LOOKAHEAD:
		_spike_error_drawn = false
		return false
	if not _spike_error_drawn:
		_spike_error_drawn = true
		_spike_error = _rng.randf_range(-profile.spike_timing_error, profile.spike_timing_error)
	for entry: Array in crossing:
		if not level.are_timed_spikes_down_during(entry[0], float(entry[1]) + _spike_error - SPIKE_SAFETY,
				float(entry[2]) + _spike_error + SPIKE_SAFETY):
			return true
	_spike_error_drawn = false
	return false


## Turns the direction a little at random, so the bot does not move perfectly.
func _jitter(direction: Vector2, delta: float) -> Vector2:
	if direction.is_zero_approx() or profile.move_jitter_degrees <= 0.0:
		return direction
	_jitter_time_left -= delta
	if _jitter_time_left <= 0.0:
		_jitter_time_left = profile.jitter_interval
		_jitter_angle = deg_to_rad(_rng.randf_range(-profile.move_jitter_degrees, profile.move_jitter_degrees))
	return direction.rotated(_jitter_angle)


func _move(_player: Player, direction: Vector2) -> void:
	for action: StringName in MOVE_ACTIONS:
		Input.action_release(action)
	if direction.x < 0.0:
		Input.action_press(&"move_left", -direction.x)
	elif direction.x > 0.0:
		Input.action_press(&"move_right", direction.x)
	if direction.y < 0.0:
		Input.action_press(&"move_up", -direction.y)
	elif direction.y > 0.0:
		Input.action_press(&"move_down", direction.y)


## Presses interact for one frame when a weapon lies near and either a slot is free
## or it hits harder than the weapon in hand (a rarer one).
func _handle_interact(player: Player) -> void:
	if Input.is_action_pressed(&"interact"):
		Input.action_release(&"interact")
	elif is_instance_valid(player.interaction_target) and player.interaction_target is WeaponPickup \
			and wants_weapon(player, (player.interaction_target as WeaponPickup).weapon_data):
		Input.action_press(&"interact")


## The bot only takes weapons (no scrolls or shrines): a free slot, or a harder hitter.
func wants_weapon(player: Player, lying: WeaponData) -> bool:
	if lying == null:
		return false
	if player.get_weapon_slots().size() < Player.WEAPON_SLOT_COUNT:
		return true
	return player.weapon != null and lying.get_damage_multiplier() > player.weapon.data.get_damage_multiplier()


func _set_attack(pressed: bool) -> void:
	if pressed == _is_attack_held:
		return
	_is_attack_held = pressed
	_attack_held_time = 0.0
	if pressed:
		Input.action_press(&"attack")
	else:
		Input.action_release(&"attack")


func _release_everything() -> void:
	_release_spells()
	if _dragon_pressed:
		Input.action_release(DragonEssence.SWITCH_ACTION)
		_dragon_pressed = false
	Input.action_release(&"interact")
	Input.action_release(&"skill")
	_skill_pressed_last_frame = false
	for action: StringName in MOVE_ACTIONS:
		Input.action_release(action)
	_set_attack(false)


# --- looking around ------------------------------------------------------

## The enemy with the shortest walk from the bot (or one already next to it), or null.
func _nearest_reachable_enemy(player: Player) -> Enemy:
	var enemies: Array[Node2D] = []
	enemies.assign(game.get_enemies())
	return _nearest_by_walk(player, enemies, _target) as Enemy


## The health pack with the shortest walk (not one behind a sealed arena door), or null.
func _nearest_reachable_health_pack(player: Player) -> HealthPack:
	var packs: Array[Node2D] = []
	for pickup: Pickup in game.get_pickups():
		if pickup is HealthPack:
			packs.append(pickup)
	var current: HealthPack = _pack_goal if is_instance_valid(_pack_goal) else null
	return _nearest_by_walk(player, packs, current) as HealthPack


## The nearest coin or shut chest worth the walk, or null. One it cannot get within
## LOOT_TIME is left alone. Called every physics frame while it is looting.
func _find_loot(player: Player) -> Pickup:
	if is_instance_valid(_loot_goal) and not _loot_goal.is_queued_for_deletion() and not _is_open_chest(_loot_goal):
		_loot_time += get_physics_process_delta_time()
		if _loot_time < LOOT_TIME:
			return _loot_goal
		_loot_given_up[_loot_goal.get_instance_id()] = true
	_loot_goal = null
	_loot_time = 0.0
	var around: Array[Node2D] = []
	for pickup: Pickup in game.get_pickups():
		if (pickup is Coin or pickup is Chest) and not _is_open_chest(pickup) and not _loot_given_up.has(pickup.get_instance_id()):
			around.append(pickup)
	_loot_goal = _nearest_by_walk(player, around, null) as Pickup
	return _loot_goal


func _is_open_chest(pickup: Pickup) -> bool:
	return pickup is Chest and (pickup as Chest).is_open


## The node the bot can reach by the shortest walk, or null if it can reach none.
## Walking distance, not straight-line distance: two enemies on opposite sides of a
## wall can swap places as "nearest by straight line" at every step, and the bot then
## walks back and forth between them forever. Walking towards the nearest node along
## its path keeps it the nearest. The current goal (keep) also wins near-ties.
func _nearest_by_walk(player: Player, nodes: Array[Node2D], keep: Node2D) -> Node2D:
	var from: Vector2 = player.global_position
	nodes.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return from.distance_squared_to(a.global_position) < from.distance_squared_to(b.global_position))
	var tile: float = float(game.level.theme.tile_size)
	var best: Node2D = null
	var best_length: float = INF
	for node: Node2D in nodes:
		var straight: float = from.distance_to(node.global_position)
		# A walk is never shorter than the straight line (up to the cell rounding and
		# the bonus of the current goal), so the farther nodes cannot win any more.
		if straight - KEEP_GOAL_MARGIN - tile >= best_length:
			break
		var length: float = straight if straight <= tile * 2.0 else _walk_length(from, node.global_position)
		if node == keep:
			length -= KEEP_GOAL_MARGIN
		if length < best_length:
			best_length = length
			best = node
	return best


## Length of the walkable path between two points in pixels, INF when there is none.
func _walk_length(from: Vector2, to: Vector2) -> float:
	var path: PackedVector2Array = game.level.find_path(from, to)
	if path.is_empty():
		return INF
	var length: float = 0.0
	for i in range(1, path.size()):
		length += path[i - 1].distance_to(path[i])
	return length


## True if every tile along the line, up to the given distance, is plain floor.
func _is_safe_line(from: Vector2, direction: Vector2, distance: float) -> bool:
	var step: float = float(game.level.theme.tile_size) * 0.5
	var travelled: float = step
	while travelled <= distance + step:
		if game.level.cell_type_at(from + direction * travelled) != LevelGrid.Cell.FLOOR:
			return false
		travelled += step
	return true


func _can_see(player: Player, enemy: Enemy) -> bool:
	var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
			player.global_position, enemy.global_position, player.aim_wall_mask)
	return player.get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


## A boss's reward (stage 55, step 3c): the bot takes one at random from its own
## generator, without the screen (it would pause the run).
func choose_boss_reward(offers: Array[BossRewardData]) -> BossRewardData:
	if offers.is_empty():
		return null
	return offers[_rng.randi_range(0, offers.size() - 1)]
