class_name TitleScreen
extends Control
## The first thing on screen: the logo over the fjord and one button. Its touch
## also lets browsers play sounds.

signal finished

const LOGO_CENTER := 92.0
const BUTTON := Vector2(148.0, 39.0)
## Written by the publish workflow only: tells friends which build they tried.
const BUILD_INFO := "res://build_info.json"

var _logo: Icon
var _back: Panel
var _play: Button


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back = UiKit.panel(self, Rect2(), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	_logo = Icon.create(self, Vector2.ZERO, "logo")
	_play = UiKit.button(self, Rect2(), finished.emit, "GoldButton")


func _ready() -> void:
	const BIG := 2 * UiKit.FONT_SIZE
	var text: Label = UiKit.title(_play, Vector2(BUTTON.x / 2.0, 11.0), tr("ui.play"), UiKit.CENTER)
	text.add_theme_font_size_override("font_size", BIG)
	UiKit.on_gold([text])
	if FileAccess.file_exists(BUILD_INFO):
		var info: Variant = JSON.parse_string(FileAccess.get_file_as_string(BUILD_INFO))
		if info is Dictionary:
			var version: Label = UiKit.line(_play, Vector2(BUTTON.x / 2.0, BUTTON.y + 4.0), str(info.get("version", "")), UiKit.CENTER)
			version.modulate.a = 0.6


func arrange(layout: BattleLayout) -> void:
	size = layout.size
	UiKit.place(_back, Rect2(0.0, layout.panel.position.y + UiKit.PLANE_MARGIN, layout.size.x, layout.size.y - layout.panel.position.y))
	_logo.position = Vector2(layout.left + BattleLayout.WIDTH / 2.0, maxf(layout.field.y, layout.top) + LOGO_CENTER).round()
	var free: Vector2 = Vector2(BattleLayout.WIDTH, BattleLayout.PANEL_HEIGHT) - BUTTON
	UiKit.place(_play, Rect2(layout.panel.position + (free / 2.0).round(), BUTTON))
