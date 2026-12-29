class_name HitChain
extends RefCounted
## Everything that descends from one shot: the shot itself is generation 1, what
## it causes is generation 2, and so on up to the "max_generations" rule. Each
## generation of a chain strikes an enemy at most once.

## Share of the enemy armor that applies: the shots of a volley split it, so that
## a volley is never worse than a single shot.
var armor_scale := 1.0

var _struck: Dictionary[int, bool] = {}


func has_struck(enemy: Enemy, generation: int) -> bool:
	return _struck.has(enemy.id * 8 + generation)


## Returns false when this generation already struck the enemy.
func claim(enemy: Enemy, generation: int) -> bool:
	if has_struck(enemy, generation):
		return false
	_struck[enemy.id * 8 + generation] = true
	return true
