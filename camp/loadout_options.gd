class_name LoadoutOptions
extends Resource
## What a run may start with (stage 56): the starting weapons on the camp's weapon rack
## and the basic skills at its training post (the main menu offers the same without the
## camp). arsenal_skills join the skills when ExperimentConfig.arsenal is on,
## arsenal_two_skills with ExperimentConfig.arsenal_two too.

@export var weapons: Array[WeaponData] = []
@export var skills: Array[SkillData] = []
@export var arsenal_skills: Array[SkillData] = []
@export var arsenal_two_skills: Array[SkillData] = [preload("res://combat/skills/shockwave.tres")]


## The basic skills this series offers.
func offered_skills() -> Array[SkillData]:
	var offered: Array[SkillData] = skills.duplicate()
	if GameManager.config.arsenal:
		offered.append_array(arsenal_skills)
		if GameManager.config.arsenal_two:
			offered.append_array(arsenal_two_skills)
	return offered
