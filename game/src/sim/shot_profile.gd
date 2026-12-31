class_name ShotProfile
extends RefCounted
## Everything a shot does, computed from tower, grade, runes and bindrunes.
## Rebuilt only when one of those changes, then shared by all the shots.

## Tiles per tick that cross any map.
const INSTANT := 100.0

var tower: String
var targets: int
## The shot always reaches its target, instead of landing where it was.
var guided: bool
## Shots are the dives of eagles that circle at `orbit` tiles from the tower.
var swoop: bool
var orbit: float
## A ring around the tower that strikes everybody in range at once.
var wave: bool
## It flies straight through everybody as far as the range.
var pierce: bool
## A wave that crosses the whole map, after a long charge that needs enemies in sight.
var nova: bool
## It strikes around its target, and nothing flies there.
var slap: bool
## A stare or a bolt: it strikes at once.
var gaze: bool
var bolt: bool
## Share of the speed that the stare takes away, and for how long.
var slow: float
var slow_ticks: int
## Nobody avoids its shots; each shot looks for a different enemy.
var seeks: bool
var spreads: bool
## How far a shot looks for another enemy when its target dies, 0 when it does not.
var seek_range: float
## Layer to attack first, 0 for none.
var prefers: int
var speed: float
var flight_ticks: int
var damage: float
var attack_range: float
var cooldown_ticks: float
var area: float
var heavy: bool

var burn_dps: float
var burn_ticks: int
## Damage per second of a wound, as a share of the hit that opens it.
var bleed_ratio: float
var bleed_ticks: int
var chill: int
var chill_slow: float
var chain_jumps: int
var chain_factor: float
var chain_range: float
var shard_count: int
var shard_factor: float
var shard_range: float
## Tiles that a hit pushes back, and whether it wets.
var push: float
## More tiles for the first one that a shot strikes.
var drag: float
var soaks: bool
var volley: int = 1
var volley_factor: float = 1.0
var volley_spread: float

## Rune id -> copies that count.
var runes: Dictionary = {}
## Active bindrune ids.
var bindrunes: Array[String] = []
## Bindrune effect -> its data.
var specials: Dictionary = {}


static func build(content: Content, type: String, grade: int, rune_list: Array[String], boons: Boons = Boons.new()) -> ShotProfile:
	var tower_data: Dictionary = content.towers[type]
	var attack: Dictionary = tower_data["attack"]
	var stats: Dictionary = tower_data["grades"][grade - 1]
	var profile := ShotProfile.new()
	profile.tower = type
	profile.targets = layer_mask(attack["targets"])
	profile.swoop = attack["delivery"] == "swoop"
	profile.guided = profile.swoop or attack["delivery"] in ["guided", "gaze", "bolt"]
	profile.gaze = attack["delivery"] == "gaze"
	profile.bolt = attack["delivery"] == "bolt"
	profile.orbit = attack["orbit"]
	profile.prefers = Enemy.LAYER_BITS.get(attack["prefers"], 0)
	profile.speed = attack["speed"] / SimState.TICK_RATE
	if profile.gaze or profile.bolt:
		profile.speed = INSTANT
	profile.flight_ticks = SimState.ticks(attack["flight_time"])
	profile.damage = stats["damage"] * boons.damage
	profile.attack_range = reach(content, type, grade, boons)
	profile.cooldown_ticks = stats["cooldown"] * SimState.TICK_RATE
	profile.area = attack["area"]
	profile.nova = attack["delivery"] == "nova"
	profile.slap = attack["delivery"] == "slap"
	profile.wave = attack["delivery"] == "wave" or profile.nova
	if profile.nova:
		profile.attack_range = INF
	if profile.wave:
		profile.area = profile.attack_range
	profile.push = stats["push"]
	profile.pierce = attack["delivery"] == "pierce"
	profile.drag = stats["drag"]
	profile.heavy = attack["heavy"]
	profile.seeks = attack["seeks"]
	profile.spreads = attack["spreads"]
	profile.slow = stats["slow"] + (boons.gaze if profile.gaze else 0.0)
	profile.slow_ticks = SimState.ticks(attack["slow_duration"])
	if stats["jumps"] > 0:
		profile.chain_jumps = stats["jumps"] + boons.sparks
		profile.chain_factor = attack["jump_factor"]
		profile.chain_range = attack["jump_range"]
	if stats["burn_dps"] > 0.0:
		profile.burn_dps = stats["burn_dps"] * boons.damage
		profile.burn_ticks = SimState.ticks(attack["burn_duration"])
	profile.bleed_ratio = attack["bleed_ratio"]
	profile.bleed_ticks = SimState.ticks(attack["bleed_duration"])
	profile._add_runes(content, rune_list)
	return profile


## Range in cells before the runes.
static func reach(content: Content, type: String, grade: int, boons: Boons) -> float:
	return content.towers[type]["grades"][grade - 1]["range"] * boons.reach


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


## Element strength and owner for a zone left by this shot.
func for_zone(dps: float, element_ticks: int) -> ShotProfile:
	var copy := ShotProfile.new()
	copy.tower = tower
	copy.runes = runes
	copy.burn_dps = dps
	copy.burn_ticks = element_ticks
	copy.chill = 1
	return copy


## Strength first: the other runes work on the stronger shot, whatever their order.
func _add_might(content: Content) -> void:
	for rune: String in runes:
		if content.runes[rune]["effect"] == "might":
			var level: Dictionary = content.runes[rune]["levels"][runes[rune] - 1]
			damage *= level["damage_factor"]


func _add_runes(content: Content, rune_list: Array[String]) -> void:
	for rune: String in rune_list:
		runes[rune] = mini(runes.get(rune, 0) + 1, content.runes[rune]["levels"].size())
	_add_might(content)
	for rune: String in runes:
		var data: Dictionary = content.runes[rune]
		var level: Dictionary = data["levels"][runes[rune] - 1]
		match data["effect"]:
			"burn":
				burn_dps += level["dps"] + damage * level["damage_ratio"]
				burn_ticks = maxi(burn_ticks, SimState.ticks(level["duration"]))
			"chill":
				chill += level["stacks"]
				chill_slow = level["slow"]
			"chain":
				# A bolt that already jumps also loses less strength at each jump.
				chain_factor = 1.0 - (1.0 - chain_factor) * (1.0 - level["damage_factor"]) if chain_jumps > 0 else level["damage_factor"]
				chain_jumps += level["jumps"]
				chain_range = maxf(chain_range, level["range"])
			"shards":
				shard_count += level["count"]
				shard_factor = maxf(shard_factor, level["damage_factor"])
				shard_range = maxf(shard_range, level["range"])
			"volley":
				volley = level["count"]
				volley_factor = level["damage_factor"]
				volley_spread = level["spread"]
			"surge":
				push += level["push"]
				soaks = true
			"seek":
				seeks = true
				seek_range = level["range"]
				cooldown_ticks /= 1.0 + level["haste"]
			"reach" when nova:
				cooldown_ticks /= 1.0 + level["charge"]
			"reach":
				attack_range *= 1.0 + level["reach"]
				if wave:
					area = attack_range
	bindrunes = bindrunes_of(content, rune_list)
	damage *= 1.0 + content.rules["fusion_damage"] * bindrunes.size()
	for id: String in bindrunes:
		var data: Dictionary = content.bindrunes[id]
		specials[data["effect"]] = data
		if data["effect"] == "many_targets":
			volley_factor *= data["damage_factor"]
		if data["effect"] == "far_jumps":
			chain_range *= data["range_factor"]
		if data["effect"] == "more_jumps":
			chain_jumps += data["jumps"]
