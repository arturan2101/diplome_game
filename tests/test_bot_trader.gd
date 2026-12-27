extends TestCase
## Headless test for the bot's shopping on the glade (stage 65): what it buys first, what
## it leaves alone, and that a whole purchase takes the coins and is logged.

const GAME_SCENE: String = "res://main/main.tscn"


func run() -> void:
	var write_was: bool = Telemetry.write_enabled
	Telemetry.write_enabled = false
	GameManager.config = GameManager.load_config("full")
	GameManager.start_run(66)
	var game: Game = (load(GAME_SCENE) as PackedScene).instantiate() as Game
	game.death_screen_enabled = false
	add_child(game)
	await physics_frames(2)
	var bot: BotPlayer = game.add_bot(BotPlayer.load_profile("mid"))
	var player: Player = game.player
	var heal: ShopOffer = _offer(ShopOffer.Kind.HEAL, 5)
	heal.heal_amount = 40
	var spell: ShopOffer = _offer(ShopOffer.Kind.SPELL, 9)
	spell.spell = load("res://combat/spells/fireball.tres") as SpellData
	var charm: ShopOffer = _offer(ShopOffer.Kind.GOODS, 1)
	charm.goods = &"charm"
	var elixir: ShopOffer = _offer(ShopOffer.Kind.GOODS, 3)
	elixir.goods = &"elixir"
	elixir.goods_amount = 10
	var offers: Array[ShopOffer] = [charm, heal, elixir, spell]
	check(BotTrader.choose(offers, 100, player, bot) == spell, "in good health a new spell comes first")
	check(BotTrader.choose(offers, 8, player, bot) == elixir, "then what it can pay for")
	player.health.hp = 20
	check(BotTrader.choose(offers, 100, player, bot) == heal, "badly hurt it heals first")
	check(BotTrader.choose([charm] as Array[ShopOffer], 100, player, bot) == null, "a charm is not for a bot")
	var merchant: Merchant = Merchant.new()
	merchant.offers = offers
	GameManager.add_coins(15 - GameManager.coins)
	game._trade_as_bot(merchant)
	check(heal.sold and spell.sold and not elixir.sold and not charm.sold and GameManager.coins == 1
			and player.health.hp == 60 and player.spell_book.level_of(&"fireball") == 1,
			"it buys as long as the coins last: %d left" % GameManager.coins)
	var record: Dictionary = Telemetry.end_section(false)
	check(record.get("purchases") == ["heal", "fireball_1"], "the purchases are logged %s" % [record.get("purchases")])
	merchant.free()
	game.queue_free()
	GameManager.config = GameManager.DEFAULT_CONFIG
	Telemetry.write_enabled = write_was
	await physics_frames(3)


func _offer(kind: ShopOffer.Kind, price: int) -> ShopOffer:
	var offer: ShopOffer = ShopOffer.new()
	offer.kind = kind
	offer.price = price
	return offer
