class_name EddaScreen
extends Screen
## The Lost Edda: an old book with everything met so far. The first page is the index,
## then one page for each tower, monster, rune and fusion; those never met are torn.
## Pages turn with a swipe or with the arrows. Layout from art/scenes/edda_*.toml.

signal closed

## Kind of the entries of each chapter and name of the chapter, in the order of the pages.
const CHAPTERS: Dictionary[String, String] = {"tower": "towers", "enemy": "enemies", "rune": "runes", "bindrune": "fusions"}
## The page, from the top of the screen or from the notch, and the paper below it.
const PAPER := Rect2(8, 4, 250, 472)
const LOWER_SHEETS: Array[Rect2] = [Rect2(6, 1, 0, -2), Rect2(3, 2, 0, -4), Rect2(0, 0, 0, 0)]
## The fold that runs over the page: where the pages meet, its left side and its width.
const FOLDS: Array[Vector3] = [Vector3(231, 214, 34), Vector3(179, 150, 58), Vector3(105, 72, 66), Vector3(36, 16, 40)]
const FOLD_SECONDS := 0.07
const ARROW_TOP := 37.0

## Page on screen, 0 for the index.
var page: int = 0

var _content: Content
var _seen: Seen
var _sounds: SoundPlayer
var _all: Array[Array] = []
var _paper: Rect2
var _book: Control
## The page with the lower number is on the left of the fold, the other on its right.
var _left: Control
var _right: Control
var _fold: Panel
var _next: Button
## Nothing can be touched while a page turns.
var _cover: Control
## Page that the turning one leaves behind, -1 when all is still.
var _from: int = -1
var _turned_at: float = 0.0
var _now: float = 0.0
var _swipe := Swipe.new()


func _init(content: Content, seen: Seen, sounds: SoundPlayer) -> void:
	_content = content
	_seen = seen
	_sounds = sounds
	_all = entries(content)


## Kind and id of everything in the book.
static func entries(content: Content) -> Array[Array]:
	var result: Array[Array] = []
	var tables: Dictionary = {"tower": content.towers, "enemy": content.enemies, "rune": content.runes, "bindrune": content.bindrunes}
	for kind: String in CHAPTERS:
		for id: String in tables[kind]:
			result.append([kind, id])
	return result


func arrange(layout: BattleLayout) -> void:
	size = layout.size
	UiKit.clear(self)
	_from = -1
	var table := ColorRect.new()
	table.color = Palette.WOOD_DARK
	table.size = size
	add_child(table)
	_book = _box(self, Rect2(layout.left, 0.0, BattleLayout.WIDTH, size.y))
	var top: float = layout.hud_top + PAPER.position.y
	_paper = Rect2(PAPER.position.x, top, PAPER.size.x, size.y - top - PAPER.position.y - floorf(layout.below / 2.0))
	UiKit.panel(_book, Rect2(2.0, _paper.position.y - 2.0, 266.0, _paper.size.y + 4.0), Palette.WINE)
	for sheet: Rect2 in LOWER_SHEETS:
		_add_paper("page_under", Rect2(_paper.position + sheet.position, _paper.size + sheet.size))
	_left = _box(_book, Rect2())
	_right = _box(_book, Rect2())
	for side: Control in [_left, _right]:
		side.clip_contents = true
	var bottom: float = _paper.end.y - ARROW_TOP
	_add_arrow(Rect2(10, bottom, UiKit.TOUCH, UiKit.TOUCH), "back", _turn.bind(-1)).name = "previous"
	_next = _add_arrow(Rect2(223, bottom, UiKit.TOUCH, UiKit.TOUCH), "back", _turn.bind(1))
	_next.name = "next"
	_next.get_child(0).scale.x = -1.0
	_add_arrow(Rect2(223, _paper.position.y + 1.0, UiKit.TOUCH, UiKit.TOUCH), "close", _leave).name = "close"
	_fold = _add_paper("page_fold", Rect2())
	_cover = _box(self, Rect2(Vector2.ZERO, size))
	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	_settle()


func advance(now: float) -> void:
	_now = now
	if _from >= 0:
		var step: int = int((now - _turned_at) / FOLD_SECONDS)
		if step >= FOLDS.size():
			_from = -1
			_settle()
		else:
			_show_fold(FOLDS[step if page > _from else FOLDS.size() - 1 - step])
	for side: Control in [_left, _right]:
		for shown: Node in side.get_children():
			if shown is EddaPage:
				shown.advance(now)


## Nine pieces, with borders and centre repeated as they are drawn.
static func paper_style(sprite: String) -> StyleBoxTexture:
	var margins: Array = SpriteSheet.read("ui/" + sprite)["margins"]
	var style := StyleBoxTexture.new()
	style.texture = load(SpriteSheet.FOLDER.path_join("ui/%s.png" % sprite))
	for side: int in margins.size():
		style.set_texture_margin(side, margins[side])
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return style


func _input(event: InputEvent) -> void:
	if _swipe.read(event) and _from < 0 and _swipe.direction() != 0:
		_turn(_swipe.direction(), true)


## Before the first page there is only the cover.
func _turn(step: int, is_swipe: bool = false) -> void:
	if _swipe.has_swiped and not is_swipe:
		return
	if page + step < 0:
		closed.emit()
	elif page + step <= _all.size():
		_go_to(page + step)


## From a page back to the index, from the index out of the book.
func _leave() -> void:
	if _swipe.has_swiped:
		return
	if page == 0:
		closed.emit()
	else:
		_go_to(0)


func _open(target: int) -> void:
	if not _swipe.has_swiped:
		_go_to(target)


func _go_to(target: int) -> void:
	_sounds.play("page_turn")
	_from = page
	page = target
	_turned_at = _now
	_show(_left, mini(page, _from))
	_show(_right, maxi(page, _from))
	_show_fold(FOLDS[0 if page > _from else -1])
	_cover.show()
	_next.visible = page < _all.size()


func _settle() -> void:
	_show(_left, page)
	UiKit.clear(_right)
	UiKit.place(_left, Rect2(Vector2.ZERO, _book.size))
	UiKit.place(_right, Rect2())
	_fold.hide()
	_cover.hide()
	_next.visible = page < _all.size()


func _show_fold(fold: Vector3) -> void:
	UiKit.place(_left, Rect2(0.0, 0.0, fold.x, _book.size.y))
	UiKit.place(_right, Rect2(fold.x, 0.0, _book.size.x - fold.x, _book.size.y))
	for shown: Control in _right.get_children():
		shown.position.x = -fold.x
	UiKit.place(_fold, Rect2(fold.y, _paper.position.y - 3.0, fold.z, _paper.size.y + 6.0))
	_fold.show()


## Puts a page on one side, unless it is already there.
func _show(side: Control, number: int) -> void:
	if side.get_child_count() == 1 and side.get_child(0).get_meta("number") == number:
		return
	UiKit.clear(side)
	var shown: Control
	if number == 0:
		shown = EddaIndex.new(_content, _seen, _paper)
		shown.chosen.connect(_open)
	else:
		shown = EddaPage.new(_content, _seen, _all[number - 1][0], _all[number - 1][1], _paper)
	shown.set_meta("number", number)
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shown.size = _book.size
	# Texts wrap only inside the tree, where they find their font.
	side.add_child(shown)
	shown.build()
	var foot: Label = UiKit.title(shown, Vector2(133.0, _paper.end.y - 23.0), str(number + 1), UiKit.CENTER)
	EddaPage.ink(foot, Palette.WOOD_DARK)


func _add_paper(sprite: String, rect: Rect2) -> Panel:
	var sheet := Panel.new()
	sheet.add_theme_stylebox_override("panel", paper_style(sprite))
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book.add_child(sheet)
	UiKit.place(sheet, rect)
	return sheet


func _add_arrow(rect: Rect2, icon: String, action: Callable) -> Button:
	var button: Button = UiKit.button(_book, rect, action)
	UiKit.silhouette(Icon.create(button, Vector2(17.0 if rect.position.x > 100.0 else 16.0, 17.0), icon), Palette.WOOD_DARK)
	return button


static func _box(parent: Control, rect: Rect2) -> Control:
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	UiKit.place(box, rect)
	return box
