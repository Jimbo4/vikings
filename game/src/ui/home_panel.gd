class_name HomePanel
extends Control
## Default bottom panel: rafts, next wave and tower cards.

const CARD := Vector2(41.0, 48.0)

var _battle: Battle
var _rafts: Array[Button] = []
var _raft_costs: Array[Label] = []
var _wave: Button
var _cards: Dictionary[String, Button] = {}
var _costs: Dictionary[String, Label] = {}
var _slots: Dictionary[String, Array] = {}
## Opens the runes chosen and not inscribed yet.
var _hand: Button


func setup(battle: Battle) -> void:
	_battle = battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s: SimState = battle.simulation.state
	for i: int in s.rafts.size():
		var button: Button = UiKit.button(self, Rect2(3 + i * (UiKit.TOUCH + 1), 1, UiKit.TOUCH, UiKit.TOUCH), Callable(), "", "raft", "CardButton")
		button.button_down.connect(battle.begin_raft.bind(i))
		UiKit.place(button.get_child(0), Rect2(0, 0, UiKit.TOUCH, 17))
		_raft_costs.append(UiKit.label(button, Rect2(0, 16, UiKit.TOUCH, 10), "", HORIZONTAL_ALIGNMENT_CENTER, UiKit.SMALL))
		_rafts.append(button)
	var wave_x: float = 5 + s.rafts.size() * (UiKit.TOUCH + 1)
	_wave = UiKit.button(self, Rect2(wave_x, 1, 213 - wave_x, UiKit.TOUCH), battle.call_wave, "", "", "GoldButton")
	var x: float = 3.0
	for type: String in s.content.towers:
		_add_card(type, Rect2(Vector2(x, 30), CARD))
		x += CARD.x + 1.0
	_hand = UiKit.button(self, Rect2(213 - UiKit.TOUCH, 1, UiKit.TOUCH, UiKit.TOUCH), battle.open_runes, "", "", "GoldButton")
	Icon.create(_hand, Rect2(7, 7, 13, 13), "")


func refresh() -> void:
	var simulation: Simulation = _battle.simulation
	var s: SimState = simulation.state
	for i: int in _rafts.size():
		var icon: Icon = _rafts[i].get_child(0)
		icon.cells = SimCommands.raft_cells(s, i, Vector2i.ZERO, 0)
		_rafts[i].disabled = s.has_enemies()
		icon.tint = Color(0.6, 0.6, 0.7) if s.has_enemies() else Color.WHITE
		_raft_costs[i].text = str(simulation.raft_cost(i))
		_raft_costs[i].modulate = Color.WHITE if s.gold >= simulation.raft_cost(i) else Palette.RED_LIGHT
	_hand.visible = not s.runes.is_empty()
	_wave.size.x = (_hand.position.x - 1.0 if _hand.visible else 213.0) - _wave.position.x
	if _hand.visible:
		_hand.get_child(0).symbol = "runes/" + s.runes[0]
	_wave.disabled = simulation.check({"type": "start_wave"}) != ""
	_wave.text = _wave_text()
	for type: String in _cards:
		var cost: int = simulation.build_cost(type)
		_costs[type].text = str(cost)
		_costs[type].modulate = Color.WHITE if s.gold >= cost else Palette.RED_LIGHT
		for i: int in _slots[type].size():
			var runes: Array = s.inscriptions[type]
			_slots[type][i].symbol = "runes/" + runes[i] if i < runes.size() else ""


func _wave_text() -> String:
	var s: SimState = _battle.simulation.state
	var total: int = s.level["waves"].size()
	var next: int = mini(s.waves_started + 1, total)
	if s.phase == SimState.PHASE_READY:
		return tr("ui.start_wave").format({"wave": next, "total": total})
	if _wave.disabled:
		return tr("ui.wave").format({"wave": s.waves_started, "total": total})
	var text: String = tr("ui.call_wave").format({"wave": next, "gold": _battle.simulation.early_bonus()})
	if s.phase == SimState.PHASE_INTERMISSION:
		text += "\n" + tr("ui.wave_timer").format({"seconds": ceili(float(s.intermission_ticks) / SimState.TICK_RATE)})
	return text


func _add_card(type: String, rect: Rect2) -> void:
	var card: Button = UiKit.button(self, rect, Callable(), "", "", "CardButton")
	card.button_down.connect(_battle.begin_tower.bind(type))
	var sheet: String = "towers/" + type
	Icon.create(card, Rect2(1, 1, rect.size.x - 2, 23), sheet, "idle_1")
	Icon.create(card, Rect2(5, 24, 9, 10), "coin")
	_costs[type] = UiKit.label(card, Rect2(15, 23, 24, 12))
	var slots: Array[Icon] = []
	for i: int in _battle.simulation.state.content.rules["rune_slots"]:
		slots.append(UiKit.slot(card, Vector2(1 + i * 13, CARD.y - 14)))
	_cards[type] = card
	_slots[type] = slots
