class_name LevelsScreen
extends Screen
## The levels, one card each: a swipe goes from one to the next, a touch on a card shows
## its difficulties, a touch on one of them starts the match. Layout from
## art/scenes/level_cards.toml and its twins.

signal chosen(level: String, difficulty: String)
signal closed

const STEP := LevelCard.WIDTH + 8.0
## Left side of the first card, and of every other one when it is the current one: it
## leaves room for the neighbours to peep out.
const FIRST_LEFT := 10.0
const LEFT := 20.0
const BAND := 22.0
const BELOW := 6.0
## A finger that moves more than this is not touching a card.
const DRAG_START := 6.0
## Enough to turn to the next card.
const SWIPE := 28.0
const SLIDE_SPEED := 1600.0

## Level being looked at.
var level: String

var _content: Content
var _progress: Progress
var _rubies: int
var _sounds: SoundPlayer
var _layout: BattleLayout
var _cards: Array[LevelCard] = []
var _strip: Control
## Horizontal place of the strip, and since when the finger holds it.
var _press_at := Vector2.INF
var _held_from: float = 0.0
var _is_dragging := false
## The last touch was a swipe: the button below it must do nothing.
var _has_swiped := false
var _last: float = -1.0


## `rubies` are those still to spend.
func _init(content: Content, progress: Progress, rubies: int, sounds: SoundPlayer, start_level: String) -> void:
	_content = content
	_progress = progress
	_rubies = rubies
	_sounds = sounds
	level = start_level


func arrange(layout: BattleLayout) -> void:
	_layout = layout
	size = layout.size
	UiKit.clear(self)
	_cards.clear()
	var back_plane := ColorRect.new()
	back_plane.color = Palette.INK
	back_plane.size = size
	add_child(back_plane)
	_strip = Control.new()
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_strip)
	var top: float = layout.hud_top + BAND
	for i: int in _content.voyage.size():
		var card := LevelCard.new(_content, _progress, _content.voyage[i])
		_strip.add_child(card)
		card.position = Vector2(i * STEP, top)
		card.build(size.y - top - BELOW - 2.0 * layout.gap)
		card.shade(card.level == level)
		card.touched.connect(_touch_card.bind(card))
		card.picked.connect(_pick.bind(card))
		_cards.append(card)
	_strip.position.x = _rest()
	var back: Button = UiKit.button(self, Rect2(layout.left, layout.hud_top, UiKit.TOUCH, UiKit.TOUCH), closed.emit)
	Icon.create(back, Vector2(14, 9), "back")
	UiKit.title(self, Vector2(layout.left + 135.0, layout.hud_top + 6.0), tr("ui.levels"), UiKit.CENTER)
	UiKit.title(self, Vector2(layout.left + 246.0, layout.hud_top + 6.0), str(_rubies), UiKit.RIGHT)
	Icon.create(self, Vector2(layout.left + 255.0, layout.hud_top + 10.0), "ruby")


func advance(now: float) -> void:
	var delta: float = maxf(now - _last, 0.0) if _last >= 0.0 else 0.0
	_last = now
	if not _is_dragging:
		_strip.position.x = move_toward(_strip.position.x, _rest(), delta * SLIDE_SPEED)
	for card: LevelCard in _cards:
		card.visible = card.get_global_rect().intersects(Rect2(Vector2.ZERO, size))
		if card.visible:
			card.advance(now)


## Where the strip stops, with the current card in its place.
func _rest() -> float:
	var index: int = _content.voyage.find(level)
	return _layout.left + (FIRST_LEFT if index == 0 else LEFT) - index * STEP


## A swipe can start anywhere, also on a button.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _press_at != Vector2.INF and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		var moved: float = event.position.x - _press_at.x
		if not _is_dragging and absf(moved) >= DRAG_START:
			_is_dragging = true
			_has_swiped = true
			_lower()
		if _is_dragging:
			_strip.position.x = roundf(_held_from + moved)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_at = event.position
			_held_from = _strip.position.x
			_has_swiped = false
			return
		if _is_dragging:
			_turn(event.position.x - _press_at.x)
		_is_dragging = false
		_press_at = Vector2.INF


func _turn(moved: float) -> void:
	var index: int = _content.voyage.find(level)
	if absf(moved) >= SWIPE:
		index = clampi(index - int(signf(moved)), 0, _cards.size() - 1)
	_go_to(index)


func _go_to(index: int) -> void:
	if level != _content.voyage[index]:
		level = _content.voyage[index]
		_sounds.play("ui_tap")
	for card: LevelCard in _cards:
		card.shade(card.level == level)


func _lower() -> void:
	for card: LevelCard in _cards:
		card.raise(false)


func _touch_card(card: LevelCard) -> void:
	if _has_swiped:
		return
	if card.level != level:
		_lower()
		_go_to(_cards.find(card))
	elif not card.is_open:
		_sounds.play("ui_error")
	else:
		card.raise(not card.is_raised)
		_sounds.play("ui_open" if card.is_raised else "ui_close")


func _pick(difficulty: String, card: LevelCard) -> void:
	if _has_swiped or card.level != level:
		_touch_card(card)
	elif _progress.is_open(_content, level, difficulty):
		_sounds.play("ui_open")
		chosen.emit(level, difficulty)
	else:
		card.explain_order(difficulty)
		_sounds.play("ui_error")
