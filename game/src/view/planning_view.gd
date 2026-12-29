class_name PlanningView
extends Node2D
## What helps to decide: free cells, route of the boats, range of the towers and
## preview of what is being placed.

var layout: BattleLayout
var simulation: Simulation
var placement: Placement
var selected: Tower
## Free cell touched before choosing a tower.
var marked_cell := SimGrid.NO_CELL

var _clock: float = 0.0
var _routes: Array[Array] = []


func refresh_routes() -> void:
	_routes = simulation.routes()


## `seconds` is real time: the hints also move while the game is paused.
func advance(seconds: float) -> void:
	_clock = seconds
	queue_redraw()


func _draw() -> void:
	if simulation == null:
		return
	var new_route: bool = placement != null and placement.is_raft() and placement.can_confirm()
	if new_route:
		_draw_routes(placement.routes, Palette.GOLD)
	elif not simulation.state.has_enemies() and not simulation.is_over():
		_draw_routes(_routes, Color(Palette.FOAM, 0.75))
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


func _draw_routes(routes: Array[Array], colour: Color) -> void:
	for route: Array in routes:
		var points: PackedVector2Array = [layout.to_canvas(Vector2(route[0]) + Vector2(0.5, -0.5))]
		for cell: Vector2i in route:
			points.append(layout.to_canvas(SimGrid.center(cell)))
		var walked: float = fposmod(_clock * 14.0, 12.0)
		for i: int in points.size() - 1:
			var length: float = points[i].distance_to(points[i + 1])
			while walked < length:
				var pos: Vector2 = points[i].lerp(points[i + 1], walked / length).round()
				draw_rect(Rect2(pos - Vector2(1.0, 0.0), Vector2(4.0, 4.0)), Palette.SHADOW)
				draw_rect(Rect2(pos - Vector2.ONE, Vector2(3.0, 3.0)), colour)
				walked += 12.0
			walked -= length


func _draw_range(pos: Vector2, reach: float, colour: Color) -> void:
	if reach <= 0.0:
		# A menhir reaches the eight cells around.
		var corner: Vector2 = layout.to_canvas(pos - Vector2.ONE * 1.5)
		draw_rect(Rect2(corner, Vector2.ONE * BattleLayout.CELL * 3.0), Color(colour, 0.15))
		draw_rect(Rect2(corner, Vector2.ONE * BattleLayout.CELL * 3.0), Color(colour, 0.8), false, 1.0)
		return
	draw_circle(layout.to_canvas(pos), reach * BattleLayout.CELL, Color(colour, 0.12))
	draw_arc(layout.to_canvas(pos), reach * BattleLayout.CELL, 0.0, TAU, 48, Color(colour, 0.8), 1.0)


func _draw_corners(cell: Vector2i, colour: Color) -> void:
	var from: Vector2 = layout.to_canvas(Vector2(cell)) + Vector2(2.0, 2.0)
	var last: float = BattleLayout.CELL - 5.0
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var pos: Vector2 = from + corner * last
		draw_rect(Rect2(pos - Vector2(corner.x * 4.0, 0.0), Vector2(5.0, 1.0)), colour)
		draw_rect(Rect2(pos - Vector2(0.0, corner.y * 4.0), Vector2(1.0, 5.0)), colour)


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
