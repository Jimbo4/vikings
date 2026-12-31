class_name Tower
extends RefCounted
## State of one tower.

var id: int
var type: String
var cell: Vector2i
var pos: Vector2
## 1 to 4.
var grade: int = 1
## Inscribed runes, at most "rune_slots" of the rules.
var runes: Array[String] = []
## Gold paid so far, used for the sell refund.
var invested: int
## What it has drunk, like SimState.potion, with the "waves" it still lasts.
var potion: Dictionary = {}
## Ticks before the next shot; what is left below 0 shortens the following wait, so that
## the rate is exact.
var cooldown: float
## From 0 to 1, for a tower that gathers its strength before a "nova".
var charge: float
## Enemy of the last shot, for the towers that look for a different one.
var last_target: int = -1
## Out of action after the blast of a fire ship, a pose or a howl.
var disabled_ticks: int
## Back in action just now: nobody can put it out again.
var awake_ticks: int
## Id of the tentacle around it, 0 for none.
var held_by: int
## Under water, where its slab of ice has melted: see SimIce.
var sunk := false
## What a shot does, runes included.
var profile: ShotProfile
## Only for towers with the "swoop" delivery.
var eagles: Array[Eagle] = []


## Neither shoots nor reloads.
func is_off() -> bool:
	return disabled_ticks > 0 or held_by > 0 or sunk


## Whether somebody can put it out now: never twice in a row.
func can_go_out() -> bool:
	return not is_off() and awake_ticks == 0
