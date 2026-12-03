extends TestCase
## Headless test for stage 55, step 3a: the cards show the damage a hit really does.
## The weapon card counts the player's own damage bonus (the camp's skill) and names it;
## a spell's damage line shows its base damage and, with the spell power, the number
## that floats over an enemy (without a critical hit).

const PLAYER_SCENE: String = "res://actors/player/player.tscn"
const SWORD: String = "res://combat/weapons/sword.tres"
const CROSSBOW: String = "res://combat/weapons/crossbow.tres"
const PLASMA: String = "res://combat/spells/plasma.tres"
const METEOR: String = "res://combat/spells/meteor.tres"
const VINES: String = "res://combat/spells/vines.tres"
const BONUS: float = 1.16
const POWER: float = 2.25


func run() -> void:
	await _test_weapons()
	await _test_spells()


func _test_weapons() -> void:
	var player: Player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	add_child(player)
	await physics_frames(2)
	player.damage_bonus = BONUS
	var crossbow: CrossbowWeaponData = load(CROSSBOW) as CrossbowWeaponData
	player.add_weapon(crossbow)
	player.weapon.crit_chance = 0.0
	var hit: int = player.weapon.make_hit(crossbow.damage).amount
	check(_line(crossbow.get_card_stats(BONUS), "Damage") == hit,
			"the crossbow card shows the damage of a hit with the bonus (%d)" % hit)
	var sword: MeleeWeaponData = load(SWORD) as MeleeWeaponData
	player.add_weapon(sword)
	player.weapon.crit_chance = 0.0
	var total: float = 0.0
	for step: MeleeAttackStep in sword.combo:
		total += player.weapon.make_hit(step.damage).amount
	var mean: float = total / sword.combo.size()
	check(absf(_line(sword.get_card_stats(BONUS), "Damage") - mean) <= 0.5,
			"the sword card shows its average hit with the bonus (%.1f, hits average %.1f)" % [_line(sword.get_card_stats(BONUS), "Damage"), mean])
	check(_line(sword.get_card_stats(BONUS), "Damage") > _line(sword.get_card_stats(), "Damage"), "the bonus raises the number")
	var card: WeaponCard = WeaponCard.new()
	add_child(card)
	card.show_weapon(crossbow, sword, BONUS)
	var bonus_row: bool = false
	for row: PackedStringArray in card.get_rows():
		bonus_row = bonus_row or (row[0] == "Bonus" and row[1] == "+16%")
	check(bonus_row, "the card names the bonus (+16%)")
	card.show_weapon(crossbow, sword)
	var no_bonus: bool = true
	for row: PackedStringArray in card.get_rows():
		no_bonus = no_bonus and row[0] != "Bonus"
	check(no_bonus, "without a bonus there is no bonus row")
	card.queue_free()
	player.queue_free()
	await physics_frames(2)


func _test_spells() -> void:
	var player: Player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	add_child(player)
	await physics_frames(2)
	player.spell_power = POWER
	var plasma: FireballData = load(PLASMA) as FireballData
	player.spell_book.learn(plasma)
	player.spell_book.learn(plasma)
	var spell: Spell = player.spell_book.get_spell(0)
	var real: int = spell.spell_damage(plasma.damage)
	var text: String = plasma.damage_text(spell.level, POWER)
	check(spell.level == 2 and text == "%d -> %d (+125%%)" % [plasma.card_damage(2), real],
			"plasma level 2 shows its base and the damage it does with the power: %s (a hit: %d)" % [text, real])
	check(plasma.damage_text(1, 1.0) == "%d dmg" % plasma.card_damage(1), "at power 1 only the damage")
	var meteor: ZoneData = load(METEOR) as ZoneData
	var vines: ZoneData = load(VINES) as ZoneData
	check(meteor.card_damage(1) == meteor.impact_damage[0] and vines.card_damage(1) == vines.tick_damage[0],
			"the meteor shows its impact, the vines a tick")
	check(meteor.damage_text(1, POWER).contains("-> %d " % meteor.scaled(POWER).impact_damage[0]),
			"the meteor's line matches its scaled impact (%s)" % meteor.damage_text(1, POWER))
	var offer: ShopOffer = ShopOffer.new()
	offer.kind = ShopOffer.Kind.SPELL_LEVEL
	offer.spell = plasma
	offer.spell_level = 3
	check(offer.get_damage_text(POWER) == plasma.damage_text(3, POWER) and offer.get_damage_text(POWER) != "",
			"the merchant's level offer shows the damage of that level (%s)" % offer.get_damage_text(POWER))
	offer.kind = ShopOffer.Kind.HEAL
	check(offer.get_damage_text(POWER) == "", "a health offer has no damage line")
	player.queue_free()
	await physics_frames(2)


func _line(stats: Array[Dictionary], line_name: String) -> float:
	for line: Dictionary in stats:
		if line["name"] == line_name:
			return float(line["value"])
	return -1.0
