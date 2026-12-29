class_name Zone
extends RefCounted
## State of one cell: "burning", "frozen", "wet", "steam"... There is at most one
## zone of each kind per cell.

var id: int
var kind: String
var cell_index: int
var ticks_left: int
var dps: float
## Element strength, owner and runes, in the same form used by shots.
var profile: ShotProfile
var layers: int
var element: String
var slow: float
var surfaces: bool
var wets: bool


func cell() -> Vector2i:
	@warning_ignore("integer_division")
	return Vector2i(cell_index % SimGrid.WIDTH, cell_index / SimGrid.WIDTH)
