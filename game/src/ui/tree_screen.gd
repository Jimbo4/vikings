class_name TreeScreen
extends Screen
## Yggdrasil: points and lines in the dark. A touch on a point tells what it does, then a
## button buys it, lines run to the next ones, and nothing is chosen any more. Layout from art/scenes/tree_1.toml
## and its twins.

signal closed

## Places of the nodes on a screen of 585 units.
const PLACES: Dictionary[String, Vector2] = {
	"nest_egg": Vector2(135, 261), "laguz": Vector2(69, 184), "second_thoughts": Vector2(135, 171),
	"rich_prey": Vector2(201, 184), "heritage": Vector2(43, 116), "odins_eye": Vector2(135, 98),
	"wandering_rune": Vector2(227, 116), "foundations": Vector2(77, 244), "sacred_oak": Vector2(77, 304),
	"master_axeman": Vector2(23, 206), "big_clan": Vector2(23, 276), "aim": Vector2(193, 244),
	"war_horn": Vector2(193, 304), "heavy_gaze": Vector2(247, 206), "extra_spark": Vector2(247, 276),
	"harpoon": Vector2(243, 340), "carpenters_eye": Vector2(85, 368), "last_farewell": Vector2(135, 348),
	"restless_waters": Vector2(185, 368), "njords_beard": Vector2(35, 406),
}
const HIGHEST := 98.0
## On low screens the rows are closer: share of the distance, and free height between the
## band and the panel on the lowest screen and on the tall one.
const SQUEEZE := 0.838
const FREE_LOW := 368.0
const FREE_TALL := 419.0
## Distance of the highest node from the band.
const HEAD_LOW := 54.0
const HEAD_TALL := 48.0
const PANEL_HEIGHT := 92.0
const TEXT := Rect2(12, 22, 246, 24)
const LINE := 12.0
const ACTION := Rect2(4, 53, 262, 35)
const TALK_SECONDS := 1.6
const DOT_STEP := 6
## How long the lines take to reach the new nodes.
const REVEAL_SECONDS := 0.5
## One star for this many square units, and one brighter than the others.
const STAR_AREA := 2400.0
const BRIGHT_STAR := 4

## Node being looked at, empty at first and after every purchase.
var node: String = ""

var _content: Content
var _tree: WorldTree
var _sounds: SoundPlayer
## Called after every change.
var _keep: Callable
var _layout: BattleLayout
## What Ratatoskr says instead of the line of the node.
var _answer: String = ""
var _squirrel: Icon
var _now: float = 0.0
var _said_at: float = 0.0
## Node just bought for the first time, and since when.
var _source: String = ""
var _bought_at: float = 0.0
## What waits for the lines.
var _arriving: Array[Button] = []


func _init(content: Content, tree: WorldTree, sounds: SoundPlayer, keep: Callable) -> void:
	_content = content
	_tree = tree
	_sounds = sounds
	_keep = keep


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
	if _source != "":
		queue_redraw()
		if now - _bought_at >= REVEAL_SECONDS:
			_source = ""
			for button: Button in _arriving:
				button.show()


func _build() -> void:
	UiKit.clear(self)
	_arriving.clear()
	queue_redraw()
	for id: String in _content.yggdrasil:
		if _tree.is_known(_content, id):
			_add_node(id)
	var back: Button = UiKit.button(self, Rect2(_layout.left, _layout.hud_top, UiKit.TOUCH, UiKit.TOUCH), closed.emit)
	Icon.create(back, Vector2(14, 9), "back")
	UiKit.title(self, Vector2(_layout.left + 135.0, _layout.hud_top + 6.0), tr("ui.yggdrasil"), UiKit.CENTER)
	UiKit.title(self, Vector2(_layout.left + 246.0, _layout.hud_top + 6.0), str(_tree.available(_content)), UiKit.RIGHT)
	Icon.create(self, Vector2(_layout.left + 255.0, _layout.hud_top + 10.0), "ruby")
	_add_panel()


func _band() -> float:
	return _layout.hud_top + BattleLayout.BAND


func _panel_top() -> float:
	return size.y - PANEL_HEIGHT - _layout.below


func _place(id: String) -> Vector2:
	var tall: float = clampf(inverse_lerp(FREE_LOW, FREE_TALL, _panel_top() - _band()), 0.0, 1.0)
	var y: float = lerpf(HEAD_LOW, HEAD_TALL, tall) + (PLACES[id].y - HIGHEST) * lerpf(SQUEEZE, 1.0, tall)
	return Vector2(_layout.left + PLACES[id].x, roundf(_band() + y))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.INK)
	var sky := Vector2i(int(size.x) - 4, int(_panel_top() - _band()) - 4)
	for i: int in int(sky.x * sky.y / STAR_AREA):
		var star := Vector2((33 + 97 * i) % sky.x, _band() + 4.0 + (15 + 61 * i) % sky.y)
		draw_rect(Rect2(star, Vector2.ONE), Palette.STONE if i % BRIGHT_STAR == 0 else Palette.STONE_DARK)
	for id: String in _content.yggdrasil:
		var before: String = _content.yggdrasil[id]["after"]
		if before == "" or not _tree.is_known(_content, id):
			continue
		var share: float = clampf((_now - _bought_at) / REVEAL_SECONDS, 0.0, 1.0) if before == _source else 1.0
		var is_lit: bool = _tree.loadout.nodes.has(id)
		_draw_line(_place(before), _place(id), 1 if is_lit else DOT_STEP, Palette.FOAM if is_lit else Palette.TIDE, share)


## Dots of two pixels, one every `step`, up to a share of the way.
func _draw_line(from: Vector2, to: Vector2, step: int, colour: Color, share: float) -> void:
	var length: int = int(maxf(absf(to.x - from.x), absf(to.y - from.y)))
	for i: int in range(0, int(length * share) + 1, step):
		draw_rect(Rect2((from + (to - from) * i / length).round(), Vector2.ONE * 2.0), colour)


func _add_node(id: String) -> void:
	var costs: Array = _content.yggdrasil[id]["costs"]
	var grade: int = _tree.loadout.nodes.get(id, 0)
	var refusal: String = _tree.refusal(_content, id)
	var button: Button = UiKit.button(self, Rect2(_place(id) - Vector2.ONE * 17.0, Vector2.ONE * 34.0), _touch.bind(id))
	if _source != "" and _content.yggdrasil[id]["after"] == _source:
		button.hide()
		_arriving.append(button)
	var middle := Vector2.ONE * 17.0
	if id == node:
		Icon.create(button, middle, "tree/chosen")
	Icon.create(button, middle, "tree/node", "owned" if grade > 0 else "idle")
	Icon.create(button, middle, "tree/node_" + id)
	if costs.size() > 1:
		for i: int in costs.size():
			UiKit.panel(button, Rect2(middle + Vector2(i * 8.0 - 7.0, -20.0), Vector2(6, 6)), Palette.SPARKS if i < grade else Palette.STONE_DARK)
	# The price of the chosen one is on the button below.
	if id != node and refusal != WorldTree.COMPLETE:
		UiKit.dim(UiKit.title(button, middle + Vector2(-3, 16), str(_tree.price(_content, id)), UiKit.RIGHT), refusal == WorldTree.POOR)
		UiKit.dim(Icon.create(button, middle + Vector2(5, 20), "ruby"), refusal == WorldTree.POOR)


## Ratatoskr leans on the edge: he is behind it, his paws are in front.
func _add_panel() -> void:
	var effect: String = tr("node.%s.effect" % node) if node != "" else ""
	var lines: int = UiKit.line_count(effect, TEXT.size.x)
	var said: String = _answer if _answer != "" or node == "" else tr("node.%s.line" % node)
	var said_lines: int = UiKit.line_count(said, TEXT.size.x)
	# The longest talks need more lines: the panel rises over the roots.
	var rise: float = (lines + said_lines) * LINE - TEXT.size.y if node != "" else 0.0
	var top: float = _panel_top() - rise
	_squirrel = Icon.create(self, Vector2(_layout.left + 26.0, top + 13.0), "tree/ratatoskr", "talk")
	UiKit.panel(self, Rect2(0.0, top + UiKit.PLANE_MARGIN, size.x, size.y - top), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	var page := Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.position = Vector2(_layout.left, top)
	add_child(page)
	Icon.create(page, Vector2(31, 2), "tree/paws")
	if node == "":
		UiKit.line(page, Vector2(135, 38), tr("ui.touch_a_node"), UiKit.CENTER)
		return
	UiKit.title(page, Vector2(TEXT.position.x, 8), tr("node.%s.name" % node))
	UiKit.paragraph(page, Rect2(TEXT.position, Vector2(TEXT.size.x, lines * LINE)), effect)
	var rest := Rect2(TEXT.position + Vector2(0.0, lines * LINE), Vector2(TEXT.size.x, said_lines * LINE))
	UiKit.paragraph(page, rest, said).modulate = Palette.SAND
	var action := Rect2(ACTION.position + Vector2(0.0, rise), ACTION.size)
	if _content.yggdrasil[node]["effect"] == "start_rune" and _tree.loadout.nodes.has(node):
		_add_choice(page, action)
	elif _tree.price(_content, node) >= 0:
		_add_price(page, action)


func _add_price(page: Control, place: Rect2) -> void:
	var button: Button = UiKit.button(page, place, _buy, "GoldButton")
	button.name = "buy"
	var can_buy: bool = _tree.refusal(_content, node) == WorldTree.OK
	if not can_buy:
		button.theme_type_variation = "SoftButton"
	var verb: Label = UiKit.title(button, Vector2(128, 15), tr("ui.buy"), UiKit.RIGHT)
	var price: Label = UiKit.title(button, Vector2(152, 15), str(_tree.price(_content, node)), UiKit.RIGHT)
	UiKit.on_gold([verb, price], can_buy)
	for part: Control in [verb, price, Icon.create(button, Vector2(162, 19), "ruby")]:
		UiKit.dim(part, not can_buy)


## Each touch goes to the next rune.
func _add_choice(page: Control, place: Rect2) -> void:
	var chosen: String = _tree.loadout.rune_choice(_content)
	var button: Button = UiKit.button(page, place, _choose_next, "SoftButton")
	Icon.create(button, Vector2(20, 18), "runes/" + chosen)
	UiKit.line(button, Vector2(46, 15), tr("rune.%s.name" % chosen))
	Icon.create(button, Vector2(246, 18), "play")


func _choose_next() -> void:
	_tree.loadout.choose_next_rune(_content)
	_sounds.play("ui_rotate")
	_keep.call()
	_build()


func _touch(id: String) -> void:
	_answer = ""
	node = id
	_sounds.play("ui_tap")
	_talk()


## Only for the node that is being looked at.
func _buy() -> void:
	if _tree.refusal(_content, node) == WorldTree.OK:
		if not _tree.loadout.nodes.has(node):
			_source = node
			_bought_at = _now
		_tree.buy(_content, node)
		node = ""
		_answer = ""
		_sounds.play("node_bought")
		_keep.call()
	else:
		_answer = tr("ratatoskr.poor")
		_sounds.play("ui_error")
	_talk()


func _talk() -> void:
	_said_at = _now
	_build()
