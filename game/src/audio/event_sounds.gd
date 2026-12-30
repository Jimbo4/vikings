class_name EventSounds
extends RefCounted
## Which sound goes with each event of the simulation. Ids are made from the fields
## of the event, so new towers, enemies and zones need no code.


## Metal ring of a hit that the armour stops: a tick of hail, much lower.
const STOPPED := "hit_shard"
const STOPPED_PITCH := 0.65


static func pitch_for(event: Dictionary) -> float:
	return STOPPED_PITCH if event["type"] == "impact" and event["stopped"] else 1.0


static func id_for(event: Dictionary, simulation: Simulation) -> String:
	match event["type"]:
		"shot_fired":
			for tower: Tower in simulation.state.towers:
				if tower.id == event["tower"]:
					return "fire_" + tower.type
			return ""
		"impact":
			if event["stopped"]:
				return STOPPED
			return "hit_" + event["kind"] if event["hits"] > 0 or _lands_loudly(event["kind"], simulation) else ""
		"enemy_killed":
			var is_piece: bool = event["part"] in [Serpent.BODY, Serpent.TAIL]
			var kin: String = simulation.state.content.enemies[event["enemy_type"]]["kin"]
			return "kill_" + (kin if kin != "" else event["enemy_type"]) + ("_part" if is_piece else "")
		"guardian_coming":
			return "wave_started" if event["tower_type"] != "" else event["enemy_type"]
		"tower_wrapped":
			return "tentacle"
		"status_applied":
			return "status_" + event["status"]
		"zone_added":
			return "zone_" + event["kind"]
		"reaction":
			return event["reaction"]
		"pushed":
			return "push" if event["by_water"] else ""
		"tower_struck", "carried":
			return "lightning"
		"crust_hit":
			return "shatter" if event["left"] == 0 else "hit_shard"
		"frozen_burst":
			return "shatter"
		"ice_cracking", "ice_melted":
			return "ice_crack"
		"ice_formed":
			return "ice_form"
		"raft_removed":
			return "tower_sold"
		"rune_found", "rune_taken":
			return "rune_chosen"
		"rune_rerolled":
			return "ui_rotate"
		"placement_undone":
			return "ui_close"
	return event["type"]


## Shots with an area are heard on the water too.
static func _lands_loudly(kind: String, simulation: Simulation) -> bool:
	var towers: Dictionary = simulation.state.content.towers
	return towers.has(kind) and towers[kind]["attack"].get("area", 0.0) > 0.0
