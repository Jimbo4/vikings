class_name SimActs
extends RefCounted
## What some enemies stop to do on their way, one thing at a time: `Enemy.act` says which
## one, for the rules and for the drawings. The werewolf strikes a pose, and at its end
## the towers around go out ("flex"); ice or a push during the pose spoil it. The beaver
## goes the shortest way as if empty rafts were water, and eats those that it meets
## ("gnaws"): a raft is a bait. It never touches one with a tower.

const POSE := "pose"
const GNAW := "gnaw"


static func step(s: SimState) -> void:
	for enemy: Enemy in s.enemies:
		if not enemy.alive:
			continue
		var data: Dictionary = s.content.enemies[enemy.type]
		if not data["flex"].is_empty():
			_flex(s, enemy, data["flex"])
		if data["gnaws"] > 0.0:
			_gnaw(s, enemy, data["gnaws"])


## True for who stays where it is until it has finished.
static func holds(enemy: Enemy) -> bool:
	return enemy.act != ""


## Steps to the shore for an enemy that chooses no route.
static func shortest_way(s: SimState, enemy: Enemy) -> PackedInt32Array:
	if s.content.enemies[enemy.type]["gnaws"] == 0.0:
		return s.grid.field(enemy.size)
	var layer: PackedInt32Array = s.grid.raft.duplicate()
	for i: int in SimGrid.CELLS:
		if layer[i] >= 0 and not _has_tower(s, layer[i]):
			layer[i] = -1
	return s.grid.compute_field(enemy.size, layer)


## True when what is ahead stops it: SimMovement leaves it in the middle of its cell.
static func meets_raft(s: SimState, enemy: Enemy) -> bool:
	return s.content.enemies[enemy.type]["gnaws"] > 0.0 and s.grid.has_raft(enemy.next)


static func _has_tower(s: SimState, raft: int) -> bool:
	return s.towers.any(func(tower: Tower) -> bool: return s.grid.raft_at(tower.cell) == raft)


static func _gnaw(s: SimState, enemy: Enemy, seconds: float) -> void:
	if not s.grid.inside(enemy.next) or not meets_raft(s, enemy):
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
		if enemy.act == GNAW:
			result[s.grid.raft_at(enemy.next)] = 1.0 - float(enemy.act_ticks) / SimState.ticks(s.content.enemies[enemy.type]["gnaws"])
	return result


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
	if enemy.act_wait >= SimState.ticks(data["interval"]) and enemy.pos.y > 0.0 and not SimAbilities.towers_near(s, enemy.pos, data["range"]).is_empty():
		_begin(s, enemy, POSE, data["pose"])
		s.emit("posed", {"enemy": enemy.id, "pos": enemy.pos})
