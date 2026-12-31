class_name LevelPage
extends Control
## A level as wide as the screen: its picture, its name and the three difficulties, each
## with the rubies of the next victory. Layout from art/scenes/level_choice_1.toml and
## its twins.

signal picked(difficulty: String)

const VIEWS := "res://assets/views/"
## Row of the picture where the difficulties start: everything to see is above it.
const HORIZON := 466.0
## Closed levels are in the shade.
const SHADE := Color(0.42, 0.40, 0.55)
## Place of a boss, from the middle of the top of the difficulties.
const BOSS_AT := Vector2(-7, -34)
const CHOICE := Vector2(76, 84)
const CHOICE_STEP := 81.0
const CLOSED := Vector2(242, 84)
## Above the difficulties, for the reason of a refusal.
const REASON_RISE := 20.0

var level: String
var is_open: bool

var _content: Content
var _progress: Progress
var _boss: Icon
var _reason: Label
var _reason_plate: Panel
## Top of the difficulties, and the middle of the screen.
var _top: float
var _middle: float


func _init(content: Content, progress: Progress, id: String) -> void:
	_content = content
	_progress = progress
	level = id
	is_open = progress.is_open(content, id)
	name = "level_" + id
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `name_top` is where the name goes, `choices_top` the difficulties.
func build(new_size: Vector2, name_top: float, choices_top: float) -> void:
	size = new_size
	_top = choices_top
	_middle = floorf(size.x / 2.0)
	_add_view()
	var title: Label = UiKit.title(self, Vector2(_middle, name_top), tr("level.%s.name" % level), UiKit.CENTER)
	title.add_theme_font_size_override("font_size", 2 * UiKit.FONT_SIZE)
	if is_open:
		var suggested: String = _progress.suggested(_content, level)
		for i: int in Difficulty.ALL.size():
			_add_choice(i, Difficulty.ALL[i] == suggested)
	else:
		_add_lock()
	_reason_plate = UiKit.panel(self, Rect2(), Palette.INK_SOFT)
	_reason = UiKit.line(self, Vector2(_middle, _top - REASON_RISE + 3.0), "", UiKit.CENTER)
	forget_reason()


func explain_order(difficulty: String) -> void:
	var easier: String = Difficulty.ALL[Difficulty.ALL.find(difficulty) - 1]
	_reason.text = tr("ui.win_first").format({"difficulty": tr("difficulty." + easier)})
	var width: float = UiKit.text_width(_reason.text) + 12.0
	UiKit.place(_reason_plate, Rect2(_middle - floorf(width / 2.0), _top - REASON_RISE, width, 15.0))
	_reason_plate.show()


func forget_reason() -> void:
	_reason.text = ""
	_reason_plate.hide()


func advance(now: float) -> void:
	if _boss != null:
		_boss.seconds = now


## On screens larger than the picture its first and last rows go on.
func _add_view() -> void:
	var data: Dictionary = _content.levels.get(level, {})
	var texture: Texture2D = load(VIEWS + data.get("view", "home_fjord") + ".png")
	var image: Image = texture.get_image()
	var at := Vector2(_middle - floorf(texture.get_width() / 2.0), _top - HORIZON)
	var shade: Color = Color.WHITE if is_open else SHADE
	for edge: Array in [[0, Rect2(0.0, 0.0, size.x, maxf(at.y, 0.0))], [image.get_height() - 1, Rect2(0.0, at.y + texture.get_height(), size.x, size.y)]]:
		var plane := ColorRect.new()
		plane.color = image.get_pixel(0, edge[0]) * shade
		plane.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(plane)
		UiKit.place(plane, edge[1])
	var view := TextureRect.new()
	view.texture = texture
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.modulate = shade
	add_child(view)
	view.position = at
	var guardian: Dictionary = data["waves"][-1]["guardian"] if not data.is_empty() else {}
	if guardian.get("boss", false):
		_boss = Icon.create(self, Vector2(_middle, _top) + BOSS_AT, "enemies/" + guardian["enemy"], "down")
		_boss.modulate = shade


func _add_lock() -> void:
	var plate: Panel = UiKit.panel(self, Rect2(_middle - CLOSED.x / 2.0, _top, CLOSED.x, CLOSED.y), Palette.INK_SOFT)
	Icon.create(plate, Vector2(121, 22), "lock")
	var before: String = _content.voyage[maxi(_content.voyage.find(level) - 1, 0)]
	var why: String = tr("ui.win_level_first").format({"level": tr("level.%s.name" % before)}) if _content.levels.has(level) else tr("ui.coming")
	UiKit.line(plate, Vector2(121, 52), why, UiKit.CENTER)


func _add_choice(index: int, is_gold: bool) -> void:
	var difficulty: String = Difficulty.ALL[index]
	var can_play: bool = _progress.is_open(_content, level, difficulty)
	var is_won: bool = _progress.has(level, difficulty, Progress.WON)
	var place := Rect2(Vector2(_middle + (index - 1) * CHOICE_STEP - CHOICE.x / 2.0, _top), CHOICE)
	var card: Button = UiKit.button(self, place, picked.emit.bind(difficulty), "GoldButton" if is_gold else "PlaneButton")
	var flames: Icon = Icon.create(card, Vector2(38, 18), "level_" + difficulty, "on_gold" if is_gold else "idle")
	var text: Label = UiKit.line(card, Vector2(38, 36), tr("difficulty." + difficulty), UiKit.CENTER)
	var prize: Label = UiKit.title(card, Vector2(36, 61), str(_content.rules["rubies"]["first_victory"][difficulty]), UiKit.RIGHT)
	var ruby: Icon = Icon.create(card, Vector2(46, 65), "ruby")
	if is_gold:
		UiKit.on_gold([prize])
		text.add_theme_font_override("font", UiKit.SKALD_PLAIN)
		text.add_theme_color_override("font_color", Palette.INK)
	if is_won:
		Icon.create(card, Vector2(65, 11), "won")
		# The prize is only for the first victory.
		prize.hide()
		ruby.hide()
	elif not can_play:
		Icon.create(card, Vector2(63, 13), "lock")
		for part: Control in [flames, ruby]:
			UiKit.dim(part, true)
		for label: Label in [text, prize]:
			label.modulate = Palette.STONE_LIGHT
