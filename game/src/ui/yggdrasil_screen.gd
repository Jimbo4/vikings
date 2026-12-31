class_name YggdrasilScreen
extends Screen
## Yggdrasil as a real tree (D-058): the first node in the middle, coins, runes and power in
## the crown, new towers among the roots. It scrolls where the screen is too low for all
## of it. Layout from art/scenes/yggdrasil_2.toml and its twins.

signal closed

## Height of the whole tree, and where it is at the beginning: 0 is the crown, 1 the roots.
const HEIGHT := 418.0
const START := 0.8
const ARROW_STEP := 0.7
const SCROLL_SPEED := 500.0
const WHEEL_STEP := 24.0
## Free space kept above and below a node that has just been touched.
const MARGIN := 34.0
const NODE := Vector2(34, 34)
## The trunk goes on under the first one, and the last one touches the panel: their price is
## on the right.
const PRICED_ASIDE: Array[String] = ["nest_egg", "ragnarok"]
## Names of the parts of the tree, around the first node.
const PARTS: Dictionary[String, Vector2] = {
	"tree.coins": Vector2(-90, -195), "tree.runes": Vector2(0, -211), "tree.power": Vector2(90, -205), "tree.new_towers": Vector2(-90, 161),
}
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
var _answer: String = ""
## What is seen of the tree, from the title to the panel.
var _window := Control.new()
var _branches: TreeBranches
var _nodes := Control.new()
var _head := Control.new()
var _panel: TreePanel
var _swipe := Swipe.new(Vector2.AXIS_Y)
var _held_from: float
## How much of the tree is above the window, and where it is going.
var _scroll: float = -1.0
var _target: float
## Up and down, seen only when the tree goes on there.
var _arrows: Array[Button] = []
var _now: float = -1.0
var _bought_at: float


func _init(content: Content, tree: WorldTree, sounds: SoundPlayer, keep: Callable) -> void:
	_content = content
	_tree = tree
	_sounds = sounds
	_keep = keep
	_branches = TreeBranches.new(content, tree)
	_panel = TreePanel.new(content, tree)
	_panel.bought.connect(_buy)
	_panel.rune_changed.connect(_choose_next)
	_window.clip_contents = true
	# Godot draws nothing of a Control whose own rectangle is off the screen.
	_branches.size = Vector2(BattleLayout.WIDTH, HEIGHT)
	add_child(_window)
	_window.add_child(_branches)
	_branches.add_child(_nodes)
	for part: Control in [_window, _branches, _nodes, _head]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_head)
	add_child(_panel)


func arrange(layout: BattleLayout) -> void:
	_layout = layout
	size = layout.size
	queue_redraw()
	_build()


func advance(now: float) -> void:
	var delta: float = now - _now if _now >= 0.0 else 0.0
	_now = now
	_panel.advance(now)
	if _branches.source != "":
		_branches.age = now - _bought_at
		if _branches.age >= TreeBranches.GROW_SECONDS + TreeBranches.REVEAL_SECONDS:
			_branches.source = ""
			_add_nodes()
	if not _swipe.is_dragging:
		_scroll = move_toward(_scroll, _target, delta * SCROLL_SPEED)
	_place_tree()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var is_inside: bool = _window.get_global_rect().has_point(event.position)
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_target = clampf(_target + (WHEEL_STEP if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -WHEEL_STEP), 0.0, _most())
			return
		# The panel does not move the tree.
		if event.pressed and not is_inside:
			return
	var was_dragging: bool = _swipe.is_dragging
	_swipe.read(event)
	if _swipe.is_dragging:
		if not was_dragging:
			_held_from = _scroll
		_scroll = clampf(_held_from - _swipe.moved, 0.0, _most())
		_target = _scroll


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.INK)
	var sky := Vector2i(int(size.x) - 4, int(size.y - _band()) - 4)
	for i: int in int(sky.x * sky.y / STAR_AREA):
		var star := Vector2((33 + 97 * i) % sky.x, _band() + 4.0 + (15 + 61 * i) % sky.y)
		draw_rect(Rect2(star, Vector2.ONE), Palette.STONE if i % BRIGHT_STAR == 0 else Palette.STONE_DARK)


func _build() -> void:
	UiKit.clear(_head)
	_arrows.clear()
	var back: Button = UiKit.button(_head, Rect2(_layout.left, _layout.hud_top, UiKit.TOUCH, UiKit.TOUCH), closed.emit)
	Icon.create(back, Vector2(14, 9), "back")
	UiKit.title(_head, Vector2(_layout.left + 135.0, _layout.hud_top + 6.0), tr("ui.yggdrasil"), UiKit.CENTER)
	UiKit.title(_head, Vector2(_layout.left + 246.0, _layout.hud_top + 6.0), str(_tree.available(_content)), UiKit.RIGHT)
	Icon.create(_head, Vector2(_layout.left + 255.0, _layout.hud_top + 10.0), "ruby")
	_panel.open(_layout, node, _answer)
	UiKit.place(_window, Rect2(0.0, _band(), size.x, _panel.top - _band()))
	# One in the title band and one on the panel: over the tree they would cover its nodes.
	_add_arrow(_head, Vector2(_layout.left + 200.0 - UiKit.TOUCH / 2.0, _layout.hud_top), 10.0, -1)
	_add_arrow(_panel, Vector2(_layout.left + BattleLayout.WIDTH - UiKit.TOUCH, _panel.top), 9.0, 1)
	if _scroll < 0.0:
		_scroll = roundf(_most() * START)
		_target = _scroll
	_target = clampf(_target, 0.0, _most())
	_add_nodes()
	_place_tree()


## A touch goes most of a window up or down. `height` is the one of the picture inside.
func _add_arrow(parent: Control, corner: Vector2, height: float, way: int) -> void:
	var arrow: Button = UiKit.button(parent, Rect2(corner, Vector2.ONE * UiKit.TOUCH), func() -> void:
		_target = clampf(_scroll + way * ARROW_STEP * _window.size.y, 0.0, _most()))
	Icon.create(arrow, Vector2(UiKit.TOUCH / 2.0, height), "back").rotation = -way * PI / 2.0
	_arrows.append(arrow)


func _band() -> float:
	return _layout.hud_top + BattleLayout.BAND


func _most() -> float:
	return maxf(HEIGHT - _window.size.y, 0.0)


func _place_tree() -> void:
	_branches.position = Vector2(_layout.left, -roundf(_scroll))
	_arrows[0].visible = _scroll > 1.0
	_arrows[1].visible = _scroll < _most() - 1.0


func _add_nodes() -> void:
	UiKit.clear(_nodes)
	_branches.queue_redraw()
	var open: Array = _content.yggdrasil.keys().filter(func(id: String) -> bool: return not _branches.is_closed(id))
	for id: String in _content.yggdrasil:
		if not open.has(id):
			Icon.create(_nodes, TreeBranches.place_of(id), "tree/node", "closed")
	for id: String in open:
		_add_node(id)
	if open.size() > 1:
		for part: String in PARTS:
			UiKit.title(_nodes, TreeBranches.ROOT + PARTS[part], tr(part), UiKit.CENTER).add_theme_color_override("font_color", Palette.STONE_LIGHT)


func _add_node(id: String) -> void:
	var costs: Array = _content.yggdrasil[id]["costs"]
	var grade: int = _tree.loadout.nodes.get(id, 0)
	var refusal: String = _tree.refusal(_content, id)
	var button: Button = UiKit.button(_nodes, Rect2(TreeBranches.place_of(id) - NODE / 2.0, NODE), _touch.bind(id))
	var middle: Vector2 = NODE / 2.0
	if grade > 0 and TreeBranches.PLACES[id].y < 0.0:
		Icon.create(button, middle, "tree/leaves")
	if id == node:
		Icon.create(button, middle, "tree/chosen")
	Icon.create(button, middle, "tree/node", "owned" if grade > 0 else "idle")
	Icon.create(button, middle, "tree/node_" + id)
	if costs.size() > 1:
		for i: int in costs.size():
			UiKit.panel(button, Rect2(middle + Vector2(i * 8.0 - 7.0, -20.0), Vector2(6, 6)), Palette.SPARKS if i < grade else Palette.STONE)
	# The price of the chosen one is on the button below.
	if id != node and refusal != WorldTree.COMPLETE:
		if not id in PRICED_ASIDE:
			UiKit.panel(button, Rect2(middle + Vector2(-11, 15), Vector2(24, 12)), Palette.INK)
		var at: Vector2 = middle + (Vector2(27, -3) if id in PRICED_ASIDE else Vector2(-2, 18))
		UiKit.dim(UiKit.title(button, at, str(_tree.price(_content, id)), UiKit.RIGHT), refusal == WorldTree.POOR)
		UiKit.dim(Icon.create(button, at + Vector2(8, 4), "ruby"), refusal == WorldTree.POOR)


## A finger that has moved the tree chooses nothing.
func _touch(id: String) -> void:
	if _swipe.has_swiped:
		return
	_answer = ""
	node = id
	_sounds.play("ui_tap")
	_build()
	var y: float = TreeBranches.place_of(id).y
	_target = clampf(clampf(_scroll, y + MARGIN - _window.size.y, y - MARGIN), 0.0, _most())


## Only for the node that is being looked at.
func _buy() -> void:
	if _tree.refusal(_content, node) == WorldTree.OK:
		if not _tree.loadout.nodes.has(node):
			_branches.source = node
			_branches.age = 0.0
			_bought_at = _now
		_tree.buy(_content, node)
		node = ""
		_answer = ""
		_sounds.play("node_bought")
		_keep.call()
	else:
		_answer = tr("ratatoskr.poor")
		_sounds.play("ui_error")
	_build()


func _choose_next() -> void:
	_tree.loadout.choose_next_rune(_content)
	_sounds.play("ui_rotate")
	_keep.call()
	_build()
