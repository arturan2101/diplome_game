class_name PlayerState
extends RefCounted
## What a director knows when it plans the next section: where the run is and how
## the player has been doing. Built by the game from GameManager and Telemetry;
## plain data, so directors can be tested without the game.

## Index of the section being planned, starting at 0.
var section_index: int = 0
var depth: int = 0
## Player HP as a share of max HP, 0-1, at the moment of planning.
var hp_fraction: float = 1.0
## How many weapons the player carries.
var weapon_count: int = 1
## Rarity (&"common", &"rare", &"legendary") and damage multiplier of the weapon in hand:
## how strong the player's gear is.
var weapon_rarity: StringName = &"common"
var weapon_multiplier: float = 1.0
## Known spells and their levels: {spell id: level}.
var spells: Dictionary = {}
## Permanent skills bought in the camp: {skill id: level} (empty without the progress
## between runs).
var perks: Dictionary = {}
## True if this is the last section of its depth: it ends with the locked arena.
var is_depth_end: bool = false
## Generator for the director's own random choices about this section
## (GameManager.make_director_rng(section_index)).
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Estimated skill S, 0-1 (smoothed result of past sections).
var skill: float = 0.55
## Result p (0-1) of each finished section of this run, oldest first.
var results: Array[float] = []
## Phase of each finished section of this run, oldest first.
var phases: Array[StringName] = []
## Damage taken in the last finished sections, by source id (enemy type or hazard).
var recent_damage: Dictionary = {}
## Share of attacks made with each weapon id in the last finished section.
var weapon_use: Dictionary = {}
## Coins the player has, and what they bought at the last glade for how many coins.
var coins: int = 0
var glade_purchases: Array[String] = []
var glade_coins_spent: int = 0
## The dragon companion's bars {element: fill 0-100} (stage 60, dragon_core); empty
## without the dragon. No director reads it yet.
var dragon_essence: Dictionary = {}
