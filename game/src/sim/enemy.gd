class_name Enemy
extends RefCounted
## State of one enemy. Durations are in ticks.

const LAYER_FLOATING := 1
const LAYER_SUBMERGED := 2
const LAYER_FLYING := 4
const LAYER_BITS: Dictionary = {"floating": LAYER_FLOATING, "submerged": LAYER_SUBMERGED, "flying": LAYER_FLYING}

var id: int
var type: String
## Piece of a serpent ("head", "body" or "tail"), empty for the others.
var part: String = ""
var serpent: Serpent
## Tiles behind the head, along its wake.
var wake_distance: float
## Index of its wave, or -1 in the laboratory.
var wave: int = -1
var alive := true
## Tower type that a guardian brings, empty for the others.
var unlocks: String = ""
## The tower that a tentacle wraps, and the id of who put it out: see SimTentacles.
var holds: Tower
var parent: int = -1
## Since the last limb that it put out.
var limb_ticks: int
## Rune that it carries, empty for the others. See SimElites.
var elite: String = ""
## Hits that its ice still absorbs.
var crust: int
var fireproof := false
## Since its last bolt.
var elite_ticks: int

var max_hp: float
var hp: float
## Share of their range within which the towers see it.
var sight: float = 1.0
## Tiles per tick before slowdowns.
var speed: float
var layer: int
var size: int
var radius: float
var gold: int
## Vikings it takes along when it reaches the shore. For a boss they are the whole
## notches of its health: each one that breaks saves a viking (D-054).
var vikings: int
## Notches of a boss when it was whole, 0 for the others.
var notches: int
var freeze_threshold: int
## Share of its speed that ice leaves, and whether pushes do nothing to it.
var frozen_pace: float
var steady: bool

var pos: Vector2
var cell: Vector2i
var next: Vector2i
var heading := Vector2i.DOWN
## The route it has chosen, as the steps left from each of its cells: see SimGrid.ways.
var way: PackedInt32Array
## Where a flier is going.
var landing := Vector2.INF
## Tiles left to the shore. Towers aim at the lowest value.
var remaining: float

var burn_ticks: int
var burn_dps: float
var burn_profile: ShotProfile
var chill_ticks: int
var chill_stacks: int
var chill_slow: float
var frozen_ticks: int
## Tick of the last freeze: new ice cannot be shattered before the next one.
var frozen_since: int = -1
var freeze_count: int
var freeze_immunity: int
var wet_ticks: int
var bleed_ticks: int
var bleed_dps: float
var bleed_profile: ShotProfile
## The stare of an idol.
var slow_ticks: int
var slow: float
var surfaced_ticks: int
## Ticks on the surface and under water, 0 for who never dives. See SimDiving.
var dive_up: int
var dive_down: int
var dive_ticks: int
var under := false
## Under because of the deep water, and not of its own times.
var in_deep := false
## Ticks before it comes up when its spout can be seen, 0 for who has none.
var dive_spout: int
## What it is doing instead of going on, empty when it goes on, the ticks left, the tick
## when it began, and those since the last time: see SimActs.
var act: String = ""
var act_ticks: int
var act_since: int
var act_wait: int
var has_posed := false
## Way that it had in front when it came in, in tiles; 0 for who does not sail nor fly to
## the shore.
var trip: float
## Tiles still to drift back, ticks before another push and pushes received.
var push_left: float
var push_rest: int
var push_count: int
## Strongest push that came during the rest, in tiles: it starts when the rest is over.
var push_next: float
var push_next_by_water := false
## Since the last time it healed the others.
var heal_ticks: int


## Layer that counts for targeting: surfaced enemies are treated as floating, and who
## is diving as submerged.
func current_layer() -> int:
	if under:
		return LAYER_SUBMERGED
	return LAYER_FLOATING if surfaced_ticks > 0 and layer == LAYER_SUBMERGED else layer


## More health, as the waves and the difficulty ask.
func strengthen(factor: float) -> void:
	max_hp *= factor
	hp = max_hp


func become_boss() -> void:
	notches = vikings


## Healing never mends a broken notch.
func most_hp() -> float:
	return max_hp * vikings / notches if notches > 0 else max_hp


## How many notches its health is still worth.
func whole_notches() -> int:
	return clampi(ceili(hp / max_hp * notches), 0, notches)


func is_raging() -> bool:
	return fireproof and hp < max_hp / 2.0


func has_status(status: String) -> bool:
	match status:
		"burning":
			return burn_ticks > 0
		"chilled":
			return chill_ticks > 0
		"frozen":
			return frozen_ticks > 0
		"wet":
			return wet_ticks > 0
		"bleeding":
			return bleed_ticks > 0
		"slowed":
			return slow_ticks > 0
	return false


func clear_status(status: String) -> void:
	match status:
		"burning":
			burn_ticks = 0
			burn_dps = 0.0
		"chilled":
			chill_ticks = 0
			chill_stacks = 0
			chill_slow = 0.0
		"frozen":
			frozen_ticks = 0
		"wet":
			wet_ticks = 0
		"bleeding":
			bleed_ticks = 0
			bleed_dps = 0.0
		"slowed":
			slow_ticks = 0
			slow = 0.0


func statuses() -> PackedStringArray:
	var active: PackedStringArray = []
	for status: String in ["burning", "chilled", "frozen", "wet", "bleeding", "slowed"]:
		if has_status(status):
			active.append(status)
	return active
