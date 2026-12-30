class_name SimActs
extends RefCounted
## What some enemies stop to do on their way, one thing at a time: `Enemy.act` says which
## one, for the rules and for the drawings. The werewolf strikes a pose, and at its end
## the towers around go out ("flex"); ice or a push during the pose spoil it.

const POSE := "pose"


static func step(s: SimState) -> void:
	for enemy: Enemy in s.enemies:
		if not enemy.alive:
			continue
		var data: Dictionary = s.content.enemies[enemy.type]
		if not data["flex"].is_empty():
			_flex(s, enemy, data["flex"])


## True for who stays where it is until it has finished.
static func holds(enemy: Enemy) -> bool:
	return enemy.act != ""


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
