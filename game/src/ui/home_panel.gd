class_name HomePanel
extends Control
## Bottom panel: rafts, undo, next wave and towers. Rafts and towers are dragged
## from here to the field.

const FEET := 69.0
const PRICE_Y := 75.0
const RAFT_WIDTH := 46.0
const WAVE := Rect2(172, 0, 95, UiKit.TOUCH)

var _battle: Battle
var _rafts: Array[Button] = []
var _undo: Button
var _wave: Button
var _wave_icon: Icon
var _bonus: Control
var _bonus_text: Label
var _bonus_coin: Icon
var _towers: Array[TowerColumn] = []
var _prices: Array[Control] = []
## Towers being unlocked -> real time of the start.
var _parties: Dictionary[String, float] = {}
## What each price row shows, to rebuild it only when it changes.
var _shown: Array = []
## Opens the runes still to choose or to inscribe.
var _hand: Button
var _hand_icon: Icon


func setup(battle: Battle) -> void:
	_battle = battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s: SimState = battle.simulation.state
	var types: Array = s.content.towers.keys()
	for i: int in types.size():
		var column: TowerColumn = TowerColumn.create(self, types[i], i, types.size(), 0.0)
		column.button_down.connect(battle.hold_tower.bind(types[i]))
		column.add_figure(FEET)
		if not s.unlocked.has(types[i]):
			column.lock()
		var row := Control.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(row)
		_towers.append(column)
		_prices.append(row)
		_shown.append(null)
	for i: int in s.rafts.size():
		var raft: Button = UiKit.button(self, Rect2(i * RAFT_WIDTH, 0, RAFT_WIDTH, UiKit.TOUCH), Callable())
		raft.button_down.connect(battle.hold_raft.bind(i))
		Icon.create(raft, Vector2(15, 16), "")
		UiKit.title(raft, Vector2(31, 13))
		_rafts.append(raft)
	_undo = UiKit.button(self, Rect2(138, 0, UiKit.TOUCH, UiKit.TOUCH), battle.undo)
	Icon.create(_undo, Vector2(15, 16), "undo")
	_wave = UiKit.button(self, WAVE, battle.call_wave, "GoldButton")
	UiKit.lower_top(_wave, 2.0)
	_wave_icon = Icon.create(_wave, Vector2(25, 16), "play")
	_bonus = Control.new()
	_bonus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave.add_child(_bonus)
	_bonus_text = UiKit.title(_bonus, Vector2(38, 13))
	_bonus_coin = UiKit.coin_on_gold(_bonus, Vector2(66, 17))
	_hand = UiKit.button(self, Rect2(WAVE.position, Vector2.ONE * UiKit.TOUCH), battle.open_runes, "SoftButton")
	UiKit.lower_top(_hand, 2.0)
	_hand_icon = Icon.create(_hand, Vector2(15, 16), "")


func refresh() -> void:
	var simulation: Simulation = _battle.simulation
	var s: SimState = simulation.state
	_undo.visible = simulation.check({"type": "undo"}) == ""
	for i: int in _rafts.size():
		var cost: int = simulation.raft_cost(i)
		_rafts[i].get_child(0).symbol = "raft_" + s.rafts[i]
		_rafts[i].get_child(1).text = str(cost)
		_rafts[i].get_child(0).rotation_degrees = 90.0 * _battle.raft_turns.get(i, 0)
		UiKit.dim(_rafts[i], s.has_enemies() or s.gold < cost)
		_rafts[i].get_child(0).visible = not _battle.dragged.is_from_card("", i)
	for i: int in _towers.size():
		var type: String = _towers[i].type
		var cost: int = simulation.build_cost(type)
		if _is_locked(i):
			continue
		var count: int = simulation.tower_count(type)
		var limit: int = simulation.tower_limit(type)
		var owned: String = "%d/%d" % [count, limit] if count > 0 else ""
		var shown: Array = [cost, s.inscriptions[type].duplicate(), owned]
		if _shown[i] != shown:
			_shown[i] = shown
			_towers[i].show_price(_prices[i], PRICE_Y, cost, s.inscriptions[type], owned)
		UiKit.dim(_towers[i], count >= limit or s.gold < cost)
		_towers[i].show_figure(not _battle.dragged.is_from_card(type, -1))
	_refresh_wave(s)


## Where the card of a piece is, for the piece that goes back to it.
func place_of(piece: Placement) -> Vector2:
	if piece.is_raft():
		return _rafts[piece.raft].get_child(0).global_position
	for column: TowerColumn in _towers:
		if column.type == piece.tower_type:
			return column.feet() - ActorsView.TOWER_DROP
	return position


## A guardian has left its tower: it stays locked until `celebrate`.
func await_party(type: String) -> void:
	_parties[type] = INF


func celebrate(type: String) -> void:
	_parties[type] = _battle.real_clock


## Also true while the lock is opening.
func _is_locked(index: int) -> bool:
	var type: String = _towers[index].type
	if _parties.get(type, 0.0) == INF:
		return true
	if _parties.has(type):
		if _towers[index].celebrate(_battle.real_clock - _parties[type]):
			return true
		_parties.erase(type)
	elif not _battle.simulation.state.unlocked.has(type):
		var wave: int = _battle.simulation.guardian_of(type)["wave"]
		if _shown[index] != [wave]:
			_shown[index] = [wave]
			_towers[index].show_wave(_prices[index], PRICE_Y, wave)
		return true
	return false


## The gold button gives way to the runes that wait.
func _refresh_wave(s: SimState) -> void:
	var waiting: Array = s.offers[0] if not s.offers.is_empty() else s.runes
	_hand.visible = not waiting.is_empty()
	if _hand.visible:
		_hand_icon.symbol = "runes/" + waiting[0]
	var left: float = WAVE.position.x + (UiKit.TOUCH + 2.0 if _hand.visible else 0.0)
	UiKit.place(_wave, Rect2(left, WAVE.position.y, WAVE.end.x - left, WAVE.size.y))
	_wave.disabled = _battle.simulation.check({"type": "start_wave"}) != ""
	var bonus: int = _battle.simulation.early_bonus()
	_bonus.visible = bonus > 0 and not _hand.visible
	_bonus_text.text = "+%d" % bonus
	_wave_icon.position.x = 25.0 if _bonus.visible else floorf(_wave.size.x / 2.0)
	UiKit.dim(_wave_icon, _wave.disabled)
	UiKit.on_gold([_wave_icon, _bonus_text, _bonus_coin], not _wave.disabled)
