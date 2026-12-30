class_name VikingVoices
extends RefCounted
## The vikings that jump for Valhalla or answer a touch: what they say, and the
## sounds and the blow of each jump. News that would spoil a jump wait for its end.

## Events that wait for the explosion, and those that wait for the beam too: a window
## would stop it halfway.
const AFTER_IMPACT: Array[String] = ["tower_unlocked", "match_ended"]
const AFTER_BEAM: Array[String] = ["rune_offered"]

## Who is happy for a notch of a boss, until the next one speaks.
var cheering: String = ""
var arrivals := Arrivals.new()
var lines := VikingLines.new()

var _battle: Battle
var _field: FieldView
var _shouts: Shouts
var _waiting: Array[Dictionary] = []


func _init(battle: Battle, field: FieldView, shouts: Shouts) -> void:
	_battle = battle
	_field = field
	_shouts = shouts
	_field.actors.arrivals = arrivals
	_field.shore.arrivals = arrivals


## `event` is "enemy_leaked".
func jump(event: Dictionary) -> void:
	var leaving: Array = event["vikings"]
	var enemies: Array[Enemy] = _field.actors.motion.pieces_of(event["enemy"])
	var top: float = _field.actors.top_of(enemies)
	arrivals.add(event, enemies, _field.actors.motion.clock)
	for viking: String in leaving:
		var is_last: bool = event["left"] == 0 and viking == leaving[-1]
		var key: String = VikingLines.LAST_FAREWELL if is_last else lines.next(viking, VikingLines.FAREWELL)
		_shouts.say_farewell(viking, _battle.tr(key), _field.shore.above_jump(viking, event["pos"], top), bounds())


## True when the battle has to show the event later: `advance` will hand it back.
func holds_back(event: Dictionary) -> bool:
	if not (event["type"] in AFTER_IMPACT and arrivals.is_before_impact() or event["type"] in AFTER_BEAM and arrivals.is_going_on()):
		return false
	_waiting.append(event)
	return true


## `clock` is the one of the battle. Returns the events that can be shown now.
func advance(clock: float) -> Array[Dictionary]:
	for reached: Dictionary in arrivals.advance(clock):
		match reached["moment"]:
			Arrivals.LEAP:
				_battle.sounds.play("viking_leap")
			Arrivals.IMPACT:
				_blow_up(reached["event"], reached["enemies"], clock)
			Arrivals.BEAM:
				_battle.sounds.play("valhalla")
	var ready: Array[Dictionary] = _waiting.filter(func(event: Dictionary) -> bool:
		return not (arrivals.is_before_impact() if event["type"] in AFTER_IMPACT else arrivals.is_going_on()))
	_waiting = _waiting.filter(func(event: Dictionary) -> bool: return not ready.has(event))
	return ready


## Explosion, shake and sound together, while the enemy disappears.
func _blow_up(event: Dictionary, enemies: Array[Enemy], clock: float) -> void:
	for piece: Enemy in enemies:
		_field.actors.effects.add("fire_burst", piece.pos, clock)
	_field.actors.feel.shake(ImpactFeel.SHAKE_MAX)
	_field.actors.feel.flash()
	_battle.sounds.play(EventSounds.id_for(event.merged({"type": "enemy_killed", "part": ""}, true), _battle.simulation))
	_battle.sounds.play("hit_brazier")


## A viking on the shore answers. False when there is nobody there.
func touch(pos: Vector2) -> bool:
	var viking: String = _field.shore.viking_at(pos)
	if viking != "" and _shouts.can_answer():
		cheering = ""
		_shouts.answer(viking, _battle.tr(lines.next(viking, VikingLines.TAP)), head_of(viking), bounds(), _battle.real_clock)
		_battle.sounds.play("ui_tap")
	return viking != ""


## A notch of a boss is broken: somebody on the shore is safe, and says so.
func cheer() -> void:
	var waiting: Array[String] = _battle.simulation.state.vikings
	if waiting.is_empty() or not _shouts.can_answer():
		return
	cheering = waiting.pick_random()
	_shouts.answer(cheering, _battle.tr(lines.next("all", VikingLines.CHEER)), head_of(cheering), bounds(), _battle.real_clock)


## Where the bubble of who is on the shore points to.
func head_of(viking: String) -> Vector2:
	return _field.shore.head_of(viking)


## Where bubbles can go: between the notch and the panel.
func bounds() -> Rect2:
	var layout: BattleLayout = _battle.layout
	var top: float = layout.top + 2.0
	return Rect2(layout.left + 2.0, top, BattleLayout.WIDTH - 4.0, layout.panel.position.y - top)
