class_name BossRewardPool
extends Resource
## The rewards offered after a boss (stage 55, step 3c). With no more rewards than
## offer_count all are offered and no random number is drawn; with more, offer_count of
## them are picked with the given generator (GameManager.rng).

@export var rewards: Array[BossRewardData] = []
@export var offer_count: int = 3


func offer(rng: RandomNumberGenerator) -> Array[BossRewardData]:
	var left: Array[BossRewardData] = rewards.duplicate()
	if left.size() <= offer_count:
		return left
	var chosen: Array[BossRewardData] = []
	while chosen.size() < offer_count:
		chosen.append(left.pop_at(rng.randi_range(0, left.size() - 1)))
	return chosen
