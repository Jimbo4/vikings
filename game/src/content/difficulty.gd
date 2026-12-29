class_name Difficulty
extends RefCounted
## Turns a level into the one played at a difficulty. The simulation only sees the
## result: a complete level, with the changes already applied.

const EASY := "easy"
const MEDIUM := "medium"
const HARD := "hard"
## From the gentlest. Winning one opens the next.
const ALL: Array[String] = [EASY, MEDIUM, HARD]

## What a difficulty that changes nothing contains. A negative "gold" keeps the one
## of the level; "thin_groups_from" is the size of the groups that lose an enemy, 0
## for none; "final_waves" replaces as many waves at the end of the level.
const SAME: Dictionary = {"gold": -1, "hp_factor": 1.0, "thin_groups_from": 0, "raft_extra_cost": 0, "final_waves": []}


static func apply(level: Dictionary, difficulty: String) -> Dictionary:
	var changes: Dictionary = level["difficulties"][difficulty]
	var result: Dictionary = level.duplicate(true)
	result.erase("difficulties")
	result["raft_extra_cost"] = changes["raft_extra_cost"]
	if changes["gold"] >= 0:
		result["gold"] = changes["gold"]
	var waves: Array = result["waves"]
	var final_waves: Array = changes["final_waves"].duplicate(true)
	waves = waves.slice(0, maxi(0, waves.size() - final_waves.size())) + final_waves
	for wave: Dictionary in waves:
		wave["hp_factor"] *= changes["hp_factor"]
		for group: Dictionary in wave["groups"]:
			if changes["thin_groups_from"] > 0 and group["count"] >= changes["thin_groups_from"]:
				group["count"] -= 1
	result["waves"] = waves
	return result
