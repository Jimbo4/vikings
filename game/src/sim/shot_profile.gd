class_name ShotProfile
extends RefCounted
## Everything a shot does, computed from tower, grade, runes and bindrunes.
## Rebuilt only when one of those changes, then shared by all the shots.

var tower: String
var targets: int
var homing: bool
var speed: float
var flight_ticks: int
var damage: float
var attack_range: float
var cooldown_ticks: int
var area: float
var heavy: bool

var burn_dps: float
var burn_ticks: int
var chill: int
var chain_jumps: int
var chain_factor: float
var chain_range: float
var shard_count: int
var shard_factor: float
var shard_range: float

## Rune id -> level, own and received runes together.
var runes: Dictionary = {}
## Active bindrune ids.
var bindrunes: Array[String] = []
## Bindrune effect -> its data.
var specials: Dictionary = {}


static func build(content: Content, type: String, grade: int, rune_list: Array[String]) -> ShotProfile:
	var tower_data: Dictionary = content.towers[type]
	var attack: Dictionary = tower_data["attack"]
	if attack.is_empty():
		return null
	var stats: Dictionary = tower_data["grades"][grade - 1]
	var profile := ShotProfile.new()
	profile.tower = type
	profile.targets = layer_mask(attack["targets"])
	profile.homing = attack["delivery"] == "homing"
	profile.speed = attack["speed"] / SimState.TICK_RATE
	profile.flight_ticks = SimState.ticks(attack["flight_time"])
	profile.damage = stats["damage"]
	profile.attack_range = stats["range"]
	profile.cooldown_ticks = SimState.ticks(stats["cooldown"])
	profile.area = attack["area"]
	profile.heavy = attack["heavy"]
	if stats["burn_dps"] > 0.0:
		profile.burn_dps = stats["burn_dps"]
		profile.burn_ticks = SimState.ticks(attack["burn_duration"])
	profile._add_runes(content, rune_list)
	return profile


static func layer_mask(layers: Array) -> int:
	var mask: int = 0
	for layer: String in layers:
		mask |= Enemy.LAYER_BITS[layer]
	return mask


## Bindrune ids obtained from a list of runes, in content order.
static func bindrunes_of(content: Content, rune_list: Array[String]) -> Array[String]:
	var found: Array[String] = []
	for id: String in content.bindrunes:
		var pair: Array = content.bindrunes[id]["runes"]
		if rune_list.has(pair[0]) and rune_list.has(pair[1]):
			found.append(id)
	return found


func _add_runes(content: Content, rune_list: Array[String]) -> void:
	for rune: String in rune_list:
		runes[rune] = mini(runes.get(rune, 0) + 1, content.runes[rune]["levels"].size())
	for rune: String in runes:
		var data: Dictionary = content.runes[rune]
		var level: Dictionary = data["levels"][runes[rune] - 1]
		match data["effect"]:
			"burn":
				burn_dps += level["dps"] + damage * level["damage_ratio"]
				burn_ticks = maxi(burn_ticks, SimState.ticks(level["duration"]))
			"chill":
				chill += level["stacks"]
			"chain":
				chain_jumps += level["jumps"]
				chain_factor = maxf(chain_factor, level["damage_factor"])
				chain_range = maxf(chain_range, level["range"])
			"shards":
				shard_count += level["count"]
				shard_factor = maxf(shard_factor, level["damage_factor"])
				shard_range = maxf(shard_range, level["range"])
	bindrunes = bindrunes_of(content, rune_list)
	for id: String in bindrunes:
		var data: Dictionary = content.bindrunes[id]
		specials[data["effect"]] = data
	if specials.has("frozen_arc"):
		chain_jumps += specials["frozen_arc"]["extra_jumps"]
