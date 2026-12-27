class_name BossRewardData
extends Resource
## One reward the player may choose after a boss falls (stage 55, step 3c,
## ExperimentConfig.boss_rewards): more spell or weapon damage for the rest of the run,
## or more maximum health. Rewards of one kind add up (two spell rewards: +50%).

enum Kind {
	SPELL_DAMAGE,   ## + share of spell damage for this run (0.25 = +25%)
	WEAPON_DAMAGE,  ## + share of weapon damage for this run
	MAX_HP,         ## + maximum health, healed at once
	# The boons of stage 65 (RunBoons):
	LIFE_STEAL,     ## health healed for every enemy killed
	THORNS,         ## damage to an enemy that hits the hero from close by
	SECOND_WIND,    ## saves from one death with this share of maximum health
	HASTE,          ## - share of the basic skill's cooldown
	SWIFTNESS,      ## + share of walking speed
}

## Written to the log (the arena section's boss_reward).
@export var id: StringName = &""
## The button's text.
@export var title: String = ""
@export var kind: Kind = Kind.SPELL_DAMAGE
@export var amount: float = 0.25
## Picture on the button, or null.
@export var icon: Texture2D
