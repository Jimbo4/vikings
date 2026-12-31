class_name TutorialHand
extends Control
## The hint of the tutorial: corners around the suggested cells, a hand that shows the
## gesture over and over and one of the crew who says why. Touches go through all of them.
## Measures and times from ART.

const TEXT_WIDTH := 196.0
## Left side of the bubble beside the button that undoes.
const BESIDE_UNDO := 36.0
## Moments of a drag, in seconds, then a rest until the next one.
const APPEAR := 0.2
const PRESSED := 0.5
const ARRIVED := 1.4
const LET_GO := 1.7
const GONE := 1.9
const DRAG_LOOP := 2.6
const RELEASED := 0.8
const TAP_LOOP := 1.6
## Tip of the finger from the middle of a card, and from the middle of a button.
const ON_CARD := Vector2(0, 4)
## The towers are in the last row: lower, the hand would leave a short screen.
const ON_TOWER_CARD := Vector2(0, -14)
const ON_BUTTON := Vector2(13, 11)
## Part of the way after which the piece is over the finger.
const RISE := 0.25
## Sides of a cell: each corner is between one and the next, the first at the top left.
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]
## The speaker moves only for a while.
const TALK_SECONDS := 2.5

## Who is speaking on the shore, empty after a while.
var narrator: String = ""

var _battle: Battle
var _gesture: String = ""
var _has_undo := false
var _since: float = 0.0
var _now: float = 0.0
## From the back: corners, piece, hand, bubble.
var _corners := Control.new()
var _piece := DraggedPiece.new()
var _hand := Control.new()
var _bubble: SpeechBubble


func setup(battle: Battle) -> void:
	_battle = battle
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_corners.scale = Vector2.ONE * BattleLayout.FIELD_SCALE
	_corners.draw.connect(_draw_corners)
	_hand.draw.connect(_draw_hand)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in [_corners, _piece, _hand]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)


## Only looks: nobody loses this touch.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		_battle.tutorial.touched()


## `now` is real time in seconds.
func advance(now: float) -> void:
	_now = now
	if _battle.tutorial.gesture != _gesture or _battle.can_undo() != _has_undo:
		if _battle.tutorial.gesture != _gesture:
			_since = now
		_gesture = _battle.tutorial.gesture
		_has_undo = _battle.can_undo()
		arrange()
	narrator = _speaker() if _gesture != "" and now - _since < TALK_SECONDS else ""
	_move_piece()
	_corners.queue_redraw()
	_hand.queue_redraw()


## Also after the screen has changed shape.
func arrange() -> void:
	if _bubble != null:
		_bubble.queue_free()
		_bubble = null
	if _gesture == "":
		return
	var bounds: Rect2 = _battle.voices.bounds()
	if _has_undo:
		bounds = bounds.grow_side(SIDE_LEFT, bounds.position.x - _battle.layout.left - BESIDE_UNDO)
	_bubble = SpeechBubble.create(self, _speaker(), tr("tutorial." + _gesture), _battle.voices.head_of(_speaker()), bounds, TEXT_WIDTH)


## The narrator of the level, or who is left.
func _speaker() -> String:
	var s: SimState = _battle.simulation.state
	return s.level["narrator"] if s.vikings.has(s.level["narrator"]) or s.vikings.is_empty() else s.vikings[-1]


func _is_dragging() -> bool:
	return _gesture != "" and _battle.tutorial.piece != null


## Where the finger is in a drag, from the card to below the suggested cell. A finger
## holds the piece from below, a mouse from its middle.
func _finger(time: float) -> Vector2:
	var tutorial: Tutorial = _battle.tutorial
	return (_battle.place_of(tutorial.piece) + _grip()).lerp(_battle.layout.to_canvas(tutorial.target) - _offset(), _way(time))


## Tip of the finger from the middle of the card, where the piece starts.
func _grip() -> Vector2:
	return ON_TOWER_CARD if _battle.tutorial.piece.tower_type != "" else ON_CARD


## The piece from the finger at the end.
func _offset() -> Vector2:
	return FieldTouches.finger_offset(_battle.tutorial.piece) if DisplayServer.is_touchscreen_available() else -ON_CARD


static func _way(time: float) -> float:
	return smoothstep(PRESSED, ARRIVED, time)


static func _fading(time: float) -> float:
	return 1.0 - smoothstep(LET_GO, GONE, time)


func _move_piece() -> void:
	var time: float = fmod(_now - _since, DRAG_LOOP)
	if not _is_dragging() or time < PRESSED or time >= GONE:
		_piece.stop()
		return
	var piece: Placement = _battle.tutorial.piece
	var rise: float = minf(_way(time) / RISE, 1.0)
	piece.held_at = (_finger(time) + (-_grip()).lerp(_offset(), rise) - _battle.layout.field) / BattleLayout.CELL
	_piece.layout = _battle.layout
	_piece.modulate.a = _fading(time)
	_piece.follow(piece)


## Only the outer corners of the shape, all with the same clock.
func _draw_corners() -> void:
	var cells: Array[Vector2i] = _battle.tutorial.cells
	var sheet: SpriteSheet = SpriteSheet.find("ui/hint_corner")
	var field: BattleLayout = _battle.layout.for_field()
	for cell: Vector2i in cells:
		for turn: int in 4:
			var side: Vector2i = SIDES[turn]
			var next: Vector2i = SIDES[(turn + 1) % 4]
			if not cells.has(cell + side) and not cells.has(cell + next):
				sheet.draw(_corners, sheet.frame_at("idle", _now), field.to_canvas(SimGrid.center(cell)), false, turn * PI / 2.0)


func _draw_hand() -> void:
	if _gesture == "":
		return
	var pose: Dictionary = _pose()
	if not pose.is_empty():
		SpriteSheet.find("ui/hand").draw(_hand, pose["frame"], pose["tip"], false, 0.0, Color(Color.WHITE, pose["strength"]))


## {"frame", "tip", "strength"} of the hand now, empty during the rest.
func _pose() -> Dictionary:
	var sheet: SpriteSheet = SpriteSheet.find("ui/hand")
	if _is_dragging():
		var time: float = fmod(_now - _since, DRAG_LOOP)
		if time >= GONE:
			return {}
		var pose: String = "point" if time < APPEAR else ("press" if time < PRESSED else "hold")
		return {"frame": sheet.frame_at(pose, time - APPEAR if pose == "press" else time), "tip": _finger(time), "strength": minf(time / APPEAR, _fading(time))}
	var time: float = fmod(_now - _since, TAP_LOOP)
	var is_down: bool = time >= APPEAR and time < RELEASED
	return {"frame": sheet.frame_at("press", time - APPEAR) if is_down else sheet.frame_at("point", time), "tip": _battle.wave_place() + ON_BUTTON, "strength": minf(time / APPEAR, 1.0)}
