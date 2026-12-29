class_name SimStats
extends RefCounted
## Counters used for balancing.

var gold_earned: int
var gold_spent: int
var early_calls: int
var towers_built: Dictionary = {}
var damage_by_tower: Dictionary = {}
var damage_by_source: Dictionary = {}
var kills_by_tower: Dictionary = {}
var leaks_by_enemy: Dictionary = {}
var reactions: Dictionary = {}
var peak_projectiles: int
## Effects skipped by the safety limits.
var dropped_projectiles: int
var dropped_hits: int


static func add(table: Dictionary, key: String, amount: Variant) -> void:
	table[key] = table.get(key, 0) + amount


func to_dictionary() -> Dictionary:
	return {
		"gold_earned": gold_earned,
		"gold_spent": gold_spent,
		"early_calls": early_calls,
		"towers_built": towers_built.duplicate(),
		"damage_by_tower": damage_by_tower.duplicate(),
		"damage_by_source": damage_by_source.duplicate(),
		"kills_by_tower": kills_by_tower.duplicate(),
		"leaks_by_enemy": leaks_by_enemy.duplicate(),
		"reactions": reactions.duplicate(),
		"peak_projectiles": peak_projectiles,
		"dropped_projectiles": dropped_projectiles,
		"dropped_hits": dropped_hits,
	}
