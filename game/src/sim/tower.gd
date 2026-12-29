class_name Tower
extends RefCounted
## State of one tower.

var id: int
var type: String
var cell: Vector2i
var pos: Vector2
## 1 to 3.
var grade: int = 1
## Inscribed runes. With the "type" rule all the towers of a type share this list.
var runes: Array
## Gold paid so far, used for the sell refund.
var invested: int
## Ticks before the next shot.
var cooldown: int
## Out of action after the blast of a fire ship.
var disabled_ticks: int
## What a shot does, runes included. Null for towers that do not attack.
var profile: ShotProfile
## Ids of the towers whose runes reach this one.
var linked_from: Array[int] = []
## Runes received from a menhir, and those among them that have no effect because
## enough copies are already there.
var received_runes: Array[String] = []
var ignored_runes: Array[String] = []
## Only for towers with the "swoop" delivery.
var eagles: Array[Eagle] = []
