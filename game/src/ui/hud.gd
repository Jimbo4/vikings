class_name Hud
extends Control
## First row of the bottom panel: vikings, gold, wave, speed, pause and who comes next,
## right above the button that calls them. Layout from art/scenes/panel.toml.

const PORTRAIT := Vector2(26.0, 17.0)
## Touch areas go up over the shore, where nobody aims at the row below.
const TOUCH_TOP := -13.0
const FORECAST := Rect2(187, TOUCH_TOP, 83, UiKit.TOUCH)
## Room of the forecast in its button, and between who comes and the next one.
const FORECAST_WIDTH := 80.0
const FORECAST_GAP := 4.0
const FEATHER := "ui/feather"
## A number starts over the corner of its portrait.
const NUMBER_OVERLAP := 3.0
## The sign of a boss covers only the edge of its portrait, on the left.
const BOSS_SIGN := 11.0

## Three digits stay clear of the flag of the waves.
const GOLD := Vector2(43, 11)

var _battle: Battle
var _vikings: Label
var _gold: Label
var _wave: Label
var _fast: Panel
var _next: Button
## Wave and rune of the forecast on screen.
var _forecast: Array = []


func setup(battle: Battle) -> void:
	_battle = battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Icon.create(self, Vector2(13, 10), "viking")
	_vikings = UiKit.title(self, Vector2(23, 7))
	Icon.create(self, GOLD, "coin")
	_gold = UiKit.title(self, Vector2(50, 7))
	Icon.create(self, Vector2(78, 10), "wave")
	_wave = UiKit.title(self, Vector2(88, 7))
	_fast = UiKit.panel(self, Rect2(124, 2, 27, 17), Palette.STONE_DARK)
	var speed: Button = UiKit.button(self, Rect2(120, TOUCH_TOP, UiKit.TOUCH, UiKit.TOUCH), battle.toggle_speed)
	Icon.create(speed, Vector2(17, 10 - TOUCH_TOP), "speed")
	var pause: Button = UiKit.button(self, Rect2(153, TOUCH_TOP, UiKit.TOUCH, UiKit.TOUCH), battle.toggle_pause)
	Icon.create(pause, Vector2(15, 10 - TOUCH_TOP), "pause")
	_next = UiKit.button(self, FORECAST, battle.explain_wave)
	_next.name = "forecast"


func refresh() -> void:
	var s: SimState = _battle.simulation.state
	_vikings.text = str(s.vikings.size())
	_gold.text = str(s.gold)
	_wave.text = "%d/%d" % [s.waves_started, s.level["waves"].size()]
	_fast.visible = _battle.speed > 1
	var forecast: Array = [s.waves_started, _battle.simulation.next_rune()]
	if forecast != _forecast:
		_forecast = forecast
		_show_forecast(coming(_battle.simulation))


## Who comes with the next wave: {"enemy", "count", "guardian", "boss", "rune", "visitor"}, one for each
## type and one for the boss, the visitor first, then the guardian and the one that carries the rune.
static func coming(simulation: Simulation) -> Array[Dictionary]:
	var groups: Array = simulation.next_wave()
	var result: Array[Dictionary] = []
	var first: Array[Dictionary] = []
	if groups.is_empty():
		return result
	var rune: String = simulation.next_rune()
	var s: SimState = simulation.state
	var carrier: int = SimElites.group_of(s.content, s.level["waves"][s.waves_started], rune) if rune != "" else -1
	for i: int in groups.size():
		var type: String = groups[i]["enemy"]
		var is_boss: bool = groups[i].get("boss", false)
		var same: Array = result.filter(func(item: Dictionary) -> bool: return item["enemy"] == type and item["boss"] == is_boss)
		if same.is_empty():
			same = [{"enemy": type, "count": 0, "guardian": false, "boss": is_boss, "rune": "", "visitor": false}]
			result.append(same[0])
		same[0]["count"] += groups[i]["count"]
		same[0]["guardian"] = same[0]["guardian"] or groups[i].has("unlocks")
		if i == carrier:
			same[0]["rune"] = rune
	if s.waves_started == s.visitor_wave:
		first.append({"enemy": s.level["visitor"]["enemy"], "count": 1, "guardian": false, "boss": false, "rune": "", "visitor": true})
	for wanted: Callable in [func(item: Dictionary) -> bool: return item["guardian"], func(item: Dictionary) -> bool: return item["rune"] != "" and not item["guardian"], func(item: Dictionary) -> bool: return item["rune"] == "" and not item["guardian"]]:
		first.append_array(result.filter(wanted))
	return first


## As many portraits as there is room for, from the right edge; the others are counted.
func _show_forecast(types: Array[Dictionary]) -> void:
	UiKit.clear(_next)
	_next.visible = not types.is_empty()
	if types.is_empty():
		return
	var shown: int = types.size()
	while shown > 1 and _forecast_width(types, shown) > FORECAST_WIDTH:
		shown -= 1
	var at := Vector2(FORECAST_WIDTH - _forecast_width(types, shown), 10.0 - TOUCH_TOP)
	for i: int in shown:
		add_portrait(_next, at + Vector2(_picture_size(types[i]).x / 2.0 + sign_width(types[i]), 0.0), types[i])
		at.x += _width(types[i]) + FORECAST_GAP
	if shown < types.size():
		UiKit.title(_next, at - Vector2(0.0, 3.0), _others(types, shown))


## Width of the first `shown` types, and of the number of the others.
static func _forecast_width(types: Array[Dictionary], shown: int) -> float:
	var width: float = (shown - 1) * FORECAST_GAP
	for i: int in shown:
		width += _width(types[i])
	if shown < types.size():
		width += FORECAST_GAP + UiKit.text_width(_others(types, shown), UiKit.SAGA)
	return width


static func _others(types: Array[Dictionary], shown: int) -> String:
	return "+%d" % (types.size() - shown)


## A portrait with its number.
static func _width(item: Dictionary) -> float:
	var number: float = 0.0 if item["guardian"] or item["visitor"] else UiKit.text_width(str(item["count"]), UiKit.SAGA) - NUMBER_OVERLAP
	return _picture_size(item).x + number + sign_width(item)


static func _picture_size(item: Dictionary) -> Vector2:
	return SpriteSheet.find(FEATHER).frame_size if item["visitor"] else portrait_size(item["enemy"])


static func sign_width(item: Dictionary) -> float:
	return BOSS_SIGN if item["boss"] else 0.0


## Portrait with the number on the right and the rune of the elite on the left.
## A visitor is announced only by a feather.
static func add_portrait(parent: Control, middle: Vector2, item: Dictionary) -> void:
	if item["visitor"]:
		Icon.create(parent, middle.round(), "feather")
		return
	var picture: Control = portrait(item["enemy"])
	parent.add_child(picture)
	picture.position = (middle - picture.size / 2.0).round()
	if not item["guardian"]:
		UiKit.title(parent, Vector2(picture.position.x + picture.size.x - NUMBER_OVERLAP, middle.y - 1.0), str(item["count"]))
	if item["rune"] != "":
		Icon.create(parent, middle + Vector2(-9, 5), "runes_small/" + item["rune"])
	if item["boss"]:
		Icon.create(parent, Vector2(picture.position.x - 1.0, middle.y), "boss")


## "ui/enemy_<id>" when ART has drawn it, otherwise the sprite.
static func _portrait_sprite(enemy: String) -> String:
	var sprite: String = "ui/enemy_" + enemy
	for other: String in ["enemies/" + enemy, "enemies/%s_%s" % [enemy, Serpent.HEAD]]:
		if SpriteSheet.find(sprite) == null:
			sprite = other
	return sprite


static func _portrait_region(sheet: SpriteSheet) -> Rect2:
	return sheet.visible_region(sheet.frame_at(sheet.pick(["down"]), 0.0))


static func portrait_size(enemy: String) -> Vector2:
	return _portrait_region(SpriteSheet.find(_portrait_sprite(enemy))).size.min(PORTRAIT)


## The top of the picture of an enemy.
static func portrait(enemy: String) -> Control:
	var window := Control.new()
	window.clip_contents = true
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sprite: String = _portrait_sprite(enemy)
	var sheet: SpriteSheet = SpriteSheet.find(sprite)
	var shown: Rect2 = _portrait_region(sheet)
	window.size = portrait_size(enemy)
	var corner: Vector2 = shown.position - sheet.pivot
	corner.x += floorf((shown.size.x - window.size.x) / 2.0)
	Icon.create(window, -corner, sprite, "down")
	return window

