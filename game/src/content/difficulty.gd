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
## for none; "final_waves" replaces as many waves at the end of the level; "shape" is the
## one of shapes.json that gives its health to every wave, empty to keep it; "guardians"
## take the place of those of their "wave", from 1; "late_hp" multiplies the health of as
## many waves at the end of the level, but not the one of their bosses.
const SAME: Dictionary = {"gold": -1, "hp_factor": 1.0, "thin_groups_from": 0, "final_waves": [], "shape": "", "guardians": [], "late_hp": []}


static func apply(level: Dictionary, difficulty: String, shapes: Dictionary) -> Dictionary:
	var changes: Dictionary = level["difficulties"][difficulty]
	var result: Dictionary = level.duplicate(true)
	result.erase("difficulties")
	if changes["gold"] >= 0:
		result["gold"] = changes["gold"]
	var waves: Array = result["waves"]
	var final_waves: Array = changes["final_waves"].duplicate(true)
	waves = waves.slice(0, maxi(0, waves.size() - final_waves.size())) + final_waves
	if shapes.has(changes["shape"]):
		_reshape(waves, shapes[changes["shape"]])
	for guardian: Dictionary in changes["guardians"]:
		if guardian["wave"] <= waves.size():
			waves[guardian["wave"] - 1]["guardian"] = guardian.duplicate()
			waves[guardian["wave"] - 1]["guardian"].erase("wave")
	_strengthen(waves.slice(maxi(0, waves.size() - changes["late_hp"].size())), changes["late_hp"])
	for wave: Dictionary in waves:
		wave["hp_factor"] *= changes["hp_factor"]
		for group: Dictionary in wave["groups"]:
			if changes["thin_groups_from"] > 0 and group["count"] >= changes["thin_groups_from"]:
				group["count"] -= 1
	result["waves"] = waves
	return result


## A boss has the health of its wave times its own: the second goes down as the first goes up.
static func _strengthen(waves: Array, factors: Array) -> void:
	for i: int in waves.size():
		waves[i]["hp_factor"] *= factors[i]
		var guardian: Dictionary = waves[i].get("guardian", {})
		if guardian.get("boss", false):
			guardian["hp_factor"] = guardian.get("hp_factor", 1.0) / factors[i]


static func _reshape(waves: Array, shape: Dictionary) -> void:
	for i: int in mini(waves.size(), shape["hp_factors"].size()):
		waves[i]["hp_factor"] = shape["hp_factors"][i]
	for limit: Dictionary in shape["most"]:
		for number: int in limit["waves"]:
			if number > waves.size():
				continue
			for group: Dictionary in waves[number - 1]["groups"]:
				if group["enemy"] == limit["enemy"]:
					group["count"] = mini(group["count"], limit["count"])
