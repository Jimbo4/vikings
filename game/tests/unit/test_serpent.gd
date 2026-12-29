extends TestCase

const PROFILE_TOWER := "lookout"
## A channel with four bends.
const WINDING: Array[String] = [
	"XXXXEXXXX", "XXXX.XXXX", "X.......X", "X.XXXXXXX", "X.XXXXXXX", "X.......X",
	"XXXXXXX.X", "XXXXXXX.X", "X.......X", "X.XXXXXXX", "X....XXXX", "XXXXSXXXX",
]


func _lab(map: Array = Laboratory.OPEN_SEA) -> Simulation:
	return Laboratory.create(content_with(), 1, map)


func _serpent(lab: Simulation, pos: Vector2 = Vector2(4.5, 1.5), changes: Dictionary = {}) -> Serpent:
	return Laboratory.add_enemy(lab, "sea_serpent", pos, changes).serpent


func _hurt(lab: Simulation, piece: Enemy, amount: float) -> void:
	SimEffects.deal_damage(lab.state, piece, amount, "shot", ShotProfile.build(lab.state.content, PROFILE_TOWER, 1, []))


func test_pieces_follow_the_wake_around_bends() -> void:
	var lab: Simulation = _lab(WINDING)
	var serpent: Serpent = _serpent(lab, Vector2(4.5, 0.5))
	equal(serpent.pieces.map(func(piece: Enemy) -> String: return piece.part), ["head", "body", "body", "body", "tail"], "pieces")
	for i: int in 2000:
		lab.step()
		if serpent.pieces.is_empty():
			break
		for j: int in serpent.pieces.size():
			var piece: Enemy = serpent.pieces[j]
			var cell_index: int = SimGrid.index_at(piece.pos)
			check(cell_index < 0 or lab.state.grid.is_open_water(cell_index), "piece %d on land at %s" % [j, piece.pos])
			if j > 0:
				var gap: float = piece.pos.distance_to(serpent.pieces[j - 1].pos)
				check(gap <= serpent.spacing + 0.01 and gap > serpent.spacing * 0.6, "gap %.2f" % gap)
	check(serpent.pieces.is_empty(), "it reaches the shore")
	equal(lab.state.vikings.size(), 7, "a whole serpent takes three vikings")
	equal(lab.state.enemies.size(), 0, "every piece leaves")


func test_a_lost_piece_makes_it_shorter_and_faster() -> void:
	var lab: Simulation = _lab()
	var serpent: Serpent = _serpent(lab)
	var start: Vector2 = serpent.head().pos
	lab.step(20)
	var slow: float = serpent.head().pos.y - start.y
	_hurt(lab, serpent.pieces[2], 1000.0)
	equal(serpent.pieces.size(), 4, "pieces left")
	start = serpent.head().pos
	lab.step(20)
	check(serpent.head().pos.y - start.y > slow * 1.1, "faster")
	lab.step(20)
	var gap: float = serpent.pieces[2].pos.distance_to(serpent.pieces[1].pos)
	check(absf(gap - serpent.spacing) < 0.05, "the gap closes: %.2f" % gap)


func test_the_body_guards_the_head() -> void:
	var lab: Simulation = _lab()
	var serpent: Serpent = _serpent(lab)
	var head: Enemy = serpent.head()
	_hurt(lab, head, 20.0)
	equal(head.max_hp - head.hp, 10.0, "half damage")
	for piece: Enemy in serpent.pieces.duplicate():
		if piece.part == Serpent.BODY:
			_hurt(lab, piece, 1000.0)
	_hurt(lab, head, 20.0)
	equal(head.max_hp - head.hp, 30.0, "full damage without the body")


func test_without_the_head_everything_dies_and_pays() -> void:
	var lab: Simulation = _lab()
	var serpent: Serpent = _serpent(lab)
	var gold: int = lab.state.gold
	_hurt(lab, serpent.pieces[4], 1000.0)
	_hurt(lab, serpent.head(), 1000.0)
	lab.step()
	equal(lab.state.enemies.size(), 0, "enemies left")
	equal(lab.state.gold - gold, 30, "gold of the whole serpent")


func test_shorter_serpents_take_fewer_vikings() -> void:
	var taken: Array[int] = []
	for lost: int in 5:
		var lab: Simulation = _lab()
		var serpent: Serpent = _serpent(lab, Vector2(4.5, 10.5))
		for i: int in lost:
			_hurt(lab, serpent.pieces[-1], 1000.0)
		lab.step(200)
		taken.append(10 - lab.state.vikings.size())
	equal(taken, [3, 2, 2, 1, 1] as Array[int], "vikings lost")


func test_pieces_have_their_own_statuses() -> void:
	var lab: Simulation = _lab()
	var serpent: Serpent = _serpent(lab, Vector2(4.5, 5.5))
	SimEffects.freeze(lab.state, serpent.pieces[1])
	check(not serpent.head().has_status("frozen"), "only one piece is frozen")
	var start: float = serpent.head().pos.y
	lab.step(10)
	var pace: float = (serpent.head().pos.y - start) / (serpent.head().speed * 10.0)
	check(absf(pace - 0.8) < 0.01, "pace with one piece out of five frozen: %.2f" % pace)


## A wave ends only when every piece is gone.
func test_waves_count_the_pieces() -> void:
	var content: Content = content_with({"levels.fjord_01.waves": [
		{"bonus": 7, "groups": [{"enemy": "sea_serpent", "count": 1, "interval": 1.0}]},
	], "levels.fjord_01.rune_offers_after_waves": []})
	var match_: Simulation = Simulation.new(content, "fjord_01", 1)
	match_.apply({"type": "start_wave"})
	match_.step(30)
	var serpent: Serpent = match_.state.enemies[0].serpent
	_hurt(match_, serpent.pieces[4], 1000.0)
	equal(match_.state.wave_enemies[0], 4, "pieces of the wave")
	_hurt(match_, serpent.head(), 1000.0)
	match_.step()
	check(match_.is_won(), "the match ends")


## The enemy that makes fusions shine: many pieces close together.
func test_lightning_and_shards_love_serpents() -> void:
	var damage: Array[float] = []
	for runes: Array in [[], ["thurisaz"], ["hagalaz"]]:
		var lab: Simulation = _lab()
		Laboratory.add_tower(lab, "lookout", Vector2i(5, 5), runes)
		_serpent(lab, Vector2(4.5, 6.5), {"speed": 0.0, "hp": 1.0e6})
		lab.step(400)
		var total: float = 0.0
		for event: Dictionary in lab.take_events():
			total += event["amount"] if event["type"] == "damage" else 0.0
		damage.append(total)
	check(damage[1] > damage[0] * 1.6 and damage[2] > damage[0] * 1.6, "damage %s" % [damage])
