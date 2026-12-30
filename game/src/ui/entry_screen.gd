class_name EntryScreen
extends Screen
## One entry of the Encyclopedia: above the real thing at work, below what there is to
## know. The arrows go to the closest entries already met. Layout from the scenes
## art/scenes/entry_*.toml and their compact twins.

signal closed

const LEFT := 12.0
const WIDTH := 246.0
const LINE := 12.0
const POINT_LEFT := 24.0
const LAYER_STEP := 84.0
const FUSION_STEP := 86.0
const FUSION_NAME := 51.0
## Panel of a common entry on the shortest screens, and how much it grows on the others.
const PANEL := 145.0
const PANEL_GROWTH := 24.0
## The tower stands a little above the middle of the scene.
const ABOVE_MIDDLE := 15.0

var kind: String
var id: String

var _content: Content
var _seen: Seen
var _sounds: SoundPlayer
var _layout: BattleLayout
var _scene: EntryScene
var _ring: Control


func _init(content: Content, seen: Seen, sounds: SoundPlayer, new_kind: String, new_id: String) -> void:
	_content = content
	_seen = seen
	_sounds = sounds
	kind = new_kind
	id = new_id


func arrange(layout: BattleLayout) -> void:
	_layout = layout
	size = layout.size
	_build()


func advance(now: float) -> void:
	_scene.advance(now)


func _build() -> void:
	UiKit.clear(self)
	var page := Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Texts wrap only inside the tree, where they find their font.
	add_child(page)
	var height: float = maxf(_fill(page) + 6.0, PANEL + clampf(size.y - 480.0, 0.0, PANEL_GROWTH))
	var top: float = size.y - height
	var band: float = _layout.hud_top + EncyclopediaScreen.BAND
	var middle: float = floorf((band + top) / 2.0)
	_scene = EntryScene.new(_content, kind, id, _layout, middle - ABOVE_MIDDLE, top)
	add_child(_scene)
	_ring = Control.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	add_child(_ring)
	EncyclopediaScreen.add_band(self, _layout, closed.emit)
	for step: int in [-1, 1]:
		if _neighbour(step).is_empty():
			continue
		var left: float = _layout.left + (0.0 if step < 0 else BattleLayout.WIDTH - UiKit.TOUCH)
		var arrow: Button = UiKit.button(self, Rect2(left, middle - UiKit.TOUCH / 2.0, UiKit.TOUCH, UiKit.TOUCH), _turn.bind(step))
		arrow.name = "previous" if step < 0 else "next"
		var icon: Icon = Icon.create(arrow, Vector2(14.0 if step < 0 else UiKit.TOUCH - 14.0, 16.0), "back")
		icon.scale.x = -step
	UiKit.panel(self, Rect2(0.0, top + UiKit.PLANE_MARGIN, size.x, height), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	page.position = Vector2(_layout.left, top)
	move_child(page, get_child_count() - 1)


func _draw_ring() -> void:
	for dot: Vector2 in _scene.ring():
		_ring.draw_rect(Rect2(dot - Vector2.ONE, Vector2.ONE * 2.0), Palette.SNOW)


## Writes everything and returns the height that it takes.
func _fill(page: Control) -> float:
	UiKit.title(page, Vector2(LEFT, 9), tr("%s.%s.name" % [kind, id]))
	var y: float = 24.0
	match kind:
		"tower":
			_add_number(page, 253.0, "coin", _content.towers[id]["cost"])
			y = _add_layers(page, y, _content.towers[id]["attack"]["targets"])
		"enemy":
			var data: Dictionary = _content.enemies[id]
			_add_number(page, 253.0, "viking", data["vikings"])
			_add_number(page, 219.0, "coin", data["gold"])
			y = _add_layers(page, y, [data["layer"]] + ([] if data["dive"].is_empty() else ["submerged"]))
		"bindrune":
			y = _add_ingredients(page, y)
	# In a match the description stands alone, here the points below say the rest.
	var short: String = "%s.%s.short" % [kind, id]
	y = _add_text(page, y, tr(short if tr(short) != short else "%s.%s.desc" % [kind, id]), Color.WHITE) + 3.0
	for tone: String in ["good", "bad"]:
		for i: int in range(1, 4):
			var key: String = "%s.%s.%s.%02d" % [kind, id, tone, i]
			if tr(key) != key:
				y = _add_point(page, y, tr(key), tone == "good")
	if kind == "rune":
		y = _add_fusions(page, y)
		if _seen.has("elite", id):
			var carrier: String = tr("encyclopedia.carried_by").format({"elite": tr("elite.%s.name" % id)})
			y = _add_text(page, y + 2.0, "%s. %s" % [carrier, tr("elite.%s.desc" % id)], Palette.STONE_LIGHT)
	return _add_text(page, y + 4.0, tr("%s.%s.line" % [kind, id]), Palette.SAND)


func _add_text(page: Control, y: float, text: String, tint: Color) -> float:
	var height: float = UiKit.line_count(text, WIDTH) * LINE
	UiKit.paragraph(page, Rect2(LEFT, y, WIDTH, height), text).modulate = tint
	return y + height


func _add_number(page: Control, x: float, icon: String, value: int) -> void:
	Icon.create(page, Vector2(x, 13), icon)
	UiKit.title(page, Vector2(x - 10.0, 9), str(value), UiKit.RIGHT)


func _add_layers(page: Control, y: float, layers: Array) -> float:
	var x: float = LEFT
	for layer: String in LayerMarks.SYMBOLS:
		if layers.has(layer):
			LayerMarks.create(page, Vector2(x + 5.0, y + 4.0), [layer])
			UiKit.line(page, Vector2(x + 15.0, y), tr("layer." + layer)).modulate = Palette.STONE_LIGHT
			x += LAYER_STEP
	return y + 15.0


func _add_point(page: Control, y: float, text: String, is_good: bool) -> float:
	UiKit.title(page, Vector2(LEFT, y), "+" if is_good else "-").modulate = Palette.GREEN if is_good else Palette.RED_LIGHT
	var height: float = UiKit.line_count(text, WIDTH - POINT_LEFT + LEFT) * LINE
	UiKit.paragraph(page, Rect2(POINT_LEFT, y, WIDTH - POINT_LEFT + LEFT, height), text)
	return y + height


## The two runes of a fusion.
func _add_ingredients(page: Control, y: float) -> float:
	Icon.create(page, Vector2(249, 15), "bindrunes/" + id)
	var x: float = LEFT
	for rune: String in _content.bindrunes[id]["runes"]:
		Icon.create(page, Vector2(x + 7.0, y + 6.0), "runes/" + rune)
		UiKit.line(page, Vector2(x + 19.0, y + 3.0), tr("rune.%s.name" % rune)).modulate = Palette.STONE_LIGHT
		x += LAYER_STEP
	return y + 19.0


## Fusions of a rune already discovered: the other rune and what they become.
func _add_fusions(page: Control, y: float) -> float:
	var count: int = 0
	for fusion: String in _content.bindrunes:
		var pair: Array = _content.bindrunes[fusion]["runes"]
		if not pair.has(id) or not _seen.has("bindrune", fusion):
			continue
		var x: float = LEFT + count * FUSION_STEP
		Icon.create(page, Vector2(x + 7.0, y + 12.0), "runes/" + pair[1 - pair.find(id)])
		Icon.create(page, Vector2(x + 27.0, y + 12.0), "bindrunes/" + fusion)
		var name_shown: String = tr("bindrune.%s.name" % fusion)
		if UiKit.text_width(name_shown) > FUSION_NAME:
			name_shown = name_shown.get_slice(" ", 0)
		UiKit.line(page, Vector2(x + 40.0, y + 9.0), name_shown)
		count += 1
	return y + 25.0 if count > 0 else y


## The closest entry already met in one direction, on the same page. Empty at the end.
func _neighbour(step: int) -> Array:
	var all: Array[Array] = EncyclopediaScreen.entries(_content, EncyclopediaScreen.tab_of(kind))
	var index: int = all.find([kind, id]) + step
	while index >= 0 and index < all.size():
		if _seen.has(all[index][0], all[index][1]):
			return all[index]
		index += step
	return []


func _turn(step: int) -> void:
	var next: Array = _neighbour(step)
	kind = next[0]
	id = next[1]
	_sounds.play("ui_tap")
	_build()
