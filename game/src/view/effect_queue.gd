class_name EffectQueue
extends RefCounted
## Short animations started by the events of the simulation.

const REACTIONS: Dictionary = {"shatter": "shatter", "flash_freeze": "frost_burst"}
const BOLT_SECONDS := 0.22
const STARE_SECONDS := 0.3
## Place of the eyes of an idol above the centre of its cell, in cells.
const STARE_EYES := Vector2(0.0, 0.5)
## A bottle over the tower that drinks it, in cells above its centre, and how far it turns.
const BOTTLE := Vector2(0.0, 34.0 / 32.0)
const TILT := deg_to_rad(125.0)
const TILT_SECONDS := 0.35
const LIMIT := 120
const BLAST_FLAMES := 6
## Grey spark of a hit on a crust of ice.
const SPARK := Palette.STONE_LIGHT

## Colour of the ring of a horn, from its first rune that has one.
const WAVE_TINTS: Dictionary = {
	"kenaz": Palette.FIRE, "isa": Palette.ICE, "thurisaz": Palette.SPARKS, "hagalaz": Palette.STONE_LIGHT, "laguz": Palette.TIDE,
}
## Radius of the ring in its first frame and growth of the following ones, in pixels.
const WAVE_START := 16.0
const WAVE_GROWTH := 9.0

var _items: Array[Dictionary] = []


func clear() -> void:
	_items.clear()


func add(sprite: String, pos: Vector2, clock: float, is_grey: bool = false, angle: float = 0.0) -> void:
	var sheet: SpriteSheet = SpriteSheet.find_grey("effects/" + sprite) if is_grey else SpriteSheet.find("effects/" + sprite)
	if _items.size() < LIMIT and sheet != null:
		_items.append({"sheet": sheet, "pos": pos, "start": clock, "tint": SPARK if is_grey else Color.WHITE, "angle": angle})


## One ring for each shot of the volley. It stops at the frame as large as the range.
func _add_waves(tower: Tower, count: int, clock: float) -> void:
	var sheet: SpriteSheet = SpriteSheet.find("effects/horn_wave")
	if sheet == null:
		return
	var tint := Color.WHITE
	for rune: String in tower.profile.runes:
		if WAVE_TINTS.has(rune):
			tint = WAVE_TINTS[rune]
			break
	var frames: int = sheet.animations["play"]["count"]
	var last: int = clampi(ceili((tower.profile.attack_range * BattleLayout.FIELD_CELL - WAVE_START) / WAVE_GROWTH), 0, frames - 1)
	var seconds: float = sheet.duration("play") * (last + 1) / frames
	for i: int in count:
		if _items.size() < LIMIT:
			var start: float = clock + float(i * SimCombat.WAVE_GAP) / SimState.TICK_RATE
			_items.append({"sheet": sheet, "pos": tower.pos, "start": start, "tint": tint, "seconds": seconds})


## The beam from the eyes of an idol to who it is looking at.
func _add_stare(tower: Tower, target: int, clock: float, simulation: Simulation) -> void:
	for enemy: Enemy in simulation.state.enemies:
		if enemy.id == target and _items.size() < LIMIT:
			_items.append({"stare": true, "from": tower.pos - STARE_EYES, "to": enemy.pos, "start": clock, "seconds": STARE_SECONDS})


func add_for_event(event: Dictionary, clock: float, simulation: Simulation) -> void:
	match event["type"]:
		"impact":
			match event["kind"]:
				"catapult", "little_kraken":
					add("splash", event["pos"], clock)
				"war_horn":
					pass
				"brazier":
					add("fire_burst", event["pos"], clock)
				_:
					if event["hits"] > 0:
						add("hit", event["pos"], clock)
		"shot_fired":
			for tower: Tower in simulation.state.towers:
				if tower.id != event["tower"]:
					continue
				if tower.profile.wave and not tower.profile.nova:
					_add_waves(tower, event["projectiles"].size(), clock)
				elif tower.profile.gaze:
					_add_stare(tower, event["target"], clock, simulation)
		"pushed":
			if event["by_water"]:
				add("surge", event["pos"], clock, false, event["way"].angle())
		"reaction":
			if REACTIONS.has(event["reaction"]):
				add(REACTIONS[event["reaction"]], event["pos"], clock)
		"dived", "surfaced":
			add("splash", event["pos"], clock)
		"raft_eaten":
			for cell: Vector2i in event["cells"]:
				add("splash", SimGrid.center(cell), clock)
		"crashed":
			add("frost_burst" if event["slab"] else "splash", event["pos"], clock)
		"spout":
			add("spout", event["pos"], clock)
		"flex":
			add("flex_wave", event["pos"], clock)
		"howl":
			add("howl_wave", event["pos"], clock)
		"heal":
			for place: Vector2 in event["places"]:
				add("heal", place, clock)
		"blast":
			add("fire_burst", event["pos"], clock)
			for i: int in BLAST_FLAMES:
				add("fire_burst", event["pos"] + Vector2.from_angle(TAU * i / BLAST_FLAMES) * event["range"] * 0.6, clock)
		"frozen_burst":
			add("shatter", event["pos"], clock)
		"lightning":
			if _items.size() < LIMIT:
				_items.append({"bolt": true, "from": event["from"], "to": event["to"], "start": clock, "id": event["enemy"]})
		"tower_struck", "carried":
			if _items.size() < LIMIT:
				_items.append({"bolt": true, "from": event["from"], "to": event["to"], "start": clock, "id": event["enemy"]})
		"crust_hit":
			add("frost_burst" if event["left"] == 0 else "hit", event["pos"], clock, event["left"] > 0)
		"enemy_killed" when SpriteSheet.find("effects/%s_sunk" % event["enemy_type"]) != null:
			# What is left of a boss floats there until the end.
			var remains: SpriteSheet = SpriteSheet.find("effects/%s_sunk" % event["enemy_type"])
			_items.append({"sheet": remains, "pos": event["pos"], "start": clock, "tint": Color.WHITE, "seconds": INF, "play": "sink", "then": "hat"})
		"tower_freed":
			var stump: SpriteSheet = SpriteSheet.find("effects/%s_cut" % event["enemy_type"])
			if stump != null:
				_items.append({"sheet": stump, "pos": event["pos"] + ActorsView.TOWER_DROP / BattleLayout.FIELD_CELL, "start": clock, "tint": Color.WHITE,
						"play": "land" if event["side"] == Vector2i.ZERO else "water", "flip": event["side"].x > 0})
		"enemy_killed" when event.get("howls", false):
			# It howls there, and only then it goes down.
			_items.append({"sheet": SpriteSheet.find("effects/%s_last" % event["enemy_type"]), "pos": event["pos"], "start": clock, "tint": Color.WHITE, "play": "last"})
		"enemy_killed" when not simulation.state.content.enemies[event["enemy_type"]]["grips"]:
			var data: Dictionary = simulation.state.content.enemies[event["enemy_type"]]
			# Only boats sink: who swims leaves a splash.
			var swims: bool = not data["dive"].is_empty() or not data["segments"].is_empty() or not data["flex"].is_empty() or not data["howl"].is_empty()
			add("feathers" if data["layer"] == "flying" else ("splash" if swims else "sink"), event["pos"], clock)
		"tower_built":
			var in_water: bool = simulation.state.content.towers[event["tower_type"]]["in_water"]
			add("splash" if in_water else "dust", SimGrid.center(event["cell"]), clock)
		"potion_poured":
			var bottle: Dictionary = {"sheet": SpriteSheet.find("potions/" + event["potion"]), "pos": event["pos"] - BOTTLE, "start": clock, "tint": Color.WHITE, "play": "idle", "seconds": TILT_SECONDS, "tilt": TILT}
			_items.append(bottle)
			if event["rune"] != "":
				var rune: SpriteSheet = SpriteSheet.find("runes/" + event["rune"])
				_items.append(bottle.merged({"sheet": rune, "pos": bottle["pos"] + DraggedPiece.BOTTLED / BattleLayout.FIELD_CELL, "play": rune.pick(["idle"])}, true))
			add("potion_drunk", event["pos"], clock + TILT_SECONDS)
		"tower_upgraded":
			for tower: Tower in simulation.state.towers:
				if tower.id == event["tower"]:
					add("upgrade", tower.pos, clock)


func draw(canvas: CanvasItem, layout: BattleLayout, clock: float) -> void:
	_items = _items.filter(func(item: Dictionary) -> bool: return clock - item["start"] < _seconds(item))
	for item: Dictionary in _items:
		if item.has("bolt"):
			_draw_bolt(canvas, layout, item, clock)
			continue
		if item.has("stare"):
			var strength: float = 1.0 - (clock - item["start"]) / STARE_SECONDS
			canvas.draw_line(layout.to_canvas(item["from"]), layout.to_canvas(item["to"]), Color(Palette.GOLD, strength), 2.0)
			continue
		if clock < item["start"]:
			continue
		var sheet: SpriteSheet = item["sheet"]
		var animation: String = item.get("play", sheet.pick(["play", "loop"]))
		if item.has("then") and clock - item["start"] >= sheet.duration(animation):
			animation = item["then"]
		sheet.draw(canvas, sheet.frame_at(animation, clock - item["start"]), layout.to_canvas(item["pos"]), item.get("flip", false), item.get("angle", item.get("tilt", 0.0) * (clock - item["start"]) / TILT_SECONDS), item["tint"])


static func _seconds(item: Dictionary) -> float:
	if item.has("bolt"):
		return BOLT_SECONDS
	if item.has("seconds"):
		return item["seconds"]
	var sheet: SpriteSheet = item["sheet"]
	return maxf(sheet.duration(item.get("play", sheet.pick(["play", "loop"]))), 0.1)


static func _draw_bolt(canvas: CanvasItem, layout: BattleLayout, item: Dictionary, clock: float) -> void:
	var from: Vector2 = layout.to_canvas(item["from"])
	var to: Vector2 = layout.to_canvas(item["to"])
	var sheet: SpriteSheet = SpriteSheet.find("effects/arc")
	if sheet == null:
		canvas.draw_line(from, to, Palette.SNOW, 1.0)
		return
	sheet.draw_along(canvas, sheet.frame_at(sheet.pick(["loop"]), clock - item["start"], item["id"]), from, to)
