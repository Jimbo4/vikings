class_name TitleScreen
extends Control
## The first thing on screen: the logo over the fjord and one button. Its touch
## also lets browsers play sounds.

signal finished

const LOGO_CENTER := 92.0
const BUTTON := Vector2(148.0, 39.0)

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


func arrange(layout: BattleLayout) -> void:
	size = layout.size
	UiKit.place(_back, Rect2(0.0, layout.panel.position.y + UiKit.PLANE_MARGIN, layout.size.x, layout.size.y - layout.panel.position.y))
	_logo.position = Vector2(layout.left + BattleLayout.WIDTH / 2.0, maxf(layout.field.y, layout.top) + LOGO_CENTER).round()
	var free: Vector2 = Vector2(BattleLayout.WIDTH, BattleLayout.PANEL_HEIGHT) - BUTTON
	UiKit.place(_play, Rect2(layout.panel.position + (free / 2.0).round(), BUTTON))
