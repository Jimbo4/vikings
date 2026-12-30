class_name CellNoise
extends RefCounted
## Chance that is always the same for a cell: the same numbers as `_hash` in
## art/pix/gen/terrain.py, so the game and the scenes of ART show the same places.

const START := 2166136261
const PRIME := 16777619
const LAST := 2246822519
const WORD := 0xFFFFFFFF


## From 0 to 1, 1 excluded. `salt` tells apart the choices made for one cell.
static func at(cell: Vector2i, salt: int) -> float:
	var value: int = START
	for part: int in [cell.x, cell.y, salt]:
		value = ((value ^ (part & 0xFFFF)) * PRIME) & WORD
	value ^= value >> 15
	return ((value * LAST) & WORD) / 4294967296.0
