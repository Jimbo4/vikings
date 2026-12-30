class_name EncyclopediaScreen
extends Screen
## Everything met so far, one page for each family: towers on land, monsters at sea,
## runes on stone. Who has never been met is only a shape. Layout from the scenes
## art/scenes/encyclopedia_*.toml and their compact twins.

signal closed
signal chosen(kind: String, id: String)

const TABS: Array[String] = ["towers", "enemies", "runes"]
const COLUMNS: Array[float] = [45.0, 135.0, 225.0]
const RUNE_COLUMNS: Array[float] = [34.0, 101.0, 168.0, 235.0]
const BAND := 20.0
const NAME_WIDTH := 86.0
const LINE := 12.0
## Two rows of land under each row of towers.
const STRIP := 2 * BattleLayout.CELL

var tab: String

var _content: Content
var _seen: Seen
var _sounds: SoundPlayer
var _layout: BattleLayout
var _figures: Array[Figure] = []
var _sea: TerrainView
## Free space between the band and the tabs.
var _top: float
var _bottom: float


func _init(content: Content, seen: Seen, sounds: SoundPlayer, first_tab: String = "towers") -> void:
	_content = content
	_seen = seen
	_sounds = sounds
	tab = first_tab


func arrange(layout: BattleLayout) -> void:
	_layout = layout
	size = layout.size
	_top = layout.hud_top + BAND
	_bottom = size.y - 46.0 - clampf(size.y - 480.0, 0.0, 12.0)
	_build()


func advance(now: float) -> void:
	_sea.advance(now)
	for figure: Figure in _figures:
		figure.advance(now)


## Kind and id of everything in a family, in the order of the pages.
static func entries(content: Content, family: String) -> Array[Array]:
	var result: Array[Array] = []
	var tables: Dictionary = {"towers": {"tower": content.towers}, "enemies": {"enemy": content.enemies}, "runes": {"rune": content.runes, "bindrune": content.bindrunes}}[family]
	for kind: String in tables:
		for id: String in tables[kind]:
			result.append([kind, id])
	return result


static func tab_of(kind: String) -> String:
	return {"tower": "towers", "enemy": "enemies"}.get(kind, "runes")


## The band at the top, the same for the pages and for the single entries.
static func add_band(parent: Control, layout: BattleLayout, back: Callable) -> void:
	UiKit.panel(parent, Rect2(0.0, 0.0, layout.size.x, layout.hud_top + BAND - UiKit.PLANE_MARGIN), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	var button: Button = UiKit.button(parent, Rect2(layout.left, layout.hud_top, UiKit.TOUCH, UiKit.TOUCH), back)
	Icon.create(button, Vector2(14, 9), "back")
	UiKit.title(parent, Vector2(layout.left + BattleLayout.WIDTH / 2.0, layout.hud_top + 6.0), TranslationServer.translate("encyclopedia.title"), UiKit.CENTER)


func _build() -> void:
	UiKit.clear(self)
	_figures.clear()
	var rows: int = 4 if tab == "enemies" else (5 if tab == "runes" else 3)
	var step: float = floorf((_bottom - _top) / rows)
	if tab == "towers":
		step = floorf(step / BattleLayout.CELL) * BattleLayout.CELL
	var strip: float = _top + roundf((_bottom - _top - 2.0 * step - STRIP) / 3.0)
	_add_sea(strip, step)
	var known: int = 0
	var all: Array[Array] = entries(_content, tab)
	for i: int in all.size():
		var is_known: bool = _seen.has(all[i][0], all[i][1])
		known += int(is_known)
		@warning_ignore("integer_division")
		var place := Vector2(_layout.left + COLUMNS[i % 3], i / 3)
		match all[i][0]:
			"tower":
				_add_tower(all[i][1], is_known, Vector2(place.x, strip + 34.0 + place.y * step))
			"enemy":
				_add_enemy(all[i][1], is_known, Vector2(place.x, _top + (place.y + 1.0) * step - 26.0), step)
			_:
				_add_rune(all[i], i, is_known, step)
	add_band(self, _layout, closed.emit)
	UiKit.title(self, Vector2(_layout.left + 262.0, _layout.hud_top + 6.0), "%d/%d" % [known, all.size()], UiKit.RIGHT)
	UiKit.panel(self, Rect2(0.0, _bottom + UiKit.PLANE_MARGIN, size.x, size.y - _bottom), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	for i: int in TABS.size():
		var button: Button = UiKit.button(self, Rect2(_layout.left + 4.0 + i * 88.0, _bottom + 5.0, 86, 35), _open_tab.bind(TABS[i]), "SoftButton" if TABS[i] == tab else "")
		var text: Label = UiKit.line(button, Vector2(43, 14), tr("encyclopedia." + TABS[i]), UiKit.CENTER)
		text.modulate = Color.WHITE if TABS[i] == tab else Palette.STONE_LIGHT


## The sea, with a strip of land for each row of towers.
func _add_sea(strip: float, step: float) -> void:
	_sea = TerrainView.new()
	var place := BattleLayout.new(_layout.size, Vector2i(11, 15))
	place.field = Vector2(_layout.left + 3.0, strip - BattleLayout.CELL)
	var map: Array[String] = []
	for y: int in mini(ceili((size.y - place.field.y) / BattleLayout.CELL) + 1, SimGrid.MAX_HEIGHT):
		var row: int = posmod(y, int(step / BattleLayout.CELL))
		var is_land: bool = tab == "towers" and row in [1, 2] and y < 3.0 * step / BattleLayout.CELL
		map.append(("R" if is_land else ".").repeat(11))
	_sea.shore_rows = 0
	_sea.layout = place
	_sea.show_level(SimGrid.new(map), map)
	add_child(_sea)
	if tab == "runes":
		UiKit.panel(self, Rect2(0.0, _top, size.x, _bottom - _top), Palette.STONE_DARK, UiKit.PLANE_MARGIN)


func _add_tower(id: String, is_known: bool, feet: Vector2) -> void:
	var button: Button = _add_button("tower", id, is_known, Rect2(feet.x - 43.0, feet.y - 52.0, NAME_WIDTH, 88.0))
	_figures.append(Figure.tower(self, feet, id, Color.TRANSPARENT if is_known else Palette.STONE_DARK))
	_add_name(button, "tower", id, is_known, Vector2(feet.x, feet.y + 22.0))


func _add_enemy(id: String, is_known: bool, below: Vector2, step: float) -> void:
	var button: Button = _add_button("enemy", id, is_known, Rect2(below.x - 43.0, below.y + 26.0 - step, NAME_WIDTH, step))
	_figures.append(Figure.enemy(self, below - Vector2(0.0, 20.0), id, _content, Color.TRANSPARENT if is_known else Palette.BLUE_DARK))
	_add_name(button, "enemy", id, is_known, below)


## Runes in two rows of four, then their fusions in rows of three.
func _add_rune(entry: Array, index: int, is_known: bool, step: float) -> void:
	var is_fusion: bool = entry[0] == "bindrune"
	var place: int = index - (_content.runes.size() if is_fusion else 0)
	var columns: Array[float] = COLUMNS if is_fusion else RUNE_COLUMNS
	@warning_ignore("integer_division")
	var row: int = place / columns.size() + (ceili(_content.runes.size() / 4.0) if is_fusion else 0)
	var at := Vector2(_layout.left + columns[place % columns.size()], _top + roundf(step * 0.405) + row * step)
	var width: float = NAME_WIDTH if is_fusion else 66.0
	var button: Button = _add_button(entry[0], entry[1], is_known, Rect2(at.x - width / 2.0, at.y - 20.0, width, minf(step - 4.0, 66.0)))
	# Never the sign of what is still unknown: the same empty shape for all.
	var folder: String = "bindrunes/" if is_fusion else "runes_large/"
	var icon: Icon = Icon.create(self, at, folder + (entry[1] if is_known else ("aurora" if is_fusion else "isa")))
	if not is_known:
		UiKit.silhouette(icon, Palette.INK_SOFT)
		var mark: Label = UiKit.title(self, at - Vector2(0.0, 3.0), "?", UiKit.CENTER)
		mark.add_theme_font_override("font", UiKit.SAGA_PLAIN)
		mark.modulate = Palette.STONE_LIGHT
	_add_name(button, entry[0], entry[1], is_known, at + Vector2(0.0, 15.0 if is_fusion else 20.0))


func _add_button(kind: String, id: String, is_known: bool, rect: Rect2) -> Button:
	var button: Button = UiKit.button(self, rect, _choose.bind(kind, id, is_known))
	button.name = "%s_%s" % [kind, id]
	return button


## The name belongs to its button, but goes over the figure.
func _add_name(button: Button, kind: String, id: String, is_known: bool, at: Vector2) -> void:
	var text: String = tr("%s.%s.name" % [kind, id]) if is_known else "???"
	var lines: int = UiKit.line_count(text, NAME_WIDTH)
	var label: Label = UiKit.paragraph(button, Rect2(Vector2(at.x - NAME_WIDTH / 2.0, at.y) - button.position, Vector2(NAME_WIDTH, lines * LINE)), text, UiKit.CENTER)
	label.z_index = 1
	if not is_known:
		label.modulate = Palette.STONE_LIGHT


func _choose(kind: String, id: String, is_known: bool) -> void:
	if is_known:
		chosen.emit(kind, id)
	else:
		_sounds.play("ui_error")


func _open_tab(new_tab: String) -> void:
	if tab == new_tab:
		return
	tab = new_tab
	_sounds.play("ui_tap")
	_build()
