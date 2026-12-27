class_name EliteTraitPool
extends Resource
## The traits elites get (stage 66), each equally likely.

@export var traits: Array[EliteTraitData] = []


func pick(rng: RandomNumberGenerator) -> EliteTraitData:
	return traits[rng.randi_range(0, traits.size() - 1)] if not traits.is_empty() else null
