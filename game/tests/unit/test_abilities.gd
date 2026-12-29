extends TestCase
## Shaman's boat and fire ship.


func test_shaman_heals_the_others_only() -> void:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	var shamans: Array[Enemy] = []
	var near: Enemy = Laboratory.add_enemy(lab, "shield_ship", Vector2(4.5, 5.5), {"speed": 0.0})
	var far: Enemy = Laboratory.add_enemy(lab, "shield_ship", Vector2(4.5, 9.5), {"speed": 0.0})
	shamans.append(Laboratory.add_enemy(lab, "shaman_boat", Vector2(4.5, 4.5), {"speed": 0.0}))
	for enemy: Enemy in [near, far, shamans[0]]:
		enemy.hp *= 0.5
	var before: float = shamans[0].hp
	lab.step(200)
	check(near.hp > near.max_hp * 0.7, "close ones get better: %s" % near.hp)
	equal(far.hp, far.max_hp * 0.5, "too far")
	equal(shamans[0].hp, before, "never itself")
	var events: Array[Dictionary] = lab.take_events()
	check(count_events(events, "heal") in range(4, 6), "%d pulses" % count_events(events, "heal"))
	near.hp = near.max_hp
	lab.step(100)
	equal(count_events(lab.take_events(), "heal"), 0, "nobody to heal")
	near.hp = 10.0
	shamans[0].frozen_ticks = 1000
	lab.step(100)
	equal(near.hp, 10.0, "frozen, it does nothing")


func test_fire_ship_silences_close_towers() -> void:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	var close: Tower = Laboratory.add_tower(lab, "spearman", Vector2i(3, 5))
	var distant: Tower = Laboratory.add_tower(lab, "spearman", Vector2i(4, 9))
	var ship: Enemy = Laboratory.add_enemy(lab, "fire_ship", Vector2(4.5, 5.5), {"speed": 0.0, "hp": 1.0})
	for i: int in 100:
		if ship.alive:
			lab.step()
	check(not ship.alive, "sunk")
	Laboratory.add_enemy(lab, "shield_ship", Vector2(4.2, 7.3), {"speed": 0.0, "hp": 100000.0})
	check(close.disabled_ticks > 0 and distant.disabled_ticks == 0, "only the close one")
	lab.take_events()
	lab.step(60)
	var events: Array[Dictionary] = lab.take_events()
	equal(count_events(events, "shot_fired", {"tower": close.id}), 0, "silent")
	check(count_events(events, "shot_fired", {"tower": distant.id}) > 0, "the other one shoots")
	lab.step(60)
	check(count_events(lab.take_events(), "shot_fired", {"tower": close.id}) > 0, "then it starts again")
	equal(lab.state.towers.size(), 2, "nothing is destroyed")


func test_fire_ship_on_the_shore_does_not_blow_up() -> void:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	Laboratory.add_tower(lab, "archer", Vector2i(4, 10))
	Laboratory.add_enemy(lab, "fire_ship", Vector2(4.5, 10.5))
	lab.step(100)
	var events: Array[Dictionary] = lab.take_events()
	equal([count_events(events, "enemy_leaked"), count_events(events, "blast")], [1, 0], "events")
