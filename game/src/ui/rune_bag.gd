class_name RuneBag
extends Control
## Runes held by the player, in the bottom panel: they are dragged from here onto a
## tower. Copies of the same rune are in one pile.

var _battle: Battle
var _piles: Array[Button] = []
## First pile in sight, when they do not all fit.
var _first: int = 0


## `width` is the room of the bag: as many piles as a finger can tell apart.
func setup(battle: Battle, width: float) -> void:
	_battle = battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.panel(self, Rect2(0, 2, width, UiKit.TOUCH - 5), Palette.STONE_DARK)
	var count: int = floori(width / UiKit.TOUCH)
	for i: int in count:
		var pile: Button = UiKit.button(self, Rect2(floorf(i * width / count), 0, floorf(width / count), UiKit.TOUCH), Callable())
		pile.button_down.connect(_hold.bind(i))
		pile.pressed.connect(_show_more.bind(i))
		Icon.create(pile, Vector2(floorf(pile.size.x / 2.0), 16), "slot")
		UiKit.title(pile, Vector2(pile.size.x - 2.0, 20), "", UiKit.RIGHT)
		_piles.append(pile)


func refresh() -> void:
	var kinds: Array[String] = _kinds()
	if _first >= kinds.size():
		_first = 0
	for i: int in _piles.size():
		var rune: String = _rune_at(i)
		var icon: Icon = _piles[i].get_child(0)
		var is_more: bool = _is_more(i)
		icon.symbol = "runes/" + rune if rune != "" else "slot"
		icon.visible = not is_more
		UiKit.dim(icon, rune == "")
		var count: int = _battle.simulation.state.runes.count(rune) - int(_battle.dragged.is_from_card("", -1, rune))
		if rune != "" and count == 0:
			icon.symbol = "slot"
		_piles[i].disabled = rune == "" and not is_more
		_piles[i].get_child(1).text = "+%d" % (kinds.size() - mini(i, kinds.size() - _first)) if is_more else (str(count) if count > 1 else "")


## Where the pile of a rune is, also when it is empty or out of sight.
func place_of(rune: String) -> Vector2:
	return _piles[clampi(_kinds().find(rune) - _first, 0, _piles.size() - 1)].get_child(0).global_position


func _kinds() -> Array[String]:
	var kinds: Array[String] = []
	for rune: String in _battle.simulation.state.runes:
		if not kinds.has(rune):
			kinds.append(rune)
	return kinds


## The last place turns the page when the piles are too many, and counts the others.
func _is_more(index: int) -> bool:
	return index == _piles.size() - 1 and _kinds().size() > _piles.size()


func _rune_at(index: int) -> String:
	var kinds: Array[String] = _kinds()
	return "" if _is_more(index) or _first + index >= kinds.size() else kinds[_first + index]


func _hold(index: int) -> void:
	if _rune_at(index) != "":
		_battle.hold_rune(_rune_at(index))


func _show_more(index: int) -> void:
	if _is_more(index):
		_first += _piles.size() - 1
		_battle.sounds.play("ui_tap")
