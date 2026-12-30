class_name InfoPanel
extends Control
## Bottom panel that explains a card of the shop after a simple touch: a tower and its
## numbers, a rune, a place where a tower is still to come, or who comes with the next
## wave. It takes the place of the shop, never of the fjord. Layout from art/scenes/panel_tower.toml.

const LEFT := 44.0
const WIDTH := 214.0
const LINE := 12.0
const FIGURE := Vector2(21, 54)
const NUMBERS: Dictionary = {"damage": 50.0, "cooldown": 112.0, "range": 182.0}
## Numbers of a rune that are shares of the damage of the shot, or of a value.
const SHARES: Array[String] = ["damage_ratio", "damage_factor", "armor_factor", "slow", "reach"]

var _battle: Battle
var _page := Control.new()
## What is on screen, to write it again only when it changes.
var _shown: Array = []


func setup(battle: Battle) -> void:
	_battle = battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	var close: Button = UiKit.button(self, Rect2(BattleLayout.WIDTH - UiKit.TOUCH, 0, UiKit.TOUCH, UiKit.TOUCH), func() -> void:
		battle.cancel()
		battle.sounds.play("ui_close"))
	close.name = "close"
	Icon.create(close, Vector2(17, 12), "close")


func refresh() -> void:
	var piece: Placement = _battle.explained
	if piece == null:
		_refresh_wave()
		return
	var cost: int = _battle.simulation.build_cost(piece.tower_type) if piece.tower_type != "" else 0
	var shown: Array = [piece.tower_type, piece.rune, cost]
	if shown == _shown:
		return
	_shown = shown
	UiKit.clear(_page)
	if piece.is_rune():
		_explain_rune(piece.rune)
	elif piece.refusal() == "tower_locked":
		_explain_mystery(_battle.simulation.guardian_of(piece.tower_type))
	else:
		_explain_tower(piece.tower_type, cost)


## `numbers` is the text of a rune with blanks, `level` what goes into them.
static func fill(numbers: String, level: Dictionary, content: Content) -> String:
	var values: Dictionary = {}
	for key: String in level:
		values[key] = "%d%%" % roundi(level[key] * 100.0) if key in SHARES else UiKit.number(RealTime.of(content, key, level[key]))
	if level.has("armor_factor"):
		# The text tells what is left out.
		values["armor_factor"] = "%d%%" % roundi((1.0 - level["armor_factor"]) * 100.0)
		values["damage_factor"] = "%d%%" % roundi((level["damage_factor"] - 1.0) * 100.0)
	return numbers.format(values)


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
	var y: float = _write(23.0, tr("tower.%s.short" % type))
	var profile: ShotProfile = ShotProfile.build(s.content, type, 1, [] as Array[String], s.boons, false)
	var values: Dictionary = {"damage": roundf(profile.damage), "cooldown": RealTime.of(s.content, "cooldown", data["grades"][0]["cooldown"]), "range": snappedf(profile.attack_range, 0.1)}
	# After two lines of text the rest stands closer.
	var gap: float = 5.0 if y <= 23.0 + LINE else 1.0
	for value: String in NUMBERS:
		Icon.create(_page, Vector2(NUMBERS[value], y + gap + 3.0), value)
		UiKit.title(_page, Vector2(NUMBERS[value] + 10.0, y + gap), UiKit.number(values[value]))
	y += LINE + gap + (2.0 if gap > 1.0 else 1.0)
	for tone: String in ["good", "bad"]:
		for i: int in range(1, 4):
			var key: String = "tower.%s.%s.%02d" % [type, tone, i]
			if tr(key) != key:
				UiKit.title(_page, Vector2(LEFT, y), "+" if tone == "good" else "-").modulate = Palette.GREEN if tone == "good" else Palette.RED_LIGHT
				UiKit.line(_page, Vector2(LEFT + 12.0, y), tr(key))
				y += LINE


## With one copy on a tower, then with two.
func _explain_rune(id: String) -> void:
	Icon.create(_page, Vector2(21, 34), "runes_large/" + id)
	UiKit.title(_page, Vector2(LEFT, 8), tr("rune.%s.name" % id))
	var y: float = _write(23.0, tr("rune.%s.desc" % id)) + 6.0
	var levels: Array = _battle.simulation.state.content.runes[id]["levels"]
	for i: int in levels.size():
		for copy: int in i + 1:
			Icon.create(_page, Vector2(LEFT + 4.0 + copy * 10.0, y + 4.0), "runes_small/" + id)
		UiKit.line(_page, Vector2(LEFT + 24.0, y), fill(tr("rune.%s.numbers" % id), levels[i], _battle.simulation.state.content))
		y += LINE + 3.0


func _explain_mystery(guardian: Dictionary) -> void:
	var mark: Label = UiKit.title(_page, Vector2(21, 24), "?", UiKit.CENTER)
	mark.add_theme_font_size_override("font_size", 2 * UiKit.FONT_SIZE)
	UiKit.title(_page, Vector2(LEFT, 8), tr("ui.tower_to_come"))
	var text: String = tr("ui.guardian_brings").format({"guardian": tr("enemy.%s.name" % guardian["enemy"]), "wave": guardian["wave"] + 1})
	var y: float = _write(23.0, text)
	if guardian["answers"] != "":
		LayerMarks.create(_page, Vector2(LEFT + 5.0, y + 8.0), [guardian["answers"]])
		UiKit.line(_page, Vector2(LEFT + 16.0, y + 4.0), tr("ui.answers_" + guardian["answers"]))


func _refresh_wave() -> void:
	var simulation: Simulation = _battle.simulation
	var rune: String = simulation.next_rune()
	var can_change: bool = simulation.check({"type": "reroll"}) == ""
	var shown: Array = [simulation.state.waves_started, rune, can_change]
	if shown == _shown:
		return
	_shown = shown
	UiKit.clear(_page)
	if simulation.next_wave().is_empty():
		_battle.cancel()
		return
	UiKit.title(_page, Vector2(12, 8), tr("ui.wave").format({"wave": simulation.state.waves_started + 1}))
	var types: Array[Dictionary] = Hud.coming(simulation)
	# One or two have room for their names.
	var columns: int = 1 if types.size() <= 2 else 4
	for i: int in types.size():
		@warning_ignore("integer_division")
		var middle := Vector2(24 + i % columns * 62, 32 + i / columns * 21)
		if columns == 1:
			UiKit.line(_page, middle + Vector2(48, -4), tr("enemy.%s.name" % types[i]["enemy"]))
		Hud.add_portrait(_page, middle, types[i])
		var data: Dictionary = simulation.state.content.enemies[types[i]["enemy"]]
		var layers: Array = [data["layer"]] + ([] if data["dive"].is_empty() else ["submerged"])
		LayerMarks.create(_page, middle + Vector2(27.0 + (layers.size() - 1) * LayerMarks.STEP / 2.0, 0.0), layers)
	if rune == "":
		return
	var text: String = "%s: %s" % [tr("elite.%s.name" % rune), tr("elite.%s.desc" % rune)]
	var top: float = 48.0 if types.size() <= columns else 66.0
	UiKit.paragraph(_page, Rect2(12, top, 246, UiKit.line_count(text, 246.0) * LINE), text)
	if can_change:
		var change: Button = UiKit.button(_page, Rect2(BattleLayout.WIDTH - 2.0 * UiKit.TOUCH, 0, UiKit.TOUCH, UiKit.TOUCH), _battle.reroll)
		Icon.create(change, Vector2(16, 12), "retry")


## Returns where the next line goes.
func _write(y: float, text: String) -> float:
	var height: float = UiKit.line_count(text, WIDTH) * LINE
	UiKit.paragraph(_page, Rect2(LEFT, y, WIDTH, height), text)
	return y + height
