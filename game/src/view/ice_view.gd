class_name IceView
extends Node2D
## Ice slabs: they form, stay whole, crack in their last wave, melt, and leave a trace under
## water until they come back. Shapes and states from art/STYLE.md.

const SHAPES := 3
const REDRAWS_PER_SECOND := 8.0

var layout: BattleLayout:
	set(value):
		layout = value
		queue_redraw()
var simulation: Simulation

var _clock: float = 0.0
var _drawn: Array = []
## Cell -> number of its slab, melted ones apart.
var _slabs: Dictionary[Vector2i, int] = {}
## Cell -> when its slab came or went.
var _changed: Dictionary[Vector2i, float] = {}


func show_match(new_simulation: Simulation) -> void:
	simulation = new_simulation
	_slabs = _find()
	_changed.clear()
	_drawn = []


func advance(clock: float) -> void:
	_clock = clock
	var found: Dictionary[Vector2i, int] = _find()
	for cell: Vector2i in found.merged(_slabs):
		if found.has(cell) != _slabs.has(cell):
			_changed[cell] = clock
	_slabs = found
	visible = not (simulation.state.slabs.is_empty() and _changed.is_empty())
	var now: Array = [floori(clock * REDRAWS_PER_SECOND), _slabs, simulation.state.grid.melted.size()]
	if visible and now != _drawn:
		_drawn = now
		queue_redraw()


func _find() -> Dictionary[Vector2i, int]:
	var found: Dictionary[Vector2i, int] = {}
	for raft: int in simulation.state.slabs:
		if simulation.state.grid.melted.has(raft):
			continue
		for cell: Vector2i in simulation.state.grid.raft_cells(raft):
			found[cell] = raft
	return found


func _draw() -> void:
	if simulation == null or layout == null:
		return
	var world: String = simulation.state.level["world"]
	var sheet: SpriteSheet = SpriteSheet.find(world + "/floe")
	for cells: Array in simulation.state.grid.melted.values():
		for cell: Vector2i in cells:
			sheet.draw(self, sheet.frame_at(sheet.pick(["trace_%d" % _shape(cell)]), _clock), layout.to_canvas(SimGrid.center(cell)))
	for cell: Vector2i in _changed.keys():
		var change: String = "%s_%d" % ["form" if _slabs.has(cell) else "melt", _shape(cell)]
		if _clock - _changed[cell] >= sheet.duration(change):
			_changed.erase(cell)
		else:
			sheet.draw(self, sheet.frame_at(change, _clock - _changed[cell]), layout.to_canvas(SimGrid.center(cell)))
	for cell: Vector2i in _slabs:
		if not _changed.has(cell):
			draw_cell(self, layout, world, cell, _crack(_slabs[cell]))


## 0 for a whole slab, then two warnings: the second when the last enemies are here.
func _crack(raft: int) -> int:
	if not SimIce.is_cracking(simulation.state, raft):
		return 0
	return 2 if simulation.state.phase == SimState.PHASE_CLEARING else 1


## Shared with the piece in the hand.
static func draw_cell(canvas: CanvasItem, where: BattleLayout, world: String, cell: Vector2i, crack: int = 0) -> void:
	var sheet: SpriteSheet = SpriteSheet.find(world + "/floe")
	var frame: int = sheet.frame_at("whole_%d" % _shape(cell), 0.0) if crack == 0 else int(sheet.animations["crack_%d" % _shape(cell)]["from"]) + crack - 1
	sheet.draw(canvas, frame, where.to_canvas(SimGrid.center(cell)))


## Always the same for a cell.
static func _shape(cell: Vector2i) -> int:
	return (cell.x * cell.x + cell.y * 5 + cell.x * cell.y) % SHAPES + 1
