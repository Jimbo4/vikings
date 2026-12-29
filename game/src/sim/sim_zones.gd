class_name SimZones
extends RefCounted
## States of the water cells and the reactions that start from the ground.

## Zones act on the enemies they contain every this many ticks.
const INTERVAL := 5
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]


static func step(s: SimState) -> void:
	var expired: Array[Zone] = []
	for zone: Zone in s.zones:
		zone.ticks_left -= 1
		if zone.ticks_left <= 0:
			expired.append(zone)
		elif (s.tick + zone.id) % INTERVAL == 0:
			_act(s, zone)
	if expired.is_empty():
		return
	s.zones_changed = true
	s.zones = s.zones.filter(func(zone: Zone) -> bool: return zone.ticks_left > 0)
	for zone: Zone in expired:
		s.zones_at[zone.cell_index].erase(zone)
	for zone: Zone in expired:
		s.emit("zone_removed", {"zone": zone.id, "kind": zone.kind, "cell": zone.cell()})
		var next: String = s.content.zones[zone.kind]["becomes"]
		if next != "":
			add(s, next, zone.cell_index, zone.profile)


## Adds or renews a zone. `source` is the shot profile that caused it.
static func add(s: SimState, kind: String, cell_index: int, source: ShotProfile) -> void:
	var dps: float = 0.0
	var hot_steam: Dictionary = source.specials.get("hot_steam", {})
	if hot_steam.get("instead_of") == kind:
		kind = hot_steam["zone"]
		dps = hot_steam["dps"] + source.damage * hot_steam["damage_ratio"]
	var data: Dictionary = s.content.zones[kind]
	if data["element"] == "fire":
		dps = source.burn_dps
	var zone: Zone = find(s, kind, cell_index)
	if zone == null:
		zone = Zone.new()
		zone.id = s.new_id()
		zone.kind = kind
		zone.cell_index = cell_index
		zone.layers = ShotProfile.layer_mask(data["layers"])
		zone.element = data["element"]
		zone.slow = data["slow"]
		zone.surfaces = data["surfaces"]
		zone.wets = data["wets"]
		s.zones.append(zone)
		s.zones_at.get_or_add(cell_index, []).append(zone)
		s.zones_changed = true
		s.emit("zone_added", {"zone": zone.id, "kind": kind, "cell": zone.cell(), "tower_type": source.tower})
	zone.ticks_left = SimState.ticks(data["duration"] * s.boons.zone_time)
	if zone.profile == null or dps > zone.dps:
		zone.dps = dps
		zone.profile = source.for_zone(dps, INTERVAL * 2)


static func find(s: SimState, kind: String, cell_index: int) -> Zone:
	for zone: Zone in s.zones_at.get(cell_index, []):
		if zone.ticks_left > 0 and zone.kind == kind:
			return zone
	return null


## An element reaches the ground: burning sea, conducted lightning, new ice.
static func strike(s: SimState, pos: Vector2, element: String, profile: ShotProfile, amount: float, chain: HitChain, generation: int) -> void:
	var cell_index: int = SimGrid.index_at(pos)
	if cell_index < 0 or not s.grid.is_open_water(cell_index):
		return
	for reaction: Dictionary in s.content.ground_reactions[element]:
		if reaction["ground"] != "water" and find(s, reaction["ground"], cell_index) == null:
			continue
		if reaction["effect"] == "discharge":
			_discharge(s, pos, reaction, profile, amount, chain, generation + 1)
			continue
		if reaction["zone"] == "burning" and profile.specials.has("joined_flames") and find(s, "burning", cell_index) != null:
			_join_flames(s, cell_index, profile)
		s.count_reaction(reaction["id"], pos)
		add(s, reaction["zone"], cell_index, profile)


## Lightning spreads on the water and strikes the boats around, not the fliers.
static func _discharge(s: SimState, pos: Vector2, reaction: Dictionary, profile: ShotProfile, amount: float, chain: HitChain, generation: int) -> void:
	if generation > s.content.rules["max_generations"]:
		return
	s.count_reaction(reaction["id"], pos)
	var radius: float = reaction["radius"] * profile.specials.get("long_discharge", {}).get("radius_factor", 1.0)
	for enemy: Enemy in s.enemies:
		if enemy.alive and enemy.layer != Enemy.LAYER_FLYING and enemy.pos.distance_to(pos) <= radius \
				and enemy.pos != pos and not SimDiving.escapes(enemy, profile) and chain.claim(enemy, generation, reaction["id"]):
			SimEffects.deal_damage(s, enemy, amount * reaction["damage_factor"], reaction["id"], profile, chain, generation)


## Muspell: flames that fall on burning water widen the patch by one cell.
static func _join_flames(s: SimState, cell_index: int, profile: ShotProfile) -> void:
	var cell: Vector2i = SimGrid.cell_of(cell_index)
	for side: Vector2i in SIDES:
		if s.grid.inside(cell + side) and s.grid.is_open_water(SimGrid.index(cell + side)):
			add(s, "burning", SimGrid.index(cell + side), profile)


static func _act(s: SimState, zone: Zone) -> void:
	for enemy: Enemy in s.enemies:
		if not enemy.alive or not (enemy.current_layer() & zone.layers) or SimGrid.index_at(enemy.pos) != zone.cell_index:
			continue
		if zone.surfaces:
			enemy.surfaced_ticks = INTERVAL + 1
			SimDiving.bring_up(s, enemy)
		if zone.wets:
			SimEffects.soak(s, enemy)
		if zone.element != "":
			SimEffects.apply_element(s, enemy, zone.element, zone.profile)
		elif zone.dps > 0.0:
			SimEffects.deal_damage(s, enemy, zone.dps * INTERVAL / SimState.TICK_RATE, zone.kind, zone.profile)
