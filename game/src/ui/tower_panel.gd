class_name TowerPanel
extends Control
## Bottom panel for a tower already built: values with the next grade, sale and
## upgrade. Touching the field elsewhere closes it.

const VALUES: Dictionary = {"damage": 60.0, "range": 128.0, "cooldown": 204.0}

var _battle: Battle
var _figure: Icon
var _grades: Array[Panel] = []
var _name: Label
var _runes: Array[Icon] = []
## Value name -> [icon, value now, value of the next grade].
var _values: Dictionary[String, Array] = {}
var _note: Label
var _price: Label
var _upgrade: Button
var _cost: Label
var _arrow: Icon
var _coin: Icon


func setup(battle: Battle) -> void:
	_battle = battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_figure = Icon.create(self, Vector2(25, 54), "")
	for i: int in 3:
		_grades.append(UiKit.panel(self, Rect2(14 + i * 8, 63, 6, 6), Color.WHITE))
	_name = UiKit.title(self, Vector2(54, 8))
	for i: int in battle.simulation.state.content.rules["rune_slots"]:
		_runes.append(Icon.create(self, Vector2(231 + i * 13, 11), "slot"))
	for value: String in VALUES:
		var now: Label = UiKit.line(self, Vector2(VALUES[value] + 9.0, 28))
		now.modulate = Palette.STONE_LIGHT
		_values[value] = [Icon.create(self, Vector2(VALUES[value], 31), value), now, UiKit.line(self, Vector2(0, 28))]
	_note = UiKit.line(self, Vector2(54, 28))
	var sell: Button = UiKit.button(self, Rect2(54, 48, 88, UiKit.TOUCH), battle.sell_selected, "SoftButton")
	UiKit.line(sell, Vector2(8, 12), tr("ui.sell"))
	_price = UiKit.title(sell, Vector2(60, 12), "", UiKit.RIGHT)
	Icon.create(sell, Vector2(68, 16), "coin")
	_upgrade = UiKit.button(self, Rect2(146, 48, 120, UiKit.TOUCH), battle.upgrade_selected, "GoldButton")
	_arrow = Icon.create(_upgrade, Vector2(40, 15), "up")
	_cost = UiKit.title(_upgrade, Vector2(53, 12))
	_coin = Icon.create(_upgrade, Vector2(78, 16), "coin")


func refresh() -> void:
	var tower: Tower = _battle.selected
	if tower == null:
		return
	var simulation: Simulation = _battle.simulation
	_figure.symbol = "towers/" + tower.type
	if _figure.animation != "idle_%d" % tower.grade:
		_figure.animation = "idle_%d" % tower.grade
		_figure.queue_redraw()
	for i: int in _grades.size():
		_grades[i].self_modulate = Palette.SNOW if i < tower.grade else Palette.STONE_DARK
	_name.text = tr("tower.%s.name" % tower.type)
	for i: int in _runes.size():
		_runes[i].symbol = "runes/" + tower.runes[i] if i < tower.runes.size() else "slot"
	_show_values(tower)
	_price.text = "+%d" % simulation.sell_value(tower)
	var cost: int = simulation.upgrade_cost(tower)
	_upgrade.visible = cost >= 0
	_upgrade.disabled = simulation.check({"type": "upgrade", "cell": tower.cell}) != ""
	_cost.text = str(cost)
	UiKit.on_gold([_arrow, _cost, _coin], not _upgrade.disabled)
	for part: Control in [_arrow, _cost, _coin]:
		UiKit.dim(part, _upgrade.disabled)


func _show_values(tower: Tower) -> void:
	var grades: Array = _battle.simulation.state.content.towers[tower.type]["grades"]
	var now: Dictionary = grades[tower.grade - 1]
	var next: Dictionary = grades[mini(tower.grade, grades.size() - 1)]
	var attacks: bool = tower.profile != null
	_note.visible = not attacks
	_note.text = "%s %s%s" % [tr("ui.runes_sent"), _short(now["runes_transmitted"]), _next(now, next, "runes_transmitted")]
	for value: String in _values:
		var parts: Array = _values[value]
		for part: Control in parts:
			part.visible = attacks
		parts[1].text = _short(now[value])
		parts[2].text = _next(now, next, value)
		parts[2].position.x = parts[1].position.x + UiKit.text_width(parts[1].text) + 1.0


static func _next(now: Dictionary, next: Dictionary, value: String) -> String:
	return "" if now[value] == next[value] else "→" + _short(next[value])


static func _short(value: float) -> String:
	return String.num(value, 2).trim_suffix(".0")
