class_name PlanningView
extends Node2D
## What helps to decide: free cells, range of the towers and preview of what is
## being placed. The route of the enemies is never shown: guessing it is part of
## the game (G-22).

## Distance between two dots of a range, in canvas units.
const DOT_STEP := 8.0

var layout: BattleLayout
var simulation: Simulation
var placement: Placement
var selected: Tower
## Free cell touched before choosing a tower.
var marked_cell := SimGrid.NO_CELL

var _clock: float = 0.0


## `seconds` is real time: the hints also move while the game is paused.
func advance(seconds: float) -> void:
	_clock = seconds
	queue_redraw()


func _draw() -> void:
	if simulation == null:
		return
	if selected != null:
		_draw_range(selected.pos, _reach(selected.type, selected.grade), Palette.SNOW)
		_draw_corners(selected.cell, Palette.GOLD)
	if marked_cell != SimGrid.NO_CELL:
		_draw_corners(marked_cell, Palette.GOLD)
	if placement == null:
		return
	if placement.is_raft():
		_draw_raft()
	else:
		_draw_tower()


func _reach(type: String, grade: int) -> float:
	return simulation.state.content.towers[type]["grades"][grade - 1]["range"]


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


func _draw_corners(cell: Vector2i, colour: Color) -> void:
	var sheet: SpriteSheet = SpriteSheet.find("ui/cell_mark")
	sheet.draw(self, 0, layout.to_canvas(SimGrid.center(cell)), false, 0.0, colour)


func _draw_tower() -> void:
	for cell: Vector2i in placement.free_cells():
		_draw_corners(cell, Palette.SNOW)
	if not placement.has_cell():
		return
	var pos: Vector2 = SimGrid.center(placement.cell)
	_draw_range(pos, _reach(placement.tower_type, 1), Palette.SNOW if placement.can_confirm() else Palette.RED_LIGHT)
	_draw_corners(placement.cell, Palette.GOLD)
	ActorsView.draw_tower(self, placement.tower_type, 1, layout.to_canvas(pos), _clock, INF, false, 0, Color(1.0, 1.0, 1.0, 0.8))


func _draw_raft() -> void:
	if not placement.has_cell():
		return
	var sheet: SpriteSheet = SpriteSheet.find("tiles/raft")
	var tint: Color = Color(1.0, 1.0, 1.0, 0.85) if placement.can_confirm() else Color(1.0, 0.35, 0.35, 0.75)
	for cell: Vector2i in placement.cells:
		TerrainView.draw_raft_cell(self, layout, sheet, cell, func(other: Vector2i) -> bool: return placement.cells.has(other), tint)
		_draw_corners(cell, Palette.GOLD if placement.can_confirm() else Palette.RED_LIGHT)
