class_name DragonEssence
extends RefCounted
## The dragon's four essence bars and the rules on them (stage 60), without any scene,
## so they are tested headless. Numbers come from a DragonConfig.
## - Each bar holds 0 to max_fill; all four together at most capacity. Essence over the
##   total takes from the other bars that are not full, in proportion to how full they
##   are: a full bar keeps its fill, so the second bar of a fusion can grow (stage 61).
## - The dragon breathes the selected element; with none selected (or the selected bar
##   fallen under the first level) it takes the fullest bar that reaches the first level.
## - The switch moves to the next element in order whose bar reaches the first level;
##   then it waits switch_cooldown seconds.
## - Two full bars start a fusion: for fusion_duration seconds the dragon breathes the
##   fused spell of the pair (the fusion table); both bars stay full and the switch is
##   closed, then both drop to fusion_reset_fill. With three full bars the two that
##   received essence last fuse.
## - Fusion memory (config.fusion_chains, stage 61): after a fusion the dragon remembers
##   its spell. If the next fusion's spell and the remembered one are a pair of the
##   fusion table, the dragon breathes their merged spell instead (lava, then lightning
##   = volcanic lightning) and the memory is spent.

signal essence_added(element: StringName, amount: float)
signal switched(element: StringName)
signal fusion_started(first: StringName, second: StringName)
signal fusion_ended(first: StringName, second: StringName)

const EPSILON: float = 0.001
## The Input Map action of the switch (key Q, the HUD's button; the bot presses it too).
const SWITCH_ACTION: StringName = &"dragon_switch"

var config: DragonConfig = null
## Fill of each bar, in the order of config.elements.
var fills: PackedFloat32Array = PackedFloat32Array()

## Selected element (index), -1 = the fullest is taken.
var _selected: int = -1
var _switch_left: float = 0.0
## When each bar last received essence (a counter), for the choice among three full bars.
var _received: PackedInt64Array = PackedInt64Array()
var _receive_count: int = 0
## The fusing pair (indices, -1 = no fusion) and its seconds left.
var _fusion: Vector2i = Vector2i(-1, -1)
var _fusion_left: float = 0.0
## The spell breathed during the fusion (the pair's, or the chained one), and whether
## it came from the memory.
var _fusion_spell: SpellData = null
var _fusion_chained: bool = false
## The spell of the last fusion, null when none or spent by a chain.
var _memory: SpellData = null


func _init(dragon_config: DragonConfig) -> void:
	config = dragon_config
	var count: int = config.elements.size()
	fills.resize(count)
	_received.resize(count)
	for i in count:
		fills[i] = clampf(config.start_fill[i] if i < config.start_fill.size() else 0.0, 0.0, config.max_fill)


func element_count() -> int:
	return fills.size()


func fill_of(element: StringName) -> float:
	var index: int = config.index_of(element)
	return fills[index] if index >= 0 else 0.0


func total() -> float:
	var sum: float = 0.0
	for fill: float in fills:
		sum += fill
	return sum


## The element (index) with the emptiest bar, the first in order on a tie; the fusing
## bars do not count. What a merchant's vial holds (stage 63).
func emptiest_index() -> int:
	var best: int = -1
	for i in fills.size():
		if not _is_fusing_bar(i) and (best < 0 or fills[i] < fills[best] - EPSILON):
			best = i
	return best


## Adds essence to one bar. Over the capacity it takes from the other bars (not full,
## not the fusing pair) in proportion to their fill; a full bar takes nothing and gives
## nothing. Returns what was added.
func add_essence(element: StringName, amount: float) -> float:
	var index: int = config.index_of(element)
	if index < 0 or amount <= 0.0 or _is_fusing_bar(index):
		return 0.0
	var added: float = minf(amount, config.max_fill - fills[index])
	if added <= EPSILON:
		return 0.0
	var overflow: float = total() + added - config.capacity
	if overflow > EPSILON:
		var others: float = 0.0
		for i in fills.size():
			if _gives_essence(i, index):
				others += fills[i]
		var taken: float = minf(overflow, others)
		added -= overflow - taken
		if taken > EPSILON:
			for i in fills.size():
				if _gives_essence(i, index):
					fills[i] = maxf(fills[i] - taken * fills[i] / others, 0.0)
	if added <= EPSILON:
		return 0.0
	fills[index] = minf(fills[index] + added, config.max_fill)
	_receive_count += 1
	_received[index] = _receive_count
	# The choice is made when a bar first reaches the first level, not when asked.
	breath_index()
	essence_added.emit(element, added)
	_check_fusion()
	return added


## True when essence of this element would not be wasted now: its bar is neither full nor
## fusing. Orbs wait on the floor until then (stage 62).
func can_take(element: StringName) -> bool:
	var index: int = config.index_of(element)
	return index >= 0 and not _is_fusing_bar(index) and fills[index] < config.max_fill - EPSILON


## Sets a bar to a value (the proving ground's buttons), keeping the capacity by taking
## from the other bars like essence does.
func set_fill(element: StringName, value: float) -> void:
	var index: int = config.index_of(element)
	if index < 0 or _is_fusing_bar(index):
		return
	value = clampf(value, 0.0, config.max_fill)
	if value <= fills[index]:
		fills[index] = value
		return
	add_essence(element, value - fills[index])


## Counts down the switch and the fusion. Call every physics frame.
func update(delta: float) -> void:
	_switch_left = maxf(_switch_left - delta, 0.0)
	if is_fusing():
		_fusion_left -= delta
		if _fusion_left <= 0.0:
			_end_fusion()


## The element the dragon breathes now (index), -1 when no bar reaches the first level.
## During a fusion: the first of the pair (the breath is the fused spell, breath_spell()).
func breath_index() -> int:
	if is_fusing():
		return _fusion.x
	if _selected >= 0 and fills[_selected] >= config.switch_threshold() - EPSILON:
		return _selected
	_selected = fullest_index()
	return _selected


func breath_element() -> StringName:
	var index: int = breath_index()
	return config.elements[index] if index >= 0 else &""


## The fullest bar that reaches the first level (the first in order on a tie), or -1.
func fullest_index() -> int:
	var best: int = -1
	for i in fills.size():
		if fills[i] >= config.switch_threshold() - EPSILON and (best < 0 or fills[i] > fills[best] + EPSILON):
			best = i
	return best


## The spell the dragon breathes now and its level and power: the fused spell during a
## fusion (config.fusion_level, full power), else the element's spell at its bar's
## level and power. {} when it cannot breathe.
func breath() -> Dictionary:
	if is_fusing():
		if _fusion_spell != null:
			return {"spell": _fusion_spell, "level": config.fusion_level, "power": config.power_at(config.max_fill)}
		return {}
	var index: int = breath_index()
	if index < 0 or config.spell_of(index) == null:
		return {}
	return {"spell": config.spell_of(index), "level": maxi(config.level_at(fills[index]), 1), "power": config.power_at(fills[index])}


func can_switch() -> bool:
	return not is_fusing() and _switch_left <= 0.0 and _next_index() >= 0


## The element a switch would move to (-1 if none), for the HUD's button.
func next_index() -> int:
	return _next_index()


## Moves to the next element in order whose bar reaches the first level. False when the
## switch waits, a fusion is on, or there is no other such element.
func try_switch() -> bool:
	if not can_switch():
		return false
	_selected = _next_index()
	_switch_left = config.switch_cooldown
	switched.emit(config.elements[_selected])
	return true


func switch_time_left() -> float:
	return _switch_left


## The next element after the breathed one (in order, wrapping) that reaches the first
## level, -1 if none.
func _next_index() -> int:
	var current: int = breath_index()
	if current < 0:
		# No bar reaches the first level: nothing to switch to.
		return -1
	var count: int = fills.size()
	for step in range(1, count):
		var index: int = (current + step) % count
		if fills[index] >= config.switch_threshold() - EPSILON:
			return index
	return -1


func is_fusing() -> bool:
	return _fusion.x >= 0


func fusion_time_left() -> float:
	return maxf(_fusion_left, 0.0) if is_fusing() else 0.0


## The fusing pair as element ids, [] without a fusion.
func fusion_pair() -> Array[StringName]:
	if not is_fusing():
		return []
	return [config.elements[_fusion.x], config.elements[_fusion.y]]


## The recipe of the fusing pair in the fusion table, null without a fusion.
func fusion_recipe() -> FusionRecipe:
	if not is_fusing():
		return null
	return recipe_for(_fusion.x, _fusion.y)


## The spell breathed during the fusion (a chain's merged spell after a remembered
## one), null without a fusion.
func fusion_spell() -> SpellData:
	return _fusion_spell if is_fusing() else null


## True while the fusion is a chain (it spent the memory).
func is_chained_fusion() -> bool:
	return is_fusing() and _fusion_chained


## The remembered spell of the last fusion, null when none (or fusion_chains is off).
func fusion_memory() -> SpellData:
	return _memory


## The recipe merging the spells of two elements, null if the table has none.
func recipe_for(first: int, second: int) -> FusionRecipe:
	var a: SpellData = config.spell_of(first)
	var b: SpellData = config.spell_of(second)
	if a == null or b == null or config.fusions == null:
		return null
	return config.fusions.find(a.id, b.id)


## The bars as {element: fill}, for the log and the director.
func to_dictionary() -> Dictionary:
	var result: Dictionary = {}
	for i in fills.size():
		result[String(config.elements[i])] = snappedf(fills[i], 0.1)
	return result


func _is_fusing_bar(index: int) -> bool:
	return is_fusing() and (index == _fusion.x or index == _fusion.y)


## True if bar i gives essence when bar receiver goes over the capacity: not the
## receiver, not fusing, not full.
func _gives_essence(i: int, receiver: int) -> bool:
	return i != receiver and not _is_fusing_bar(i) and fills[i] < config.max_fill - EPSILON


## Two or more full bars start a fusion of the two that received essence last.
func _check_fusion() -> void:
	if is_fusing():
		return
	var full: Array[int] = []
	for i in fills.size():
		if fills[i] >= config.max_fill - EPSILON:
			full.append(i)
	if full.size() < 2:
		return
	full.sort_custom(func(a: int, b: int) -> bool: return _received[a] > _received[b])
	# In the order of the elements, so a pair always reads the same (fire + water).
	var pair: Vector2i = Vector2i(mini(full[0], full[1]), maxi(full[0], full[1]))
	var recipe: FusionRecipe = recipe_for(pair.x, pair.y)
	if recipe == null or recipe.result == null:
		return
	_fusion = pair
	_fusion_left = config.fusion_duration
	_fusion_spell = recipe.result
	_fusion_chained = false
	var chain: FusionRecipe = _chain_with_memory(recipe.result)
	if chain != null:
		_fusion_spell = chain.result
		_fusion_chained = true
		_memory = null
	fusion_started.emit(config.elements[pair.x], config.elements[pair.y])


func _end_fusion() -> void:
	var pair: Vector2i = _fusion
	_fusion = Vector2i(-1, -1)
	_fusion_left = 0.0
	# A chain spends the memory; a plain fusion is remembered for the next one.
	if config.fusion_chains and not _fusion_chained:
		_memory = _fusion_spell
	_fusion_spell = null
	_fusion_chained = false
	fills[pair.x] = minf(config.fusion_reset_fill, config.max_fill)
	fills[pair.y] = minf(config.fusion_reset_fill, config.max_fill)
	_selected = -1
	fusion_ended.emit(config.elements[pair.x], config.elements[pair.y])


## The recipe merging the remembered spell with this fusion's spell, null if there is
## no memory, the chains are off or the table has no such pair.
func _chain_with_memory(spell: SpellData) -> FusionRecipe:
	if not config.fusion_chains or _memory == null or config.fusions == null:
		return null
	var chain: FusionRecipe = config.fusions.find(_memory.id, spell.id)
	return chain if chain != null and chain.result != null else null
