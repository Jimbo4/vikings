class_name SimEffects
extends RefCounted
## Damage, statuses, zones and elemental reactions. Reactions come from data and
## apply to every source in the same way.

## Zones act on the enemies they contain every this many ticks.
const ZONE_INTERVAL := 5
## Burning hurts every this many ticks.
const BURN_INTERVAL := 5


static func step(s: SimState) -> void:
	_step_zones(s)
	for enemy: Enemy in s.enemies:
		if enemy.alive:
			_step_statuses(s, enemy)


## `profile` and `depth` drive the effects on kill and
## can be omitted for damage over time.
static func deal_damage(s: SimState, enemy: Enemy, amount: float, source: String, tower: String,
		profile: ShotProfile = null, depth: int = 0, was_frozen: bool = false) -> void:
	if not enemy.alive or amount <= 0.0:
		return
	var dealt: float = minf(amount, enemy.hp)
	enemy.hp -= amount
	SimStats.add(s.stats.damage_by_tower, tower, dealt)
	SimStats.add(s.stats.damage_by_source, source, dealt)
	if s.record_events:
		s.emit("damage", {"enemy": enemy.id, "amount": dealt, "source": source, "pos": enemy.pos})
	if enemy.hp > 0.0:
		return
	SimStats.add(s.stats.kills_by_tower, tower, 1)
	s.gold += enemy.gold
	s.stats.gold_earned += enemy.gold
	s.emit("enemy_killed", {"enemy": enemy.id, "enemy_type": enemy.type, "pos": enemy.pos, "gold": enemy.gold, "source": source, "tower": tower})
	var frozen: bool = was_frozen or enemy.frozen_ticks > 0
	SimWaves.enemy_gone(s, enemy)
	if frozen and profile != null and profile.specials.has("frozen_burst"):
		SimCombat.frozen_burst(s, profile, enemy, depth)


## One hit of a shot: armor, direct damage, then the elements it carries.
static func hit(s: SimState, enemy: Enemy, amount: float, source: String, profile: ShotProfile, depth: int, heavy: bool) -> void:
	if not enemy.alive:
		return
	s.hits_this_tick += 1
	if s.hits_this_tick > s.content.rules["max_hits_per_tick"]:
		s.stats.dropped_hits += 1
		return
	deal_damage(s, enemy, maxf(amount - enemy.armor, s.content.rules["min_damage"]), source, profile.tower, profile, depth)
	if heavy:
		apply_element(s, enemy, "heavy", profile, amount, depth)
	if profile.burn_dps > 0.0:
		apply_element(s, enemy, "fire", profile, amount, depth)
	if profile.chill > 0:
		apply_element(s, enemy, "cold", profile, amount, depth)


## Applies an element to an enemy. Returns the extra jumps granted to lightning.
static func apply_element(s: SimState, enemy: Enemy, element: String, profile: ShotProfile, amount: float, depth: int) -> int:
	if not enemy.alive:
		return 0
	for id: String in s.content.reactions:
		var reaction: Dictionary = s.content.reactions[id]
		if reaction["on"] != element or not _has_any(enemy, reaction["status"]):
			continue
		if reaction["effect"] == "freeze" and enemy.freeze_immunity > 0:
			continue
		var extra_jumps: int = _react(s, enemy, id, reaction, profile, amount, depth)
		if not reaction["consume"].is_empty():
			return extra_jumps
	match element:
		"fire":
			ignite(s, enemy, profile.burn_dps, profile.burn_ticks, profile.tower)
		"cold":
			chill(s, enemy, profile.chill)
	return 0


static func ignite(s: SimState, enemy: Enemy, dps: float, duration: int, tower: String) -> void:
	if enemy.burn_ticks == 0:
		s.emit("status_applied", {"enemy": enemy.id, "status": "burning"})
	enemy.burn_ticks = maxi(enemy.burn_ticks, duration)
	if dps >= enemy.burn_dps:
		enemy.burn_dps = dps
		enemy.burn_tower = tower


static func chill(s: SimState, enemy: Enemy, stacks: int) -> void:
	if enemy.frozen_ticks > 0:
		return
	if enemy.chill_ticks == 0:
		s.emit("status_applied", {"enemy": enemy.id, "status": "chilled"})
	enemy.chill_ticks = SimState.ticks(s.content.statuses["chilled"]["duration"])
	enemy.chill_stacks = mini(enemy.chill_stacks + stacks, enemy.freeze_threshold)
	if enemy.chill_stacks >= enemy.freeze_threshold and enemy.freeze_immunity == 0:
		freeze(s, enemy)


## Every freeze on the same enemy is shorter, down to a minimum.
static func freeze(s: SimState, enemy: Enemy) -> void:
	var data: Dictionary = s.content.statuses["frozen"]
	var seconds: float = data["duration"] * pow(data["repeat_factor"], enemy.freeze_count)
	enemy.clear_status("chilled")
	enemy.frozen_ticks = SimState.ticks(maxf(seconds, data["min_duration"]))
	enemy.freeze_count += 1
	s.emit("status_applied", {"enemy": enemy.id, "status": "frozen"})


static func soak(s: SimState, enemy: Enemy) -> void:
	if enemy.wet_ticks == 0:
		s.emit("status_applied", {"enemy": enemy.id, "status": "wet"})
	enemy.wet_ticks = SimState.ticks(s.content.statuses["wet"]["duration"])


## Elements that reach the ground: burning sea, quenched flames, melted ice.
static func apply_to_ground(s: SimState, pos: Vector2, element: String, profile: ShotProfile) -> void:
	var cell_index: int = SimGrid.index_at(pos)
	if cell_index < 0:
		return
	var water_reaction: String = ""
	for id: String in s.content.reactions:
		var reaction: Dictionary = s.content.reactions[id]
		if reaction["on"] != element or reaction["ground"] == "":
			continue
		if reaction["ground"] == "water":
			water_reaction = id
			continue
		var existing: Zone = find_zone(s, reaction["ground"], cell_index)
		if existing != null:
			existing.ticks_left = 0
			_react_on_ground(s, id, reaction, cell_index, profile)
			return
	if water_reaction != "" and s.grid.is_open_water(cell_index):
		_react_on_ground(s, water_reaction, s.content.reactions[water_reaction], cell_index, profile)


static func add_zone(s: SimState, kind: String, cell_index: int, dps: float, tower: String) -> void:
	var data: Dictionary = s.content.zones[kind]
	var zone: Zone = find_zone(s, kind, cell_index)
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
		zone.profile = ShotProfile.new()
		zone.profile.chill = 1
		zone.profile.burn_ticks = ZONE_INTERVAL * 2
		s.zones.append(zone)
		s.zones_changed = true
		s.emit("zone_added", {"zone": zone.id, "kind": kind, "cell": zone.cell()})
	zone.ticks_left = SimState.ticks(data["duration"])
	if dps >= zone.dps:
		zone.dps = dps
		zone.profile.burn_dps = dps
		zone.profile.tower = tower


static func find_zone(s: SimState, kind: String, cell_index: int) -> Zone:
	for zone: Zone in s.zones:
		if zone.cell_index == cell_index and zone.ticks_left > 0 and zone.kind == kind:
			return zone
	return null


static func _has_any(enemy: Enemy, statuses: Array) -> bool:
	for status: String in statuses:
		if enemy.has_status(status):
			return true
	return false


static func _react(s: SimState, enemy: Enemy, id: String, reaction: Dictionary, profile: ShotProfile, amount: float, depth: int) -> int:
	var was_frozen: bool = enemy.frozen_ticks > 0
	for status: String in reaction["consume"]:
		enemy.clear_status(status)
	SimStats.add(s.stats.reactions, id, 1)
	s.emit("reaction", {"reaction": id, "enemy": enemy.id, "pos": enemy.pos})
	match reaction["effect"]:
		"extra_jumps":
			return reaction["jumps"]
		"freeze":
			freeze(s, enemy)
			var cell_index: int = SimGrid.index_at(enemy.pos)
			if cell_index >= 0 and s.grid.is_open_water(cell_index):
				add_zone(s, reaction["zone"], cell_index, 0.0, profile.tower)
		"burst":
			_burst(s, enemy, id, reaction, profile, amount, depth, was_frozen)
		"zone":
			var cell_index: int = SimGrid.index_at(enemy.pos)
			if cell_index >= 0:
				add_zone(s, reaction["zone"], cell_index, 0.0, profile.tower)
	return 0


static func _burst(s: SimState, enemy: Enemy, id: String, reaction: Dictionary, profile: ShotProfile,
		amount: float, depth: int, was_frozen: bool) -> void:
	var center: Vector2 = enemy.pos
	deal_damage(s, enemy, amount * reaction["damage_factor"], id, profile.tower, profile, depth, was_frozen)
	for other: Enemy in s.enemies:
		if other != enemy and other.alive and other.pos.distance_to(center) <= reaction["radius"] + other.radius:
			deal_damage(s, other, amount * reaction["splash_factor"], id, profile.tower, profile, depth)


static func _react_on_ground(s: SimState, id: String, reaction: Dictionary, cell_index: int, profile: ShotProfile) -> void:
	var data: Dictionary = s.content.zones[reaction["zone"]]
	SimStats.add(s.stats.reactions, id, 1)
	add_zone(s, reaction["zone"], cell_index, profile.burn_dps if data["element"] == "fire" else 0.0, profile.tower)


static func _step_zones(s: SimState) -> void:
	var expired := false
	for zone: Zone in s.zones:
		zone.ticks_left -= 1
		if zone.ticks_left <= 0:
			expired = true
		elif (s.tick + zone.id) % ZONE_INTERVAL == 0:
			_zone_acts(s, zone)
	if not expired:
		return
	s.zones_changed = true
	for zone: Zone in s.zones:
		if zone.ticks_left <= 0:
			s.emit("zone_removed", {"zone": zone.id})
	s.zones = s.zones.filter(func(zone: Zone) -> bool: return zone.ticks_left > 0)


static func _zone_acts(s: SimState, zone: Zone) -> void:
	for enemy: Enemy in s.enemies:
		if not enemy.alive or not (enemy.current_layer() & zone.layers) or SimGrid.index_at(enemy.pos) != zone.cell_index:
			continue
		if zone.surfaces:
			enemy.surfaced_ticks = ZONE_INTERVAL + 1
		if zone.wets:
			soak(s, enemy)
		if zone.element != "":
			apply_element(s, enemy, zone.element, zone.profile, 0.0, 0)
		elif zone.dps > 0.0:
			deal_damage(s, enemy, zone.dps * ZONE_INTERVAL / SimState.TICK_RATE, zone.kind, zone.profile.tower)


static func _step_statuses(s: SimState, enemy: Enemy) -> void:
	if enemy.surfaced_ticks > 0:
		enemy.surfaced_ticks -= 1
	if enemy.freeze_immunity > 0:
		enemy.freeze_immunity -= 1
	if enemy.wet_ticks > 0:
		enemy.wet_ticks -= 1
	if enemy.chill_ticks > 0:
		enemy.chill_ticks -= 1
		if enemy.chill_ticks == 0:
			enemy.chill_stacks = 0
	if enemy.frozen_ticks > 0:
		enemy.frozen_ticks -= 1
		if enemy.frozen_ticks == 0:
			# Melting ice leaves the enemy wet.
			enemy.freeze_immunity = SimState.ticks(s.content.statuses["frozen"]["immunity"])
			soak(s, enemy)
	if enemy.burn_ticks > 0:
		enemy.burn_ticks -= 1
		if (s.tick + enemy.id) % BURN_INTERVAL == 0:
			deal_damage(s, enemy, enemy.burn_dps * BURN_INTERVAL / SimState.TICK_RATE, "burning", enemy.burn_tower)
		if enemy.burn_ticks == 0:
			enemy.burn_dps = 0.0
