class_name PlanningView
extends Node2D
## What helps to decide: free cells, range of the towers and the cell where the
## tower in hand would fall. A raft would hide its own lights: see DraggedPiece. The
## route of the enemies is never shown: guessing it is part of the game (G-22).

## Distance between two dots of a range, in canvas units.
const DOT_STEP := 8.0
## Cells per second of a range that grows over a raft.
const GROWTH := 5.0

var layout: BattleLayout
var simulation: Simulation
var placement: Placement
var selected: Tower
## Cells of the raft being looked at.
var raft_cells: Array[Vector2i] = []
## Where a touch would put the chosen piece.
var open_cells: Array[Vector2i] = []

## In front of the towers, which cover their cells: those that can take a rune or a potion.
var over := Node2D.new()

## Range drawn for the tower in hand, 0 while there is none.
var _reach: float = 0.0
var _last: float = 0.0


func _init() -> void:
	over.draw.connect(_draw_towers_to_choose)


## `seconds` is real time: the hints also move while the game is paused.
func advance(seconds: float) -> void:
	_follow_reach(seconds - _last)
	_last = seconds
	queue_redraw()
	over.queue_redraw()


func _draw() -> void:
	if simulation == null:
		return
	if selected != null:
		_draw_range(selected.pos, selected.profile.attack_range, Palette.SNOW)
		_draw_mark(selected.cell, "cell_mark", Palette.GOLD)
	for cell: Vector2i in raft_cells:
		_draw_mark(cell, "cell_mark", Palette.GOLD)
	if placement == null:
		for cell: Vector2i in open_cells:
			if not simulation.state.tower_at.has(cell):
				_draw_mark(cell, "cell_mark")
	elif placement.tower_type != "":
		_draw_tower()


## A raft gives more range: the ring is seen growing when the tower comes over it.
func _follow_reach(delta: float) -> void:
	if placement == null or placement.tower_type == "" or not placement.has_cell():
		_reach = 0.0
		return
	var s: SimState = simulation.state
	var wanted: float = ShotProfile.reach(s.content, placement.tower_type, 1, s.boons)
	_reach = wanted if _reach == 0.0 else move_toward(_reach, wanted, delta * GROWTH)


## Dots around what the tower can reach, unless it is everything.
func _draw_range(pos: Vector2, reach: float, colour: Color) -> void:
	if is_inf(reach):
		return
	var center: Vector2 = layout.to_canvas(pos)
	var radius: float = reach * layout.cell
	var count: int = roundi(TAU * radius / DOT_STEP)
	for i: int in count:
		_draw_dot(center + Vector2.from_angle(TAU * i / count) * radius, colour)


func _draw_dot(pos: Vector2, colour: Color) -> void:
	var corner: Vector2 = (pos - Vector2.ONE).round()
	# The ink keeps it in sight on the snow.
	draw_rect(Rect2(corner - Vector2.ONE, Vector2(4.0, 4.0)), Palette.INK)
	draw_rect(Rect2(corner, Vector2(2.0, 2.0)), colour)


func _draw_mark(cell: Vector2i, symbol: String, colour: Color = Color.WHITE, canvas: Node2D = self) -> void:
	SpriteSheet.find("ui/" + symbol).draw(canvas, 0, layout.to_canvas(SimGrid.center(cell)), false, 0.0, colour)


## Every tower that can take the rune, also in place of another one.
func _draw_towers_to_choose() -> void:
	if simulation == null:
		return
	if placement == null:
		for cell: Vector2i in open_cells:
			if simulation.state.tower_at.has(cell):
				_draw_mark(cell, "tower_mark", Color.WHITE, over)
		return
	if not placement.is_rune() and not placement.is_potion():
		return
	for tower: Tower in simulation.state.towers:
		var error: String = simulation.check(placement.command_at(tower.cell))
		# A rune can take the place of another.
		var is_open: bool = error in ["", "no_free_slot"]
		if tower.cell == placement.cell:
			_draw_mark(tower.cell, "cell_ok" if is_open else "cell_no", Color.WHITE, over)
		elif is_open:
			_draw_mark(tower.cell, "tower_mark", Color.WHITE, over)


func _draw_tower() -> void:
	for cell: Vector2i in placement.free_cells():
		if cell != placement.cell:
			_draw_mark(cell, "cell_mark")
	if not placement.has_cell():
		return
	_draw_range(SimGrid.center(placement.cell), _reach, Palette.SNOW)
	_draw_mark(placement.cell, "cell_ok" if placement.can_confirm() else "cell_no")
