class_name IceView
extends Node2D
## Ice slabs: they form, stay whole, crack in their last wave, melt, and leave a trace
## under water until they come back. Each one is a single piece, like a raft.

## Drawings of a slab that melts, from the first to the last; backwards when it forms.
const MELTING := 4
const SECONDS_EACH := 0.12

var layout: BattleLayout:
	set(value):
		layout = value
		queue_redraw()
var simulation: Simulation

## Slab -> true while it is water, to notice the change.
var _melted: Dictionary[int, bool] = {}
## Slab -> when it came or went.
var _changed: Dictionary[int, float] = {}
## Slab -> animations on show, one over the other.
var _shown: Dictionary[int, Array] = {}


func show_match(new_simulation: Simulation) -> void:
	simulation = new_simulation
	_changed.clear()
	_melted.clear()
	for raft: int in simulation.state.slabs:
		_melted[raft] = simulation.state.grid.melted.has(raft)
	queue_redraw()


func advance(clock: float) -> void:
	var shown: Dictionary[int, Array] = {}
	for raft: int in simulation.state.slabs:
		var is_melted: bool = simulation.state.grid.melted.has(raft)
		if not _melted.has(raft) or _melted[raft] != is_melted:
			_melted[raft] = is_melted
			_changed[raft] = clock
		shown[raft] = _animations(raft, floori((clock - _changed.get(raft, -INF)) / SECONDS_EACH) if _changed.has(raft) else MELTING)
	for raft: int in _melted.keys():
		if not simulation.state.slabs.has(raft):
			_melted.erase(raft)
			_changed.erase(raft)
	if shown != _shown:
		_shown = shown
		queue_redraw()


## `step` counts the drawings since the slab changed.
func _animations(raft: int, step: int) -> Array[String]:
	if step < MELTING:
		var melting: String = "melt_%d" % (step if _melted[raft] else MELTING - 1 - step)
		return ["trace", melting] if _melted[raft] else [melting]
	if _melted[raft]:
		return ["trace"]
	if not SimIce.is_cracking(simulation.state, raft):
		return ["whole"]
	# Two warnings: the second when the last enemies are here.
	return ["melt_0" if simulation.state.phase == SimState.PHASE_CLEARING else "crack"]


func _draw() -> void:
	if simulation == null or layout == null or _shown.is_empty():
		return
	var sheet: SpriteSheet = SpriteSheet.find(simulation.state.level["world"] + "/slab")
	for raft: int in _shown:
		var cells: Array = simulation.state.grid.raft_cells(raft)
		for animation: String in _shown[raft]:
			for cell: Vector2i in cells:
				TerrainView.draw_piece_cell(self, layout, sheet, animation, cell, cells.has)
