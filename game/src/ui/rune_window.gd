class_name RuneWindow
extends Modal
## Choice of a rune and of the towers that receive it, on one sheet: touch a rune,
## then a tower. With no free slot the sheet asks which rune to replace.

const OPTION := Vector2(68, 50)
## Distance between two options, and between three.
const OPTION_STEPS: Array[float] = [70.0, 90.0]
const MIDDLE := BattleLayout.WIDTH / 2.0
const TEXT_WIDTH := 250.0
const TEXT_Y := 76.0
const LINE := 12.0
const FUSION_ROW := 22.0
const FUSION_GAP := 10.0
const FEET := 53.0
const SLOTS_Y := 63.0

## Rune being inscribed, empty while choosing.
var rune: String = ""

var _options: Array = []
## True while `_options` is an offer, false when the runes are already in hand.
var _is_offer := false
## Tower type whose rune is being replaced.
var _full_type: String = ""
## Why the last tower touched cannot take the rune.
var _problem: String = ""


## Opens on whatever is waiting: an offer first, then the runes in hand.
func open_next() -> void:
	var s: SimState = _battle.simulation.state
	_is_offer = not s.offers.is_empty()
	_options = []
	for id: String in s.offers[0] if _is_offer else s.runes:
		if not _options.has(id):
			_options.append(id)
	_full_type = ""
	_problem = ""
	rune = _options[0] if _options.size() == 1 else ""
	if _options.is_empty():
		hide()
	else:
		_show()


## Named fusions that `rune_list` makes, "" for the ones still to discover.
func fusions(rune_list: Array) -> Array[String]:
	var s: SimState = _battle.simulation.state
	var found: Array[String] = []
	for id: String in ShotProfile.bindrunes_of(s.content, Array(rune_list, TYPE_STRING, "", null)):
		found.append(id if s.known_bindrunes.has(id) else "")
	return found


func _show() -> void:
	var replacing: bool = _full_type != ""
	var shown: Array = _battle.simulation.state.inscriptions[_full_type] if replacing else _options
	# As tall as the longest option, so that it does not move under the finger.
	var lines: int = 1
	var rows: int = 0
	for id: String in _options:
		lines = maxi(lines, UiKit.line_count(tr("rune.%s.desc" % id), TEXT_WIDTH))
		rows = maxi(rows, _fusion_rows(id).size())
	var hint_lines: int = maxi(UiKit.line_count(tr("ui.touch_tower"), TEXT_WIDTH), UiKit.line_count(tr("error.rune_at_max"), TEXT_WIDTH))
	var rise: float = TEXT_Y + (lines + hint_lines) * LINE + rows * FUSION_ROW + 2.0
	open(rise)
	var key: String = "ui.replace" if replacing else ("ui.choose_rune" if _is_offer else "ui.inscribe")
	UiKit.title(page, Vector2(MIDDLE, 8), tr(key), UiKit.CENTER)
	Icon.create(UiKit.button(page, Rect2(BattleLayout.WIDTH - UiKit.TOUCH, 0, UiKit.TOUCH, UiKit.TOUCH), guarded(_close)), Vector2(18, 12), "close")
	if _is_offer and not replacing and _battle.simulation.check({"type": "reroll"}) == "":
		Icon.create(UiKit.button(page, Rect2(0, 0, UiKit.TOUCH, UiKit.TOUCH), guarded(_reroll)), Vector2(16, 14), "retry")
	for i: int in shown.size():
		_add_option(shown, i, replacing)
	var text: String = tr("ui.touch_rune")
	if replacing:
		text = tr("ui.replace_note")
	elif rune != "":
		text = tr("rune.%s.desc" % rune)
	UiKit.paragraph(page, Rect2(MIDDLE - TEXT_WIDTH / 2.0, TEXT_Y, TEXT_WIDTH, lines * LINE), text, UiKit.CENTER)
	if rune != "" and not replacing:
		_show_fusions(TEXT_Y + lines * LINE + 11.0)
		var hint := Rect2(MIDDLE - TEXT_WIDTH / 2.0, rise - hint_lines * LINE, TEXT_WIDTH, hint_lines * LINE)
		var note: Label = UiKit.paragraph(page, hint, tr("ui.touch_tower") if _problem == "" else tr("error." + _problem), UiKit.CENTER)
		note.modulate = Palette.STONE_LIGHT if _problem == "" else Color.WHITE
	_show_towers(rise)


func _add_option(shown: Array, index: int, replacing: bool) -> void:
	var id: String = shown[index]
	var middle: float = MIDDLE + OPTION_STEPS[int(shown.size() > 2)] * (index - (shown.size() - 1) / 2.0)
	var chosen: bool = id == rune and not replacing
	var action: Callable = _inscribe.bind(_full_type, index) if replacing else _choose.bind(id)
	var button: Button = UiKit.button(page, Rect2(Vector2(middle - OPTION.x / 2.0, 20), OPTION), guarded(action), "SoftButton" if chosen else "")
	Icon.create(button, Vector2(34, 20), "runes_large/" + id)
	UiKit.line(button, Vector2(34, 39), tr("rune.%s.name" % id), UiKit.CENTER).modulate = Color.WHITE if chosen else Palette.STONE_LIGHT
	if replacing:
		# The rune may still be on offer: what is checked here is only the exchange.
		button.disabled = id == rune
		UiKit.dim(button, button.disabled)


func _choose(id: String) -> void:
	rune = id
	_problem = ""
	_battle.sounds.play("ui_tap")
	_show()


## Runes on the towers or in hand that change with this one, packed in rows of
## {other, name, icon, width}.
func _fusion_rows(id: String) -> Array[Array]:
	var s: SimState = _battle.simulation.state
	var owned: Array = s.runes.duplicate()
	if not _is_offer:
		owned.erase(id)
	for type: String in s.inscriptions:
		owned.append_array(s.inscriptions[type])
	var rows: Array[Array] = []
	var left: float = 0.0
	for other: String in s.content.runes:
		if not owned.has(other):
			continue
		var entries: Array[Dictionary] = []
		if other == id:
			entries.append({"name": tr("ui.second_copy"), "icon": ""})
		for fusion: String in fusions([id, other]):
			entries.append({"name": tr("bindrune.%s.name" % (fusion if fusion != "" else "unknown")), "icon": fusion})
		for entry: Dictionary in entries:
			entry["other"] = other
			entry["width"] = (70.0 if entry["icon"] != "" else 44.0) + UiKit.text_width(entry["name"])
			if rows.is_empty() or entry["width"] > left:
				rows.append([])
				left = BattleLayout.WIDTH - 8.0
			rows[-1].append(entry)
			left -= entry["width"] + FUSION_GAP
	return rows


func _show_fusions(y: float) -> void:
	for row: Array in _fusion_rows(rune):
		var width: float = -FUSION_GAP
		for entry: Dictionary in row:
			width += entry["width"] + FUSION_GAP
		var x: float = floorf((BattleLayout.WIDTH - width) / 2.0)
		for entry: Dictionary in row:
			Icon.create(page, Vector2(x + 6, y), "runes/" + rune)
			UiKit.title(page, Vector2(x + 19, y - 3), "+", UiKit.CENTER)
			Icon.create(page, Vector2(x + 32, y), "runes/" + entry["other"])
			if entry["icon"] != "":
				Icon.create(page, Vector2(x + 56, y), "bindrunes/" + entry["icon"])
			UiKit.line(page, Vector2(x + (70 if entry["icon"] != "" else 44), y - 3), entry["name"])
			x += entry["width"] + FUSION_GAP
		y += FUSION_ROW


func _show_towers(top: float) -> void:
	var types: Array = _battle.simulation.state.inscriptions.keys()
	for i: int in types.size():
		var column: TowerColumn = TowerColumn.create(page, types[i], i, types.size(), top)
		column.pressed.connect(guarded(_pick_tower.bind(types[i])))
		var refused: bool = rune != "" and _refusal(types[i]) != ""
		column.disabled = rune == ""
		UiKit.dim(column, refused or (_full_type != "" and _full_type != types[i]))
		column.add_figure(FEET)
		# A rune can also wait for a tower still to conquer.
		if not _battle.simulation.state.unlocked.has(types[i]):
			column.lock()
		_show_slots(column, _battle.simulation.state.inscriptions[types[i]], rune != "" and not refused)


## Gold marks where the rune goes: the first free slot, or all of them when one has
## to be replaced.
func _show_slots(column: TowerColumn, held: Array, is_open: bool) -> void:
	var count: int = _battle.simulation.state.content.rules["rune_slots"]
	var first: float = column.middle() - 12.0
	if is_open and held.size() == count:
		UiKit.panel(column, Rect2(first - 8, SLOTS_Y - 8, count * 13 + 4, 17), Palette.GOLD)
	for i: int in count:
		var at := Vector2(first + i * 13, SLOTS_Y)
		if i < held.size():
			Icon.create(column, at, "runes/" + held[i])
		elif i == held.size() and is_open:
			UiKit.panel(column, Rect2(at - Vector2(6, 6), Vector2(13, 13)), Palette.GOLD)
			UiKit.on_gold([UiKit.title(column, at + Vector2(1, -3), "+", UiKit.CENTER)])
		else:
			Icon.create(column, at, "slot")


## Why the type cannot take the rune in any slot; empty when it can.
func _refusal(type: String) -> String:
	var s: SimState = _battle.simulation.state
	var held: Array = s.inscriptions[type]
	if held.count(rune) >= s.content.runes[rune]["levels"].size():
		return "rune_at_max"
	return ""


func _command(type: String, slot: int) -> Dictionary:
	return {"type": "inscribe", "rune": rune, "tower": type, "slot": slot}


func _pick_tower(type: String) -> void:
	var s: SimState = _battle.simulation.state
	_problem = _refusal(type)
	if _problem == "" and s.inscriptions[type].size() < s.content.rules["rune_slots"]:
		_inscribe(type, s.inscriptions[type].size())
		return
	_battle.sounds.play("ui_tap" if _problem == "" else "ui_error")
	_full_type = type if _problem == "" else ""
	_show()


## An offered rune is taken only when its place has been chosen.
func _take() -> bool:
	if not _is_offer:
		return true
	if not _battle.play({"type": "choose_rune", "choice": _battle.simulation.state.offers[0].find(rune)}):
		return false
	_is_offer = false
	_options = [rune]
	return true


func _inscribe(type: String, slot: int) -> void:
	if _take() and _battle.play(_command(type, slot)):
		open_next()


func _reroll() -> void:
	if _battle.play({"type": "reroll"}):
		open_next()


## Closing keeps everything: the runes wait in the bottom panel.
func _close() -> void:
	_battle.sounds.play("ui_close")
	if _full_type != "":
		_full_type = ""
		_show()
	else:
		hide()
