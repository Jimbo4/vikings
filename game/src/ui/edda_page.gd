class_name EddaPage
extends Control
## A page of the Lost Edda: above the real thing at work, below what there is to know,
## with the true numbers of the game. Torn when it has never been met. Layout from
## art/scenes/edda_tower.toml, edda_monster.toml and edda_torn.toml.

const LEFT := 24.0
const WIDTH := 218.0
## Rows of the tables, and what is left under the last line for the number of the page.
const ROW := 17.0
const LARGE_ROW := 14.0
const FOOT := 32.0
const LABEL := 41.0
const POINT := 36.0
const VALUE_RIGHT := 238.0
const GRADES: Array[float] = [148.0, 178.0, 208.0, 238.0]
const GRADE_NAMES: Array[String] = ["I", "II", "III", "IV"]
const LAYER_STEP := 80.0
const FUSION_STEP := 74.0
## The scene, from the top of the paper, and how much it grows on tall screens.
const SCENE := Rect2(22, 38, 222, 144)
const SCENE_GROWTH := 58.0
## What the tall screens add between two rows.
const LOOSE := 3.0
## Numbers of a tower: those that every tower has, then those of a few.
const STATS: Array[String] = ["damage", "cooldown", "range"]
const SPECIAL_STATS: Array[String] = ["burn_dps", "slow", "jumps", "push", "drag"]

var kind: String
var id: String
## Where the last line ends.
var bottom: float

var _content: Content
var _seen: Seen
var _paper: Rect2
var _scene: EddaScene
var _loose: float


func _init(content: Content, seen: Seen, new_kind: String, new_id: String, paper: Rect2) -> void:
	_content = content
	_seen = seen
	kind = new_kind
	id = new_id
	_paper = paper


func advance(now: float) -> void:
	if _scene != null:
		_scene.advance(now)


## Dark on the paper, without outline.
static func ink(label: Label, colour: Color) -> Label:
	var is_title: bool = label.get_theme_font("font") == UiKit.SAGA
	if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
		UiKit.set_words(label, true)
	else:
		label.add_theme_font_override("font", UiKit.SAGA_PLAIN if is_title else UiKit.SKALD_PLAIN)
	label.add_theme_color_override("font_color", colour)
	return label


func build() -> void:
	_build(0.0)
	var excess: float = ceilf(bottom - _paper.end.y + FOOT)
	if UiKit.is_large and excess > 0.0:
		# The scene leaves its room to the words.
		UiKit.clear(self)
		_build(excess)


## `lower` is how much the scene loses.
func _build(lower: float) -> void:
	var top: float = _paper.position.y
	if not _seen.has(kind, id):
		Icon.create(self, _paper.position, "page_torn")
		_title(Vector2(LEFT, top + 15.0), "???", Palette.WINE)
		_line(Vector2(LEFT, top + 44.0), tr("encyclopedia.missing"))
		bottom = _write(top + 58.0, tr("encyclopedia.missing_" + kind), Palette.WOOD_DARK)
		return
	var sheet := Panel.new()
	sheet.add_theme_stylebox_override("panel", UiKit.nine_patch("page"))
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheet)
	UiKit.place(sheet, _paper)
	var tall: float = clampf((_paper.size.y - EddaIndex.LOW) / EddaIndex.GROWTH, 0.0, 1.0)
	_loose = roundf(LOOSE * tall)
	_title(Vector2(LEFT, top + 15.0), tr("%s.%s.name" % [kind, id]), Palette.WINE)
	var area := Rect2(SCENE.position + Vector2(0.0, top), SCENE.size + Vector2(0.0, roundf(SCENE_GROWTH * tall) - lower))
	_add_scene(area)
	var y: float = area.end.y + 11.0
	match kind:
		"tower":
			y = _add_layers(y, _content.towers[id]["attack"]["targets"].map(func(layer: String) -> Array: return [layer, "layer." + layer]))
		"enemy":
			var data: Dictionary = _content.enemies[id]
			var layers: Array = [[data["layer"], "encyclopedia.layer_" + data["layer"]]]
			if not data["dive"].is_empty():
				layers.append(["submerged", "encyclopedia.layer_dives"])
			y = _add_layers(y, layers)
		"bindrune":
			y = _add_ingredients(y)
	# In a match the description stands alone, here the points below say the rest.
	var short: String = "%s.%s.short" % [kind, id]
	y = _write(y, tr(short if tr(short) != short else "%s.%s.desc" % [kind, id])) + 8.0 + _loose
	match kind:
		"tower":
			y = _add_grades(y)
			y = _add_points(y, _content.towers[id]["attack"])
		"enemy":
			y = _add_enemy_numbers(y)
			y = _add_points(y, _abilities())
		"rune":
			y = _add_levels(y)
			y = _add_fusions(y)
			y = _add_points(y, {})
			if _seen.has("elite", id):
				var carrier: String = tr("encyclopedia.carried_by").format({"elite": tr("elite.%s.name" % id)})
				y = _write(y + 2.0, "%s. %s" % [carrier, tr("elite.%s.desc" % id)], Palette.WOOD_DARK)
		"bindrune":
			y = _write(y, RealTime.fusion_damage(_content))
			var numbers: String = "bindrune.%s.numbers" % id
			if tr(numbers) != numbers:
				y = _write(y, RealTime.fill(tr(numbers), _content.bindrunes[id], _content))
	bottom = y


func _add_scene(area: Rect2) -> void:
	UiKit.panel(self, area.grow(2.0), Palette.WOOD_DARK)
	var window := Control.new()
	window.clip_contents = true
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(window)
	UiKit.place(window, area)
	_scene = EddaScene.new(_content, kind, id, area.size)
	window.add_child(_scene)


## Each layer is [id, key of its name].
func _add_layers(y: float, layers: Array) -> float:
	var x: float = LEFT
	for layer: String in LayerMarks.SYMBOLS:
		for shown: Array in layers:
			if shown[0] == layer:
				LayerMarks.create(self, Vector2(x + 5.0, y + 4.0), [layer])
				_line(Vector2(x + 13.0, y), tr(shown[1]), Palette.WOOD_DARK)
				x += minf(ceilf(UiKit.text_width(tr(shown[1]))) + 19.0, LAYER_STEP) if layers.size() > 2 else LAYER_STEP
	return y + 19.0 + _loose


func _add_grades(y: float) -> float:
	_line(Vector2(LABEL, y), tr("encyclopedia.grade"), Palette.WOOD_DARK)
	for i: int in GRADES.size():
		_title(Vector2(GRADES[i], y), GRADE_NAMES[i], Palette.WINE, UiKit.RIGHT)
	y = _next_row(y)
	var tower: Dictionary = _content.towers[id]
	var grades: Array = tower["grades"]
	y = _add_row(y, "cost", "coin", grades.map(func(grade: Dictionary) -> String: return str(tower["cost"] if grade == grades[0] else grade["cost"])))
	for stat: String in STATS + SPECIAL_STATS:
		if grades[0][stat] > 0.0:
			y = _add_row(y, stat, stat if stat in STATS else "", grades.map(func(grade: Dictionary) -> String: return RealTime.text(_content, stat, grade[stat])))
	return y + 5.0


func _add_enemy_numbers(y: float) -> float:
	var data: Dictionary = _content.enemies[id]
	var parts: Dictionary = data["segments"]
	UiKit.hearts(self, Vector2(VALUE_RIGHT - 12.0 - data["vikings"] * UiKit.HEART_STEP, y + 3.0), data["vikings"])
	y = _add_row(y, "vikings", "viking", [str(data["vikings"])])
	y = _add_row(y, "gold", "coin", [str(data["gold"])])
	if parts.is_empty():
		y = _add_row(y, "hp", "", [UiKit.number(data["hp"])])
	else:
		y = _add_row(y, "hp_parts", "", [" / ".join([data["hp"], parts["body_hp"], parts["tail_hp"]].map(UiKit.number))])
	y = _add_row(y, "speed", "", [RealTime.text(_content, "speed", data["speed"])])
	_line(Vector2(LEFT, y + 1.0), tr("encyclopedia.hp_grows"), Palette.WOOD_DARK)
	return y + (LARGE_ROW + 2.0 if UiKit.is_large else ROW + 3.0) + _loose


## Values on the right, one for each grade.
func _add_row(y: float, label: String, icon: String, values: Array) -> float:
	if icon != "":
		Icon.create(self, Vector2(30, y + 3.0), icon)
	_line(Vector2(LABEL, y), tr("encyclopedia." + label))
	for i: int in values.size():
		_title(Vector2(GRADES[i] if values.size() > 1 else VALUE_RIGHT, y), values[i], Palette.INK, UiKit.RIGHT)
	return _next_row(y)


func _next_row(y: float) -> float:
	return y + (LARGE_ROW if UiKit.is_large else ROW) + _loose


## Numbers of what an enemy can do, all together.
func _abilities() -> Dictionary:
	var result: Dictionary = {}
	for ability: String in ["segments", "dive", "heal", "blast", "limbs", "flex", "howl", "charge", "gift"]:
		result.merge(_content.enemies[id][ability])
	result["awake_seconds"] = _content.rules["awake_seconds"]
	result["gnaws"] = _content.enemies[id]["gnaws"]
	return result


## `numbers` go into the blanks of the texts.
func _add_points(y: float, numbers: Dictionary) -> float:
	for tone: String in ["good", "bad"]:
		for i: int in range(1, 4):
			var key: String = "%s.%s.%s.%02d" % [kind, id, tone, i]
			if tr(key) != key:
				_title(Vector2(LEFT, y), "+" if tone == "good" else "-", Palette.PINE if tone == "good" else Palette.WINE)
				y = _write(y, RealTime.fill(tr(key), numbers, _content), Palette.INK, POINT) + 4.0 + _loose
	return y


## With one copy on a tower, then with two.
func _add_levels(y: float) -> float:
	var levels: Array = _content.runes[id]["levels"]
	for i: int in levels.size():
		# Small runes are always on something dark (art/STYLE.md).
		var plate := ColorRect.new()
		plate.color = Palette.INK
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(plate)
		UiKit.place(plate, Rect2(LEFT, y - 1.0, (i + 1) * 10.0 + 1.0, 11.0))
		for copy: int in i + 1:
			Icon.create(self, Vector2(LEFT + 5.0 + copy * 10.0, y + 4.0), "runes_small/" + id)
		_line(Vector2(LEFT + 25.0, y), RealTime.fill(tr("rune.%s.numbers" % id), levels[i], _content))
		y = _next_row(y)
	return y + 2.0


## The two runes of a fusion.
func _add_ingredients(y: float) -> float:
	Icon.create(self, Vector2(LEFT + 10.0, y + 7.0), "bindrunes/" + id)
	var x: float = LEFT + 28.0
	for rune: String in _content.bindrunes[id]["runes"]:
		Icon.create(self, Vector2(x + 7.0, y + 7.0), "runes/" + rune)
		_line(Vector2(x + 19.0, y + 4.0), tr("rune.%s.name" % rune), Palette.WOOD_DARK)
		x += LAYER_STEP
	return y + 25.0 + _loose


## Fusions of a rune already discovered: the other rune and what they become.
func _add_fusions(y: float) -> float:
	var x: float = LEFT
	for fusion: String in _content.bindrunes:
		var pair: Array = _content.bindrunes[fusion]["runes"]
		if pair.has(id) and _seen.has("bindrune", fusion):
			_title(Vector2(x, y + 7.0), "+", Palette.WOOD_DARK)
			Icon.create(self, Vector2(x + 16.0, y + 10.0), "runes/" + pair[1 - pair.find(id)])
			_title(Vector2(x + 27.0, y + 7.0), "=", Palette.WOOD_DARK)
			Icon.create(self, Vector2(x + 46.0, y + 10.0), "bindrunes/" + fusion)
			x += FUSION_STEP
	return y + 27.0 + _loose if x > LEFT else y


func _title(at: Vector2, text: String, colour: Color, align: HorizontalAlignment = UiKit.LEFT) -> void:
	ink(UiKit.title(self, at, text, align), colour)


func _line(at: Vector2, text: String, colour: Color = Palette.INK) -> void:
	ink(UiKit.line(self, at, text), colour)


## Returns where the next line goes.
func _write(y: float, text: String, colour: Color = Palette.INK, left: float = LEFT) -> float:
	var width: float = LEFT + WIDTH - left
	var height: float = UiKit.line_count(text, width) * UiKit.row()
	ink(UiKit.paragraph(self, Rect2(left, y, width, height), text), colour)
	return y + height
