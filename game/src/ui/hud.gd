class_name Hud
extends Control
## First row of the bottom panel: vikings, gold, wave, speed, pause and who comes next,
## right above the button that calls them. Layout from art/scenes/panel.toml.

const PORTRAIT := Vector2(26.0, 17.0)
## Touch areas go up over the shore, where nobody aims at the row below.
const TOUCH_TOP := -13.0
const FORECAST := Rect2(187, TOUCH_TOP, 83, UiKit.TOUCH)
## Centres of the portraits, by how many there are.
const PORTRAIT_PLACES: Dictionary = {1: [244.0], 2: [212.0, 244.0], 3: [198.0, 226.0, 254.0]}

const GOLD := Vector2(48, 11)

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
	_gold = UiKit.title(self, Vector2(55, 7))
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


## Who comes with the next wave: {"enemy", "count", "guardian", "rune"}, one for each
## type, the guardian first and then the one that carries the rune.
static func coming(simulation: Simulation) -> Array[Dictionary]:
	var groups: Array = simulation.next_wave()
	var result: Array[Dictionary] = []
	if groups.is_empty():
		return result
	var rune: String = simulation.next_rune()
	var s: SimState = simulation.state
	var carrier: int = SimElites.group_of(s.content, s.level["waves"][s.waves_started], rune) if rune != "" else -1
	for i: int in groups.size():
		var type: String = groups[i]["enemy"]
		var same: Array = result.filter(func(item: Dictionary) -> bool: return item["enemy"] == type)
		if same.is_empty():
			same = [{"enemy": type, "count": 0, "guardian": false, "rune": ""}]
			result.append(same[0])
		same[0]["count"] += groups[i]["count"]
		same[0]["guardian"] = same[0]["guardian"] or groups[i].has("unlocks")
		if i == carrier:
			same[0]["rune"] = rune
	var first: Array[Dictionary] = []
	for wanted: Callable in [func(item: Dictionary) -> bool: return item["guardian"], func(item: Dictionary) -> bool: return item["rune"] != "" and not item["guardian"], func(item: Dictionary) -> bool: return item["rune"] == "" and not item["guardian"]]:
		first.append_array(result.filter(wanted))
	return first


## Three portraits at most: with more types the last place counts the others.
func _show_forecast(types: Array[Dictionary]) -> void:
	UiKit.clear(_next)
	_next.visible = not types.is_empty()
	if types.is_empty():
		return
	var places: Array = PORTRAIT_PLACES[mini(types.size(), 3)]
	for i: int in places.size():
		var at := Vector2(places[i] - FORECAST.position.x, 10.0 - TOUCH_TOP)
		if i == 2 and types.size() > 3:
			UiKit.title(_next, at - Vector2(0.0, 3.0), "+%d" % (types.size() - 2), UiKit.CENTER)
		else:
			add_portrait(_next, at, types[i])


## Portrait with the number on the right and the rune of the elite on the left.
static func add_portrait(parent: Control, middle: Vector2, item: Dictionary) -> void:
	var picture: Control = portrait(item["enemy"])
	parent.add_child(picture)
	picture.position = (middle - picture.size / 2.0).round()
	if not item["guardian"]:
		UiKit.title(parent, middle + Vector2(18, -1), str(item["count"]), UiKit.RIGHT)
	if item["rune"] != "":
		Icon.create(parent, middle + Vector2(-9, 5), "runes_small/" + item["rune"])


## "ui/enemy_<id>" when ART has drawn it, otherwise the top of the sprite.
static func portrait(enemy: String) -> Control:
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


## Where the coins go, on the canvas.
func gold_place() -> Vector2:
	return position + GOLD
