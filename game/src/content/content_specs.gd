class_name ContentSpecs
extends RefCounted
## Shape of every data file. Cross references are verified by ContentChecks.

const LAYERS: Array[String] = ["floating", "submerged", "flying"]
const ELEMENTS: Array[String] = ["fire", "cold", "heavy"]
## Folders of assets with the drawings of land and sea.
const WORLDS: Array[String] = ["spring", "winter", "volcano"]
const S := preload("res://src/content/data_schema.gd")


static func all() -> Dictionary:
	return {
		"rules": _rules(),
		"towers": S.table(_tower()),
		"enemies": S.table(_enemy()),
		"statuses": _statuses(),
		"zones": S.table(_zone()),
		"reactions": S.table(_reaction()),
		"runes": S.table(_rune()),
		"bindrunes": S.table(_bindrune()),
		"elites": S.table(_elite()),
		"potions": S.table(S.object({
			"cost": S.integer(),
			"waves": S.integer(1, 20),
			"effect": S.text(["haste", "reach", "steady", "rune"]),
		}, {
			# A share for "haste", tiles for "reach".
			"amount": [S.num(0.0, 12.0), 0.0],
		})),
		"rafts": S.table(S.object({"cells": S.list(_cell(), 1, 4)})),
		"vikings": S.list(S.text(), 1, 10),
		"levels": S.table(_level()),
		# Order of the levels on the map. Those without a file are still to come.
		"voyage": S.list(S.text(), 1, 9),
		"yggdrasil": S.table(_node()),
		"shapes": S.table(_shape()),
	}


static func _cell() -> Dictionary:
	return S.list(S.integer(0, 3), 2, 2)


static func _seconds() -> Dictionary:
	return S.num(0.05, 60.0)


static func _factor() -> Dictionary:
	return S.num(0.0, 10.0)


static func _rules() -> Dictionary:
	# See Progress.
	var prizes: Dictionary = {}
	for id: String in Difficulty.ALL:
		prizes[id] = S.integer(0, 100)
	var shares: Dictionary = {}
	for reason: String in Progress.SHARES:
		# Without "at_most" there is no limit.
		shares[reason] = S.object({"one_every": S.integer(1, 1000)}, {"at_most": [S.integer(1, 1000), 0]})
	return S.object({
		"sell_refund": S.num(0.0, 1.0),
		# Of each tower, from its first grade.
		"rune_slots": S.integer(1, 3),
		"raft_hand": S.integer(0, 5),
		"raft_same_max": S.integer(1, 5),
		# One raft of the hand is never larger than this: there is always a cheap one.
		"raft_small_cells": S.integer(1, 16),
		# A tower that has been out of action cannot be put out again for this long.
		"awake_seconds": S.num(0.0, 60.0),
		"bazaar": S.object({
			# For a raft of one cell, of two and so on.
			"raft_prices": S.list(S.integer(), 1, 16),
			# How often each size comes.
			"raft_weights": S.list(S.num(0.0, 100.0), 1, 16),
			# More coins for each tower of the same type in the field.
			"same_type_price": S.integer(0, 20),
			# In the last place, at most one for each wave.
			"potions": S.object({"first_wave": S.integer(1, 100), "chance": S.num(0.0, 1.0)}),
		}),
		# Seconds of a match in a real second at normal speed. Every other value is in
		# seconds of the match.
		"pace": S.num(0.1, 2.0),
		# When an elite comes: "longest_gap" waves without one are followed by a sure one.
		"elites": S.object({"first_wave": S.integer(1, 100), "chance": S.num(0.0, 1.0), "longest_gap": S.integer(0, 100)}),
		# Coins of an elite, beyond those of its type, for who sinks it.
		"elite_gold": S.integer(),
		"rubies": S.object({"first_victory": S.object(prizes), "shares": S.object(shares)}),
		# More jumps for the lightning that meets someone wet.
		"wet_jumps": S.integer(0, 5),
		# More damage for each fusion of a tower, as a share of what it has with its runes.
		"fusion_damage": S.num(0.0, 5.0),
		# Tiles of a push shrink each time on the same enemy, after "rest" seconds.
		"push": S.object({"rest": _seconds(), "repeat_factor": S.num(0.0, 1.0), "min_factor": S.num(0.0, 1.0)}),
		"max_projectiles": S.integer(1, 300),
		"max_hits_per_tick": S.integer(1, 5000),
		"max_generations": S.integer(1, 5),
	})


static func _tower() -> Dictionary:
	var attack: Dictionary = S.object({
		"targets": S.list(S.text(LAYERS), 1, 3),
		"delivery": S.text(["guided", "lob", "swoop", "wave", "gaze", "bolt", "pierce", "slap", "nova"]),
	}, {
		"speed": [S.num(1.0, 19.0), 9.0],
		"flight_time": [_seconds(), 0.5],
		"area": [S.num(0.0, 5.0), 0.0],
		"heavy": [S.flag(), false],
		"burn_duration": [_seconds(), 1.0],
		"prefers": [S.text(LAYERS), ""],
		# Nobody avoids its shots; they look for a different enemy each time.
		"seeks": [S.flag(), false],
		"spreads": [S.flag(), false],
		"orbit": [S.num(0.1, 5.0), 1.0],
		"slow_duration": [_seconds(), 1.0],
		"jump_factor": [_factor(), 1.0],
		"jump_range": [S.num(0.1, 12.0), 2.0],
		"bleed_ratio": [_factor(), 0.0],
		"bleed_duration": [_seconds(), 1.0],
	})
	var grade: Dictionary = S.object({"cost": S.integer()}, {
		"damage": [S.num(), 0.0],
		"range": [S.num(0.5, 12.0), 0.0],
		"cooldown": [_seconds(), 0.0],
		"burn_dps": [S.num(), 0.0],
		"push": [S.num(0.0, 5.0), 0.0],
		# Tiles that the first enemy struck is pushed back, beyond the "push" of everybody.
		"drag": [S.num(0.0, 5.0), 0.0],
		"slow": [S.num(0.0, 0.9), 0.0],
		"jumps": [S.integer(0, 20), 0],
	})
	return S.object({"cost": S.integer(1), "attack": attack, "grades": S.list(grade, 4, 4)}, {
		# Altitudes against which it is enough: a guardian can ask for one of them.
		"answers": [S.list(S.text(LAYERS), 0, 3), []],
		# It stands in the water, and shuts its cell like a raft.
		"in_water": [S.flag(), false],
		# Finished but not in the game yet: no match, page or count has it.
	})


static func _enemy() -> Dictionary:
	return S.object({
		"layer": S.text(LAYERS),
		"size": S.integer(1, 2),
		"hp": S.num(1.0),
		# None only for who "grips".
		"speed": S.num(0.0, 5.0),
		"gold": S.integer(),
		"vikings": S.integer(0, 10),
		"freeze_threshold": S.integer(1, 100),
	}, {
		"radius": [S.num(0.1, 3.0), 0.0],
		# The common enemy that a guardian is a larger version of.
		"kin": [S.text(), ""],
		# See SimAbilities. "share" is a part of the health that the healed enemy had at first.
		"heal": [S.object({"share": S.num(0.0, 1.0), "range": S.num(0.1, 12.0), "interval": _seconds()}), {}],
		"dive": [_dive(), {}],
		"blast": [S.object({"range": S.num(0.1, 12.0), "duration": _seconds()}), {}],
		# See SimActs. "first" is the wait before the first pose, "duration" how long the
		# towers around stay off.
		"flex": [S.object({"first": _seconds(), "interval": _seconds(), "pose": _seconds(), "range": S.num(0.1, 12.0), "duration": _seconds()}), {}],
		# The last one, of who is brought down: see SimAbilities.
		"howl": [S.object({"pose": _seconds(), "range": S.num(0.1, 12.0), "duration": _seconds()}), {}],
		# Seconds to eat an empty raft on its way, 0 for who goes around.
		"gnaws": [S.num(0.0, 60.0), 0.0],
		# "interval" is the least time between the end of a run and the next one, "speed" is
		# in tiles per second.
		"charge": [S.object({"interval": _seconds(), "aim": _seconds(), "speed": S.num(0.1, 19.0), "stun": _seconds()}), {}],
		# See SimVisitor. "gold" is for who has nobody to bring back.
		"crosses": [S.flag(), false],
		"gift": [S.object({"gold": S.integer()}), {}],
		# See SimTentacles. "most" at the same time, "toll" is the share of health that each
		# one costs when it is cut.
		"grips": [S.flag(), false],
		"limbs": [S.object({
			"enemy": S.text(), "interval": _seconds(), "range": S.num(0.1, 12.0), "most": S.integer(1, 10), "toll": S.num(0.0, 1.0),
		}), {}],
		# Pushes do not move it, and ice only slows it down to a share of its speed.
		"steady": [S.flag(), false],
		"frozen_pace": [S.num(0.0, 1.0), 0.0],
		# Chooses among the passages of two cells or more, unless they are all closed.
		"wide": [S.flag(), false],
		"segments": [S.object({
			"body_count": S.integer(1, 20),
			"body_hp": S.num(1.0),
			"tail_hp": S.num(1.0),
			"spacing": S.num(0.3, 2.0),
			"haste": S.num(0.0, 2.0),
			"head_guard": S.num(0.0, 1.0),
		}), {}],
	})


## See SimDiving.
static func _dive() -> Dictionary:
	# "spout": how long before coming up it shows where it is.
	return S.object({"up": _seconds(), "down": _seconds()}, {"spout": [S.num(0.0, 60.0), 0.0]})


static func _statuses() -> Dictionary:
	return S.object({
		"burning": S.object({}),
		"chilled": S.object({"duration": _seconds()}),
		"frozen": S.object({
			"duration": _seconds(),
			"repeat_factor": S.num(0.0, 1.0),
			"min_duration": _seconds(),
			"immunity": S.num(0.0, 60.0),
		}),
		"wet": S.object({"duration": _seconds()}),
		"bleeding": S.object({"max_stacks": S.integer(1, 20)}),
	})


static func _zone() -> Dictionary:
	return S.object({"duration": _seconds(), "layers": S.list(S.text(LAYERS), 1, 3)}, {
		"slow": [S.num(0.0, 0.95), 0.0],
		"element": [S.text(["fire", "cold"]), ""],
		"surfaces": [S.flag(), false],
		"wets": [S.flag(), false],
		"becomes": [S.text(), ""],
	})


## A reaction starts from an element meeting either an enemy status or the ground.
## When it consumes no status, the element also has its normal effect.
static func _reaction() -> Dictionary:
	var common: Dictionary = {"on": S.text(ELEMENTS)}
	var optional: Dictionary = {
		"status": [S.list(S.text(["burning", "chilled", "frozen", "wet"]), 1, 4), []],
		"consume": [S.list(S.text(["burning", "chilled", "frozen", "wet"])), []],
		"ground": [S.text(), ""],
	}
	var effects: Dictionary = {
		"freeze": {"zone": S.text()},
		"burst": {"damage_factor": _factor(), "splash_factor": _factor(), "radius": S.num(0.1, 5.0)},
		"zone": {"zone": S.text()},
	}
	return _effects(common, effects, optional)


static func _rune() -> Dictionary:
	return _effects({}, {
		"burn": {"levels": _levels({"dps": S.num(), "damage_ratio": _factor(), "duration": _seconds()})},
		"chill": {"levels": _levels({"stacks": S.integer(1, 100), "slow": S.num(0.0, 0.95)})},
		"chain": {"levels": _levels({"jumps": S.integer(1, 20), "damage_factor": _factor(), "range": S.num(0.1, 12.0)})},
		"shards": {"levels": _levels({"count": S.integer(1, 20), "damage_factor": _factor(), "range": S.num(0.1, 12.0)})},
		"volley": {"levels": _levels({"count": S.integer(2, 9), "damage_factor": _factor(), "spread": S.num(0.0, 3.0)})},
		"surge": {"levels": _levels({"push": S.num(0.0, 5.0)})},
		"seek": {"levels": _levels({"range": S.num(0.1, 12.0), "haste": S.num(0.0, 5.0)})},
		"reach": {"levels": _levels({"reach": S.num(0.0, 5.0), "charge": S.num(0.0, 5.0)})},
		"might": {"levels": _levels({"damage_factor": S.num(1.0, 10.0)})},
	})


static func _bindrune() -> Dictionary:
	return _effects({"runes": S.list(S.text(), 2, 2)}, {
		"joined_flames": {},
		"shard_flames": {},
		"frozen_burst": {"count": S.integer(1, 20), "damage_factor": _factor()},
		"hot_steam": {"instead_of": S.text(), "zone": S.text(), "dps": S.num(), "damage_ratio": _factor()},
		"more_jumps": {"jumps": S.integer(1, 20)},
		"frozen_arc": {"range_factor": S.num(1.0, 20.0)},
		"overkill": {"range": S.num(0.1, 12.0)},
		"many_targets": {"damage_factor": S.num(1.0, 5.0)},
		"sweep": {"radius": S.num(0.1, 5.0)},
		# More damage for each cell between the tower and its target.
		"far_strike": {"per_cell": S.num(0.0, 1.0)},
		"far_jumps": {"range_factor": S.num(1.0, 20.0)},
	})


## See SimElites.
static func _elite() -> Dictionary:
	return S.object({"hp_factor": S.num(0.1, 20.0)}, {
		"speed_factor": [S.num(0.1, 5.0), 1.0],
		"fireproof": [S.flag(), false],
		# Times its speed below half of its health.
		"rage": [S.num(1.0, 5.0), 1.0],
		# Hits that the ice absorbs, and how many of them a hit of fire is worth.
		"crust": [S.integer(0, 100), 0],
		"crust_melt": [S.integer(1, 100), 1],
		"strike": [S.object({"interval": _seconds(), "range": S.num(0.1, 12.0), "duration": _seconds()}), {}],
		"splits": [S.object({"count": S.integer(1, 5), "floating": S.text(), "flying": S.text()}), {}],
		"copies": [S.integer(1, 9), 1],
		# How often it avoids a shot that does not follow it.
		"dodge": [S.num(0.0, 1.0), 0.0],
		# Share of their range within which the towers see it.
		"veil": [S.num(0.1, 1.0), 1.0],
		"dive": [_dive(), {}],
		# Only boats can do it.
		"floats": [S.flag(), false],
	})


## Comes alone after the rest of its wave and brings a tower, any or one that answers
## an altitude: see Loadout.entrust. A boss brings nothing, and its health is divided
## into notches: see Enemy. "hp_factor" is multiplied by the one of the wave,
## "speed_factor" is for who comes also as a common enemy.
static func _guardian(required: Dictionary = {}) -> Dictionary:
	return S.object({"enemy": S.text()}.merged(required), {
		"answers": [S.text(LAYERS), ""],
		"boss": [S.flag(), false],
		"hp_factor": [S.num(0.1, 200.0), 1.0],
		"speed_factor": [S.num(0.1, 5.0), 1.0],
	})


static func _level() -> Dictionary:
	var group: Dictionary = S.object({
		"enemy": S.text(),
		"count": S.integer(1, 200),
		"interval": _seconds(),
	}, {
		"delay": [S.num(0.0, 120.0), 0.0],
		# Behind the group before it, from the same entry: the delay counts from its last one.
		"follows": [S.flag(), false],
	})
	var wave: Dictionary = S.object({"bonus": S.integer(), "groups": S.list(group, 1, 20)}, {
		"hp_factor": [S.num(0.1, 100.0), 1.0],
		"guardian": [_guardian(), {}],
	})
	return S.object({
		"gold": S.integer(),
		"towers": S.list(S.text(), 1, 5),
		"map": S.list(S.text(), 3, SimGrid.MAX_HEIGHT),
		# The viking that tells the story of the level: see Story.
		"narrator": S.text(),
		"rafts": S.list(S.text(), 0, 50),
		"waves": S.list(wave, 1, 20),
	}, {
		"difficulties": _difficulties(wave),
		# Who may come, once, in a wave between two: see SimVisitor.
		"visitor": [S.object({
			"enemy": S.text(), "chance": S.num(0.0, 1.0), "first_wave": S.integer(1, 20), "last_wave": S.integer(1, 20),
		}), {}],
		# First wave of each entry of the map, row by row from the left; none = all from the
		# start. See SimEntries.
		"entry_waves": [S.list(S.integer(1, 20), 0, 8), []],
		# Waves that a raft lasts, 0 for ever: with any it is a slab of ice, see SimIce. Then
		# the waves before it comes back.
		"raft_waves": [S.integer(0, 20), 0],
		"raft_melted_waves": [S.integer(1, 20), 1],
		# Picture of the choice of the level, in assets/views.
		"view": [S.text(), "home_fjord"],
		# Folder of the drawings of its land and sea, in assets.
		"world": [S.text(WORLDS), "spring"],
		# The kind of bank its coast starts with.
		"bank_phase": [S.integer(0, 2), 0],
	})


## How hard the waves of a level are one after the other, the same for several levels:
## health of each wave, and the largest groups that some of them can have. See Difficulty.
static func _shape() -> Dictionary:
	return S.object({"hp_factors": S.list(S.num(0.1, 100.0), 1, 20)}, {
		"most": [S.list(S.object({"enemy": S.text(), "count": S.integer(1, 200), "waves": S.list(S.integer(1, 20), 1, 20)})), []],
	})


## See Difficulty.SAME for the meaning of the fields.
static func _difficulties(wave: Dictionary) -> Array:
	var changes: Dictionary = S.object({}, {
		"gold": [S.integer(), Difficulty.SAME["gold"]],
		"hp_factor": [S.num(0.1, 10.0), Difficulty.SAME["hp_factor"]],
		"thin_groups_from": [S.integer(2, 200), Difficulty.SAME["thin_groups_from"]],
		"final_waves": [S.list(wave, 0, 20), Difficulty.SAME["final_waves"]],
		"shape": [S.text(), Difficulty.SAME["shape"]],
		"guardians": [S.list(_guardian({"wave": S.integer(1, 20)}), 0, 20), Difficulty.SAME["guardians"]],
		"late_hp": [S.list(S.num(0.1, 20.0), 0, 20), Difficulty.SAME["late_hp"]],
	})
	var fields: Dictionary = {}
	var unchanged: Dictionary = {}
	for id: String in Difficulty.ALL:
		fields[id] = [changes, Difficulty.SAME]
		unchanged[id] = Difficulty.SAME
	return [S.object({}, fields), unchanged]


## "costs" has the price of each grade.
static func _node() -> Dictionary:
	var amount: Dictionary = {"amount": S.integer(1, 10)}
	return _effects({"after": S.text(), "costs": S.list(S.integer(1, 100), 1, 3)}, {
		"tower": {"tower": S.text()},
		"rune": {"rune": S.text()},
		"gold": amount,
		"first_tower": {"discount": S.integer(1, 10)},
		"full_refund": {},
		"reach": {"share": S.num(0.0, 1.0)},
		"damage": {"share": S.num(0.0, 1.0)},
		# Coins off the last upgrade of every tower.
		"clan": {"discount": S.integer(1, 10)},
		"offer": amount,
		"reroll": amount,
		# When this wave is over.
		"start_rune": {"wave": S.integer(1, 100)},
		"take_rune": {},
		"elite_gold": amount,
		"gaze": {"slow": S.num(0.0, 0.5)},
		"spark": amount,
		"raft_hand": amount,
		"raft_refund": {"share": S.num(0.0, 1.0)},
		# "share" of the health at the start for each viking, "delay" as long as the leap.
		"farewell": {"share": S.num(0.0, 1.0), "radius": S.num(0.1, 12.0), "delay": _seconds()},
		"zone_time": {"factor": S.num(1.0, 10.0)},
	})


## One entry per copy of the rune: at most two copies count.
static func _levels(fields: Dictionary) -> Dictionary:
	return S.list(S.object(fields), 1, 2)


static func _effects(common: Dictionary, effects: Dictionary, optional: Dictionary = {}) -> Dictionary:
	var variants: Dictionary = {}
	for effect: String in effects:
		var fields: Dictionary = common.duplicate()
		fields["effect"] = S.text()
		fields.merge(effects[effect])
		variants[effect] = S.object(fields, optional)
	return S.variant("effect", variants)
