class_name Hud
extends Control
## Top band: vikings, gold, wave, countdown, speed and pause. Between two waves a
## tab below it shows who comes next.

const HEIGHT := 19.0
const HURRY_SECONDS := 5
const SWITCHES: Array[String] = ["sound", "shake"]
const PORTRAIT := Vector2(26.0, 17.0)

var _battle: Battle
var _vikings: Label
var _gold: Label
var _wave: Label
var _countdown: Control
var _seconds: Label
var _fast: Panel
var _pause: Icon
var _tab: Panel
## Setting -> icon of its switch, shown while the game is paused.
var _switches: Dictionary[String, Icon] = {}
var _forecast_wave: int = -2


func setup(battle: Battle) -> void:
	_battle = battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Icon.create(self, Vector2(11, 8), "viking")
	_vikings = UiKit.title(self, Vector2(21, 5))
	Icon.create(self, Vector2(42, 9), "coin")
	_gold = UiKit.title(self, Vector2(50, 5))
	Icon.create(self, Vector2(88, 8), "wave")
	_wave = UiKit.title(self, Vector2(98, 5))
	_countdown = Control.new()
	_countdown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_countdown)
	Icon.create(_countdown, Vector2(133, 9), "cooldown")
	_seconds = UiKit.title(_countdown, Vector2(142, 5))
	_fast = UiKit.panel(self, Rect2(163, 0, 26, 17), Palette.STONE_DARK)
	var speed: Button = UiKit.button(self, Rect2(162, 0, UiKit.TOUCH, UiKit.TOUCH), battle.toggle_speed)
	Icon.create(speed, Vector2(14, 9), "speed")
	var pause: Button = UiKit.button(self, Rect2(189, 0, UiKit.TOUCH, UiKit.TOUCH), battle.toggle_pause)
	_pause = Icon.create(pause, Vector2(14, 9), "pause")
	_tab = UiKit.panel(self, Rect2(), Palette.INK_SOFT)
	# On the right edge, over the cliffs: no free cell is covered.
	for key: String in SWITCHES:
		var place := Rect2(BattleLayout.WIDTH - UiKit.TOUCH, 41.0 + _switches.size() * (UiKit.TOUCH + 1.0), UiKit.TOUCH, UiKit.TOUCH)
		var button: Button = UiKit.button(self, place, battle.toggle_setting.bind(key), "PlaneButton")
		_switches[key] = Icon.create(button, Vector2(13, 13), "")


func refresh() -> void:
	var s: SimState = _battle.simulation.state
	_vikings.text = str(s.vikings.size())
	_gold.text = str(s.gold)
	_wave.text = "%d/%d" % [s.waves_started, s.level["waves"].size()]
	_show_countdown(s)
	# On short screens it covers the first cells: whoever is building needs them.
	_tab.visible = _tab.get_child_count() > 0 and not _battle.is_using_field()
	_fast.visible = _battle.speed > 1
	_pause.symbol = "play" if _battle.paused else "pause"
	for key: String in _switches:
		_switches[key].symbol = key + ("_on" if _battle.settings.is_on(key) else "_off")
		_switches[key].get_parent().visible = _battle.paused
	var wave: int = s.waves_started if s.phase in [SimState.PHASE_READY, SimState.PHASE_INTERMISSION] else -1
	if wave != _forecast_wave:
		_forecast_wave = wave
		_show_forecast(_battle.simulation.next_wave() if wave >= 0 else [])


## Always in sight between two waves, whatever panel is open below.
func _show_countdown(s: SimState) -> void:
	_countdown.visible = s.phase == SimState.PHASE_INTERMISSION
	if not _countdown.visible:
		return
	var seconds: int = ceili(float(s.intermission_ticks) / SimState.TICK_RATE)
	_seconds.text = str(seconds)
	_seconds.modulate = Palette.GOLD if seconds <= HURRY_SECONDS else Color.WHITE


func _show_forecast(groups: Array) -> void:
	UiKit.clear(_tab)
	var counts: Dictionary[String, int] = {}
	for group: Dictionary in groups:
		counts[group["enemy"]] = counts.get(group["enemy"], 0) + group["count"]
	var x: float = 3.0
	for enemy: String in counts:
		var portrait: Control = _portrait(enemy)
		_tab.add_child(portrait)
		portrait.position = Vector2(x, 1.0)
		x += portrait.size.x + 2.0
		UiKit.title(_tab, Vector2(x, 7.0), str(counts[enemy]))
		x += UiKit.text_width(str(counts[enemy]), UiKit.SAGA) + 5.0
	UiKit.place(_tab, Rect2(floorf((BattleLayout.WIDTH - x) / 2.0), HEIGHT, x, PORTRAIT.y + 3.0))


## "ui/enemy_<id>" when ART has drawn it, otherwise the top of the sprite: the tab
## must stay thin, because towers are built while it is there.
func _portrait(enemy: String) -> Control:
	var window := Control.new()
	window.clip_contents = true
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sprite: String = "ui/enemy_" + enemy
	for other: String in ["enemies/" + enemy, "enemies/%s_%s" % [enemy, Serpent.HEAD]]:
		if SpriteSheet.find(sprite) == null:
			sprite = other
	var sheet: SpriteSheet = SpriteSheet.find(sprite)
	var shown: Rect2 = sheet.visible_region(sheet.frame_at(sheet.pick(["down"]), 0.0))
	window.size = shown.size.min(PORTRAIT)
	var corner: Vector2 = shown.position - sheet.pivot
	corner.x += floorf((shown.size.x - window.size.x) / 2.0)
	Icon.create(window, -corner, sprite, "down")
	return window
