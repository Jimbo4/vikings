class_name PlanningView
extends Node2D
## What helps to decide: free cells, range of the towers and the cell where the
## tower in hand would fall. A raft would hide its own lights: see DraggedPiece. The
## route of the enemies is never shown: guessing it is part of the game (G-22).

## Distance between two dots of a range, in canvas units.
const DOT_STEP := 8.0

var layout: BattleLayout
var simulation: Simulation
var placement: Placement
var selected: Tower
## Cells of the raft being looked at.
var raft_cells: Array[Vector2i] = []


## `seconds` is real time: the hints also move while the game is paused.
func advance(_seconds: float) -> void:
	queue_redraw()


func _draw() -> void:
	if simulation == null:
		return
	if selected != null:
		_draw_range(selected.pos, _reach(selected.type, selected.grade), Palette.SNOW)
		_draw_mark(selected.cell, "cell_mark", Palette.GOLD)
	for cell: Vector2i in raft_cells:
		_draw_mark(cell, "cell_mark", Palette.GOLD)
	if placement == null:
		return
	if placement.is_rune():
		_draw_rune_targets()
	elif not placement.is_raft():
		_draw_tower()


func _reach(type: String, grade: int) -> float:
	return simulation.state.content.towers[type]["grades"][grade - 1]["range"] * simulation.state.boons.reach


## Dots around what the tower can reach.
func _draw_range(pos: Vector2, reach: float, colour: Color) -> void:
	var center: Vector2 = layout.to_canvas(pos)
	if reach > 0.0:
		var radius: float = reach * BattleLayout.CELL
		var count: int = roundi(TAU * radius / DOT_STEP)
		for i: int in count:
			_draw_dot(center + Vector2.from_angle(TAU * i / count) * radius, colour)
		return
	# A menhir reaches the eight cells around.
	var half: float = BattleLayout.CELL * 1.5
	for i: int in roundi(2.0 * half / DOT_STEP):
		var along: float = i * DOT_STEP - half
		for dot: Vector2 in [Vector2(along, -half), Vector2(half, along), Vector2(-along, half), Vector2(-half, -along)]:
			_draw_dot(center + dot, colour)


func _draw_dot(pos: Vector2, colour: Color) -> void:
	draw_rect(Rect2((pos - Vector2.ONE).round(), Vector2(2.0, 2.0)), colour)


func _draw_mark(cell: Vector2i, symbol: String, colour: Color = Color.WHITE) -> void:
	SpriteSheet.find("ui/" + symbol).draw(self, 0, layout.to_canvas(SimGrid.center(cell)), false, 0.0, colour)


## Every tower that can take the rune, also in place of another one.
func _draw_rune_targets() -> void:
	for tower: Tower in simulation.state.towers:
		var error: String = simulation.check({"type": "inscribe", "rune": placement.rune, "cell": tower.cell})
		var is_open: bool = error in ["", "no_free_slot"]
		if tower.cell == placement.cell:
			_draw_mark(tower.cell, "cell_ok" if is_open else "cell_no")
		elif is_open:
			_draw_mark(tower.cell, "cell_mark")


func _draw_tower() -> void:
	for cell: Vector2i in placement.free_cells():
		if cell != placement.cell:
			_draw_mark(cell, "cell_mark")
	if not placement.has_cell():
		return
	_draw_range(SimGrid.center(placement.cell), _reach(placement.tower_type, 1), Palette.SNOW)
	_draw_mark(placement.cell, "cell_ok" if placement.can_confirm() else "cell_no")
