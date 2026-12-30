class_name BattlePanels
extends Control
## Everything in front of the field: top band, bottom panels, notices, speech bubbles
## and the windows that make the battle wait.

var hud := Hud.new()
var home := HomePanel.new()
var tower := TowerPanel.new()
var raft := RaftPanel.new()
var info := InfoPanel.new()
var notice := Notice.new()
var flight := RuneFlight.new()
var shouts := Shouts.new()
var story := Story.new()
var runes := RuneWindow.new()
var discovery := DiscoveryWindow.new()
var end := EndWindow.new()

var _battle: Battle
var _band: Panel
var _back: Panel


func _init(battle: Battle) -> void:
	_battle = battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_band = UiKit.panel(self, Rect2(), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	_back = UiKit.panel(self, Rect2(), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	shouts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in [hud, home, tower, raft, info, flight, notice, shouts, runes, discovery, end, story]:
		add_child(part)
	for part: Control in [hud, home, tower, raft, info, runes, discovery, end, story]:
		part.call("setup", battle)


func arrange(layout: BattleLayout) -> void:
	hud.position = Vector2(layout.left, layout.hud_top)
	UiKit.place(_band, Rect2(0.0, 0.0, layout.size.x, hud.position.y + Hud.HEIGHT - UiKit.PLANE_MARGIN))
	UiKit.place(_back, Rect2(0.0, layout.panel.position.y + UiKit.PLANE_MARGIN, layout.size.x, layout.size.y - layout.panel.position.y))
	for panel: Control in [home, tower, raft, info]:
		panel.position = layout.panel.position
	for window: Modal in [runes, discovery, end]:
		window.arrange()
	notice.arrange(layout)
	story.arrange()


## `now` is real time in seconds.
func refresh(now: float) -> void:
	raft.visible = _battle.selected_raft != SimGrid.NO_CELL
	info.visible = _battle.explained != null
	home.visible = _battle.selected == null and not raft.visible and not info.visible
	tower.visible = _battle.selected != null
	for panel: Control in [hud, home, tower, raft, info]:
		if panel.visible:
			panel.call("refresh")
	notice.advance(now)
	flight.advance(home.bag_place(), now)
	if end.visible:
		end.advance(now)


## A window that the player has to answer or close before going on.
func is_asking() -> bool:
	return runes.visible or discovery.visible
