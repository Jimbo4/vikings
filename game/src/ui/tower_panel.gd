class_name TowerPanel
extends Control
## Bottom panel for a tower already built: what it does now and after the upgrade, a line
## for each rune, sale and upgrade, or the choice of the rune to replace.

const VALUES: Dictionary = {"damage": 59.0, "cooldown": 122.0, "range": 196.0}
const TEXT_LEFT := 54.0
const TEXT_RIGHT := 266.0
const LINE := 12.0
## Between two slots on the lowest screens, and where the buttons on the right start.
const SLOT_STEP := 14.0
const SLOTS := 3
const BUTTONS := 206.0

var _battle: Battle
var _figure: Icon
var _grades: Array[Panel] = []
## What is seen while choosing the rune to replace, and what is seen otherwise.
var _exchange := Control.new()
var _details := Control.new()
## Tower, rune and runes of the exchange on screen.
var _exchange_shown: Array = []
## What the details were written for, to write them again only when it changes.
var _shown: Array = []
var _close: Button
## Where the title of the details is: below zero they also cover some of the beach.
var _title_y: float = 0.0


func setup(battle: Battle) -> void:
	_battle = battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in [_exchange, _details]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)
	_figure = Icon.create(self, Vector2(25, 39), "")
	for i: int in 4:
		_grades.append(UiKit.panel(self, Rect2(10 + i * 8, 43, 6, 6), Color.WHITE))
	_close = UiKit.close_button(self, battle.close_card)


func refresh() -> void:
	var tower: Tower = _battle.selected
	if tower == null:
		return
	_figure.symbol = "towers/" + tower.type
	var look: String = SpriteSheet.find(_figure.symbol).of_grade("idle", tower.grade)
	if _figure.animation != look:
		_figure.animation = look
		_figure.queue_redraw()
	for i: int in _grades.size():
		_grades[i].self_modulate = Palette.SNOW if i < tower.grade else Palette.STONE_DARK
	_exchange.visible = _battle.replacing != "" or _battle.taking
	_details.visible = not _exchange.visible
	if _exchange.visible:
		_show_exchange(tower)
	else:
		_show_details(tower)
	_close.position.y = 0.0 if _exchange.visible else _title_y - 8.0


## The part of the card over the beach, empty when there is none.
func over_the_beach() -> Rect2:
	return Rect2(0.0, _title_y - 6.0, BattleLayout.WIDTH, 6.0 - _title_y) if _details.visible and _title_y < 0.0 else Rect2()


func _show_details(tower: Tower) -> void:
	var simulation: Simulation = _battle.simulation
	var s: SimState = simulation.state
	var can_take: bool = simulation.check({"type": "take_rune", "cell": tower.cell, "slot": 0}) == ""
	var ice: String = RaftPanel.slab_news(simulation, tower.cell)
	var shown: Array = [tower.id, tower.grade, tower.runes.duplicate(), tower.potion, s.gold, can_take, ice, simulation.sell_value(tower), s.known_bindrunes.size(), _battle.layout.size]
	if shown == _shown:
		return
	_shown = shown
	UiKit.clear(_details)
	var loose: float = floorf(_battle.layout.gap / 2.0)
	# News that take a line only when there are any: on low screens they go over the beach.
	var news: Array[Array] = []
	var fusions: Array = ShotProfile.bindrunes_of(s.content, SimPotions.runes_of(tower)).map(func(id: String) -> String: return tr("bindrune.%s.name" % id))
	if not fusions.is_empty():
		var names: String = ", ".join(fusions)
		var damage: String = RealTime.fusion_damage(s.content, fusions.size())
		var together: String = "%s: %s" % [names, damage]
		var fits: bool = TEXT_LEFT + UiKit.text_width(together) <= TEXT_RIGHT
		for line: String in [together] if fits else [names, damage]:
			news.append([line, Palette.GOLD])
	if not tower.potion.is_empty():
		news.append([tr("ui.has_drunk" if tower.potion["waves"] > 1 else "ui.has_drunk_last").format({"potion": tr("potion.%s.name" % tower.potion["id"])}), Palette.GREEN_LIGHT])
	if ice != "":
		news.append([ice, Palette.ICE])
	var y: float = minf(6.0 + loose, _battle.layout.gap * 2.0 + _battle.layout.below - news.size() * LINE + 4.0)
	_title_y = y
	if y < 0.0:
		UiKit.panel(_details, over_the_beach().grow_side(SIDE_BOTTOM, 6.0), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	var title: String = tr("tower.%s.name" % tower.type)
	UiKit.title(_details, Vector2(TEXT_LEFT, y), title)
	var layers: Array = s.content.towers[tower.type]["attack"]["targets"]
	LayerMarks.create(_details, Vector2(TEXT_LEFT + UiKit.text_width(title.to_upper(), UiKit.SAGA) + 10.0 + (layers.size() - 1) * LayerMarks.STEP / 2.0, y + 4.0), layers)
	y += LINE
	# The first row of the shop is hidden: the coins are needed here too.
	UiKit.title(_details, Vector2(247, y), str(s.gold), UiKit.RIGHT)
	Icon.create(_details, Vector2(254, y + 4.0), "coin")
	UiKit.line(_details, Vector2(TEXT_LEFT, y), tr("tower.%s.desc" % tower.type)).modulate = Palette.STONE_LIGHT
	for line: Array in news:
		y += LINE
		UiKit.line(_details, Vector2(TEXT_LEFT, y), line[0]).modulate = line[1]
	y += LINE + 2.0 + loose
	_add_values(tower, y)
	var top: float = y + LINE + 1.0 + loose
	_add_slots(tower, top, SLOT_STEP + loose, can_take)
	_add_buttons(tower, top - 1.0, top + SLOTS * (SLOT_STEP + loose))


func _add_values(tower: Tower, y: float) -> void:
	var s: SimState = _battle.simulation.state
	var next_grade: int = mini(tower.grade + 1, s.content.towers[tower.type]["grades"].size())
	var now: Dictionary = _values_of(tower.profile, s.content)
	var next: Dictionary = _values_of(SimPotions.profile_of(s, tower, next_grade), s.content)
	for value: String in VALUES:
		Icon.create(_details, Vector2(VALUES[value], y + 4.0), value)
		var text: String = now[value]
		UiKit.line(_details, Vector2(VALUES[value] + 8.0, y), text)
		if next[value] != now[value]:
			UiKit.line(_details, Vector2(VALUES[value] + 9.0 + UiKit.text_width(text), y), "→" + next[value]).modulate = Palette.GREEN_LIGHT


## What the tower really does, runes included.
static func _values_of(profile: ShotProfile, content: Content) -> Dictionary:
	return {"damage": UiKit.number(roundf(profile.damage)), "range": RealTime.reach(profile.attack_range), "cooldown": RealTime.text(content, "cooldown", profile.cooldown_ticks / SimState.TICK_RATE)}


## One line for each slot. They are a button when a rune can go back into the bag.
func _add_slots(tower: Tower, top: float, step: float, can_take: bool) -> void:
	if can_take:
		UiKit.button(_details, Rect2(TEXT_LEFT - 3.0, top - 1.0, BUTTONS - TEXT_LEFT, SLOTS * step), func() -> void: _battle.taking = true, "SoftButton").name = "take"
	for i: int in SLOTS:
		var middle: float = top + i * step + 6.0
		var is_full: bool = i < tower.runes.size()
		Icon.create(_details, Vector2(TEXT_LEFT + 6.0, middle), "runes_small/" + tower.runes[i] if is_full else "slot_empty")
		if is_full:
			UiKit.line(_details, Vector2(TEXT_LEFT + 16.0, middle - 4.0), tr(_rune_text(tower, tower.runes[i])))


## More range is of no use to who reaches everybody.
func _rune_text(tower: Tower, rune: String) -> String:
	var quickens: bool = tower.profile.nova and _battle.simulation.state.content.runes[rune]["effect"] == "reach"
	return "rune.reach.charge" if quickens else "rune.%s.desc" % rune


func _add_buttons(tower: Tower, top: float, bottom: float) -> void:
	var simulation: Simulation = _battle.simulation
	var sell: Button = UiKit.button(_details, Rect2(3, bottom - UiKit.TOUCH, 45, UiKit.TOUCH), _battle.sell_selected, "SoftButton")
	sell.name = "sell"
	UiKit.line(sell, Vector2(22, 5), tr("ui.sell"), UiKit.CENTER)
	UiKit.title(sell, Vector2(26, 18), "+%d" % simulation.sell_value(tower), UiKit.RIGHT)
	Icon.create(sell, Vector2(33, 22), "coin")
	var cost: int = simulation.upgrade_cost(tower)
	if cost < 0:
		return
	var upgrade: Button = UiKit.button(_details, Rect2(BUTTONS, top, 61, bottom - top), _battle.upgrade_selected, "GoldButton")
	upgrade.disabled = simulation.check({"type": "upgrade", "cell": tower.cell}) != ""
	var middle: float = floorf((bottom - top) / 2.0)
	var price: Label = UiKit.title(upgrade, Vector2(33, middle + 9.0), str(cost), UiKit.RIGHT)
	var parts: Array[Control] = [
		Icon.create(upgrade, Vector2(30, middle - 14.0), "up"), UiKit.title(upgrade, Vector2(30, middle - 5.0), tr("ui.upgrade"), UiKit.CENTER),
		price, UiKit.coin_on_gold(upgrade, Vector2(41, middle + 13.0)),
	]
	UiKit.on_gold(parts, not upgrade.disabled)
	for part: Control in parts:
		UiKit.dim(part, upgrade.disabled)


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
		Icon.create(_exchange, Vector2(224, 14), "runes/" + _battle.replacing)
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
