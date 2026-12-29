class_name EventSounds
extends RefCounted
## Which sound goes with each event of the simulation. Ids are made from the fields
## of the event, so new towers, enemies and zones need no code.


static func id_for(event: Dictionary, simulation: Simulation) -> String:
	match event["type"]:
		"shot_fired":
			for tower: Tower in simulation.state.towers:
				if tower.id == event["tower"]:
					return "fire_" + tower.type
			return ""
		"impact":
			return "hit_" + event["kind"] if event["hits"] > 0 or _lands_loudly(event["kind"], simulation) else ""
		"enemy_killed":
			var is_piece: bool = event["part"] in [Serpent.BODY, Serpent.TAIL]
			return "kill_" + event["enemy_type"] + ("_part" if is_piece else "")
		"status_applied":
			return "status_" + event["status"]
		"zone_added":
			return "zone_" + event["kind"]
		"reaction":
			return event["reaction"]
		"frozen_burst":
			return "shatter"
		"placement_undone":
			return "ui_close"
	return event["type"]


## Shots with an area are heard on the water too.
static func _lands_loudly(kind: String, simulation: Simulation) -> bool:
	var towers: Dictionary = simulation.state.content.towers
	return towers.has(kind) and towers[kind]["attack"].get("area", 0.0) > 0.0
