class_name EddaIndex
extends Control
## First page of the Lost Edda: every chapter with what has been met, and a hole for the
## rest. A touch goes to the page. Layout from art/scenes/edda_index.toml.

signal chosen(page: int)

const LEFT := 24.0
const RIGHT := 242.0
## For each kind of entry, from the top of the paper: the title, the middle of the first
## row and the step to the next one, on the lowest screen and on the tall one.
const ROWS: Dictionary[String, Array] = {
	"tower": [Vector2(46, 54), Vector2(90, 108), Vector2(50, 60)],
	"enemy": [Vector2(163, 198), Vector2(187, 228), Vector2(36, 46)],
	"rune": [Vector2(281, 346), Vector2(302, 368), Vector2(28, 34)],
	"bindrune": [Vector2(321, 392), Vector2(345, 418), Vector2(30, 36)],
}
## Middle of the first column, step to the next one and how many they are.
const COLUMNS: Dictionary[String, Vector3] = {"tower": Vector3(45, 44, 5), "enemy": Vector3(43, 36, 6), "rune": Vector3(33, 25, 9), "bindrune": Vector3(33, 25, 9)}
const HOLES: Dictionary[String, Vector2] = {"tower": Vector2(26, 28), "enemy": Vector2(24, 18), "rune": Vector2(15, 15), "bindrune": Vector2(21, 21)}
## From the middle of a tower to its feet.
const FEET := 14.0
## Height of the paper on the lowest screen, and what the tall one adds.
const LOW := 472.0
const GROWTH := 63.0

var _content: Content
var _seen: Seen
var _paper: Rect2
## Entry -> middle of its place, for each kind.
var _places: Dictionary[String, Dictionary] = {}
## Where the finger is on a chapter.
var _touch_at: Vector2


func _init(content: Content, seen: Seen, paper: Rect2) -> void:
	_content = content
	_seen = seen
	_paper = paper


func build() -> void:
	var sheet: Panel = Panel.new()
	sheet.add_theme_stylebox_override("panel", EddaScreen.paper_style("page"))
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheet)
	UiKit.place(sheet, _paper)
	var all: Array[Array] = EddaScreen.entries(_content)
	var known: int = all.filter(func(entry: Array) -> bool: return _seen.has(entry[0], entry[1])).size()
	EddaPage.ink(UiKit.title(self, Vector2(LEFT, _paper.position.y + 14.0), tr("encyclopedia.heading")), Palette.WINE)
	EddaPage.ink(UiKit.line(self, Vector2(LEFT, _paper.position.y + 27.0), tr("encyclopedia.count_one" if known == 1 else "encyclopedia.count").format({"known": known, "all": all.size()})), Palette.WOOD_DARK)
	for kind: String in EddaScreen.CHAPTERS:
		_add_chapter(kind, all)


## Middle of the place of an entry, on the canvas.
func place_of(kind: String, id: String) -> Vector2:
	return global_position + _places[kind][id]


func _add_chapter(kind: String, all: Array[Array]) -> void:
	var tall: float = clampf((_paper.size.y - LOW) / GROWTH, 0.0, 1.0)
	var heights: Array = ROWS[kind].map(func(pair: Vector2) -> float: return roundf(lerpf(pair.x, pair.y, tall)))
	var columns: Vector3 = COLUMNS[kind]
	var ids: Array = all.filter(func(entry: Array) -> bool: return entry[0] == kind).map(func(entry: Array) -> String: return entry[1])
	_places[kind] = {}
	var known: int = 0
	var rows := Rect2(Vector2(columns.x, _paper.position.y + heights[1]), Vector2.ZERO)
	for i: int in ids.size():
		@warning_ignore("integer_division")
		var middle := Vector2(columns.x + i % int(columns.z) * columns.y, _paper.position.y + heights[1] + i / int(columns.z) * heights[2])
		_places[kind][ids[i]] = middle
		rows = rows.expand(middle)
		if _seen.has(kind, ids[i]):
			known += 1
			_add_picture(kind, ids[i], middle)
		else:
			var hole: Panel = UiKit.panel(self, Rect2((middle - HOLES[kind] / 2.0).floor(), HOLES[kind]), Palette.LEATHER)
			EddaPage.ink(UiKit.title(hole, Vector2(ceilf(HOLES[kind].x / 2.0), floorf(HOLES[kind].y / 2.0) - 3.0), "?", UiKit.CENTER), Palette.WOOD_DARK)
	var top: float = _paper.position.y + heights[0]
	EddaPage.ink(UiKit.title(self, Vector2(LEFT, top), tr("encyclopedia." + EddaScreen.CHAPTERS[kind])), Palette.WOOD_DARK)
	EddaPage.ink(UiKit.title(self, Vector2(RIGHT, top), "%d/%d" % [known, ids.size()], UiKit.RIGHT), Palette.WOOD_DARK)
	# Runes are closer than fingers: the whole chapter can be touched, the closest entry
	# answers.
	var half := Vector2(columns.y, maxf(heights[2], UiKit.TOUCH + 1.0)) / 2.0
	var button: Button = UiKit.button(self, Rect2((rows.position - half).round(), (rows.size + half * 2.0).round()), _choose.bind(kind, all))
	button.name = "chapter_" + kind
	button.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouse:
			_touch_at = button.position + event.position)


func _add_picture(kind: String, id: String, middle: Vector2) -> void:
	match kind:
		"tower":
			Icon.create(self, middle + Vector2(0.0, FEET), "towers/" + id, "idle_1")
		"enemy":
			var portrait: Control = Hud.portrait(id)
			add_child(portrait)
			portrait.position = (middle - portrait.size / 2.0).round()
		"rune":
			Icon.create(self, middle, "runes/" + id)
		"bindrune":
			Icon.create(self, middle, "bindrunes/" + id)


func _choose(kind: String, all: Array[Array]) -> void:
	var closest: String = ""
	for id: String in _places[kind]:
		if closest == "" or _places[kind][id].distance_squared_to(_touch_at) < _places[kind][closest].distance_squared_to(_touch_at):
			closest = id
	chosen.emit(all.find([kind, closest]) + 1)
