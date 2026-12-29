class_name TitleScreen
extends Screen
## The first thing on screen: the logo over the fjord and one button, or two when
## there is a match to continue. The touch also lets browsers play sounds.

signal play_pressed
signal continue_pressed

const LOGO_CENTER := 92.0
const BUTTON := Vector2(148.0, 39.0)
const SMALL_BUTTON := Vector2(100.0, 39.0)
const GAP := 6.0
## Written by the publish workflow only: tells friends which build they tried.
const BUILD_INFO := "res://build_info.json"

var _logo: Icon
var _back: Panel
## The buttons side by side, as wide as `_width`.
var _row := Control.new()
var _width: float = BUTTON.x


func _init(can_continue: bool, note: String = "") -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back = UiKit.panel(self, Rect2(), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	_logo = Icon.create(self, Vector2.ZERO, "logo")
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_row)
	var left: float = 0.0
	if can_continue:
		var map: Button = UiKit.button(_row, Rect2(Vector2.ZERO, SMALL_BUTTON), play_pressed.emit, "SoftButton")
		UiKit.line(map, Vector2(SMALL_BUTTON.x / 2.0, 16.0), tr("ui.map"), UiKit.CENTER)
		left = SMALL_BUTTON.x + GAP
		_width = left + BUTTON.x
	var main: Button = UiKit.button(_row, Rect2(Vector2(left, 0.0), BUTTON), continue_pressed.emit if can_continue else play_pressed.emit, "GoldButton")
	var text: Label = UiKit.title(main, Vector2(BUTTON.x / 2.0, 11.0), tr("ui.continue" if can_continue else "ui.play"), UiKit.CENTER)
	text.add_theme_font_size_override("font_size", 2 * UiKit.FONT_SIZE)
	UiKit.on_gold([text])
	UiKit.line(_row, Vector2(_width / 2.0, -14.0), note, UiKit.CENTER)
	UiKit.line(_row, Vector2(_width / 2.0, BUTTON.y + 4.0), _version(), UiKit.CENTER).modulate.a = 0.6


func arrange(layout: BattleLayout) -> void:
	size = layout.size
	UiKit.place(_back, Rect2(0.0, layout.panel.position.y + UiKit.PLANE_MARGIN, layout.size.x, layout.size.y - layout.panel.position.y))
	_logo.position = Vector2(layout.left + BattleLayout.WIDTH / 2.0, maxf(layout.field.y, layout.top) + LOGO_CENTER).round()
	var free: Vector2 = Vector2(BattleLayout.WIDTH, BattleLayout.PANEL_HEIGHT) - Vector2(_width, BUTTON.y)
	_row.position = layout.panel.position + (free / 2.0).round()


static func _version() -> String:
	if not FileAccess.file_exists(BUILD_INFO):
		return ""
	var info: Variant = JSON.parse_string(FileAccess.get_file_as_string(BUILD_INFO))
	return str(info.get("version", "")) if info is Dictionary else ""
