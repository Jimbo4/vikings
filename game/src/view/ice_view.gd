class_name IceView
extends Node2D
## Ice floes: whole, cracked in the wave before they melt, or a trace under the water
## where they will come back. Shapes and states from art/STYLE.md.

const SHAPES := 3
const REDRAWS_PER_SECOND := 8.0

var layout: BattleLayout:
	set(value):
		layout = value
		queue_redraw()
var simulation: Simulation

var _clock: float = 0.0
var _drawn: Array = []
var _ice: PackedByteArray
## Cell index -> when it melted or froze.
var _changed: Dictionary[int, float] = {}


func show_match(new_simulation: Simulation) -> void:
	simulation = new_simulation
	_ice = simulation.state.grid.ice
	_changed.clear()
	_drawn = []


func advance(clock: float) -> void:
	_clock = clock
	var grid: SimGrid = simulation.state.grid
	if not grid.has_floes():
		hide()
		return
	show()
	if grid.ice != _ice:
		for cell: Vector2i in grid.floes:
			if grid.ice[SimGrid.index(cell)] != _ice[SimGrid.index(cell)]:
				_changed[SimGrid.index(cell)] = clock
		_ice = grid.ice
	var now: Array = [floori(clock * REDRAWS_PER_SECOND), _crack()]
	if now != _drawn:
		_drawn = now
		queue_redraw()


## 0 for whole floes, then two warnings: the second when the last enemies are here.
func _crack() -> int:
	if not SimIce.is_cracking(simulation.state):
		return 0
	return 1 if simulation.state.phase == SimState.PHASE_SPAWNING else 2


func _draw() -> void:
	var sheet: SpriteSheet = SpriteSheet.find("tiles/floe")
	if simulation == null or layout == null or sheet == null:
		return
	for cell: Vector2i in simulation.state.grid.floes:
		var i: int = SimGrid.index(cell)
		sheet.draw(self, _frame(sheet, _ice[i] == 1, _clock - _changed.get(i, -INF), _shape(cell)), layout.to_canvas(SimGrid.center(cell)))


## Always the same for a cell.
static func _shape(cell: Vector2i) -> int:
	return (cell.x * cell.x + cell.y * 5 + cell.x * cell.y) % SHAPES + 1


func _frame(sheet: SpriteSheet, is_solid: bool, since: float, shape: int) -> int:
	var change: String = "%s_%d" % ["form" if is_solid else "melt", shape]
	if since < sheet.duration(change):
		return sheet.frame_at(change, since)
	if not is_solid:
		return sheet.frame_at("trace_%d" % shape, _clock)
	if _crack() == 0:
		return sheet.frame_at("whole_%d" % shape, 0.0)
	return int(sheet.animations["crack_%d" % shape]["from"]) + _crack() - 1
