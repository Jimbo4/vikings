class_name InfoPanel
extends Control
## Bottom panel that explains a card of the shop after a simple touch: a tower and its
## numbers, a rune, a place where a tower is still to come, or who comes with the next
## wave. It takes the place of the shop, never of the fjord. Layout from art/scenes/panel_tower.toml.

const LEFT := 44.0
const WIDTH := 214.0
## Numbers of a rune, beside its letters.
const NUMBERS_LEFT := 24.0
const NUMBERS_WIDTH := 196.0
const FIGURE := Vector2(21, 54)
const NUMBERS: Dictionary = {"damage": 50.0, "cooldown": 112.0, "range": 182.0}

var _battle: Battle
var _page := Control.new()
## What is on screen, to write it again only when it changes.
var _shown: Array = []
var _close: Button
## Behind what goes over the beach, when the texts are long.
var _plane: Panel
## Where the last line ends.
var _end: float


func setup(battle: Battle) -> void:
	_battle = battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plane = UiKit.panel(self, Rect2(), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	add_child(_page)
	_close = UiKit.close_button(self, battle.close_card)


func refresh() -> void:
	var piece: Placement = _battle.explained
	if piece == null:
		_refresh_wave()
		return
	var cost: int = _battle.simulation.build_cost(piece.tower_type) if piece.tower_type != "" else 0
	var shown: Array = [piece.tower_type, piece.rune, piece.potion, piece.bottled, cost, UiKit.is_large, _battle.layout.size]
	if shown == _shown:
		return
	_shown = shown
	UiKit.clear(_page)
	_end = 0.0
	if piece.is_rune():
		_explain_rune(piece.rune)
	elif piece.is_potion():
		_explain_potion(piece)
	elif piece.refusal() == "tower_locked":
		_explain_mystery(_battle.simulation.guardian_of(piece.tower_type))
	else:
		_explain_tower(piece.tower_type, cost)
	_rise()


## The part of the card over the beach, empty when there is none.
func over_the_beach() -> Rect2:
	return Rect2(0.0, _page.position.y, BattleLayout.WIDTH, -_page.position.y)


func _rise() -> void:
	var room: float = BattleLayout.PANEL_HEIGHT + 2.0 * _battle.layout.gap
	var top: float = minf(room - _end - 2.0, 0.0)
	_page.position.y = top
	_close.position.y = top
	_plane.visible = top < 0.0
	UiKit.place(_plane, over_the_beach().grow_side(SIDE_BOTTOM, 6.0))


func _explain_tower(type: String, cost: int) -> void:
	var s: SimState = _battle.simulation.state
	var data: Dictionary = s.content.towers[type]
	Icon.create(_page, FIGURE, "towers/" + type, "idle_1")
	var title: String = tr("tower.%s.name" % type)
	UiKit.title(_page, Vector2(LEFT, 8), title)
	UiKit.title(_page, Vector2(212, 8), str(cost), UiKit.RIGHT)
	Icon.create(_page, Vector2(219, 12), "coin")
	var layers: Array = data["attack"]["targets"]
	var marks: float = LEFT + UiKit.text_width(title.to_upper(), UiKit.SAGA) + 10.0
	LayerMarks.create(_page, Vector2(marks + (layers.size() - 1) * LayerMarks.STEP / 2.0, 12), layers)
	var y: float = _write(24.0, tr("tower.%s.desc" % type)) + 6.0
	var more: int = s.content.rules["bazaar"]["same_type_price"]
	if more > 0:
		y = _write(y, tr("ui.same_type_price").format({"more": more})) + 6.0
	var profile: ShotProfile = ShotProfile.build(s.content, type, 1, [] as Array[String], s.boons)
	var values: Dictionary = {"damage": UiKit.number(roundf(profile.damage)), "cooldown": RealTime.text(s.content, "cooldown", data["grades"][0]["cooldown"]), "range": RealTime.reach(profile.attack_range)}
	for value: String in NUMBERS:
		Icon.create(_page, Vector2(NUMBERS[value], y + 3.0), value)
		UiKit.title(_page, Vector2(NUMBERS[value] + 10.0, y), values[value])
	_end = y + 10.0


## With one copy on a tower, then with two.
func _explain_rune(id: String) -> void:
	Icon.create(_page, Vector2(21, 34), "runes_large/" + id)
	UiKit.title(_page, Vector2(LEFT, 8), tr("rune.%s.name" % id))
	var y: float = _write(23.0, tr("rune.%s.desc" % id)) + 6.0
	var levels: Array = _battle.simulation.state.content.runes[id]["levels"]
	for i: int in levels.size():
		for copy: int in i + 1:
			Icon.create(_page, Vector2(LEFT + 4.0 + copy * 10.0, y + 4.0), "runes_small/" + id)
		var text: String = RealTime.fill(tr("rune.%s.numbers" % id), levels[i], _battle.simulation.state.content)
		y = _write(y, text, NUMBERS_LEFT, NUMBERS_WIDTH) + 3.0


func _explain_potion(piece: Placement) -> void:
	var data: Dictionary = _battle.simulation.state.content.potions[piece.potion]
	Icon.create(_page, Vector2(21, 40), "potions/" + piece.potion)
	if piece.bottled != "":
		Icon.create(_page, Vector2(21, 40) + DraggedPiece.BOTTLED, "runes/" + piece.bottled)
	UiKit.title(_page, Vector2(LEFT, 8), tr("potion.%s.name" % piece.potion))
	UiKit.title(_page, Vector2(212, 8), str(data["cost"]), UiKit.RIGHT)
	Icon.create(_page, Vector2(219, 12), "coin")
	var rune: String = tr("rune.%s.name" % piece.bottled) if piece.bottled != "" else ""
	var y: float = _write(24.0, tr("potion.%s.desc" % piece.potion).format({"share": roundi(data["amount"] * 100.0), "tiles": UiKit.number(data["amount"]), "rune": rune})) + 6.0
	_write(y, tr("ui.potion_hint"))


func _explain_mystery(guardian: Dictionary) -> void:
	var mark: Label = UiKit.title(_page, Vector2(21, 24), "?", UiKit.CENTER)
	mark.add_theme_font_size_override("font_size", 2 * UiKit.FONT_SIZE)
	UiKit.title(_page, Vector2(LEFT, 8), tr("ui.tower_to_come"))
	var text: String = tr("ui.guardian_brings").format({"guardian": tr("enemy.%s.name" % guardian["enemy"]), "wave": guardian["wave"] + 1})
	var y: float = _write(23.0, text)
	if guardian["answers"] != "":
		LayerMarks.create(_page, Vector2(LEFT + 5.0, y + 8.0), [guardian["answers"]])
		UiKit.line(_page, Vector2(LEFT + 16.0, y + 4.0), tr("ui.answers_" + guardian["answers"]))
		_end = y + 14.0


func _refresh_wave() -> void:
	var simulation: Simulation = _battle.simulation
	var rune: String = simulation.next_rune()
	var can_change: bool = simulation.check({"type": "reroll"}) == ""
	var shown: Array = [simulation.state.waves_started, rune, can_change, UiKit.is_large, _battle.layout.size]
	if shown == _shown:
		return
	_shown = shown
	UiKit.clear(_page)
	_end = 0.0
	if simulation.next_wave().is_empty():
		_battle.cancel()
		return
	UiKit.title(_page, Vector2(12, 8), tr("ui.wave").format({"wave": simulation.state.waves_started + 1}))
	var types: Array[Dictionary] = Hud.coming(simulation)
	# A line for the boss or for the visitor, never together, leaves less room to the others.
	var news: String = ""
	for item: Dictionary in types:
		if item["boss"]:
			news = tr("ui.notches")
		elif item["visitor"]:
			news = tr("enemy.%s.hint" % item["enemy"])
	var first: float = 38.0 if news != "" else 32.0
	var step: float = 18.0 if news != "" else 21.0
	if news != "":
		UiKit.line(_page, Vector2(12, 20), news)
	# One or two have room for their names.
	var columns: int = 1 if types.size() <= 2 else 4
	var place: int = 0
	for i: int in types.size():
		@warning_ignore("integer_division")
		var middle := Vector2(24.0 + place % columns * 62.0, first + place / columns * step)
		middle.x += Hud.sign_width(types[i])
		if columns == 1:
			UiKit.line(_page, middle + Vector2(48, -4), UiKit.enemy_name(types[i]["enemy"], types[i]["boss"]))
		Hud.add_portrait(_page, middle, types[i])
		var data: Dictionary = simulation.state.content.enemies[types[i]["enemy"]]
		var layers: Array = [data["layer"]] + ([] if data["dive"].is_empty() else ["submerged"])
		# Who has no number leaves its place.
		var beside: float = 21.0 if types[i]["guardian"] or types[i]["visitor"] else 27.0
		LayerMarks.create(_page, middle + Vector2(beside + (layers.size() - 1) * LayerMarks.STEP / 2.0, -3.0), layers)
		UiKit.hearts(_page, middle + Vector2(beside - 3.0, 6.0), data["vikings"])
		# A long row of hearts takes the next place too.
		place += 2 if data["vikings"] > 3 and columns > 1 else 1
	if rune == "":
		_rise()
		return
	var text: String = "%s: %s" % [tr("elite.%s.name" % rune), tr("elite.%s.desc" % rune)]
	var top: float = first + (16.0 if place <= columns else 13.0 + step)
	_write(top, text, 12.0 - LEFT, 246.0)
	_rise()
	if can_change:
		var change: Button = UiKit.button(_page, Rect2(BattleLayout.WIDTH - 2.0 * UiKit.TOUCH, 0, UiKit.TOUCH, UiKit.TOUCH), _battle.reroll)
		Icon.create(change, Vector2(16, 12), "retry")


## Returns where the next line goes.
func _write(y: float, text: String, left: float = 0.0, width: float = WIDTH) -> float:
	var height: float = UiKit.line_count(text, width) * UiKit.row()
	UiKit.paragraph(_page, Rect2(LEFT + left, y, width, height), text)
	_end = y + height - UiKit.ABOVE_CAPITALS
	return y + height
