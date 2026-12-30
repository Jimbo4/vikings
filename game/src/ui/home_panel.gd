class_name HomePanel
extends Control
## Bottom panel, below the first row (see Hud): rafts, bag of the runes, next wave and towers. Rafts, runes and
## towers are dragged from here to the field.

## Rows from the top of the panel, before the gaps of tall screens: see BattleLayout.
const SHOP_TOP := 20.0
const TOWERS := Rect2(0, 53, BattleLayout.WIDTH, BattleLayout.PANEL_HEIGHT - 53.0)
## Width of a raft card, narrower with a fourth raft.
const RAFT_WIDTHS: Dictionary = {3: 36.0, 4: 32.0}
const WAVE := Rect2(211, 0, 56, UiKit.TOUCH)

var _battle: Battle
## Rafts, bag and next wave.
var _shop := Control.new()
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
var _bag := RuneBag.new()


func setup(battle: Battle) -> void:
	_battle = battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s: SimState = battle.simulation.state
	var types: Array[String] = s.hand
	for i: int in types.size():
		var column: TowerColumn = TowerColumn.create(self, types[i], i, types.size(), TOWERS)
		column.button_down.connect(battle.hold_tower.bind(types[i]))
		if not s.unlocked.has(types[i]):
			column.lock()
		var row := Control.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(row)
		_towers.append(column)
		_prices.append(row)
		_shown.append(null)
	_shop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shop)
	var raft_width: float = RAFT_WIDTHS.get(s.rafts.size(), 32.0)
	for i: int in s.rafts.size():
		var raft: Button = UiKit.button(_shop, Rect2(i * raft_width, 0, raft_width, UiKit.TOUCH), Callable())
		raft.button_down.connect(battle.hold_raft.bind(i))
		Icon.create(raft, Vector2(14, 16), "")
		UiKit.title(raft, Vector2(raft_width - 9.0, 13))
		_rafts.append(raft)
	var bag_left: float = s.rafts.size() * raft_width + 2.0
	_bag.position.x = bag_left
	_shop.add_child(_bag)
	_bag.setup(battle, WAVE.position.x - 2.0 - bag_left)
	# In the corner of the cliffs: see `arrange`.
	_undo = UiKit.button(self, Rect2(1, 0, UiKit.TOUCH, UiKit.TOUCH), battle.undo, "PlaneButton")
	Icon.create(_undo, Vector2(15, 16), "undo")
	_wave = UiKit.button(_shop, WAVE, battle.call_wave, "GoldButton")
	UiKit.lower_top(_wave, 2.0, 3.0)
	_wave_icon = Icon.create(_wave, Vector2(13, 16), "play")
	_bonus = Control.new()
	_bonus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave.add_child(_bonus)
	_bonus_text = UiKit.title(_bonus, Vector2(23, 13))
	_bonus_coin = UiKit.coin_on_gold(_bonus, Vector2(45, 17))


func arrange(layout: BattleLayout) -> void:
	position = layout.panel.position
	_shop.position.y = SHOP_TOP + layout.gap
	for column: TowerColumn in _towers:
		column.position.y = TOWERS.position.y + 2.0 * layout.gap
	_undo.position.y = -layout.shore.size.y - UiKit.TOUCH - 1.0


func refresh() -> void:
	var simulation: Simulation = _battle.simulation
	var s: SimState = simulation.state
	_undo.visible = simulation.check({"type": "undo"}) == ""
	_bag.refresh()
	for i: int in _rafts.size():
		var cost: int = simulation.raft_cost(i)
		_rafts[i].get_child(0).symbol = "raft_" + s.rafts[i]
		_rafts[i].get_child(1).text = str(cost)
		_rafts[i].get_child(0).rotation_degrees = 90.0 * _battle.raft_turns.get(i, 0)
		UiKit.dim(_rafts[i], s.has_enemies() or s.towers.is_empty() or s.gold < cost)
		_rafts[i].get_child(0).visible = not _battle.dragged.is_from_card("", i)
	for i: int in _towers.size():
		var type: String = _towers[i].type
		var cost: int = simulation.build_cost(type)
		if _is_locked(i):
			continue
		var shown: Array = [cost]
		if _shown[i] != shown:
			_shown[i] = shown
			_towers[i].show_price(_prices[i], cost, s.content.towers[type]["attack"]["targets"])
		UiKit.dim(_towers[i], s.gold < cost)
		_towers[i].show_figure(not _battle.dragged.is_from_card(type, -1))
	_refresh_wave()


## Where the card of a piece is, for the piece that goes back to it.
func place_of(piece: Placement) -> Vector2:
	if piece.is_rune():
		return _bag.place_of(piece.rune)
	if piece.is_raft():
		return _rafts[piece.raft].get_child(0).global_position
	for column: TowerColumn in _towers:
		if column.type == piece.tower_type:
			return column.feet() - ActorsView.TOWER_DROP
	return position


## Where the runes that fall fly to.
func bag_place() -> Vector2:
	return _bag.place_of("")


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
		var wave: int = _battle.simulation.guardian_of(type)["wave"] + 1
		if _shown[index] != [wave]:
			_shown[index] = [wave]
			_towers[index].show_wave(_prices[index], wave)
		return true
	return false


func _refresh_wave() -> void:
	_wave.disabled = _battle.simulation.check({"type": "start_wave"}) != ""
	var bonus: int = _battle.simulation.early_bonus()
	_bonus.visible = bonus > 0
	_bonus_text.text = "+%d" % bonus
	_wave_icon.position.x = 13.0 if _bonus.visible else floorf(WAVE.size.x / 2.0)
	UiKit.dim(_wave_icon, _wave.disabled)
	UiKit.on_gold([_wave_icon, _bonus_text, _bonus_coin], not _wave.disabled)
