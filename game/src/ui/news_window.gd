class_name NewsWindow
extends Control
## What is new in this version and in the ones before it, over the title. The list is
## dragged; the cross or a touch outside closes it. The texts are written for the friends
## who try the game, in one language only (D-068).

signal closed

const CHANGELOG := "res://changelog.json"
const WIDTH := 236.0
const HEIGHT := 178.0
## The line of the heading, which stays while the list moves.
const HEAD := 27.0
const MARGIN := 10.0
const DOT := 2.0
const TEXT_LEFT := 8.0
const TEXT_WIDTH := WIDTH - 2.0 * MARGIN - TEXT_LEFT - 6.0
const NOTE_GAP := 4.0
const VERSION_GAP := 10.0
const WHEEL_STEP := 24.0
const SHADE := 0.6

var _back: ColorRect
var _outside: Button
var _card: Panel
var _window := Control.new()
var _list := Control.new()
var _bar: ColorRect
var _news: Array[Dictionary]
## Height of the finger on the card.
var _finger: float = 0.0


## Newest first: {"version", "notes"}. Empty when the file is missing or wrong.
static func read() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHANGELOG)) if FileAccess.file_exists(CHANGELOG) else null
	if data is Array:
		for entry: Variant in data:
			if entry is Dictionary and entry.get("version") is String and entry.get("notes") is Array:
				result.append(entry)
	return result


func _init(news: Array[Dictionary]) -> void:
	_news = news
	_back = ColorRect.new()
	_back.color = Color(Palette.INK, SHADE)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_back)
	_outside = UiKit.button(self, Rect2(), closed.emit)
	_card = UiKit.panel(self, Rect2(), Palette.INK_SOFT)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.gui_input.connect(_drag)
	UiKit.title(_card, Vector2(MARGIN, 12), tr("ui.news"))
	var cross: Button = UiKit.close_button(_card, closed.emit, 12.0)
	cross.position = Vector2(WIDTH - UiKit.TOUCH, 0.0)
	_window.clip_contents = true
	for part: Control in [_window, _list]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_window)
	_window.add_child(_list)
	_bar = ColorRect.new()
	_bar.color = Palette.STONE
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_bar)


## Texts wrap only once they are on screen.
func _ready() -> void:
	_list.size = Vector2(WIDTH - 2.0 * MARGIN, _write(_news))


func arrange(layout: BattleLayout) -> void:
	UiKit.place(self, Rect2(Vector2.ZERO, layout.size))
	for part: Control in [_back, _outside]:
		UiKit.place(part, Rect2(Vector2.ZERO, layout.size))
	var top: float = layout.hud_top + UiKit.TOUCH
	var height: float = minf(HEIGHT, minf(HEAD + _list.size.y + MARGIN, layout.panel.position.y - top - MARGIN))
	UiKit.place(_card, Rect2(layout.left + floorf((BattleLayout.WIDTH - WIDTH) / 2.0), top, WIDTH, height))
	UiKit.place(_window, Rect2(MARGIN, HEAD, WIDTH - 2.0 * MARGIN, height - HEAD - MARGIN))
	_scroll_to(_list.position.y)


## Returns the height of the list.
func _write(news: Array[Dictionary]) -> float:
	var y: float = 0.0
	for i: int in news.size():
		if i > 0:
			y += VERSION_GAP
		var name_line: Label = UiKit.title(_list, Vector2(0.0, y + UiKit.ABOVE_CAPITALS), news[i]["version"])
		name_line.modulate = Palette.GOLD if i == 0 else Palette.STONE_LIGHT
		y += UiKit.FONT_SIZE + NOTE_GAP
		for note: Variant in news[i]["notes"]:
			var text: String = str(note)
			var height: float = UiKit.line_count(text, TEXT_WIDTH) * UiKit.FONT_SIZE
			var dot := ColorRect.new()
			dot.color = Palette.GOLD
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_list.add_child(dot)
			UiKit.place(dot, Rect2(1.0, y + UiKit.ABOVE_CAPITALS + 3.0, DOT, DOT))
			UiKit.paragraph(_list, Rect2(TEXT_LEFT, y + UiKit.ABOVE_CAPITALS, TEXT_WIDTH, height), text)
			y += height + NOTE_GAP
	return y


func _drag(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_scroll_to(_list.position.y + event.position.y - _finger)
		_finger = event.position.y
	elif event is InputEventMouseButton and event.pressed:
		_finger = event.position.y
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_scroll_to(_list.position.y - WHEEL_STEP)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_scroll_to(_list.position.y + WHEEL_STEP)


func _scroll_to(y: float) -> void:
	var hidden: float = maxf(_list.size.y - _window.size.y, 0.0)
	_list.position.y = clampf(y, -hidden, 0.0)
	_bar.visible = hidden > 0.0
	if _bar.visible:
		var length: float = roundf(_window.size.y * _window.size.y / _list.size.y)
		var there: float = roundf((_window.size.y - length) * -_list.position.y / hidden)
		UiKit.place(_bar, Rect2(WIDTH - 6.0, HEAD + there, 2.0, length))
