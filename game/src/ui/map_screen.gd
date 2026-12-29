class_name MapScreen
extends Screen
## The sea chart: one touch on a stop, one on a difficulty, and the match starts.
## Layout from art/scenes/levels.toml and levels_compact.toml.

signal chosen(level: String, difficulty: String)
signal closed
signal tree_pressed

## Centres of the stops: distance from the left side, share of the height of the chart.
const STOPS: Array[Vector2] = [Vector2(155, 0.825), Vector2(90, 0.477), Vector2(182, 0.183)]
const STOP_SIZE := Vector2(116, 88)
const ROUTE_DOTS := 9
## Way to Yggdrasil: distance from the left side, share of the height of the chart.
const TREE := Vector2(42, 0.13)
const PANEL_HEIGHT := 107.0
## Distance of the lock, of its text and of the flags from the centre of a stop.
const LOCK_Y := 31.0
const COMING_Y := 48.0
const FLAGS_Y := 46.0
const HERE_Y := -34.0
const CARD := Vector2(86, 42)
const CARD_STEP := 88.0
const CARD_TOP := 23.0
const PRIZE_ROWS: Dictionary = {Progress.WON: 77.0, Progress.FEAT: 94.0}

## Stop being looked at.
var level: String

var _content: Content
var _progress: Progress
var _tree: WorldTree
var _sounds: SoundPlayer
var _layout: BattleLayout
var _here: Icon
var _title: Label


func _init(content: Content, progress: Progress, tree: WorldTree, sounds: SoundPlayer, start_level: String) -> void:
	_content = content
	_progress = progress
	_tree = tree
	_sounds = sounds
	level = start_level


func arrange(layout: BattleLayout) -> void:
	_layout = layout
	size = layout.size
	_build()


func advance(now: float) -> void:
	_here.seconds = now


func _build() -> void:
	UiKit.clear(self)
	queue_redraw()
	_add_route()
	for i: int in mini(_content.voyage.size(), STOPS.size()):
		_add_stop(i)
	_add_tree()
	var band: float = _layout.hud_top + Hud.HEIGHT
	UiKit.panel(self, Rect2(0.0, 0.0, size.x, band - UiKit.PLANE_MARGIN), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	var back: Button = UiKit.button(self, Rect2(_layout.left, _layout.hud_top, UiKit.TOUCH, UiKit.TOUCH), closed.emit)
	Icon.create(back, Vector2(14, 9), "back")
	UiKit.title(self, Vector2(_layout.left + 246.0, _layout.hud_top + 6.0), str(_tree.available(_content)), UiKit.RIGHT)
	Icon.create(self, Vector2(_layout.left + 255.0, _layout.hud_top + 10.0), "ruby")
	_add_panel()


func _draw() -> void:
	var paper: SpriteSheet = SpriteSheet.find("stops/paper")
	for y: int in ceili(size.y / paper.frame_size.y):
		for x: int in ceili(size.x / paper.frame_size.x):
			paper.draw(self, 0, Vector2(x, y) * paper.frame_size + paper.pivot)


func _add_route() -> void:
	for i: int in mini(_content.voyage.size(), STOPS.size()) - 1:
		# From one side of a stop to below the next one, on the same side.
		var side: float = signf(STOPS[i + 1].x - STOPS[i].x)
		var from: Vector2 = _stop_at(i) + Vector2(side * 58.0, side * 7.0 + 3.0)
		var to: Vector2 = _stop_at(i + 1) + Vector2(side * 46.0, 44.0)
		var bend := Vector2(to.x - side * 3.0, from.y - 6.0)
		for step: int in ROUTE_DOTS:
			var t: float = step / (ROUTE_DOTS - 1.0)
			UiKit.silhouette(Icon.create(self, from.lerp(bend, t).lerp(bend.lerp(to, t), t).round(), "stops/dot"), Palette.WOOD)


func _panel_top() -> float:
	return minf(_layout.panel.position.y + 6.0, size.y - PANEL_HEIGHT)


func _stop_at(index: int) -> Vector2:
	return _on_chart(STOPS[index])


func _on_chart(place: Vector2) -> Vector2:
	var top: float = _layout.hud_top + Hud.HEIGHT
	return Vector2(_layout.left + place.x, top + place.y * (_panel_top() - top)).round()


## Lit by a gold ring when some node can be bought.
func _add_tree() -> void:
	const SIZE := Vector2(64, 60)
	var button: Button = UiKit.button(self, Rect2(_on_chart(TREE) - Vector2(32, 26), SIZE), tree_pressed.emit)
	var middle := Vector2(32, 26)
	Icon.create(button, middle, "tree/leaves_midgard", "idle")
	if _content.yggdrasil.keys().any(func(id: String) -> bool: return _tree.refusal(_content, id) == WorldTree.OK):
		Icon.create(button, middle, "tree/chosen")
	Icon.create(button, middle, "tree/node", "owned")
	Icon.create(button, middle, "tree/node_sacred_oak")
	var label: Label = UiKit.line(button, middle + Vector2(0, 26), tr("ui.yggdrasil"), UiKit.CENTER)
	label.add_theme_font_override("font", UiKit.SKALD_PLAIN)
	label.add_theme_color_override("font_color", Palette.WOOD_DARK)


func _add_stop(index: int) -> void:
	var id: String = _content.voyage[index]
	var is_open: bool = _progress.is_open(_content, id)
	var button: Button = UiKit.button(self, Rect2(_stop_at(index) - STOP_SIZE / 2.0, STOP_SIZE), _pick_stop.bind(id))
	var middle: Vector2 = STOP_SIZE / 2.0
	Icon.create(button, middle, "stops/" + id + ("" if is_open else "_closed"))
	if not is_open:
		Icon.create(button, middle + Vector2(0, LOCK_Y), "lock")
		var text: String = tr("level.%s.name" % id if _content.levels.has(id) else "ui.coming")
		var label: Label = UiKit.line(button, middle + Vector2(0, COMING_Y), text, UiKit.CENTER)
		label.add_theme_font_override("font", UiKit.SKALD_PLAIN)
		label.add_theme_color_override("font_color", Palette.WOOD_DARK)
		return
	for i: int in Difficulty.ALL.size():
		var flag: Icon = Icon.create(button, middle + Vector2((i - 1) * 18.0, FLAGS_Y), "won")
		if not _progress.has(id, Difficulty.ALL[i], Progress.WON):
			UiKit.silhouette(flag, Palette.WOOD)
	if id == level:
		_here = Icon.create(button, middle + Vector2(-2, HERE_Y), "stops/here")


func _add_panel() -> void:
	var top: float = _panel_top()
	UiKit.panel(self, Rect2(0.0, top + UiKit.PLANE_MARGIN, size.x, size.y - top), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	var page := Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.position = Vector2(_layout.left, top)
	add_child(page)
	_title = UiKit.title(page, Vector2(BattleLayout.WIDTH / 2.0, 8), tr("level.%s.name" % level), UiKit.CENTER)
	var suggested: String = _progress.suggested(_content, level)
	for i: int in Difficulty.ALL.size():
		_add_card(page, i, Difficulty.ALL[i] == suggested)


func _add_card(page: Control, index: int, is_gold: bool) -> void:
	var difficulty: String = Difficulty.ALL[index]
	var is_open: bool = _progress.is_open(_content, level, difficulty)
	var left: float = 4.0 + index * CARD_STEP
	var style: String = "GoldButton" if is_gold else ("SoftButton" if is_open else "")
	var card: Button = UiKit.button(page, Rect2(Vector2(left, CARD_TOP), CARD), _pick_difficulty.bind(difficulty), style)
	var flames: Icon = Icon.create(card, Vector2(43, 12), "level_" + difficulty, "on_gold" if is_gold else "idle")
	var text: Label = UiKit.line(card, Vector2(43, 26), tr("difficulty." + difficulty), UiKit.CENTER)
	if is_gold:
		text.add_theme_font_override("font", UiKit.SKALD_PLAIN)
		text.add_theme_color_override("font_color", Palette.INK)
	if not is_open:
		UiKit.dim(flames, true)
		text.modulate = Palette.STONE
		Icon.create(card, Vector2(76, 25), "lock")
	for mark: String in PRIZE_ROWS:
		var y: float = PRIZE_ROWS[mark]
		if _progress.has(level, difficulty, mark):
			Icon.create(page, Vector2(left + 43.0, y), mark)
			continue
		UiKit.dim(Icon.create(page, Vector2(left + 23.0, y), mark), true)
		var prize: Label = UiKit.title(page, Vector2(left + 34.0, y - 3.0), "+%d" % _content.rules["rubies"][difficulty][mark])
		prize.modulate = Color.WHITE if is_open else Palette.STONE
		UiKit.dim(Icon.create(page, Vector2(left + 60.0, y + 1.0), "ruby"), not is_open)


func _pick_stop(id: String) -> void:
	if not _progress.is_open(_content, id):
		_sounds.play("ui_error")
		return
	level = id
	_sounds.play("ui_tap")
	_build()


func _pick_difficulty(difficulty: String) -> void:
	if _progress.is_open(_content, level, difficulty):
		_sounds.play("ui_open")
		chosen.emit(level, difficulty)
		return
	var easier: String = Difficulty.ALL[Difficulty.ALL.find(difficulty) - 1]
	_title.text = tr("ui.win_first").format({"difficulty": tr("difficulty." + easier)})
	_sounds.play("ui_error")
