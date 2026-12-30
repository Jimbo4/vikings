class_name HitChain
extends RefCounted
## Everything that descends from one shot: the shot itself is generation 1, what
## it causes is generation 2, and so on up to the "max_generations" rule. In each
## generation an enemy is struck at most once by each kind of effect, so jumps and
## shards never take the place of one another (D-020).

## Share of the enemy armor that applies: the shots of a volley split it, so that
## a volley is never worse than a single shot.
var armor_scale := 1.0
## Share of the armor that the strength of the shot leaves.
var armor_share := 1.0
## Tiles that the next enemy struck by the shot itself is dragged back.
var drag: float

## Kind of effect -> enemy and generation already struck. Kinds are the damage
## sources: "shot", "shard", "lightning" or the id of a reaction.
var _struck: Dictionary[String, Dictionary] = {}


## With no `kind`, true when any effect of that generation struck the enemy.
func has_struck(enemy: Enemy, generation: int, kind: String = "") -> bool:
	var key: int = enemy.id * 8 + generation
	if kind != "":
		return _struck.has(kind) and _struck[kind].has(key)
	return _struck.values().any(func(keys: Dictionary) -> bool: return keys.has(key))


## Returns false when this effect already struck the enemy in this generation.
func claim(enemy: Enemy, generation: int, kind: String) -> bool:
	if has_struck(enemy, generation, kind):
		return false
	if not _struck.has(kind):
		_struck[kind] = {}
	_struck[kind][enemy.id * 8 + generation] = true
	return true
