class_name RuneWindow
extends Modal
## Choice of a rune, then of the tower type that receives it.

const ROW := Vector2(200.0, 38.0)
const OFFER := Vector2(200.0, 62.0)

## Rune being inscribed, empty while choosing.
var rune: String = ""
var _type: String = ""


## Opens on whatever is waiting: an offer first, then the runes in hand.
func open_next() -> void:
	var s: SimState = _battle.simulation.state
	_type = ""
	rune = ""
	if not s.offers.is_empty():
		_show_offer(s.offers[0])
	elif not s.runes.is_empty():
		rune = s.runes[0]
		_show_towers()
	else:
		hide()


## Named fusions that `rune_list` makes: known names, or "???".
func fusion_names(rune_list: Array) -> PackedStringArray:
	var s: SimState = _battle.simulation.state
	var names: PackedStringArray = []
	for id: String in ShotProfile.bindrunes_of(s.content, Array(rune_list, TYPE_STRING, "", null)):
		names.append(tr("bindrune.%s.name" % (id if s.known_bindrunes.has(id) else "unknown")))
	return names


func _show_offer(offer: Array) -> void:
	open(20.0 + offer.size() * (OFFER.y + 4.0))
	UiKit.label(body, Rect2(4, 3, 200, 12), tr("ui.choose_rune"), HORIZONTAL_ALIGNMENT_CENTER)
	for i: int in offer.size():
		var id: String = offer[i]
		var card: Button = UiKit.button(body, Rect2(Vector2(4, 18 + i * (OFFER.y + 4.0)), OFFER), guarded(_choose.bind(i)), "", "", "CardButton")
		Icon.create(card, Rect2(5, 4, 13, 13), "runes/" + id)
		UiKit.label(card, Rect2(23, 4, 170, 13), tr("rune.%s.name" % id))
		UiKit.paragraph(card, Rect2(5, 20, 190, 24), tr("rune.%s.desc" % id))
		var hint: Label = UiKit.label(card, Rect2(5, 47, 190, 12), _hint(id), HORIZONTAL_ALIGNMENT_LEFT, UiKit.SMALL)
		hint.add_theme_color_override("font_color", Palette.GOLD)


## "+ Kenaz = ???" for each rune already owned that fuses with this one.
func _hint(id: String) -> String:
	var s: SimState = _battle.simulation.state
	var owned: Array = s.runes.duplicate()
	for type: String in s.inscriptions:
		owned.append_array(s.inscriptions[type])
	var parts: PackedStringArray = []
	if owned.has(id):
		parts.append(tr("ui.second_copy"))
	var seen: Array = []
	for other: String in owned:
		if other == id or seen.has(other):
			continue
		seen.append(other)
		for fusion: String in fusion_names([id, other]):
			parts.append("+ %s = %s" % [tr("rune.%s.name" % other), fusion])
	return "   ".join(parts)


func _choose(choice: int) -> void:
	if _battle.play({"type": "choose_rune", "choice": choice}):
		rune = _battle.simulation.state.runes[-1]
		_show_towers()


func _show_towers() -> void:
	var s: SimState = _battle.simulation.state
	open(56.0 + s.inscriptions.size() * (ROW.y + 2.0))
	_show_title("ui.inscribe")
	var y: float = 21.0
	for type: String in s.inscriptions:
		var held: Array = s.inscriptions[type]
		var row: Button = UiKit.button(body, Rect2(Vector2(4, y), ROW), guarded(_pick_tower.bind(type)), "", "", "CardButton")
		Icon.create(row, Rect2(2, 1, 40, 36), "towers/" + type, "idle_1")
		UiKit.label(row, Rect2(46, 3, 90, 12), tr("tower.%s.name" % type))
		_show_slots(row, Vector2(46, 20), held)
		var error: String = _refusal(type)
		var note: String = tr("error." + error) if error != "" else ", ".join(_new_fusions(held))
		if s.content.towers[type]["attack"].is_empty() and error == "":
			note = tr("ui.menhir_note")
		var label: Label = UiKit.paragraph(row, Rect2(100, 15, 97, 22), note)
		label.add_theme_color_override("font_color", Palette.RED_LIGHT if error != "" else Palette.GOLD)
		row.disabled = error != ""
		y += ROW.y + 2.0
	UiKit.button(body, Rect2(64, y + 3, 80, UiKit.TOUCH), guarded(hide), tr("ui.later"))


func _show_title(key: String) -> void:
	Icon.create(body, Rect2(5, 4, 13, 13), "runes/" + rune)
	UiKit.label(body, Rect2(23, 4, 180, 13), tr(key).format({"rune": tr("rune.%s.name" % rune)}))


func _show_slots(parent: Control, pos: Vector2, held: Array) -> void:
	for i: int in _battle.simulation.state.content.rules["rune_slots"]:
		UiKit.slot(parent, pos + Vector2(i * 15.0, 0.0)).symbol = "runes/" + held[i] if i < held.size() else ""


## Fusions that appear only with the new rune.
func _new_fusions(held: Array) -> PackedStringArray:
	var s: SimState = _battle.simulation.state
	var names: PackedStringArray = []
	for other: String in held:
		for fusion: String in fusion_names([other, rune]):
			if not names.has(fusion) or fusion == tr("bindrune.unknown.name"):
				names.append(fusion)
	return names if held.size() < s.content.rules["rune_slots"] else PackedStringArray([tr("ui.replace_note")])


## Why the type cannot take the rune in any slot; empty when it can.
func _refusal(type: String) -> String:
	var held: Array = _battle.simulation.state.inscriptions[type]
	var error: String = ""
	for slot: int in _battle.simulation.state.content.rules["rune_slots"]:
		error = _battle.simulation.check(_command(type, slot))
		if error == "" or slot >= held.size():
			return error
	return error


func _command(type: String, slot: int) -> Dictionary:
	return {"type": "inscribe", "rune": rune, "tower": type, "slot": slot}


func _pick_tower(type: String) -> void:
	var held: Array = _battle.simulation.state.inscriptions[type]
	if held.size() < _battle.simulation.state.content.rules["rune_slots"]:
		_inscribe(type, held.size())
	else:
		_type = type
		_show_replacements(held)


func _show_replacements(held: Array) -> void:
	open(56.0 + held.size() * (UiKit.TOUCH + 2.0))
	_show_title("ui.replace")
	var y: float = 21.0
	for slot: int in held.size():
		var row: Button = UiKit.button(body, Rect2(4, y, ROW.x, UiKit.TOUCH), guarded(_inscribe.bind(_type, slot)), "", "", "CardButton")
		Icon.create(row, Rect2(8, 7, 13, 13), "runes/" + held[slot])
		UiKit.label(row, Rect2(28, 7, 160, 13), tr("rune.%s.name" % held[slot]))
		row.disabled = _battle.simulation.check(_command(_type, slot)) != ""
		y += UiKit.TOUCH + 2.0
	UiKit.button(body, Rect2(64, y + 3, 80, UiKit.TOUCH), guarded(_show_towers), tr("ui.back"))


func _inscribe(type: String, slot: int) -> void:
	if _battle.play(_command(type, slot)):
		open_next()
