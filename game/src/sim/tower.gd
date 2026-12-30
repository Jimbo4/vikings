class_name Tower
extends RefCounted
## State of one tower.

var id: int
var type: String
var cell: Vector2i
var pos: Vector2
## 1 to 3.
var grade: int = 1
## Inscribed runes, one for each grade at most.
var runes: Array[String] = []
## Gold paid so far, used for the sell refund.
var invested: int
## Ticks before the next shot.
var cooldown: int
## Enemy of the last shot, for the towers that look for a different one.
var last_target: int = -1
## Out of action after the blast of a fire ship.
var disabled_ticks: int
## Id of the tentacle around it, 0 for none.
var held_by: int
## What a shot does, runes included.
var profile: ShotProfile
## Only for towers with the "swoop" delivery.
var eagles: Array[Eagle] = []


## Neither shoots nor reloads.
func is_off() -> bool:
	return disabled_ticks > 0 or held_by > 0
