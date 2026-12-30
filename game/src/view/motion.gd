class_name Motion
extends RefCounted
## Where things are seen: between the last two steps of the simulation, which knows
## only whole steps, and above their shadow for who flies.

## Who flies is drawn this far above its shadow, which is where the simulation has it.
const FLYER_LIFT := 36.0
## Fields of an event that are places of the field.
const PLACES: Array[String] = ["pos", "from", "to"]

var layout: BattleLayout
var simulation: Simulation
var clock: float = 0.0
## Progress between the last two simulation steps.
var blend: float = 1.0
## Id -> place before the last step.
var previous: Dictionary[int, Vector2] = {}

## Enemies before the last step: the simulation forgets at once who arrives.
var _seen: Array[Enemy] = []
## Places of who flies, gathered once for each tick: there are many events.
var _air: Dictionary[Vector2, bool] = {}
var _air_tick: int = -1


func show_match(new_simulation: Simulation) -> void:
	simulation = new_simulation
	previous.clear()
	_seen.clear()
	_air_tick = -1


## To call right before each simulation step.
func remember() -> void:
	previous.clear()
	_seen.assign(simulation.state.enemies)
	for enemy: Enemy in simulation.state.enemies:
		previous[enemy.id] = enemy.pos
	for shot: Projectile in simulation.state.projectiles:
		previous[shot.id] = shot.pos
	for tower: Tower in simulation.state.towers:
		for eagle: Eagle in tower.eagles:
			previous[eagle.id] = eagle.pos


## An enemy that has just arrived, or what is left of a serpent.
func pieces_of(id: int) -> Array[Enemy]:
	var found: Array[Enemy] = _seen.filter(func(enemy: Enemy) -> bool: return enemy.id == id)
	if found.is_empty() or found[0].serpent == null:
		return found
	return _seen.filter(func(enemy: Enemy) -> bool: return enemy.serpent == found[0].serpent and enemy.hp > 0.0)


## A guided shot lands a little before its target.
func _is_near_flyer(pos: Vector2) -> bool:
	for place: Vector2 in _air:
		if place.distance_squared_to(pos) <= SimCombat.HIT_DISTANCE * SimCombat.HIT_DISTANCE:
			return true
	return false


## The same event with its places on the body of who flies, not on its shadow.
func raised(event: Dictionary) -> Dictionary:
	if _air_tick != simulation.state.tick:
		_air_tick = simulation.state.tick
		_air.clear()
		for enemy: Enemy in _seen + simulation.state.enemies:
			if enemy.layer == Enemy.LAYER_FLYING:
				_air[enemy.pos] = true
	if _air.is_empty():
		return event
	var result: Dictionary = event
	for key: String in PLACES:
		if event.get(key) is Vector2 and (_air.has(event[key]) or event["type"] == "impact" and _is_near_flyer(event[key])):
			if is_same(result, event):
				result = event.duplicate()
			result[key] = event[key] - Vector2(0.0, FLYER_LIFT / BattleLayout.FIELD_CELL)
	return result


func between(id: int, pos: Vector2) -> Vector2:
	return layout.to_canvas(previous.get(id, pos).lerp(pos, blend))
