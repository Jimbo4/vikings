extends RefCounted
## Laboratory measures for sets of runes, shared by rune_lab.gd and the tests.

const Together := preload("res://tests/qa/together.gd")
const SECONDS := 20
## Early enough for the whole wave, too late for a second one within SECONDS.
const FIRST_CHARGE := 0.9
const TOWER_CELL := Vector2i(4, 6)
const AHEAD := Vector2(4.5, 5.0)
const TOUGH: Dictionary = {"hp": 1000000.0}
## A sum may lose this much to chance.
const TOLERANCE := 0.95
## Where enemies move, chance weighs more.
const STREAM_TOLERANCE := 0.9
## At a single speed the shots may fall in step with the enemies: their average tells
## the runes from chance, and does not change with the data of the enemies.
const STREAM_SPEEDS: Array[float] = [0.9, 1.0, 1.1, 1.2, 1.3]
## Health of the enemies that can fall, in the scene "mortal".
const FRAIL := 40.0
const DIFFERENCE := 0.1
## A longer range than any rune but Ansuz gives.
const FAR := 1.6
const MEASURES: Array[String] = ["damage", "struck", "control"]
## Event that proves each effect: [type, field, value].
const PROOFS: Dictionary = {
	"kenaz": ["status_applied", "status", "burning"],
	"isa": ["status_applied", "status", "chilled"],
	"thurisaz": ["damage", "source", "lightning"],
	"hagalaz": ["impact", "kind", "shard"],
	"laguz": ["status_applied", "status", "wet"],
}

var results: Dictionary = {}
var _content: Content
## Grade of the towers that are measured.
var _grade: int
var _jobs: Array[Dictionary] = []


func _init(content: Content, grade: int = 1) -> void:
	_content = content
	_grade = grade


static func attackers(content: Content) -> Array[String]:
	var result: Array[String] = []
	for tower: String in content.towers:
		if not content.towers[tower]["attack"].is_empty():
			result.append(tower)
	return result


## Every set up to `largest` runes with at most 2 equal ones, the empty one first.
static func sets(content: Content, largest: int) -> Array[Array]:
	var found: Array[Array] = [[]]
	for rune: String in content.runes:
		for base: Array in found.duplicate():
			for copies: int in range(1, content.runes[rune]["levels"].size() + 1):
				var bigger: Array = base.duplicate()
				for i: int in copies:
					bigger.append(rune)
				if bigger.size() <= largest:
					found.append(bigger)
	return found


static func key(tower: String, runes: Array) -> String:
	return tower + ":" + "+".join(runes)


func run(largest: int, towers: Array[String] = attackers(_content)) -> void:
	for tower: String in towers:
		for runes: Array in sets(_content, largest):
			# The scene "mortal" compares a set with a longer range to the same without it.
			var farther: bool = runes.any(func(rune: String) -> bool: return _content.runes[rune]["effect"] == "reach")
			_jobs.append({"tower": tower, "runes": runes, "mortal": farther or runes.size() < largest})
	Together.run(_work, _jobs.size(), _firsts())
	for job: Dictionary in _jobs:
		results[key(job["tower"], job["runes"])] = job


## The first job with each tower, each rune and each bindrune: together they reach every effect.
func _firsts() -> Array[int]:
	var firsts: Array[int] = []
	var seen: Dictionary = {}
	for i: int in _jobs.size():
		var runes: Array[String] = []
		runes.assign(_jobs[i]["runes"])
		for part: String in [_jobs[i]["tower"]] + runes + ShotProfile.bindrunes_of(_content, runes):
			if not seen.has(part):
				seen[part] = true
				if not firsts.has(i):
					firsts.append(i)
	return firsts


## One line for each broken condition of "Regola della somma" in qa/plan.md.
func problems() -> PackedStringArray:
	var found: PackedStringArray = []
	for id: String in results:
		var result: Dictionary = results[id]
		var runes: Array = result["runes"]
		for rune: String in runes:
			if not result["effects"].has(rune) and runes.find(rune) >= 0:
				found.append("%s: the effect of %s is missing" % [id, rune])
		if result["peak"] > _content.rules["max_projectiles"] or result["generation"] > _content.rules["max_generations"]:
			found.append("%s: %d shots, generation %d" % [id, result["peak"], result["generation"]])
		if result["shots_left"] > 0:
			found.append("%s: %d shots still flying 10 s after the last attack" % [id, result["shots_left"]])
		if runes.size() < 2:
			continue
		for rune: String in _content.runes:
			if runes.has(rune):
				var without: Array = runes.duplicate()
				without.erase(rune)
				_compare(found, id, result, rune, results[key(result["tower"], without)])
	return found


## The set against the same set without one rune: never worse, somewhere different.
func _compare(found: PackedStringArray, id: String, whole: Dictionary, rune: String, part: Dictionary) -> void:
	var different: bool = whole["reach"] > part["reach"] or whole["wait"] < part["wait"]
	# A longer range keeps a tower on the enemy closest to the shore. In a row where nobody
	# falls that takes hits from the others: only one where they fall tells if it is a loss.
	var farther: bool = whole["reach"] > part["reach"]
	for scene: String in whole["scenes"]:
		if scene == ("stream" if farther else "mortal"):
			continue
		# Who has fallen is neither slowed nor struck again: there only the damage counts.
		for measure: String in MEASURES if scene != "mortal" else (["damage"] as Array[String]):
			var now: float = whole["scenes"][scene][measure]
			var before: float = part["scenes"][scene][measure]
			var tolerance: float = STREAM_TOLERANCE if scene in ["stream", "mortal"] else TOLERANCE
			if now < before * tolerance and not _is_no_loss(scene, measure, whole["scenes"][scene], part["scenes"][scene]):
				found.append("%s: %s in scene %s falls to %d%% by adding %s" % [id, measure, scene, roundi(100.0 * now / before), rune])
			different = different or absf(now - before) > DIFFERENCE * before
	if not different:
		found.append("%s: adding %s changes nothing" % [id, rune])


## Enemies held back come later within reach, and a longer reach stays longer on the
## same one: fewer are struck, and it is no loss. Where they fall, a tower that stays on the
## same one sets fewer on fire: it is no loss either, when it stops as many.
static func _is_no_loss(scene: String, measure: String, now: Dictionary, before: Dictionary) -> bool:
	match scene:
		"stream":
			return now["control"] > before["control"] * (1.0 + DIFFERENCE) or (measure == "struck" and now["damage"] >= before["damage"] * TOLERANCE)
		"mortal":
			return now["fallen"] >= before["fallen"]
	return false


func _work(index: int) -> void:
	var job: Dictionary = _jobs[index]
	var runes: Array[String] = []
	runes.assign(job["runes"])
	var plain: ShotProfile = ShotProfile.build(_content, job["tower"], _grade, [])
	var inscribed: ShotProfile = ShotProfile.build(_content, job["tower"], _grade, runes)
	job["reach"] = inscribed.attack_range
	job["wait"] = inscribed.cooldown_ticks
	# These change the shot itself, no event tells them.
	job["effects"] = []
	if inscribed.damage > plain.damage:
		job["effects"].append("uruz")
	if inscribed.seeks and (inscribed.attack_range > plain.attack_range or inscribed.cooldown_ticks < plain.cooldown_ticks):
		job["effects"].append("raidho")
	# A tower that already sees everything charges in less time instead.
	if inscribed.attack_range > plain.attack_range * FAR or (is_inf(plain.attack_range) and inscribed.cooldown_ticks < plain.cooldown_ticks):
		job["effects"].append("ansuz")
	job["scenes"] = {}
	job["peak"] = 0
	job["generation"] = 0
	job["shots_left"] = 0
	for scene: String in ["single", "group", "row", "stream", "mortal", "serpent"]:
		if scene == "mortal" and not job["mortal"]:
			continue
		var speeds: Array[float] = STREAM_SPEEDS if scene in ["stream", "mortal"] else ([0.0] as Array[float])
		var sum: Dictionary = {}
		for speed: float in speeds:
			var measured: Dictionary = _measure(job, scene, speed)
			for measure: String in MEASURES + (["fallen"] as Array[String]):
				sum[measure] = sum.get(measure, 0.0) + float(measured[measure]) / speeds.size()
		job["scenes"][scene] = sum


func _measure(job: Dictionary, scene: String, speed: float) -> Dictionary:
	var lab: Simulation = Laboratory.create(_content, 1)
	Laboratory.add_tower(lab, job["tower"], TOWER_CELL, job["runes"], _grade)
	# A tower that gathers its strength strikes at once, or its wave would come too late to
	# show what a rune does.
	var tower: Tower = lab.state.towers[-1]
	if "charge" in tower:
		tower.set("charge", FIRST_CHARGE)
	_populate(lab, scene, _content.towers[job["tower"]]["attack"]["targets"].has("floating"), speed)
	var control: float = 0.0
	var volley: int = 0
	var damage: float = 0.0
	var struck: Dictionary = {}
	var effects: Dictionary = {}
	for tick: int in SECONDS * SimState.TICK_RATE:
		var before: Dictionary = {}
		for enemy: Enemy in lab.state.enemies:
			before[enemy.id] = enemy.remaining
		lab.step()
		for enemy: Enemy in lab.state.enemies:
			control += _slowdown(enemy, before[enemy.id])
		for event: Dictionary in lab.take_events():
			match event["type"]:
				"damage":
					damage += event["amount"]
					struck[event["enemy"]] = true
				"shot_fired":
					volley = maxi(volley, event["projectiles"].size())
			for rune: String in PROOFS:
				var proof: Array = PROOFS[rune]
				if event["type"] == proof[0] and event[proof[1]] == proof[2]:
					effects[rune] = true
	if volley > 1:
		effects["berkano"] = true
	for rune: String in effects:
		if not job["effects"].has(rune):
			job["effects"].append(rune)
	job["peak"] = maxi(job["peak"], lab.state.stats.peak_projectiles)
	job["generation"] = maxi(job["generation"], lab.state.stats.highest_generation)
	var fallen: int = lab.state.stats.kills_by_tower.get(job["tower"], 0)
	# G-08: once the tower stops, everything must fade out.
	lab.state.towers.clear()
	lab.step(10 * SimState.TICK_RATE)
	job["shots_left"] = maxi(job["shots_left"], lab.state.projectiles.size())
	return {"damage": damage, "struck": struck.size(), "control": control, "fallen": fallen}


## Share of its way that an enemy lost in this tick, whatever the cause: more than 1
## when it goes back. For motionless ones only the statuses can tell.
static func _slowdown(enemy: Enemy, remaining_before: float) -> float:
	if enemy.speed > 0.0:
		return maxf(1.0 - (remaining_before - enemy.remaining) / enemy.speed, 0.0)
	return 1.0 if enemy.has_status("frozen") else enemy.chill_slow


## Boats, or fliers for the towers that cannot hit boats.
func _populate(lab: Simulation, scene: String, boats: bool, speed: float) -> void:
	var still: Dictionary = TOUGH.merged({"speed": 0.0})
	var small: String = "skiff" if boats else "hel_raven"
	match scene:
		"single":
			Laboratory.add_enemy(lab, small, AHEAD, still)
		"group":
			for offset: Vector2 in [Vector2.ZERO, Vector2(0.7, 0.2), Vector2(-0.8, 0.1), Vector2(0.2, -0.9)]:
				Laboratory.add_enemy(lab, small, AHEAD + offset, still)
		"row":
			for i: int in 8:
				Laboratory.add_enemy(lab, small, AHEAD + Vector2(0.9 * (i - 3), 0.0), still)
		"serpent":
			var head: Enemy = Laboratory.add_enemy(lab, "sea_serpent" if boats else "hel_drake", AHEAD, still)
			# Always on the surface: when it dives would count more than the runes.
			head.dive_down = 0
		"stream", "mortal":
			# Enemies that go past the tower: slowdowns and misses count here.
			for i: int in 10:
				Laboratory.add_enemy(lab, small, Vector2(3.5, 0.5 - 0.9 * i), {"speed": speed, "hp": FRAIL if scene == "mortal" else TOUGH["hp"]})
