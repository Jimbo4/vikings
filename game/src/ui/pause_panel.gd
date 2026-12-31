class_name PausePanel
extends Panel
## The game is still: the panel rises over the shore and every symbol has its word.
## Layout from art/scenes/panel_pause.toml.

const HEIGHT := 273.0
const SWITCHES: Array[String] = ["music", "sound", "shake", "large"]
const BUTTONS_TOP := 233.0
const ROW_TOP := 67.0
## Bars of a volume: where they end, how wide and how far apart, and how they grow.
const BARS_RIGHT := 252.0
const BARS_STEP := 10.0
const BAR := Vector2(7, 4)
const BAR_GROWTH := 3.0

var _battle: Battle
var _page := Control.new()
## Setting -> [icon, yes or no].
var _switches: Dictionary[String, Array] = {}
## Volume -> its bars, the lowest first.
var _bars: Dictionary[String, Array] = {}
var _restart: Label
## The first touch on "start over" only asks: a match cannot be taken back.
var _is_sure := false


func setup(battle: Battle) -> void:
	_battle = battle
	add_theme_stylebox_override("panel", UiKit.plane(Palette.INK_SOFT, UiKit.PLANE_MARGIN))
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	UiKit.title(_page, Vector2(135, 9), tr("ui.pause"), UiKit.CENTER)
	var resume: Button = UiKit.button(_page, Rect2(4, 25, 262, 38), battle.toggle_pause, "GoldButton")
	UiKit.on_gold([Icon.create(resume, Vector2(96, 19), "play"), UiKit.title(resume, Vector2(140, 16), tr("ui.resume"), UiKit.CENTER)])
	for i: int in SWITCHES.size():
		var row: Button = UiKit.button(_page, Rect2(4, ROW_TOP + i * UiKit.TOUCH, 262, UiKit.TOUCH), battle.toggle_setting.bind(SWITCHES[i]))
		var icon: Icon = Icon.create(row, Vector2(16, 16), "")
		UiKit.line(row, Vector2(32, 13), tr("ui." + SWITCHES[i]))
		_switches[SWITCHES[i]] = [icon, UiKit.line(row, Vector2(252, 13), "", UiKit.RIGHT)]
		if Settings.is_volume(SWITCHES[i]):
			_bars[SWITCHES[i]] = range(Settings.LOUDEST).map(_add_bar.bind(row))
	var again: Button = UiKit.button(_page, Rect2(4, ROW_TOP + SWITCHES.size() * UiKit.TOUCH, 262, UiKit.TOUCH), battle.review_tutorial)
	Icon.create(again, Vector2(16, 16), "hand_small")
	UiKit.line(again, Vector2(32, 13), tr("ui.tutorial"))
	var restart: Button = UiKit.button(_page, Rect2(4, BUTTONS_TOP, 129, 34), _start_over, "SoftButton")
	Icon.create(restart, Vector2(20, 17), "retry")
	_restart = UiKit.line(restart, Vector2(36, 14))
	var leave: Button = UiKit.button(_page, Rect2(137, BUTTONS_TOP, 129, 34), battle.leave, "SoftButton")
	Icon.create(leave, Vector2(20, 17), "back")
	UiKit.line(leave, Vector2(36, 14), tr("ui.menu"))
	visibility_changed.connect(func() -> void: _is_sure = false)


func _add_bar(index: int, row: Button) -> ColorRect:
	var bar := ColorRect.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	var tall: float = BAR.y + index * BAR_GROWTH
	UiKit.place(bar, Rect2(BARS_RIGHT - BAR.x - (Settings.LOUDEST - 1 - index) * BARS_STEP, 21.0 - tall, BAR.x, tall))
	return bar


func arrange(layout: BattleLayout) -> void:
	var top: float = layout.size.y - HEIGHT - layout.below
	UiKit.place(self, Rect2(0.0, top + UiKit.PLANE_MARGIN, layout.size.x, layout.size.y - top))
	_page.position = Vector2(layout.left, -UiKit.PLANE_MARGIN)


func refresh() -> void:
	for key: String in _switches:
		var is_on: bool = _battle.save.settings.is_on(key)
		_switches[key][0].symbol = key + ("_on" if is_on else "_off")
		_switches[key][1].text = tr("ui.yes" if is_on else "ui.no")
		_switches[key][1].modulate = Color.WHITE if is_on else Palette.STONE_LIGHT
		_switches[key][1].visible = not (is_on and _bars.has(key))
		for i: int in _bars.get(key, []).size():
			_bars[key][i].visible = is_on
			_bars[key][i].color = Palette.SPARKS if i < _battle.save.settings.values[key] else Palette.STONE_DARK
	_restart.text = tr("ui.sure" if _is_sure else "ui.restart")


func _start_over() -> void:
	if _is_sure:
		_battle.restart()
		return
	_is_sure = true
	_battle.sounds.play("ui_tap")
