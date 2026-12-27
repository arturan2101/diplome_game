class_name Camp
extends Node2D
## The camp at the entrance to the ruins, between runs (stage 34; only with the progress
## between runs on). The player walks around a grass clearing under the cliffs: the
## arch in the cliff starts a run, the skill altar opens the permanent skills (stage 35),
## the shelf of books the spell unlocks (stage 36); a campfire and a tent for the look.
## Stage 56: the starting weapon is taken from the weapon rack and the basic skill chosen
## at the training post (a dummy to try them on stands by it), the mirror sells and
## dresses skins; crates, benches, lanterns, banners and small things on the grass fill
## the clearing.
## The clearing is a hand-made map (camp/camp_map.txt) drawn by the real Level code
## with the camp tiles. Stage 63: the dragon's nest; an egg until the first boss has fallen,
## then the player picks a dragon to take along (or goes alone).
## Letters in the map put things on cells.

## The altar or the shelf was used (their screens listen).
signal skills_requested
signal spells_requested
## The player went through the arch: a new run starts.
signal entered_ruins

const GAME_SCENE: String = "res://main/main.tscn"
## Letters of the map: a thing standing on that cell (the cell itself is floor),
## and ":" a cell of the dirt path.
const MARK_ENTRANCE: String = "E"
const MARK_FIRE: String = "F"
const MARK_TENT: String = "T"
const MARK_ALTAR: String = "A"
const MARK_SHELF: String = "S"
const MARK_START: String = "P"
const MARK_RACK: String = "W"
const MARK_POST: String = "D"
const MARK_MIRROR: String = "M"
const MARK_NEST: String = "N"
## Things for the look (several of each): crates, a bench, a lantern, a banner, a
## woodpile, a pot over embers, rocks (solid), and small decor on the grass (not solid).
const DECOR_MARKS: Dictionary = {
	"c": "crates_barrels", "b": "log_bench", "l": "lantern_post", "n": "banner_pole",
	"w": "woodpile", "o": "cooking_pot", "r": "camp_rocks",
}
const SMALL_DECOR_MARK: String = "d"
const ART_DIR: String = "res://assets/art/level/"
const MARK_PATH: String = ":"
const WALL_CHAR: String = "#"
const COVER_CHAR: String = "%"

@export var level: Level
@export var player: Player
@export var hud: Hud
@export_file("*.txt") var map_path: String = "res://camp/camp_map.txt"
@export_group("Look")
@export var entrance_texture: Texture2D = preload("res://assets/art/level/ruins_entrance.png")
@export var campfire_texture: Texture2D = preload("res://assets/art/level/campfire.png")
@export var campfire_frames: int = 4
@export var tent_texture: Texture2D = preload("res://assets/art/level/tent.png")
@export var altar_texture: Texture2D = preload("res://assets/art/level/altar.png")
@export var altar_frames: int = 4
@export var shelf_texture: Texture2D = preload("res://assets/art/level/spell_shelf.png")
## Warm glow of the campfire (additive).
@export var fire_light: Texture2D = preload("res://assets/art/fx/light_torch.png")
@export var fire_light_color: Color = Color(1.0, 0.6, 0.3, 0.2)
@export var fire_light_scale: float = 2.0
@export_flags_2d_physics var solid_layer: int = 1
## Change to the game scene when the player enters the ruins (tests turn it off).
@export var change_scene_on_enter: bool = true
## The permanent skills the altar sells (stage 35) and the spells the shelf unlocks
## (stage 36).
@export var perk_tree: PerkTree = preload("res://progression/perks.tres")
@export var spell_pool: SpellPool = preload("res://combat/spells/spell_pool.tres")
## Stage 56: the starting weapons and skills, the skins of the mirror, and the dummy to
## try weapons on.
@export var loadout: LoadoutOptions = preload("res://camp/loadout_options.tres")
@export var skin_catalog: SkinCatalog = preload("res://progression/skins.tres")
@export var dummy_scene: PackedScene = preload("res://actors/enemies/training_dummy.tscn")
## Frames of the strips of the things for the look (1 = a still picture).
@export var decor_frames: Dictionary = {"lantern_post": 4, "banner_pole": 4, "cooking_pot": 4, "dragon_nest_egg": 4}
@export var small_decor_variants: int = 8
## The egg in the nest: seconds it lies still, and seconds a frame of its rocking lasts.
@export var egg_rest_time: float = 1.5
@export var egg_frame_time: float = 0.12
## The nest's choice: dragons side by side, and the size of their pictures.
@export var nest_columns: int = 2
@export var nest_icon_size: Vector2 = Vector2(34.0, 30.0)
## The dragon's numbers and looks, for the nest.
@export var dragon_config: DragonConfig = preload("res://combat/dragon/dragon_config.tres")

## The altar's and the shelf's screens, made in code.
var skill_screen: SkillTreeScreen = null
var shelf_screen: SpellShelfScreen = null

## Cells of the letters in the map: {letter: cell} (the last one of a letter), and every
## cell of each decor letter: {letter: [cells]}.
var marks: Dictionary = {}
var decor_cells: Dictionary = {}
var entrance: CampStation = null
var altar: CampStation = null
var shelf: CampStation = null
var rack: CampStation = null
var post: CampStation = null
var mirror: CampStation = null
var nest: CampStation = null
## The nest's picture: the egg, or the empty nest once a dragon is bought.
var _nest_picture: Node2D = null
## The dragon that goes along, flying beside the hero.
var dragon: Dragon = null
var dummy: TrainingDummy = null
## The list the rack, the post and the mirror show.
var choice_screen: CampChoiceScreen = null
## What the list is choosing now: "weapon", "skill", "skin" or "dragon".
var _choosing: String = ""


func _ready() -> void:
	Sound.play_music(&"menu_camp")
	level.build(read_map())
	player.add_weapon(GameManager.starting_weapon)
	player.set_skill(GameManager.starting_skill)
	player.teleport(level.cell_center(marks.get(MARK_START, Vector2i.ONE)))
	hud.bind_player(player)
	hud.show_camp()
	_place_things()
	_update_dragon()
	skill_screen = SkillTreeScreen.new()
	skill_screen.name = "SkillTreeScreen"
	add_child(skill_screen)
	skills_requested.connect(func() -> void: skill_screen.open(perk_tree))
	shelf_screen = SpellShelfScreen.new()
	shelf_screen.name = "SpellShelfScreen"
	add_child(shelf_screen)
	spells_requested.connect(func() -> void: shelf_screen.open(spell_pool))
	choice_screen = CampChoiceScreen.new()
	choice_screen.name = "CampChoiceScreen"
	add_child(choice_screen)
	choice_screen.chosen.connect(_on_chosen)
	hud.show_banner("The camp at the ruins")


## The map as a LevelGrid; fills marks with the letters' cells.
func read_map() -> LevelGrid:
	var lines: PackedStringArray = FileAccess.get_file_as_string(map_path).strip_edges().split("\n")
	var rows: PackedStringArray = PackedStringArray()
	var paved: Array[Vector2i] = []
	marks.clear()
	decor_cells.clear()
	for y in lines.size():
		var row: String = lines[y].strip_edges(false, true)
		var plain: String = ""
		for x in row.length():
			var letter: String = row[x]
			if letter == WALL_CHAR or letter == COVER_CHAR:
				plain += letter
				continue
			if letter == MARK_PATH:
				paved.append(Vector2i(x, y))
			elif DECOR_MARKS.has(letter) or letter == SMALL_DECOR_MARK:
				if not decor_cells.has(letter):
					decor_cells[letter] = []
				decor_cells[letter].append(Vector2i(x, y))
			elif letter != ".":
				marks[letter] = Vector2i(x, y)
			plain += "."
		rows.append(plain)
	var grid: LevelGrid = LevelGrid.from_text("\n".join(rows))
	for cell: Vector2i in paved:
		grid.paved[cell] = true
	return grid


func _place_things() -> void:
	if marks.has(MARK_ENTRANCE):
		_add_picture(entrance_texture, 1, marks[MARK_ENTRANCE], false)
		entrance = _add_station(marks[MARK_ENTRANCE], "Enter the ruins")
		entrance.used.connect(_on_entrance_used)
	if marks.has(MARK_FIRE):
		_add_picture(campfire_texture, campfire_frames, marks[MARK_FIRE], true)
		_add_glow(marks[MARK_FIRE])
	# The lantern posts glow like the fire, smaller.
	for cell: Vector2i in decor_cells.get("l", []):
		_add_glow(cell, 0.6)
	if marks.has(MARK_TENT):
		_add_picture(tent_texture, 1, marks[MARK_TENT], true)
	if marks.has(MARK_ALTAR):
		_add_picture(altar_texture, altar_frames, marks[MARK_ALTAR], true)
		altar = _add_station(marks[MARK_ALTAR] + Vector2i.DOWN, "Skills at the altar")
		altar.used.connect(_on_altar_used)
	if marks.has(MARK_SHELF):
		_add_picture(shelf_texture, 1, marks[MARK_SHELF], true)
		shelf = _add_station(marks[MARK_SHELF] + Vector2i.DOWN, "Spells on the shelf")
		shelf.used.connect(_on_shelf_used)
	if marks.has(MARK_RACK):
		_add_picture(_art("weapon_rack"), 1, marks[MARK_RACK], true)
		rack = _add_station(marks[MARK_RACK] + Vector2i.DOWN, "Take a weapon")
		rack.used.connect(_on_rack_used)
	if marks.has(MARK_POST):
		_add_picture(_art("training_dummy_camp"), 4, marks[MARK_POST], true)
		post = _add_station(marks[MARK_POST] + Vector2i.DOWN, "Train a skill")
		post.used.connect(_on_post_used)
		_add_dummy(marks[MARK_POST] + Vector2i(2, 1))
	if marks.has(MARK_MIRROR):
		_add_picture(_art("mirror"), 1, marks[MARK_MIRROR], true)
		_add_picture(_art("mirror_glint"), 4, marks[MARK_MIRROR], false)
		mirror = _add_station(marks[MARK_MIRROR] + Vector2i.DOWN, "Look in the mirror")
		mirror.used.connect(_on_mirror_used)
	if marks.has(MARK_NEST):
		_place_nest(marks[MARK_NEST])
	for letter: String in decor_cells:
		for cell: Vector2i in decor_cells[letter]:
			if letter == SMALL_DECOR_MARK:
				_add_small_decor(cell)
			else:
				var art: String = DECOR_MARKS[letter]
				_add_picture(_art(art), int(decor_frames.get(art, 1)), cell, true)


## The nest, where dragons are bought and picked.
func _place_nest(cell: Vector2i) -> void:
	_show_nest(cell)
	nest = _add_station(cell + Vector2i.DOWN, "The dragon's nest")
	nest.used.connect(_on_nest_used)


## The nest's picture: with the egg in it until the first dragon is bought, empty
## afterwards. A drawn placeholder until the art is there.
func _show_nest(cell: Vector2i) -> void:
	if _nest_picture != null:
		_nest_picture.queue_free()
	var art: String = "dragon_nest_empty" if Progress.has_dragon() else "dragon_nest_egg"
	var picture: Texture2D = _art(art)
	if picture != null:
		var sprite: StripSprite = _add_picture(picture, int(decor_frames.get(art, 1)), cell, true)
		if sprite.hframes > 1:
			_rock_egg(sprite)
		_nest_picture = sprite
	else:
		var drawn: DragonNest = DragonNest.new()
		drawn.has_egg = not Progress.has_dragon()
		drawn.position = level.to_local(level.cell_center(cell))
		level.add_child(drawn)
		_nest_picture = drawn


## The egg lies still, rocks once, lies still again.
func _rock_egg(egg: StripSprite) -> void:
	egg.fps = 0.0
	var rocking: Tween = egg.create_tween().set_loops()
	rocking.tween_interval(egg_rest_time)
	for i in range(1, egg.hframes + 1):
		rocking.tween_callback(egg.set_frame.bind(i % egg.hframes))
		rocking.tween_interval(egg_frame_time)


## The dragon chosen at the nest flies beside the hero in the camp.
func _update_dragon() -> void:
	if dragon != null:
		dragon.queue_free()
		dragon = null
	if not Progress.takes_dragon() or not GameManager.config.meta_progression:
		return
	var worn: DragonConfig = dragon_config.duplicate() as DragonConfig
	worn.apply_look(Progress.dragon_look)
	# In the camp it wears its own colours and does not breathe.
	worn.start_fill = PackedFloat32Array()
	dragon = Dragon.new()
	dragon.name = "Dragon"
	dragon.setup(player, worn)
	add_child(dragon)


## A picture of the camp art by name, or null while it is not drawn yet.
func _art(art_name: String) -> Texture2D:
	var path: String = ART_DIR + art_name + ".png"
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## One of the small things on the grass, picked by the cell (the same every time).
func _add_small_decor(cell: Vector2i) -> void:
	var sheet: Texture2D = _art("camp_decor")
	if sheet == null:
		return
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = sheet
	sprite.hframes = maxi(small_decor_variants, 1)
	sprite.frame = posmod(hash(cell), sprite.hframes)
	sprite.position = level.to_local(level.cell_center(cell))
	level.add_child(sprite)


## The dummy to try weapons on, by the training post.
func _add_dummy(cell: Vector2i) -> void:
	if dummy_scene == null or not level.grid.is_walkable(cell):
		return
	dummy = dummy_scene.instantiate() as TrainingDummy
	dummy.position = level.to_local(level.cell_center(cell))
	level.add_child(dummy)
	var picture: Texture2D = _art("training_dummy_camp")
	if picture == null:
		return
	# The camp's straw dummy in place of the placeholder shape.
	(dummy.visual as CanvasItem).visible = false
	var sprite: StripSprite = StripSprite.new()
	sprite.texture = picture
	sprite.hframes = 4
	sprite.fps = 6.0
	sprite.position = Vector2(0.0, 8.0 - picture.get_height() * 0.5)
	dummy.add_child(sprite)
	dummy.visual = sprite


## A picture standing on a cell (its bottom on the cell's bottom), animated if it is a
## strip; solid things get a small body at their foot.
func _add_picture(picture: Texture2D, frames: int, cell: Vector2i, solid: bool) -> StripSprite:
	if picture == null:
		return null
	var sprite: StripSprite = StripSprite.new()
	sprite.texture = picture
	sprite.hframes = maxi(frames, 1)
	sprite.fps = 6.0 if frames > 1 else 0.0
	var size: Vector2 = Vector2(picture.get_width() / maxi(frames, 1), picture.get_height())
	sprite.position = level.to_local(level.cell_center(cell)) + Vector2(0.0, 8.0 - size.y * 0.5)
	level.add_child(sprite)
	if solid:
		var body: StaticBody2D = StaticBody2D.new()
		body.collision_layer = solid_layer
		body.collision_mask = 0
		var shape: CollisionShape2D = CollisionShape2D.new()
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(size.x - 4.0, 10.0)
		shape.shape = rect
		body.add_child(shape)
		body.position = level.to_local(level.cell_center(cell)) + Vector2(0.0, 2.0)
		level.add_child(body)
	return sprite


func _add_glow(cell: Vector2i, size: float = 1.0) -> void:
	if fire_light == null:
		return
	var glow: Sprite2D = Sprite2D.new()
	glow.texture = fire_light
	glow.scale = Vector2.ONE * fire_light_scale * size
	glow.modulate = fire_light_color
	var additive: CanvasItemMaterial = CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = additive
	glow.position = level.to_local(level.cell_center(cell))
	level.add_child(glow)


func _add_station(cell: Vector2i, hint: String) -> CampStation:
	var station: CampStation = CampStation.new()
	station.prompt = hint
	station.position = level.to_local(level.cell_center(cell))
	level.add_child(station)
	return station


func _on_entrance_used(_station: CampStation) -> void:
	player.set_controls_enabled(false)
	GameManager.set_dragon_companion(Progress.takes_dragon())
	GameManager.start_run()
	entered_ruins.emit()
	if not change_scene_on_enter:
		return
	await hud.fade_out()
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_altar_used(_station: CampStation) -> void:
	if skills_requested.get_connections().is_empty():
		hud.show_banner("The altar is quiet for now")
	skills_requested.emit()


func _on_rack_used(_station: CampStation) -> void:
	_choosing = "weapon"
	var options: Array[Dictionary] = []
	for weapon_data: WeaponData in loadout.weapons:
		options.append({"text": weapon_data.display_name, "icon": weapon_data.icon, "value": weapon_data,
				"pressed": weapon_data == GameManager.starting_weapon})
	choice_screen.keep_open = false
	choice_screen.columns = 1
	choice_screen.open("The weapon you set out with", options)


func _on_post_used(_station: CampStation) -> void:
	_choosing = "skill"
	var options: Array[Dictionary] = []
	for skill_data: SkillData in loadout.offered_skills():
		options.append({"text": skill_data.display_name, "icon": skill_data.icon, "value": skill_data,
				"pressed": skill_data == GameManager.starting_skill})
	choice_screen.keep_open = false
	choice_screen.columns = 1
	choice_screen.open("The skill you trained", options)


func _on_nest_used(_station: CampStation) -> void:
	_choosing = "dragon"
	var options: Array[Dictionary] = [{"text": "Go alone: your own spells", "value": Progress.NO_DRAGON, "wide": true,
			"pressed": not Progress.takes_dragon()}]
	for i in dragon_config.looks.size():
		var owned: bool = Progress.owns_dragon(i)
		var state: String = "yours" if owned else "%d shards" % dragon_config.price_of(i)
		options.append({"text": "%s  -  %s" % [dragon_config.look_names[i], state],
				"icon": _dragon_icon(i), "value": i, "pressed": owned and Progress.dragon_look == i,
				"disabled": not owned and dragon_config.price_of(i) > Progress.shards})
	choice_screen.keep_open = false
	choice_screen.columns = nest_columns
	choice_screen.open("Who goes along  -  ruin shards: %d\nA dragon breathes the elements instead of your own spells" % Progress.shards, options)


## The nest's choice: going alone, an owned dragon, or one to buy, which comes along at
## once (the first one leaves the egg).
func _pick_dragon(look: int) -> void:
	if look > Progress.NO_DRAGON and not Progress.owns_dragon(look):
		if not Progress.buy_dragon(look, dragon_config.price_of(look)):
			return
		_show_nest(marks[MARK_NEST])
		hud.show_banner("The %s is yours" % dragon_config.look_names[look].to_lower())
	Progress.choose_dragon(look)
	_update_dragon()


## A dragon's first frame seen from the front, without the empty edges (the frames are of
## different sizes, the bodies are not).
func _dragon_icon(look: int) -> Texture2D:
	var frames: SpriteFrames = dragon_config.looks[look]
	if frames == null or not frames.has_animation(Dragon.FLY_DOWN):
		return null
	var frame: AtlasTexture = frames.get_frame_texture(Dragon.FLY_DOWN, 0) as AtlasTexture
	if frame == null:
		return frames.get_frame_texture(Dragon.FLY_DOWN, 0)
	var icon: AtlasTexture = AtlasTexture.new()
	icon.atlas = frame.atlas
	icon.region = Rect2(frame.region.get_center() - nest_icon_size * 0.5, nest_icon_size)
	return icon


func _on_mirror_used(_station: CampStation) -> void:
	_choosing = "skin"
	choice_screen.keep_open = true
	choice_screen.columns = 1
	choice_screen.open(_mirror_title(), _skin_options())


func _mirror_title() -> String:
	return "The mirror  -  ruin shards: %d" % Progress.shards


## The mirror's rows: worn, owned (wear it) or its price (buy it, if the shards are there).
func _skin_options() -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	for skin: SkinData in skin_catalog.skins:
		var owned: bool = Progress.owns_skin(skin)
		var worn: bool = skin.id == Progress.skin_id or (Progress.skin_id == &"" and skin == skin_catalog.skins[0])
		var state: String = "worn" if worn else ("wear it" if owned else "%d shards" % skin.price)
		options.append({"text": "%s  -  %s" % [skin.display_name, state], "icon": skin.icon, "value": skin,
				"pressed": worn, "disabled": not owned and skin.price > Progress.shards})
	return options


## A choice from the rack, the post or the mirror: the player changes at once.
func _on_chosen(value: Variant) -> void:
	match _choosing:
		"weapon":
			GameManager.starting_weapon = value as WeaponData
			player.replace_weapons(GameManager.starting_weapon)
		"skill":
			GameManager.starting_skill = value as SkillData
			player.set_skill(GameManager.starting_skill)
		"dragon":
			_pick_dragon(int(value))
		"skin":
			var skin: SkinData = value as SkinData
			if not Progress.owns_skin(skin) and not Progress.buy_skin(skin):
				return
			Progress.wear_skin(skin.id)
			player.apply_skin(skin)
			choice_screen.show_options(_mirror_title(), _skin_options())


func _on_shelf_used(_station: CampStation) -> void:
	if spells_requested.get_connections().is_empty():
		hud.show_banner("The shelf is dusty for now")
	spells_requested.emit()
