class_name Hud
extends Control
## Vikings, gold, wave, pause and speed, plus countdown and enemies of the next wave.

const HURRY_SECONDS := 5

var _battle: Battle
var _vikings: Label
var _gold: Label
var _wave: Label
var _countdown: Label
var _speed: Button
var _pause: Icon
var _forecast: Control
var _forecast_wave: int = -2


func setup(battle: Battle) -> void:
	_battle = battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vikings = _chip(Rect2(3, 2, 36, 15), "viking")
	_gold = _chip(Rect2(41, 2, 44, 15), "coin")
	_wave = _chip(Rect2(3, 19, 36, 15), "wave")
	_countdown = _chip(Rect2(87, 2, 69, 15), "")
	_countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.place(_countdown, Rect2(0, 0, 69, 15))
	_speed = UiKit.button(self, Rect2(158, 2, UiKit.TOUCH, UiKit.TOUCH), battle.toggle_speed)
	_speed.add_theme_font_size_override("font_size", 11)
	var pause: Button = UiKit.button(self, Rect2(187, 2, UiKit.TOUCH, UiKit.TOUCH), battle.toggle_pause)
	_pause = Icon.create(pause, Rect2(Vector2.ZERO, pause.size), "pause")
	_forecast = Control.new()
	_forecast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_forecast)
	_forecast.position = Vector2(41, 19)


func refresh() -> void:
	var s: SimState = _battle.simulation.state
	_vikings.text = str(s.vikings.size())
	_gold.text = str(s.gold)
	_wave.text = "%d/%d" % [s.waves_started, s.level["waves"].size()]
	_show_countdown(s)
	_speed.text = "x%d" % _battle.speed
	_pause.symbol = "play" if _battle.paused else "pause"
	var wave: int = s.waves_started if s.phase in [SimState.PHASE_READY, SimState.PHASE_INTERMISSION] else -1
	if wave != _forecast_wave:
		_forecast_wave = wave
		_show_forecast(_battle.simulation.next_wave() if wave >= 0 else [])


## Always in sight between two waves, whatever panel is open below.
func _show_countdown(s: SimState) -> void:
	var chip: Panel = _countdown.get_parent()
	chip.visible = s.phase == SimState.PHASE_INTERMISSION
	if not chip.visible:
		return
	var seconds: int = ceili(float(s.intermission_ticks) / SimState.TICK_RATE)
	_countdown.text = tr("ui.next_wave_in").format({"seconds": seconds})
	var hurry: bool = seconds <= HURRY_SECONDS
	_countdown.modulate = Palette.GOLD if hurry else Color.WHITE
	chip.scale = Vector2.ONE * (1.04 if hurry and s.intermission_ticks % SimState.TICK_RATE > SimState.TICK_RATE / 2 else 1.0)
	chip.pivot_offset = chip.size / 2.0


func _chip(rect: Rect2, icon: String) -> Label:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	UiKit.place(panel, rect)
	Icon.create(panel, Rect2(1, 0, 14, rect.size.y), icon)
	return UiKit.label(panel, Rect2(15, 0, rect.size.x - 18, rect.size.y), "", HORIZONTAL_ALIGNMENT_RIGHT)


func _show_forecast(groups: Array) -> void:
	UiKit.clear(_forecast)
	var counts: Dictionary[String, int] = {}
	for group: Dictionary in groups:
		counts[group["enemy"]] = counts.get(group["enemy"], 0) + group["count"]
	var pos := Vector2.ZERO
	for enemy: String in counts:
		var icon: String = "ui/enemy_" + enemy
		Icon.create(_forecast, Rect2(pos, Vector2(16, 16)), icon if SpriteSheet.find(icon) != null else "enemies/" + enemy, "down")
		UiKit.label(_forecast, Rect2(pos + Vector2(15, 3), Vector2(14, 12)), str(counts[enemy]), HORIZONTAL_ALIGNMENT_LEFT, UiKit.SMALL)
		pos = pos + Vector2(28, 0) if pos.x < 84.0 else Vector2(0, 17)
