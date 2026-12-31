class_name SimActs
extends RefCounted
## What some enemies stop to do on their way, one thing at a time: `Enemy.act` says which
## one, for the rules and for the drawings. The werewolf strikes a pose, and at its end
## the towers around go out ("flex"); ice or a push during the pose spoil it. The
## beaver
## goes the shortest way as if empty rafts were water, and eats those that it meets
## ("gnaws"): a raft is a bait. It never touches one with a tower. The walrus takes aim,
## then slides straight on until a bank or a slab stops it, stunned ("charge").

const POSE := "pose"
const GNAW := "gnaw"
const AIM := "aim"
const SLIDE := "slide"
const STUN := "stun"
## A shorter run is not worth it, in cells.
const SHORTEST_RUN := 2


static func step(s: SimState) -> void:
	for enemy: Enemy in s.enemies:
		if not enemy.alive:
			continue
		var data: Dictionary = s.content.enemies[enemy.type]
		if not data["flex"].is_empty():
			_flex(s, enemy, data["flex"])
		if data["gnaws"] > 0.0:
			_gnaw(s, enemy, data["gnaws"])
		if not data["charge"].is_empty():
			_prepare(s, enemy, data["charge"])


## True for who stays where it is until it has finished.
static func holds(enemy: Enemy) -> bool:
	return enemy.act != "" and enemy.act != SLIDE


## Tiles per tick, before slowdowns.
static func speed_of(s: SimState, enemy: Enemy) -> float:
	return s.content.enemies[enemy.type]["charge"]["speed"] / SimState.TICK_RATE if enemy.act == SLIDE else enemy.speed


## Called in the middle of each cell, when the enemy knows where it goes next. True for
## who stays there, to do something.
static func stops_at_cell(s: SimState, enemy: Enemy) -> bool:
	if meets_raft(s, enemy):
		return true
	var charge: Dictionary = s.content.enemies[enemy.type]["charge"]
	if charge.is_empty() or enemy.act_wait < SimState.ticks(charge["interval"]) or enemy.frozen_ticks > 0 or not _is_good_run(s, enemy):
		return false
	enemy.way = shortest_way(s, enemy)
	_begin(s, enemy, AIM, charge["aim"])
	s.emit("aiming", {"enemy": enemy.id, "pos": enemy.pos})
	return true


## Steps to the shore for an enemy that chooses no route.
static func shortest_way(s: SimState, enemy: Enemy) -> PackedInt32Array:
	if s.content.enemies[enemy.type]["gnaws"] == 0.0:
		return s.grid.field(enemy.size)
	var layer: PackedInt32Array = s.grid.raft.duplicate()
	for i: int in SimGrid.CELLS:
		if layer[i] >= 0 and layer[i] != SimGrid.TAKEN and not _has_tower(s, layer[i]):
			layer[i] = -1
	return s.grid.compute_field(enemy.size, layer)


## True when what is ahead stops it: SimMovement leaves it in the middle of its cell.
static func meets_raft(s: SimState, enemy: Enemy) -> bool:
	return s.content.enemies[enemy.type]["gnaws"] > 0.0 and s.grid.has_raft(enemy.next)


static func _has_tower(s: SimState, raft: int) -> bool:
	return s.towers.any(func(tower: Tower) -> bool: return s.grid.raft_at(tower.cell) == raft)


static func _gnaw(s: SimState, enemy: Enemy, seconds: float) -> void:
	if not s.grid.inside(enemy.next) or not meets_raft(s, enemy):
		if enemy.act == GNAW:
			# The player has taken it away.
			enemy.act = ""
		return
	var raft: int = s.grid.raft_at(enemy.next)
	if _has_tower(s, raft):
		# Built after it had chosen its way: it looks for another one.
		enemy.act = ""
		enemy.way = shortest_way(s, enemy)
		enemy.next = SimGrid.next_cell(enemy.way, enemy.cell, enemy.heading)
		enemy.heading = enemy.next - enemy.cell
	elif enemy.act != GNAW:
		_begin(s, enemy, GNAW, seconds)
		s.emit("gnawing", {"enemy": enemy.id, "pos": enemy.pos, "cells": s.grid.raft_cells(raft)})
	elif enemy.frozen_ticks == 0:
		enemy.act_ticks -= 1
		if enemy.act_ticks == 0:
			enemy.act = ""
			var cells: Array[Vector2i] = s.grid.raft_cells(raft)
			s.grid.remove_raft(raft)
			s.slabs.erase(raft)
			s.emit("raft_eaten", {"enemy": enemy.id, "pos": enemy.pos, "cells": cells})


## Rafts that somebody is eating, and how much of each is gone, from 0 to 1.
static func gnawed(s: SimState) -> Dictionary[int, float]:
	var result: Dictionary[int, float] = {}
	for enemy: Enemy in s.enemies:
		if enemy.act == GNAW and s.grid.has_raft(enemy.next):
			result[s.grid.raft_at(enemy.next)] = 1.0 - float(enemy.act_ticks) / SimState.ticks(s.content.enemies[enemy.type]["gnaws"])
	return result


## A run must leave it closer to the shore: it can never go back and forth for ever.
static func _is_good_run(s: SimState, enemy: Enemy) -> bool:
	var steps: PackedInt32Array = shortest_way(s, enemy)
	var end: Vector2i = enemy.cell
	var length: int = 0
	while steps[SimGrid.index(end)] > 0 and _is_open(s, end + enemy.heading):
		end += enemy.heading
		length += 1
	return length >= SHORTEST_RUN and steps[SimGrid.index(end)] < steps[SimGrid.index(enemy.cell)]


static func _is_open(s: SimState, cell: Vector2i) -> bool:
	return s.grid.inside(cell) and s.grid.is_open_water(SimGrid.index(cell))


## Next cell of who slides: straight on. When there is none it crashes, and stays there.
static func slide_on(s: SimState, enemy: Enemy) -> bool:
	var ahead: Vector2i = enemy.cell + enemy.heading
	if _is_open(s, ahead):
		enemy.next = ahead
		return true
	var slab: int = s.grid.raft_at(ahead)
	if slab >= 0:
		SimIce.strike(s, slab)
		enemy.way = shortest_way(s, enemy)
	_begin(s, enemy, STUN, s.content.enemies[enemy.type]["charge"]["stun"])
	enemy.next = SimGrid.next_cell(enemy.way, enemy.cell, enemy.heading)
	s.emit("crashed", {"enemy": enemy.id, "pos": enemy.pos + Vector2(enemy.heading) * 0.5, "slab": slab >= 0})
	return false


static func _prepare(s: SimState, enemy: Enemy, data: Dictionary) -> void:
	match enemy.act:
		"":
			enemy.act_wait = mini(enemy.act_wait + 1, SimState.ticks(data["interval"]))
		AIM when enemy.frozen_ticks == 0:
			enemy.act_ticks -= 1
			if enemy.act_ticks == 0:
				enemy.act = SLIDE
				enemy.act_since = s.tick
				s.emit("sliding", {"enemy": enemy.id, "pos": enemy.pos})
		STUN:
			enemy.act_ticks -= 1
			if enemy.act_ticks == 0:
				enemy.act = ""
				enemy.heading = enemy.next - enemy.cell


static func _begin(s: SimState, enemy: Enemy, act: String, seconds: float) -> void:
	enemy.act = act
	enemy.act_ticks = SimState.ticks(seconds)
	enemy.act_since = s.tick
	enemy.act_wait = 0


## It keeps the pose ready until there is a tower to impress.
static func _flex(s: SimState, enemy: Enemy, data: Dictionary) -> void:
	var is_upset: bool = enemy.frozen_ticks > 0 or enemy.push_left > 0.0
	if enemy.act == POSE:
		if is_upset:
			enemy.act = ""
			s.emit("pose_broken", {"enemy": enemy.id, "pos": enemy.pos})
			return
		enemy.act_ticks -= 1
		if enemy.act_ticks == 0:
			enemy.act = ""
			var hit: Array[int] = SimAbilities.switch_off(s, enemy.pos, data["range"], data["duration"])
			s.emit("flex", {"enemy": enemy.id, "pos": enemy.pos, "range": data["range"], "towers": hit})
		return
	if is_upset:
		return
	enemy.act_wait += 1
	var wait: float = data["interval"] if enemy.has_posed else data["first"]
	if enemy.act_wait >= SimState.ticks(wait) and not s.grid.is_outside(enemy.pos) and not SimAbilities.awake_near(s, enemy.pos, data["range"]).is_empty():
		enemy.has_posed = true
		_begin(s, enemy, POSE, data["pose"])
		s.emit("posed", {"enemy": enemy.id, "pos": enemy.pos})
