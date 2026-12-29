class_name VikingVoices
extends RefCounted
## What is seen and heard when a viking jumps for Valhalla or answers a touch.

## Vikings that jump together do not shout together.
const LEAP_GAP := 0.15

var lines := VikingLines.new()

var _battle: Battle
var _shore: ShoreView
var _feel: ImpactFeel
var _shouts: Shouts


func _init(battle: Battle, field: FieldView, shouts: Shouts) -> void:
	_battle = battle
	_shore = field.shore
	_feel = field.actors.feel
	_shouts = shouts


## `event` is "enemy_leaked".
func jump(event: Dictionary) -> void:
	var leaving: Array = event["vikings"]
	var landing: float = ShoreView.JUMP_SECONDS / _battle.speed
	for i: int in leaving.size():
		var viking: String = leaving[i]
		_shore.jump(viking, event["pos"])
		_battle.sounds.play_later("viking_leap", i * LEAP_GAP)
		_battle.sounds.play_later("valhalla", landing)
		_feel.shake_later(ImpactFeel.SHAKE_MAX, landing)
		var is_last: bool = event["left"] == 0 and i == leaving.size() - 1
		var key: String = VikingLines.LAST_FAREWELL if is_last else lines.next(viking, VikingLines.FAREWELL)
		_shouts.say_farewell(_battle.tr(key), _shore.above_jump(viking, event["pos"]), _bounds())


## A viking on the shore answers. False when there is nobody there.
func touch(pos: Vector2) -> bool:
	var viking: String = _shore.viking_at(pos)
	if viking != "" and _shouts.can_answer():
		_shouts.answer(viking, _battle.tr(lines.next(viking, VikingLines.TAP)), _shore.head_of(viking), _bounds(), _battle.real_clock)
		_battle.sounds.play("ui_tap")
	return viking != ""


## Where bubbles can go: between the top band and the panel.
func _bounds() -> Rect2:
	var layout: BattleLayout = _battle.layout
	var top: float = layout.hud_top + Hud.HEIGHT + 2.0
	return Rect2(layout.left + 2.0, top, BattleLayout.WIDTH - 4.0, layout.panel.position.y - top)
