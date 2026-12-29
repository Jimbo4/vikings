class_name HandScreen
extends Screen
## Which towers the guardians bring, for who owns more than a match can hold. Towers
## are dragged between the rafts and the shore, or exchanged with two touches. Layout
## from art/scenes/hand.toml and its compact twin.

signal started
signal closed

const COLUMNS := 11
## Columns of the rafts; the towers of the start stand on rocks before the second.
const PLACES: Array[int] = [1, 3, 5, 7, 9]
## Rows of water below the rafts.
const ROWS_BELOW := 4
const PANEL_HEIGHT := 106.0
const FINGER_OFFSET := Vector2(0.0, -BattleLayout.CELL)
const DRAG_START := 5.0
const REACH := 26.0
const BODY := Vector2(0.0, -8.0)
const TEXT := Rect2(12, 23, 250, 36)
const LINE := 12.0
## Vikings who watch from the shore: distance from the left and from the panel.
const WATCHING: Dictionary[String, Vector2] = {"viking_09": Vector2(30, -14), "viking_03": Vector2(236, -22)}
const START := Rect2(4, 64, 262, 36)

var _content: Content
var _tree: WorldTree
var _sounds: SoundPlayer
var _layout: BattleLayout
## Towers there from the start: they do not move.
var _first: Array[String] = []
## Guardians of the level, in order: {"enemy", "wave"}.
var _guardians: Array[Dictionary] = []
## Towers on the rafts and then those on the shore.
var _towers: Array[String] = []
## Tower described in the panel, and the one waiting for a second touch.
var _shown: String
var _picked: String = ""

var _sea := TerrainView.new()
var _pieces := Control.new()
var _row: int
var _pressed: String = ""
var _press_at: Vector2
var _finger: Vector2
var _is_dragging := false
var _now: float = 0.0


func _init(content: Content, tree: WorldTree, sounds: SoundPlayer, level: Dictionary) -> void:
	_content = content
	_tree = tree
	_sounds = sounds
	_first.assign(level["towers"])
	for i: int in level["waves"].size():
		var guardian: Dictionary = level["waves"][i]["guardian"]
		if not guardian.is_empty():
			_guardians.append({"enemy": guardian["enemy"], "wave": i + 1})
	_towers = tree.loadout.guardian_towers(content, level)
	for type: String in tree.loadout.arsenal(content, level):
		if not _towers.has(type):
			_towers.append(type)
	_shown = _towers[_guardians.size()]
	_sea.shore_rows = 20
	_pieces.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pieces.draw.connect(_draw_pieces)


func arrange(layout: BattleLayout) -> void:
	size = layout.size
	# The same field for every level, as tall as the screen allows.
	var rows: int = clampi(floori((_panel_top(layout) - layout.hud_top - Hud.HEIGHT) * 0.6 / BattleLayout.CELL) + 1, 9, 12)
	_row = rows - ROWS_BELOW
	var map: Array[String] = []
	for y: int in rows:
		map.append("XX.......XX" if y == 0 else ("X.........X" if y == 1 else "R".repeat(_first.size()).lpad(2, ".").rpad(COLUMNS, ".") if y == _row else "..........."))
	_layout = BattleLayout.new(layout.size, Vector2i(COLUMNS, rows))
	_layout.field = Vector2(layout.left + 3.0, layout.hud_top + Hud.HEIGHT)
	_layout.hud_top = layout.hud_top
	_layout.panel.position.y = _panel_top(layout)
	var grid := SimGrid.new(map)
	for i: int in _guardians.size():
		grid.place_raft(i, [_cell(i + _first.size())])
	_sea.layout = _layout
	_sea.show_level(grid, map)
	_build()


func advance(now: float) -> void:
	_now = now
	_sea.advance(now)
	_pieces.queue_redraw()


## Towers of the guardians, in order.
func hand() -> Array[String]:
	return _towers.slice(0, _guardians.size())


static func _panel_top(layout: BattleLayout) -> float:
	return minf(layout.panel.position.y + 6.0, layout.size.y - PANEL_HEIGHT)


func _cell(place: int) -> Vector2i:
	if place < _first.size():
		return Vector2i(2 - _first.size() + place, _row)
	return Vector2i(PLACES[place - _first.size() + 1], _row)


## Where a tower stands when nobody holds it.
func _place_of(type: String) -> Vector2:
	if _first.has(type):
		return _layout.to_canvas(SimGrid.center(_cell(_first.find(type))))
	var index: int = _towers.find(type)
	if index < _guardians.size():
		return _layout.to_canvas(SimGrid.center(_cell(index + _first.size())))
	index -= _guardians.size()
	var sand: float = _layout.field.y + _layout.field_size.y
	var rows: int = ceili(float(_towers.size() - _guardians.size()) / PLACES.size())
	@warning_ignore("integer_division")
	var row: int = index / PLACES.size()
	var y: float = lerpf(sand, _layout.panel.position.y, (row + 1.0) / (rows + 1.0)) + 10.0
	# From the second column, as in the picture.
	var column: int = PLACES[(index + 1) % PLACES.size()]
	return Vector2(_layout.to_canvas(Vector2(column + 0.5, 0.0)).x, roundf(y))


func _build() -> void:
	for child: Node in [_sea, _pieces]:
		if child.get_parent() != null:
			remove_child(child)
	UiKit.clear(self)
	add_child(_sea)
	add_child(_pieces)
	var first: Vector2 = _layout.to_canvas((SimGrid.center(_cell(0)) + SimGrid.center(_cell(_first.size() - 1))) / 2.0)
	UiKit.title(self, first + Vector2(0, -50), tr("ui.at_once"), UiKit.CENTER)
	for i: int in _guardians.size():
		var at: Vector2 = _layout.to_canvas(SimGrid.center(_cell(i + _first.size())))
		Icon.create(self, at + Vector2(0, -68), "enemy_" + _guardians[i]["enemy"])
		Icon.create(self, at + Vector2(-6, -47), "wave")
		UiKit.title(self, at + Vector2(4, -50), str(_guardians[i]["wave"]))
	UiKit.panel(self, Rect2(0.0, 0.0, size.x, _layout.hud_top + Hud.HEIGHT - UiKit.PLANE_MARGIN), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	var back: Button = UiKit.button(self, Rect2(_layout.left, _layout.hud_top, UiKit.TOUCH, UiKit.TOUCH), closed.emit)
	Icon.create(back, Vector2(14, 9), "back")
	UiKit.title(self, Vector2(_layout.left + 139.0, _layout.hud_top + 6.0), tr("ui.guardians_bring"), UiKit.CENTER)
	_add_panel()
	# The tower in hand goes over everything but the panels.
	move_child(_pieces, get_child_count() - 1)


func _add_panel() -> void:
	var top: float = _layout.panel.position.y
	UiKit.panel(self, Rect2(0.0, top + UiKit.PLANE_MARGIN, size.x, size.y - top), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	var page := Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.position = Vector2(_layout.left, top)
	add_child(page)
	UiKit.title(page, Vector2(TEXT.position.x, 8), tr("tower.%s.name" % _shown))
	var text: String = tr("tower.%s.desc" % _shown)
	var lines: int = UiKit.line_count(text, TEXT.size.x)
	UiKit.paragraph(page, Rect2(TEXT.position, Vector2(TEXT.size.x, lines * LINE)), text)
	# A long description takes the place of the hint.
	if lines <= 2:
		UiKit.line(page, Vector2(TEXT.position.x, 47), tr("ui.hand_hint")).modulate = Palette.SAND
	var start: Button = UiKit.button(page, START, _start, "GoldButton")
	UiKit.on_gold([Icon.create(start, Vector2(104, 18), "play")])
	var label: Label = UiKit.line(start, Vector2(142, 15), tr("ui.set_sail"), UiKit.CENTER)
	label.add_theme_font_override("font", UiKit.SKALD_PLAIN)
	label.add_theme_color_override("font_color", Palette.INK)


func _start() -> void:
	_tree.loadout.hand = hand()
	started.emit()


func _draw_pieces() -> void:
	var active: String = _pressed if _is_dragging else _picked
	if active != "":
		var under: String = _raft_under(_held_at()) if _is_dragging else ""
		for type: String in hand():
			if type != active:
				SpriteSheet.find("ui/" + ("cell_ok" if type == under else "cell_mark")).draw(_pieces, 0, _place_of(type))
	for viking: String in WATCHING:
		var sheet: SpriteSheet = SpriteSheet.find("vikings/" + viking)
		sheet.draw(_pieces, sheet.frame_at(sheet.pick(["idle"]), _now, hash(viking) % 7), Vector2(_layout.left, _layout.panel.position.y) + WATCHING[viking])
	for type: String in _first + _towers:
		if not (_is_dragging and type == _pressed):
			var tint: Color = Color.WHITE if type != _picked else Color(1.25, 1.25, 1.25)
			ActorsView.draw_tower(_pieces, type, 1, _place_of(type), _now, INF, false, _towers.find(type), tint)
	if _is_dragging:
		ActorsView.draw_tower(_pieces, _pressed, 1, _held_at().round(), _now)


func _held_at() -> Vector2:
	return _finger


func _tower_at(pos: Vector2) -> String:
	var best: String = ""
	var best_distance: float = REACH
	for type: String in _first + _towers:
		var distance: float = (_place_of(type) + BODY).distance_to(pos)
		if distance < best_distance:
			best = type
			best_distance = distance
	return best


## Tower on the raft closest to a point, "" when none is near.
func _raft_under(pos: Vector2) -> String:
	for type: String in hand():
		if type != _pressed and _place_of(type).distance_to(pos) < REACH:
			return type
	return ""


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse:
		return
	var offset: Vector2 = FINGER_OFFSET if event.device == InputEvent.DEVICE_ID_EMULATION else Vector2.ZERO
	if event is InputEventMouseMotion and _pressed != "" and not _first.has(_pressed):
		if not _is_dragging and event.position.distance_to(_press_at) >= DRAG_START:
			_is_dragging = true
			_picked = ""
			_show(_pressed)
			_sounds.play("ui_open")
		_finger = event.position + offset
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressed = _tower_at(event.position)
			_press_at = event.position
			return
		if _is_dragging and not event.canceled:
			_drop(event.position + offset)
		elif _pressed != "" and not event.canceled:
			_touch(_pressed)
		_pressed = ""
		_is_dragging = false


## On a raft it changes place with who is there; a tower of a raft can also go back to
## the shore, in exchange for the one it is dropped on.
func _drop(pos: Vector2) -> void:
	_finger = pos
	var other: String = _raft_under(pos)
	if other == "":
		other = _tower_at(pos + BODY)
	if other == "" or other == _pressed or _first.has(other):
		_sounds.play("ui_close")
	else:
		_exchange(_pressed, other)


func _touch(type: String) -> void:
	var can_exchange: bool = _picked != "" and _picked != type and not _first.has(type) and (hand().has(type) or hand().has(_picked))
	if can_exchange:
		_exchange(_picked, type)
		_picked = ""
		return
	_picked = "" if _picked == type or _first.has(type) else type
	_sounds.play("ui_tap")
	_show(type)


func _exchange(a: String, b: String) -> void:
	var from: int = _towers.find(a)
	var to: int = _towers.find(b)
	_towers[from] = b
	_towers[to] = a
	_sounds.play("raft_placed")


func _show(type: String) -> void:
	_shown = type
	_build()
