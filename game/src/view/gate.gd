class_name Gate
extends RefCounted
## What closes a mouth of the fjord until its wave (D-061): it stands on both banks, and
## breaks when the mouth opens.

## From a side the edge of the screen would cut it: it stands a bit further in, in pixels
## of the field.
const SIDE_SHIFT := 8.0
## From the top of the tallest drawing to its centre.
const HEAD := 32.0

## Below zero, to be sorted together with the towers and the enemies of the same height.
var id: int
var entry: int
var pos: Vector2
var opened_at: float = INF


## One for each entry that is still closed, none in the pictures of the Edda.
static func all_of(s: SimState) -> Array[Gate]:
	var gates: Array[Gate] = []
	if s.phase == SimState.PHASE_LAB:
		return gates
	for i: int in s.grid.entries.size():
		if not SimEntries.is_open(s, i):
			var gate := Gate.new()
			gate.entry = i
			gate.id = -1 - i
			gate.pos = SimGrid.center(s.grid.entries[i])
			gates.append(gate)
	return gates


func draw(canvas: CanvasItem, layout: BattleLayout, s: SimState, clock: float) -> void:
	var sheet: SpriteSheet = SpriteSheet.find(s.level["world"] + "/gate")
	var since: float = clock - opened_at
	if since >= sheet.duration("open"):
		return
	var frame: int = sheet.frame_at("closed", clock) if since < 0.0 else sheet.frame_at("open", since)
	sheet.draw(canvas, frame, place(layout, s))


func still_stands_on(cell: Vector2i, s: SimState, clock: float) -> bool:
	return s.grid.entries[entry] == cell and clock - opened_at < SpriteSheet.find(s.level["world"] + "/gate").duration("open")


func place(layout: BattleLayout, s: SimState) -> Vector2:
	return in_sight(layout, pos) + Vector2(s.grid.way_in(s.grid.entries[entry]).x * SIDE_SHIFT, 0.0)


## Where something stands on an entry: on low screens a bit below the first row, or the
## upper edge would cut it.
static func in_sight(layout: BattleLayout, center: Vector2) -> Vector2:
	var place_there: Vector2 = layout.to_canvas(center)
	return Vector2(place_there.x, maxf(place_there.y, layout.safe_top + HEAD))
