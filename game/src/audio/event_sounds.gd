class_name EventSounds
extends RefCounted
## Which sound goes with each event of the simulation. Ids are made from the fields
## of the event, so new towers, enemies and zones need no code.

const STEP_PITCH := 0.12


static func id_for(event: Dictionary, simulation: Simulation) -> String:
	match event["type"]:
		"shot_fired":
			for tower: Tower in simulation.state.towers:
				if tower.id == event["tower"]:
					return "fire_" + tower.type
			return ""
		"impact":
			return "hit_" + event["kind"] if event["hits"] > 0 or _lands_loudly(event["kind"], simulation) else ""
		"enemy_killed" when event.get("howls", false):
			# Its voice comes with the wave.
			return ""
		"enemy_killed":
			var is_piece: bool = event["part"] in [Serpent.BODY, Serpent.TAIL]
			var kin: String = simulation.state.content.enemies[event["enemy_type"]]["kin"]
			return "kill_" + (kin if kin != "" else event["enemy_type"]) + ("_part" if is_piece else "")
		"guardian_coming":
			# Only the bosses that nothing can push have their own voice.
			var has_voice: bool = event["tower_type"] == "" and simulation.state.content.enemies[event["enemy_type"]]["steady"]
			return event["enemy_type"] if has_voice else "wave_started"
		"notch_broken":
			return "notch_break"
		"charge_step":
			for tower: Tower in simulation.state.towers:
				if tower.id == event["tower"]:
					return tower.type + "_step"
			return ""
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
		"raft_placed" when event["melts"]:
			return "ice_form"
		"ice_formed":
			return "ice_form"
		"sliding":
			return "slide"
		"crashed":
			return "crash"
		"gnawing":
			return "gnaw"
		"raft_removed", "raft_eaten":
			return "tower_sold"
		"rune_found", "rune_taken":
			return "rune_chosen"
		"rune_rerolled":
			return "ui_rotate"
		"placement_undone":
			return "ui_close"
	return event["type"]


## Each step of a charge is higher than the one before.
static func pitch_for(event: Dictionary) -> float:
	return 1.0 + STEP_PITCH * (event["step"] - 1) if event["type"] == "charge_step" else 1.0


## Shots with an area are heard on the water too.
static func _lands_loudly(kind: String, simulation: Simulation) -> bool:
	var towers: Dictionary = simulation.state.content.towers
	return towers.has(kind) and towers[kind]["attack"].get("area", 0.0) > 0.0
