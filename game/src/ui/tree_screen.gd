class_name TreeScreen
extends Screen
## Yggdrasil: a touch on a node tells what it does, a second one buys it. Taking
## everything back is free. Layout from art/scenes/yggdrasil.toml and its compact twin.

signal closed

## Centres of the nodes in the picture, from art/sprites/tree/yggdrasil.toml.
const PLACES: Dictionary[String, Vector2] = {
	"laguz": Vector2(78, 36), "odins_eye": Vector2(135, 26), "second_thoughts": Vector2(192, 36),
	"heritage": Vector2(44, 90), "raidho": Vector2(135, 86), "uruz": Vector2(226, 90),
	"stone_idol": Vector2(27, 150), "sacred_oak": Vector2(81, 142), "harpoon": Vector2(135, 148),
	"war_horn": Vector2(189, 142), "storm_totem": Vector2(243, 150), "foundations": Vector2(44, 204),
	"master_axeman": Vector2(96, 210), "aim": Vector2(174, 210), "big_clan": Vector2(226, 204),
	"nest_egg": Vector2(30, 284), "carpenters_eye": Vector2(82, 300), "njords_beard": Vector2(135, 304),
	"last_farewell": Vector2(188, 300), "restless_waters": Vector2(240, 284),
}
## Who comes to live in a realm when all its nodes are lit.
const GUESTS: Dictionary[String, Vector2] = {"asgard": Vector2(240, 77), "midgard": Vector2(15, 248), "niflheim": Vector2(135, 352)}
const GUEST_NAMES: Dictionary[String, String] = {"asgard": "eagle", "midgard": "deer", "niflheim": "dragon"}
const PICTURE := Vector2(270, 352)
const SKY := Color("54308a")
const DEPTHS := Palette.BLUE_DARK
## Share of the free height that stays above the picture.
const ABOVE := 0.7
const PANEL_HEIGHT := 106.0
const TEXT := Rect2(48, 23, 214, 36)
const LINE := 12.0
const RESET := Rect2(4, 64, 100, 36)
const ACTION := Rect2(108, 64, 158, 36)
const TALK_SECONDS := 1.6

## Node being looked at.
var node: String

var _content: Content
var _tree: WorldTree
var _sounds: SoundPlayer
## Called after every change.
var _keep: Callable
var _layout: BattleLayout
## What Ratatoskr says instead of the line of the node.
var _answer: String = ""
var _squirrel: Icon
var _guests: Array[Icon] = []
var _now: float = 0.0
var _said_at: float = 0.0
## Node just bought, whose leaves are growing, and since when.
var _grown: String = ""
var _grown_at: float = 0.0
var _growing: Icon


func _init(content: Content, tree: WorldTree, sounds: SoundPlayer, keep: Callable) -> void:
	_content = content
	_tree = tree
	_sounds = sounds
	_keep = keep
	node = content.yggdrasil.keys()[0]
	for id: String in content.yggdrasil:
		if tree.refusal(content, id) == WorldTree.OK:
			node = id
			break


func arrange(layout: BattleLayout) -> void:
	_layout = layout
	size = layout.size
	_build()


func advance(now: float) -> void:
	if _said_at == 0.0:
		_said_at = now
	_now = now
	_squirrel.animation = "talk" if now - _said_at < TALK_SECONDS else "idle"
	_squirrel.seconds = now
	for guest: Icon in _guests:
		guest.seconds = now
	if _growing != null:
		_growing.seconds = now - _grown_at


func _build() -> void:
	UiKit.clear(self)
	_guests.clear()
	_growing = null
	queue_redraw()
	var top: Vector2 = _picture_at()
	for id: String in _content.yggdrasil:
		_add_node(id, top + PLACES[id])
	for realm: String in GUESTS:
		if _is_whole(realm):
			_guests.append(Icon.create(self, top + GUESTS[realm], "tree/guest_" + GUEST_NAMES[realm]))
	UiKit.panel(self, Rect2(0.0, 0.0, size.x, _band() - UiKit.PLANE_MARGIN), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	var back: Button = UiKit.button(self, Rect2(_layout.left, _layout.hud_top, UiKit.TOUCH, UiKit.TOUCH), closed.emit)
	Icon.create(back, Vector2(14, 9), "back")
	UiKit.title(self, Vector2(_layout.left + 135.0, _layout.hud_top + 6.0), tr("ui.yggdrasil"), UiKit.CENTER)
	UiKit.title(self, Vector2(_layout.left + 246.0, _layout.hud_top + 6.0), str(_tree.available(_content)), UiKit.RIGHT)
	Icon.create(self, Vector2(_layout.left + 255.0, _layout.hud_top + 10.0), "ruby")
	_add_panel()


func _band() -> float:
	return _layout.hud_top + Hud.HEIGHT


func _panel_top() -> float:
	return minf(_layout.panel.position.y + 6.0, size.y - PANEL_HEIGHT)


func _picture_at() -> Vector2:
	return Vector2(_layout.left, _band() + floorf(maxf(_panel_top() - _band() - PICTURE.y, 0.0) * ABOVE))


## The picture has a fixed size: its sky, its depths and its sides go on around it.
func _draw() -> void:
	var picture: SpriteSheet = SpriteSheet.find("tree/yggdrasil")
	var at: Vector2 = _picture_at()
	draw_rect(Rect2(0.0, 0.0, size.x, at.y + 1.0), SKY)
	draw_rect(Rect2(0.0, at.y + PICTURE.y - 1.0, size.x, size.y), DEPTHS)
	var region: Rect2 = picture.region(0)
	for side: Array in [[0.0, 0.0], [PICTURE.x - 1.0, at.x + PICTURE.x]]:
		if at.x > 0.0:
			draw_texture_rect_region(picture.texture, Rect2(side[1], at.y, at.x + 1.0, PICTURE.y), Rect2(region.position + Vector2(side[0], 0.0), Vector2(1.0, PICTURE.y)))
	picture.draw(self, 0, at + picture.pivot)


func _is_whole(realm: String) -> bool:
	return _content.yggdrasil.keys().all(func(id: String) -> bool:
		return _content.yggdrasil[id]["branch"] != realm or _tree.price(_content, id) < 0)


func _add_node(id: String, at: Vector2) -> void:
	var data: Dictionary = _content.yggdrasil[id]
	var grade: int = _tree.loadout.nodes.get(id, 0)
	var refusal: String = _tree.refusal(_content, id)
	var button: Button = UiKit.button(self, Rect2(at - Vector2.ONE * 17.0, Vector2.ONE * 34.0), _touch.bind(id))
	var middle := Vector2.ONE * 17.0
	if grade > 0:
		var leaves: Icon = Icon.create(button, middle, "tree/leaves_" + data["branch"], "grow" if id == _grown else "idle")
		if id == _grown:
			_growing = leaves
	if id == node:
		Icon.create(button, middle, "tree/chosen")
	Icon.create(button, middle, "tree/node", "closed" if refusal == WorldTree.COMING else ("owned" if grade > 0 else "idle"))
	var picture: Icon = Icon.create(button, middle, "tree/node_" + id)
	if refusal == WorldTree.COMING:
		UiKit.dim(picture, true)
		Icon.create(button, middle + Vector2(10, 8), "lock")
		return
	var grades: int = data["costs"].size()
	if grades > 1:
		for i: int in grades:
			UiKit.panel(button, Rect2(middle + Vector2(i * 8.0 - 7.0, -19.0), Vector2(6, 6)), Palette.SPARKS if i < grade else Palette.INK_SOFT)
	if refusal != WorldTree.COMPLETE:
		var y: float = 24.0 if grade > 0 else 18.0
		UiKit.dim(UiKit.title(button, middle + Vector2(-3, y), str(_tree.price(_content, id)), UiKit.RIGHT), refusal == WorldTree.POOR)
		UiKit.dim(Icon.create(button, middle + Vector2(5, y + 4.0), "ruby"), refusal == WorldTree.POOR)


func _add_panel() -> void:
	var effect: String = tr("node.%s.effect" % node)
	var lines: int = UiKit.line_count(effect, TEXT.size.x)
	var said: String = _answer if _answer != "" else tr("node.%s.line" % node)
	var said_lines: int = UiKit.line_count(said, TEXT.size.x)
	# The longest talks need one more line: the panel rises over the depths.
	var rise: float = maxf((lines + said_lines) * LINE - TEXT.size.y, 0.0)
	var top: float = _panel_top() - rise
	UiKit.panel(self, Rect2(0.0, top + UiKit.PLANE_MARGIN, size.x, size.y - top), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	var page := Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.position = Vector2(_layout.left, top)
	add_child(page)
	_squirrel = Icon.create(page, Vector2(23, 48), "tree/ratatoskr", "talk")
	UiKit.title(page, Vector2(TEXT.position.x, 8), tr("node.%s.name" % node))
	UiKit.paragraph(page, Rect2(TEXT.position, Vector2(TEXT.size.x, lines * LINE)), effect)
	var rest := Rect2(TEXT.position + Vector2(0.0, lines * LINE), Vector2(TEXT.size.x, said_lines * LINE))
	UiKit.paragraph(page, rest, said).modulate = Palette.SAND
	var actions := Control.new()
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.position.y = rise
	page.add_child(actions)
	var reset: Button = UiKit.button(actions, RESET, _reset, "SoftButton")
	Icon.create(reset, Vector2(17, 18), "retry")
	UiKit.line(reset, Vector2(58, 15), tr("ui.reassign"), UiKit.CENTER)
	reset.disabled = _tree.loadout.nodes.is_empty()
	UiKit.dim(reset, reset.disabled)
	if _choice_kind() != "" and _tree.loadout.nodes.has(node):
		_add_choice(actions)
	elif _tree.price(_content, node) >= 0 and _tree.refusal(_content, node) != WorldTree.COMING:
		_add_price(actions)


func _add_price(page: Control) -> void:
	var button: Button = UiKit.button(page, ACTION, _touch.bind(node), "GoldButton")
	var can_buy: bool = _tree.refusal(_content, node) == WorldTree.OK
	if not can_buy:
		button.theme_type_variation = "SoftButton"
	var price: Label = UiKit.title(button, Vector2(76, 15), str(_tree.price(_content, node)), UiKit.RIGHT)
	UiKit.on_gold([price], can_buy)
	UiKit.dim(price, not can_buy)
	UiKit.dim(Icon.create(button, Vector2(86, 19), "ruby"), not can_buy)


## "tower" or "rune" for the nodes that ask for one.
func _choice_kind() -> String:
	return {"clan": "tower", "start_rune": "rune"}.get(_content.yggdrasil[node]["effect"], "")


## Each touch goes to the next tower or rune.
func _add_choice(page: Control) -> void:
	var kind: String = _choice_kind()
	var chosen: String = _tree.loadout.choice(_content, kind)
	var button: Button = UiKit.button(page, ACTION, _choose_next, "SoftButton")
	if kind == "rune":
		Icon.create(button, Vector2(20, 18), "runes/" + chosen)
	else:
		Icon.create(button, Vector2(22, 34), "towers/" + chosen, "idle_1")
	UiKit.line(button, Vector2(46, 15), tr("%s.%s.name" % [kind, chosen]))
	Icon.create(button, Vector2(144, 18), "play")


func _choose_next() -> void:
	_tree.loadout.choose_next(_content, _choice_kind())
	_sounds.play("ui_rotate")
	_keep.call()
	_build()


func _touch(id: String) -> void:
	_answer = ""
	_grown = ""
	var refusal: String = _tree.refusal(_content, id)
	if refusal == WorldTree.COMING:
		_answer = tr("ratatoskr.soon")
	if id == node and refusal != WorldTree.COMPLETE:
		if _tree.buy(_content, id):
			_grown = id
			_grown_at = _now
			_sounds.play("node_bought")
			_keep.call()
		else:
			if refusal == WorldTree.POOR:
				_answer = tr("ratatoskr.poor")
			_sounds.play("ui_error")
	else:
		_sounds.play("ui_tap")
	node = id
	_said_at = _now
	_build()


func _reset() -> void:
	_tree.reset()
	_answer = tr("ratatoskr.reset")
	_grown = ""
	_said_at = _now
	_sounds.play("tree_reset")
	_keep.call()
	_build()
