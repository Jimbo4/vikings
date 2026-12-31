class_name TreePanel
extends Control
## The panel under Yggdrasil: Ratatoskr leans on its edge and says what a node does, and a
## button buys it. Nothing is chosen until the player touches a node.

signal bought
signal rune_changed

const HEIGHT := 92.0
const TEXT := Rect2(12, 22, 246, 24)
const ACTION := Rect2(4, 53, 262, 35)
const TALK_SECONDS := 1.6

## Upper edge: the longest talks need more lines, and it rises over the roots.
var top: float

var _content: Content
var _tree: WorldTree
var _squirrel: Icon
var _said_at: float = -INF


func _init(content: Content, tree: WorldTree) -> void:
	_content = content
	_tree = tree
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func advance(now: float) -> void:
	if _said_at == -INF:
		_said_at = now
	_squirrel.animation = "talk" if now - _said_at < TALK_SECONDS else "idle"
	_squirrel.seconds = now


## `answer` is what Ratatoskr says instead of the line of the node.
func open(layout: BattleLayout, node: String, answer: String = "") -> void:
	UiKit.clear(self)
	_said_at = -INF
	size = layout.size
	var effect: String = tr("node.%s.effect" % node) if node != "" else ""
	var said: String = answer if answer != "" or node == "" else tr("node.%s.line" % node)
	var lines: int = UiKit.line_count(effect, TEXT.size.x)
	var said_lines: int = UiKit.line_count(said, TEXT.size.x)
	var rise: float = (lines + said_lines) * UiKit.row() - TEXT.size.y if node != "" else 0.0
	top = size.y - HEIGHT - layout.below - rise
	_squirrel = Icon.create(self, Vector2(layout.left + 26.0, top + 13.0), "tree/ratatoskr", "talk")
	UiKit.panel(self, Rect2(0.0, top + UiKit.PLANE_MARGIN, size.x, size.y - top), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	var page := Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.position = Vector2(layout.left, top)
	add_child(page)
	Icon.create(page, Vector2(31, 2), "tree/paws")
	if node == "":
		UiKit.line(page, Vector2(135, 38), tr("ui.touch_a_node"), UiKit.CENTER)
		return
	UiKit.title(page, Vector2(TEXT.position.x, 8), tr("node.%s.name" % node))
	UiKit.paragraph(page, Rect2(TEXT.position, Vector2(TEXT.size.x, lines * UiKit.row())), effect)
	var rest := Rect2(TEXT.position + Vector2(0.0, lines * UiKit.row()), Vector2(TEXT.size.x, said_lines * UiKit.row()))
	UiKit.paragraph(page, rest, said).modulate = Palette.SAND
	var action := Rect2(ACTION.position + Vector2(0.0, rise), ACTION.size)
	if _content.yggdrasil[node]["effect"] == "start_rune" and _tree.loadout.nodes.has(node):
		_add_choice(page, action)
	elif _tree.price(_content, node) >= 0:
		_add_price(page, action, node)


func _add_price(page: Control, place: Rect2, node: String) -> void:
	var can_buy: bool = _tree.refusal(_content, node) == WorldTree.OK
	var button: Button = UiKit.button(page, place, bought.emit, "GoldButton" if can_buy else "SoftButton")
	button.name = "buy"
	var verb: Label = UiKit.title(button, Vector2(128, 15), tr("ui.buy"), UiKit.RIGHT)
	var price: Label = UiKit.title(button, Vector2(152, 15), str(_tree.price(_content, node)), UiKit.RIGHT)
	UiKit.on_gold([verb, price], can_buy)
	for part: Control in [verb, price, Icon.create(button, Vector2(162, 19), "ruby")]:
		UiKit.dim(part, not can_buy)


## Each touch goes to the next rune.
func _add_choice(page: Control, place: Rect2) -> void:
	var chosen: String = _tree.loadout.rune_choice(_content)
	var button: Button = UiKit.button(page, place, rune_changed.emit, "SoftButton")
	Icon.create(button, Vector2(20, 18), "runes/" + chosen)
	UiKit.line(button, Vector2(46, 15), tr("rune.%s.name" % chosen))
	Icon.create(button, Vector2(246, 18), "play")
