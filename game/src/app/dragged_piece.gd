class_name DraggedPiece
extends Control
## The tower, raft or rune in the hand of the player, in front of everything: it follows
## the finger all the time, wherever it goes (D-032). When it is let go it falls into
## its cell or flies back to its card.

const FALL_SECONDS := 0.1
const RETURN_SECONDS := 0.18

## In the pixels of the field, like all that is drawn here.
var layout: BattleLayout:
	set(value):
		layout = value.for_field()
## Null when the hand is empty and nothing is flying.
var piece: Placement
## Centre of the piece.
var point: Vector2

var _is_flying := false
var _goes_home := false
var _from: Vector2
var _to: Vector2
var _since: float = 0.0
var _now: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	scale = Vector2.ONE * BattleLayout.FIELD_SCALE


func follow(new_piece: Placement) -> void:
	piece = new_piece
	_is_flying = false
	point = layout.to_canvas(piece.held_at)
	queue_redraw()


## `to` is a point in cells.
func fall(to: Vector2) -> void:
	_fly(layout.to_canvas(to), false)


## `to` is a point of the canvas.
func go_home(to: Vector2) -> void:
	_fly(to / BattleLayout.FIELD_SCALE, true)


## The card stays empty while its piece is away.
func is_from_card(tower_type: String, raft: int, rune: String = "") -> bool:
	return piece != null and (not _is_flying or _goes_home) and piece.tower_type == tower_type and piece.raft == raft and piece.rune == rune


## Cell of the tower that has not touched the ground yet.
func falling_cell() -> Vector2i:
	return piece.cell if piece != null and _is_flying and not _goes_home and piece.tower_type != "" else SimGrid.NO_CELL


func stop() -> void:
	piece = null
	_is_flying = false
	queue_redraw()


## `now` is real time in seconds.
func advance(now: float) -> void:
	_now = now
	if piece == null:
		return
	if _is_flying:
		var progress: float = (now - _since) / (RETURN_SECONDS if _goes_home else FALL_SECONDS)
		if progress >= 1.0:
			stop()
			return
		point = _from.lerp(_to, ease(progress, 0.5))
	queue_redraw()


func _fly(to: Vector2, home: bool) -> void:
	_from = point
	_to = to
	_since = _now
	_is_flying = true
	_goes_home = home


func _draw() -> void:
	if piece == null:
		return
	if piece.is_rune():
		SpriteSheet.find("runes_large/" + piece.rune).draw(self, 0, point)
		return
	if not piece.is_raft():
		ActorsView.draw_tower(self, piece.tower_type, 1, point.round(), _now)
		return
	var world: String = piece.simulation.state.level["world"]
	var sheet: SpriteSheet = SpriteSheet.find(world + "/raft")
	draw_set_transform((point - layout.to_canvas(piece.middle())).round())
	for cell: Vector2i in piece.shape:
		if piece.simulation.state.level["raft_waves"] > 0:
			IceView.draw_cell(self, layout, world, cell)
			continue
		TerrainView.draw_raft_cell(self, layout, sheet, cell, func(other: Vector2i) -> bool: return piece.shape.has(other))
	draw_set_transform(Vector2.ZERO)
	if not _is_flying:
		_light_cells()


## Where the raft would fall, over it: a red cross only on the cells in the way.
func _light_cells() -> void:
	for cell: Vector2i in piece.cells:
		var symbol: String = "cell_ok"
		if not piece.can_confirm():
			symbol = "cell_no" if piece.blocked.has(cell) else "cell_mark"
		SpriteSheet.find("ui/" + symbol).draw(self, 0, layout.to_canvas(SimGrid.center(cell)))
