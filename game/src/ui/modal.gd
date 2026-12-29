class_name Modal
extends Control
## Sheet that slides over the bottom panel; the battle waits while it is open.
## Subclasses fill `page`, as wide as the game column, with 0 at its top.

## A sheet can open while the player is touching the field: ignore that touch.
const GUARD_SECONDS := 0.35

var body: Panel
var page := Control.new()

var _battle: Battle
var _opened_at: float = 0.0
## How far the sheet goes over the bottom panel.
var _rise: float = 0.0


func setup(battle: Battle) -> void:
	_battle = battle
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body = UiKit.panel(self, Rect2(), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page)
	hide()


func open(rise: float) -> void:
	_rise = rise
	UiKit.clear(page)
	arrange()
	if not visible:
		_opened_at = _battle.real_clock
	show()


func arrange() -> void:
	var panel: Rect2 = _battle.layout.panel
	var top: float = panel.position.y - _rise
	UiKit.place(body, Rect2(0.0, top, _battle.layout.size.x, _battle.layout.size.y - top))
	UiKit.place(page, Rect2(panel.position.x, top, BattleLayout.WIDTH, _rise + BattleLayout.PANEL_HEIGHT))


## Wraps the action of a button.
func guarded(action: Callable) -> Callable:
	return func() -> void:
		if _battle.real_clock - _opened_at >= GUARD_SECONDS:
			action.call()
