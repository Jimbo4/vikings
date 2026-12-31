class_name SimStats
extends RefCounted
## Counters used for balancing.

var gold_earned: int
var gold_spent: int
var towers_built: Dictionary = {}
var potions: Dictionary = {}
var damage_by_tower: Dictionary = {}
var damage_by_source: Dictionary = {}
## Damage of everything that carried each rune: one hit can count for several.
var damage_by_rune: Dictionary = {}
var kills_by_tower: Dictionary = {}
var leaks_by_enemy: Dictionary = {}
## Who fell in the first, second and last third of its way; a serpent counts for its head.
var kills_by_third: Dictionary[String, Array] = {"floating": [0, 0, 0], "flying": [0, 0, 0]}
var reactions: Dictionary = {}
var peak_projectiles: int
var highest_generation: int
## Effects skipped by the safety limits.
var dropped_projectiles: int
var dropped_hits: int
## Vikings at the start of each wave.
var vikings_by_wave: Array[int] = []
## Vikings that a phoenix has brought back.
var vikings_back: int
## {"enemy", "wave", "notches", "broken", "ashore"}, one for each boss.
var bosses: Array[Dictionary] = []


static func add(table: Dictionary, key: String, amount: Variant) -> void:
	table[key] = table.get(key, 0) + amount


func count_kill(enemy: Enemy) -> void:
	if enemy.trip > 0.0 and enemy.part in ["", Serpent.HEAD]:
		var kind: String = "flying" if enemy.layer == Enemy.LAYER_FLYING else "floating"
		kills_by_third[kind][clampi(floori((1.0 - enemy.remaining / enemy.trip) * 3.0), 0, 2)] += 1


func count_damage(amount: float, source: String, profile: ShotProfile, generation: int) -> void:
	add(damage_by_tower, profile.tower, amount)
	add(damage_by_source, source, amount)
	for rune: String in profile.runes:
		add(damage_by_rune, rune, amount)
	highest_generation = maxi(highest_generation, generation)


func to_dictionary() -> Dictionary:
	return {
		"gold_earned": gold_earned,
		"gold_spent": gold_spent,
		"towers_built": towers_built.duplicate(),
		"potions": potions.duplicate(),
		"damage_by_tower": damage_by_tower.duplicate(),
		"damage_by_source": damage_by_source.duplicate(),
		"damage_by_rune": damage_by_rune.duplicate(),
		"kills_by_tower": kills_by_tower.duplicate(),
		"leaks_by_enemy": leaks_by_enemy.duplicate(),
		"kills_by_third": kills_by_third.duplicate(true),
		"reactions": reactions.duplicate(),
		"peak_projectiles": peak_projectiles,
		"highest_generation": highest_generation,
		"dropped_projectiles": dropped_projectiles,
		"dropped_hits": dropped_hits,
	}
