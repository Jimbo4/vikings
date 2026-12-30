class_name LevelsScreen
extends Screen
## The levels, one page each: arrows or a swipe go from one to the next, a touch on a
## difficulty starts the match. Layout from art/scenes/level_choice_1.toml and its twins.

signal chosen(level: String, difficulty: String)
signal closed

const SLIDE_SPEED := 1600.0
## Measures on the lowest screens, and what the tallest ones add.
const TITLE_TOP := 28.0
const TITLE_GROWTH := 22.0
const CHOICES_HEIGHT := 122.0
const CHOICES_GROWTH := 28.0
const ARROW_RISE := 100.0
const ARROW_GROWTH := 25.0
const ARROW := Vector2(35, 45)
## From the sides of the column of the game to the middle of an arrow.
const ARROW_SIDE := 22.0
const DOT_STEP := 14.0

## Level being looked at.
var level: String

var _content: Content
var _progress: Progress
var _rubies: int
var _sounds: SoundPlayer
var _pages: Array[LevelPage] = []
var _strip: Control
var _arrows: Array[Button] = []
var _dots: Array[Icon] = []
## Horizontal place of the strip when the finger took it.
var _held_from: float = 0.0
var _swipe := Swipe.new()
var _last: float = -1.0


## `rubies` are those still to spend.
func _init(content: Content, progress: Progress, rubies: int, sounds: SoundPlayer, start_level: String) -> void:
	_content = content
	_progress = progress
	_rubies = rubies
	_sounds = sounds
	level = start_level


func arrange(layout: BattleLayout) -> void:
	size = layout.size
	UiKit.clear(self)
	_pages.clear()
	_arrows.clear()
	_dots.clear()
	var growth: float = layout.gap / BattleLayout.GAP_GROWTH
	var top: float = maxf(TITLE_TOP + roundf(TITLE_GROWTH * growth), layout.top + 4.0)
	var choices: float = size.y - CHOICES_HEIGHT - roundf(CHOICES_GROWTH * growth)
	_strip = Control.new()
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_strip)
	for i: int in _content.voyage.size():
		var page := LevelPage.new(_content, _progress, _content.voyage[i])
		_strip.add_child(page)
		page.position.x = i * size.x
		page.build(size, top + 26.0, choices)
		page.picked.connect(_pick.bind(page))
		_pages.append(page)
	_strip.position.x = _rest()
	var back: Button = UiKit.button(self, Rect2(layout.left, top - 5.0, UiKit.TOUCH, UiKit.TOUCH), closed.emit)
	Icon.create(back, Vector2(14, 9), "back")
	UiKit.title(self, Vector2(layout.left + 135.0, top), tr("ui.choose_level"), UiKit.CENTER)
	UiKit.title(self, Vector2(layout.left + 246.0, top), str(_rubies), UiKit.RIGHT)
	Icon.create(self, Vector2(layout.left + 255.0, top + 4.0), "ruby")
	for side: int in 2:
		var middle := Vector2(layout.left + (ARROW_SIDE if side == 0 else BattleLayout.WIDTH - ARROW_SIDE), choices - ARROW_RISE - roundf(ARROW_GROWTH * growth))
		var arrow: Button = UiKit.button(self, Rect2(middle - (ARROW / 2.0).floor(), ARROW), _turn.bind(2 * side - 1))
		arrow.name = "previous" if side == 0 else "next"
		var icon: Icon = Icon.create(arrow, (ARROW / 2.0).floor(), "level_arrow")
		icon.scale.x = 1.0 - 2.0 * side
		_arrows.append(arrow)
	for i: int in _pages.size():
		var x: float = layout.left + 135.0 + (i - (_pages.size() - 1) / 2.0) * DOT_STEP
		_dots.append(Icon.create(self, Vector2(x, top + 58.0), "level_dot"))
	_show_place()


func advance(now: float) -> void:
	var delta: float = maxf(now - _last, 0.0) if _last >= 0.0 else 0.0
	_last = now
	if not _swipe.is_dragging:
		_strip.position.x = move_toward(_strip.position.x, _rest(), delta * SLIDE_SPEED)
	for page: LevelPage in _pages:
		page.visible = page.get_global_rect().intersects(Rect2(Vector2.ZERO, size))
		if page.visible:
			page.advance(now)


## Where the strip stops, with the current page on the screen.
func _rest() -> float:
	return -_content.voyage.find(level) * size.x


func _input(event: InputEvent) -> void:
	var was_dragging: bool = _swipe.is_dragging
	if _swipe.read(event):
		_go_to(_content.voyage.find(level) + _swipe.direction())
	elif _swipe.is_dragging:
		if not was_dragging:
			_held_from = _strip.position.x
		_strip.position.x = roundf(_held_from + _swipe.moved)


## A swipe that starts on an arrow has already turned the page.
func _turn(way: int) -> void:
	if not _swipe.has_swiped:
		_go_to(_content.voyage.find(level) + way)


func _go_to(index: int) -> void:
	index = clampi(index, 0, _pages.size() - 1)
	if level == _content.voyage[index]:
		return
	level = _content.voyage[index]
	_sounds.play("ui_tap")
	_show_place()


## Arrows with nothing beyond are off, the dots tell which level this is.
func _show_place() -> void:
	var index: int = _content.voyage.find(level)
	for side: int in 2:
		var is_off: bool = index == (0 if side == 0 else _pages.size() - 1)
		_arrows[side].disabled = is_off
		_set_look(_arrows[side].get_child(0), "off" if is_off else "idle")
	for i: int in _dots.size():
		_set_look(_dots[i], "current" if i == index else "idle")
	for page: LevelPage in _pages:
		page.forget_reason()


static func _set_look(icon: Icon, look: String) -> void:
	icon.animation = look
	icon.queue_redraw()


func _pick(difficulty: String, page: LevelPage) -> void:
	if _swipe.has_swiped or page.level != level:
		return
	if _progress.is_open(_content, level, difficulty):
		_sounds.play("ui_open")
		chosen.emit(level, difficulty)
	else:
		page.explain_order(difficulty)
		_sounds.play("ui_error")
