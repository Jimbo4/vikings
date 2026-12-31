class_name YggdrasilScreen
extends Screen
## Yggdrasil as a real tree (D-058): the first node in the middle, coins, runes and power in
## the crown, new towers among the roots. It is dragged in every direction and enlarged with
## two fingers, the wheel or two buttons: see PanZoom. Layout from
## art/scenes/yggdrasil_2.toml and its twins.

signal closed

const WHOLE := Vector2(BattleLayout.WIDTH, 418.0)
## A lower window shows all of the tree only when it is smaller.
const TALL_ENOUGH := 405.0
const SMALL := 0.75
## Free space kept around a node that has just been touched, at scale 1: the yellow ring.
const MARGIN := 21.0
## What a finger can touch, still large enough when the tree is small.
const NODE := Vector2(44, 44)
## The buttons over the tree, their step and how far they are from the panel.
const ZOOM := Rect2(174, 0, 28, 28)
const ZOOM_STEP := 32.0
const ZOOM_ABOVE := 6.0
## The trunk goes on under the first one, and the last one touches the panel: their price is
## beside them, away from the buttons over the tree.
const PRICED_ASIDE: Dictionary[String, Vector2] = {"nest_egg": Vector2(27, -3), "ragnarok": Vector2(-34, -3)}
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
var _view := PanZoom.new()
var _zoom := Control.new()
## Smaller, larger, whole.
var _zoom_buttons: Array[Button] = []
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
	_branches.size = WHOLE
	_view.picture = WHOLE
	add_child(_window)
	_window.add_child(_branches)
	_branches.add_child(_nodes)
	for part: Control in [_window, _branches, _nodes, _zoom, _head]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_zoom)
	add_child(_head)
	add_child(_panel)
	for i: int in 3:
		_add_zoom_button(["zoom_out", "zoom_in", "zoom_whole"][i], i)


func arrange(layout: BattleLayout) -> void:
	var is_same: bool = _layout != null and size == layout.size
	_layout = layout
	size = layout.size
	queue_redraw()
	_build()
	if not is_same:
		_view.scale = _whole_scale()
		_view.offset = Vector2.ZERO
		_place_tree()


func advance(now: float) -> void:
	var delta: float = now - _now if _now >= 0.0 else 0.0
	_now = now
	_panel.advance(now)
	if _branches.source != "":
		_branches.age = now - _bought_at
		if _branches.age >= TreeBranches.GROW_SECONDS + TreeBranches.REVEAL_SECONDS:
			_branches.source = ""
			_add_nodes()
	_view.advance(delta)
	_place_tree()


func _input(event: InputEvent) -> void:
	_view.read(event)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.INK)
	var sky := Vector2i(int(size.x) - 4, int(size.y - _band()) - 4)
	for i: int in int(sky.x * sky.y / STAR_AREA):
		var star := Vector2((33 + 97 * i) % sky.x, _band() + 4.0 + (15 + 61 * i) % sky.y)
		draw_rect(Rect2(star, Vector2.ONE), Palette.STONE if i % BRIGHT_STAR == 0 else Palette.STONE_DARK)


func _build() -> void:
	UiKit.clear(_head)
	var back: Button = UiKit.button(_head, Rect2(_layout.left, _layout.hud_top, UiKit.TOUCH, UiKit.TOUCH), closed.emit)
	Icon.create(back, Vector2(14, 9), "back")
	UiKit.title(_head, Vector2(_layout.left + 135.0, _layout.hud_top + 6.0), tr("ui.yggdrasil"), UiKit.CENTER)
	UiKit.title(_head, Vector2(_layout.left + 246.0, _layout.hud_top + 6.0), str(_tree.available(_content)), UiKit.RIGHT)
	Icon.create(_head, Vector2(_layout.left + 255.0, _layout.hud_top + 10.0), "ruby")
	_panel.open(_layout, node, _answer)
	UiKit.place(_window, Rect2(0.0, _band(), size.x, _panel.top - _band()))
	_zoom.position = Vector2(_layout.left, _panel.top - ZOOM_ABOVE - ZOOM.size.y)
	_view.window = Rect2(_window.position, _window.size)
	_view.covered = Rect2(_zoom.position + ZOOM.position, Vector2(ZOOM_STEP * 2.0 + ZOOM.size.x, ZOOM.size.y)).grow(2.0)
	_add_nodes()
	_place_tree()


## The finger has a little more than what is seen.
func _add_zoom_button(symbol: String, index: int) -> void:
	var around: Vector2 = ((Vector2.ONE * UiKit.TOUCH - ZOOM.size) / 2.0).floor()
	var button: Button = UiKit.button(_zoom, Rect2(ZOOM.position + Vector2(index * ZOOM_STEP, 0.0) - around, Vector2.ONE * UiKit.TOUCH), _change_view.bind(index))
	button.name = symbol
	UiKit.panel(button, Rect2(around, ZOOM.size), Palette.STONE_DARK)
	Icon.create(button, around + ZOOM.size / 2.0, symbol)
	_zoom_buttons.append(button)


func _change_view(index: int) -> void:
	if index == 2:
		_view.glide(_whole_scale(), Vector2.ZERO)
	else:
		_view.step(1 if index == 1 else -1, _view.window.get_center())
	_sounds.play("ui_tap")


func _band() -> float:
	return _layout.hud_top + BattleLayout.BAND


## The one that shows all of the tree, whatever the panel says.
func _whole_scale() -> float:
	return 1.0 if size.y - TreePanel.HEIGHT - _layout.below - _band() >= TALL_ENOUGH else SMALL


func _place_tree() -> void:
	_branches.scale = Vector2.ONE * _view.scale
	_branches.position = (_view.to_screen(Vector2.ZERO) - _window.position).round()
	var is_whole: bool = is_equal_approx(_view.goal_scale(), _whole_scale()) and _view.goal_offset().length() < 1.0
	var can: Array[bool] = [_view.can_step(-1), _view.can_step(1), not is_whole]
	for i: int in 3:
		_zoom_buttons[i].disabled = not can[i]
		UiKit.dim(_zoom_buttons[i].get_child(1), not can[i])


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
		var at: Vector2 = middle + PRICED_ASIDE.get(id, Vector2(-2, 18))
		UiKit.dim(UiKit.title(button, at, str(_tree.price(_content, id)), UiKit.RIGHT), refusal == WorldTree.POOR)
		UiKit.dim(Icon.create(button, at + Vector2(8, 4), "ruby"), refusal == WorldTree.POOR)


## A finger that has moved the tree chooses nothing.
func _touch(id: String) -> void:
	if _view.has_moved:
		return
	_answer = ""
	node = id
	_sounds.play("ui_tap")
	_build()
	_bring_in_sight(TreeBranches.place_of(id))


## The tree moves only as much as it has to, and never under the buttons.
func _bring_in_sight(place: Vector2) -> void:
	var margin: Vector2 = Vector2.ONE * MARGIN * _view.scale
	var free := Rect2(_view.window.position + margin, _view.window.size - 2.0 * margin)
	var at: Vector2 = _view.to_screen(place)
	var goal: Vector2 = at.clamp(free.position, free.end.max(free.position))
	if _view.covered.grow(margin.x * 0.6).has_point(goal):
		goal.y = _view.covered.position.y - margin.y * 0.6
	if goal != at:
		_view.glide(_view.scale, _view.offset + goal - at)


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
