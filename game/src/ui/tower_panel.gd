class_name TowerPanel
extends Control
## Bottom panel for a tower already built: values with the next grade, sale and
## upgrade, or the choice of the rune to replace. Touching the field elsewhere closes it.

const VALUES: Dictionary = {"damage": 60.0, "range": 128.0, "cooldown": 204.0}

var _battle: Battle
var _figure: Icon
var _grades: Array[Panel] = []
var _name: Label
## The first row of the shop is hidden: the coins are needed here too.
var _gold: Label
var _runes: Array[Icon] = []
## Value name -> [icon, value now, value of the next grade].
var _values: Dictionary[String, Array] = {}
var _layers: LayerMarks
## Said only for a tower on a raft.
var _raft_note: Label
## Behind the runes, when one of them can go back into the bag.
var _take: Button
var _price: Label
var _upgrade: Button
var _cost: Label
var _arrow: Icon
var _coin: Icon
## What is seen while choosing the rune to replace, and what is seen otherwise.
var _exchange := Control.new()
var _details := Control.new()
## Tower, rune and runes of the exchange on screen.
var _exchange_shown: Array = []


func setup(battle: Battle) -> void:
	_battle = battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_figure = Icon.create(self, Vector2(25, 54), "")
	for i: int in 3:
		_grades.append(UiKit.panel(self, Rect2(14 + i * 8, 63, 6, 6), Color.WHITE))
	Icon.create(self, Vector2(16, 82), "coin")
	_gold = UiKit.title(self, Vector2(23, 78))
	for part: Control in [_exchange, _details]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)
	_name = UiKit.title(_details, Vector2(54, 8))
	_take = UiKit.button(_details, Rect2(222, 0, 46, UiKit.TOUCH), func() -> void: battle.taking = true, "SoftButton")
	UiKit.lower_top(_take, 1.0)
	for i: int in _grades.size():
		_runes.append(Icon.create(_details, Vector2(231 + i * 13, 11), "slot"))
	for value: String in VALUES:
		var now: Label = UiKit.line(_details, Vector2(VALUES[value] + 9.0, 28))
		now.modulate = Palette.STONE_LIGHT
		_values[value] = [Icon.create(_details, Vector2(VALUES[value], 31), value), now, UiKit.line(_details, Vector2(0, 28))]
	_raft_note = UiKit.line(_details, Vector2(54, 38))
	_raft_note.modulate = Palette.SAND
	_layers = LayerMarks.create(_details, Vector2(200, 11), [])
	var sell: Button = UiKit.button(_details, Rect2(54, 48, 88, UiKit.TOUCH), battle.sell_selected, "SoftButton")
	UiKit.line(sell, Vector2(8, 12), tr("ui.sell"))
	_price = UiKit.title(sell, Vector2(60, 12), "", UiKit.RIGHT)
	Icon.create(sell, Vector2(68, 16), "coin")
	_upgrade = UiKit.button(_details, Rect2(146, 48, 120, UiKit.TOUCH), battle.upgrade_selected, "GoldButton")
	_arrow = Icon.create(_upgrade, Vector2(40, 15), "up")
	_cost = UiKit.title(_upgrade, Vector2(53, 12))
	_coin = UiKit.coin_on_gold(_upgrade, Vector2(78, 16))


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
	_gold.text = str(simulation.state.gold)
	_exchange.visible = _battle.replacing != "" or _battle.taking
	_details.visible = not _exchange.visible
	if _exchange.visible:
		_show_exchange(tower)
		return
	_layers.layers = simulation.state.content.towers[tower.type]["attack"]["targets"]
	_take.visible = simulation.check({"type": "take_rune", "cell": tower.cell, "slot": 0}) == ""
	_name.text = tr("tower.%s.name" % tower.type)
	for i: int in _runes.size():
		_runes[i].visible = i < tower.grade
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


## One button for each rune of the tower: the one touched is lost, or goes back into
## the bag.
func _show_exchange(tower: Tower) -> void:
	var shown: Array = [tower.id, _battle.replacing, tower.runes.duplicate()]
	if shown == _exchange_shown:
		return
	_exchange_shown = shown
	UiKit.clear(_exchange)
	var taking: bool = _battle.replacing == ""
	UiKit.title(_exchange, Vector2(54, 8), tr("ui.take_rune" if taking else "ui.replace"))
	UiKit.line(_exchange, Vector2(54, 20), tr("ui.take_rune_note" if taking else "ui.replace_note")).modulate = Palette.STONE_LIGHT
	if not taking:
		Icon.create(_exchange, Vector2(252, 14), "runes/" + _battle.replacing)
	for i: int in tower.runes.size():
		var place := Rect2(54 + i * 72, 36, 70, 56)
		var button: Button = UiKit.button(_exchange, place, (_battle.take_rune if taking else _battle.replace_rune).bind(i), "SoftButton")
		Icon.create(button, Vector2(35, 21), "runes_large/" + tower.runes[i])
		UiKit.line(button, Vector2(35, 42), tr("rune.%s.name" % tower.runes[i]), UiKit.CENTER)
		if taking:
			continue
		var command: Dictionary = {"type": "inscribe", "rune": _battle.replacing, "cell": tower.cell, "slot": i}
		button.disabled = tower.runes[i] == _battle.replacing or _battle.simulation.check(command) != ""
		UiKit.dim(button, button.disabled)


func _show_values(tower: Tower) -> void:
	var s: SimState = _battle.simulation.state
	var is_on_raft: bool = s.grid.has_raft(tower.cell)
	_raft_note.text = tr("ui.raft_reach").format({"share": roundi(s.content.rules["raft_reach"] * 100.0)}) if is_on_raft else ""
	var grades: Array = s.content.towers[tower.type]["grades"]
	var next_grade: int = mini(tower.grade + 1, grades.size())
	var now: Dictionary = _values_of(tower.profile, grades[tower.grade - 1], s.content)
	var next: Dictionary = _values_of(ShotProfile.build(s.content, tower.type, next_grade, tower.runes, s.boons, is_on_raft), grades[next_grade - 1], s.content)
	for value: String in _values:
		var parts: Array = _values[value]
		parts[1].text = UiKit.number(now[value])
		parts[2].text = _next(now, next, value)
		parts[2].position.x = parts[1].position.x + UiKit.text_width(parts[1].text) + 1.0


## What the tower really does, runes and raft included.
static func _values_of(profile: ShotProfile, grade: Dictionary, content: Content) -> Dictionary:
	return {"damage": roundf(profile.damage), "range": snappedf(profile.attack_range, 0.1), "cooldown": RealTime.of(content, "cooldown", grade["cooldown"])}


static func _next(now: Dictionary, next: Dictionary, value: String) -> String:
	return "" if now[value] == next[value] else "→" + UiKit.number(next[value])
