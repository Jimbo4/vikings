class_name BazaarPlace
extends Button
## A place of the bazaar in the bottom panel: a raft or a potion with its price, or what
## says that something new comes with the next wave. Layout from art/scenes/bazaar.toml.

const MIDDLE := Vector2(14, 16)
const PRICE_Y := 13.0
const EMPTY := Rect2(5, 5, 18, 22)
const NEXT_WAVE := 15.0
const TURN := Vector2(-8, 25)
## What was there goes up and fades, then the new one comes from below.
const LEAVE_SECONDS := 0.14
const LEAVE_HEIGHT := 5.0
const COME_SECONDS := 0.2
const COME_DEPTH := 6.0

var _battle: Battle
var _index: int
## All that is seen in the place.
var _sight := Control.new()
var _piece: Icon
var _bottled: Icon
var _price: Label
var _empty := Control.new()
## Around the card chosen with a touch, and what says that another touch turns it.
var _frame: Panel
var _turn: Icon
var _changed_at: float = -INF


static func create(parent: Control, battle: Battle, index: int, rect: Rect2) -> BazaarPlace:
	var place := BazaarPlace.new()
	place._battle = battle
	place._index = index
	place.focus_mode = Control.FOCUS_NONE
	parent.add_child(place)
	UiKit.place(place, rect)
	place.button_down.connect(battle.hold_place.bind(index))
	place._build()
	return place


func _build() -> void:
	for part: Control in [_sight, _empty]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sight)
	_sight.add_child(_empty)
	var plane: Panel = UiKit.panel(_empty, EMPTY, Palette.STONE_DARK)
	UiKit.title(plane, Vector2(EMPTY.size.x / 2.0, 7), "?", UiKit.CENTER).modulate = Palette.STONE_LIGHT
	Icon.create(_empty, MIDDLE + Vector2(NEXT_WAVE, 0.0), "wave")
	_piece = Icon.create(_sight, MIDDLE, "")
	_bottled = Icon.create(_sight, MIDDLE + DraggedPiece.BOTTLED, "")
	_price = UiKit.title(_sight, Vector2(size.x - 9.0, PRICE_Y))
	_frame = Panel.new()
	_frame.add_theme_stylebox_override("panel", UiKit.nine_patch("card_chosen"))
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	UiKit.place(_frame, Rect2(Vector2.ZERO, size))
	_turn = Icon.create(self, Vector2(size.x, 0.0) + TURN, "turn")


## Something new comes, `delay` seconds from now.
func change(delay: float) -> void:
	_changed_at = _battle.real_clock + delay


## Centre of what is on sale, on the canvas.
func centre() -> Vector2:
	return _piece.global_position


func refresh() -> void:
	_frame.visible = _battle.chosen != null and _battle.chosen.raft == _index
	_turn.visible = _frame.visible and _battle.chosen.can_turn()
	var age: float = _battle.real_clock - _changed_at
	if age < LEAVE_SECONDS:
		# Still what was there before.
		disabled = true
		_move(-LEAVE_HEIGHT * maxf(age, 0.0) / LEAVE_SECONDS, 1.0 - maxf(age, 0.0) / LEAVE_SECONDS)
		return
	var coming: float = clampf((age - LEAVE_SECONDS) / COME_SECONDS, 0.0, 1.0)
	_move(COME_DEPTH * (1.0 - coming), coming)
	var s: SimState = _battle.simulation.state
	var has_potion: bool = _battle.has_potion_in(_index)
	disabled = not has_potion and s.rafts[_index] == SimBazaar.EMPTY
	_empty.visible = disabled
	_price.visible = not disabled
	_piece.visible = not disabled
	_bottled.visible = has_potion
	if disabled:
		UiKit.dim(self, false)
	elif has_potion:
		_show_potion(s)
	else:
		_show_raft(s)


func _show_potion(s: SimState) -> void:
	var id: String = s.potion["id"]
	var cost: int = s.content.potions[id]["cost"]
	_price.text = str(cost)
	_piece.symbol = "potions/" + id
	_piece.seconds = _battle.real_clock
	_piece.rotation = 0.0
	_piece.visible = not _battle.dragged.is_from_card("", -1, "", id)
	_bottled.symbol = "runes/" + s.potion["rune"] if s.potion["rune"] != "" else ""
	_bottled.visible = _piece.visible
	UiKit.dim(self, s.gold < cost or s.towers.is_empty())


func _show_raft(s: SimState) -> void:
	var cost: int = _battle.simulation.raft_cost(_index)
	_price.text = str(cost)
	_piece.symbol = ("slab_" if s.level["raft_waves"] > 0 else "raft_") + s.rafts[_index]
	_piece.rotation_degrees = 90.0 * _battle.raft_turns.get(_index, 0)
	_piece.visible = not _battle.dragged.is_from_card("", _index)
	UiKit.dim(self, s.gold < cost)


func _move(height: float, strength: float) -> void:
	_sight.position.y = roundf(height)
	_sight.modulate.a = strength
