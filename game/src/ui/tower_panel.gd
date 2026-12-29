class_name TowerPanel
extends Control
## Bottom panel for a tower already built: numbers, upgrade and sale.

var _battle: Battle
var _title: Label
var _values: Label
var _text: Label
var _upgrade: Button
var _sell: Button


func setup(battle: Battle) -> void:
	_battle = battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = UiKit.label(self, Rect2(4, 0, 208, 11))
	_values = UiKit.paragraph(self, Rect2(4, 13, 100, 36))
	_text = UiKit.paragraph(self, Rect2(106, 13, 106, 36))
	UiKit.button(self, Rect2(4, 50, 40, UiKit.TOUCH), battle.cancel, "", "close")
	_sell = UiKit.button(self, Rect2(48, 50, 66, UiKit.TOUCH), battle.sell_selected)
	_upgrade = UiKit.button(self, Rect2(118, 50, 94, UiKit.TOUCH), battle.upgrade_selected, "", "", "GoldButton")


func refresh() -> void:
	var tower: Tower = _battle.selected
	if tower == null:
		return
	var simulation: Simulation = _battle.simulation
	_title.text = "%s  %s" % [tr("tower.%s.name" % tower.type), "I".repeat(tower.grade)]
	_values.text = _numbers(tower)
	_text.text = _runes(tower)
	_sell.text = "%s\n+%d" % [tr("ui.sell"), simulation.sell_value(tower)]
	var cost: int = simulation.upgrade_cost(tower)
	_upgrade.text = tr("ui.max_grade") if cost < 0 else "%s\n%d" % [tr("ui.upgrade"), cost]
	_upgrade.disabled = simulation.check({"type": "upgrade", "cell": tower.cell}) != ""


## One value per line, with the one of the next grade.
func _numbers(tower: Tower) -> String:
	var grades: Array = _battle.simulation.state.content.towers[tower.type]["grades"]
	var now: Dictionary = grades[tower.grade - 1]
	var next: Dictionary = grades[mini(tower.grade, grades.size() - 1)]
	if tower.profile == null:
		return tr("ui.runes_sent") + _change(now, next, "runes_transmitted")
	return "\n".join([
		tr("ui.damage") + _change(now, next, "damage"),
		tr("ui.range") + _change(now, next, "range"),
		tr("ui.cooldown") + _change(now, next, "cooldown") + " s",
	])


func _runes(tower: Tower) -> String:
	if tower.profile == null:
		return tr("ui.menhir_note")
	var names: PackedStringArray = []
	for bindrune: String in tower.profile.bindrunes:
		names.append(tr("bindrune.%s.name" % bindrune))
	for rune: String in tower.profile.runes:
		names.append(tr("rune.%s.name" % rune) + (" x%d" % tower.profile.runes[rune] if tower.profile.runes[rune] > 1 else ""))
	if not tower.ignored_runes.is_empty():
		names.append(tr("ui.ignored_rune").format({"rune": tr("rune.%s.name" % tower.ignored_runes[0])}))
	return ", ".join(names)


static func _change(now: Dictionary, next: Dictionary, field: String) -> String:
	if now[field] == next[field]:
		return "  " + _short(now[field])
	return "  %s → %s" % [_short(now[field]), _short(next[field])]


static func _short(value: float) -> String:
	return String.num(value, 2).trim_suffix(".0")
