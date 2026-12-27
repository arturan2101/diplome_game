class_name BotTrader
extends RefCounted
## What a bot buys from the glade's merchant (stage 65). Until then bots passed him by, so
## simulated runs of the full game had no spells, few weapons and unspent coins, and were
## no guide for balancing it. A fixed order and no random numbers: healing when badly hurt,
## then what makes it stronger, then healing again. The clean series has no merchants.

## Below the first share of health healing comes before everything, below the second it is
## worth the coins that are left.
const HURT_BADLY: float = 0.5
const HURT: float = 0.85
## Goods worth buying to a bot, best first (charms, keys and dice are for explorers).
const GOODS: Array[StringName] = [&"whetstone", &"essence", &"elixir"]


## The next offer the bot buys with these coins, or null when it is done.
static func choose(offers: Array[ShopOffer], coins: int, player: Player, bot: BotPlayer) -> ShopOffer:
	var best: ShopOffer = null
	var best_rank: int = 0
	for offer: ShopOffer in offers:
		if offer.sold or offer.price > coins or not offer.is_available(player.spell_book):
			continue
		var rank: int = _rank(offer, player, bot)
		if rank > best_rank:
			best = offer
			best_rank = rank
	return best


## How much the bot wants it; 0 = not at all.
static func _rank(offer: ShopOffer, player: Player, bot: BotPlayer) -> int:
	var health: float = float(player.health.hp) / maxf(player.health.max_hp, 1.0)
	match offer.kind:
		ShopOffer.Kind.HEAL:
			if health < HURT_BADLY:
				return 100
			return 10 if health < HURT else 0
		ShopOffer.Kind.FUSION:
			return 90
		ShopOffer.Kind.WEAPON:
			return 80 if bot.wants_weapon(player, offer.weapon) else 0
		ShopOffer.Kind.SPELL:
			# Never one in place of another: that needs a screen.
			return 70 if player.spell_book.check_learn(offer.spell) == SpellBook.LearnResult.LEARNED else 0
		ShopOffer.Kind.SPELL_LEVEL:
			return 60
		ShopOffer.Kind.GOODS:
			var place: int = GOODS.find(offer.goods)
			return 50 - place if place >= 0 else 0
	return 0
