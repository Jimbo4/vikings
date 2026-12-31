class_name BattlePanels
extends Control
## Everything in front of the field: bottom panels, notices, speech bubbles
## and the windows that make the battle wait.

var hud := Hud.new()
var pause := PausePanel.new()
var home := HomePanel.new()
var tower := TowerPanel.new()
var raft := RaftPanel.new()
var info := InfoPanel.new()
var boss := BossBar.new()
var notice := Notice.new()
var flight := RuneFlight.new()
var shouts := Shouts.new()
var tutorial := TutorialHand.new()
var story := Story.new()
var runes := RuneWindow.new()
var discovery := DiscoveryWindow.new()
var end := EndWindow.new()

var _battle: Battle
var _back: Panel


func _init(battle: Battle) -> void:
	_battle = battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back = UiKit.panel(self, Rect2(), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	shouts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in [boss, home, hud, tower, raft, info, pause, flight, notice, shouts, tutorial, runes, discovery, end, story]:
		add_child(part)
	for part: Control in [boss, home, hud, tower, raft, info, pause, tutorial, runes, discovery, end, story]:
		part.call("setup", battle)


func arrange(layout: BattleLayout) -> void:
	hud.position = layout.panel.position + Vector2(0.0, roundf(layout.gap / 3.0))
	home.arrange(layout)
	boss.arrange(layout)
	pause.arrange(layout)
	UiKit.place(_back, Rect2(0.0, layout.panel.position.y + UiKit.PLANE_MARGIN, layout.size.x, layout.size.y - layout.panel.position.y))
	for panel: Control in [tower, raft, info]:
		panel.position = layout.panel.position
	for window: Modal in [runes, discovery, end]:
		window.arrange()
	notice.arrange(layout)
	tutorial.arrange()
	story.arrange()


## `now` is real time in seconds.
func refresh(now: float) -> void:
	pause.visible = _battle.paused
	raft.visible = not pause.visible and _battle.selected_raft != SimGrid.NO_CELL
	tower.visible = not pause.visible and _battle.selected != null
	info.visible = not pause.visible and (_battle.explained != null or _battle.wave_explained)
	home.visible = not (pause.visible or raft.visible or tower.visible or info.visible)
	hud.visible = home.visible
	for panel: Control in [home, hud, tower, raft, info, pause]:
		if panel.visible:
			panel.call("refresh")
	boss.advance(now)
	notice.advance(now)
	flight.advance(home.bag_place(), now)
	tutorial.advance(now)
	if end.visible:
		end.advance(now)


## True on the open card of the bottom panel, also where it goes over the beach.
func covers(pos: Vector2) -> bool:
	if pos.y >= _battle.layout.panel.position.y:
		return true
	return tower.visible and tower.over_the_beach().has_point(pos - tower.position) or info.visible and info.over_the_beach().has_point(pos - info.position)


## A window that the player has to answer or close before going on.
func is_asking() -> bool:
	return runes.visible or discovery.visible


## Somebody is speaking, or something has just been said.
func is_telling() -> bool:
	return story.visible or notice.visible or not shouts.is_silent()
