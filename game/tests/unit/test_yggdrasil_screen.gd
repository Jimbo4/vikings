extends TestCase
## The screen of Yggdrasil, its nodes and what changes for who already plays (D-058, D-065).

const SIZES: Array[Vector2i] = [Vector2i(270, 480), Vector2i(270, 585), Vector2i(360, 480)]
const GROWTH := TreeBranches.GROW_SECONDS + TreeBranches.REVEAL_SECONDS + 0.1


func _tree(rubies: int, nodes: Dictionary = {}) -> WorldTree:
	var progress := Progress.new()
	progress.rubies = rubies
	return WorldTree.new(progress, Loadout.from_data({"nodes": nodes}))


func test_the_tree_costs_a_hundred_and_fifty_and_has_a_place_for_everybody() -> void:
	var content: Content = Content.load_default()
	var total: int = 0
	for id: String in content.yggdrasil:
		for price: int in content.yggdrasil[id]["costs"]:
			total += price
	equal([total, content.yggdrasil.size()], [150, 23], "rubies and nodes")
	equal(_sorted(content.yggdrasil.keys()), _sorted(TreeBranches.PLACES.keys()), "places")
	for a: String in TreeBranches.PLACES:
		for b: String in TreeBranches.PLACES:
			var apart: Vector2 = (TreeBranches.PLACES[a] - TreeBranches.PLACES[b]).abs()
			check(a == b or maxf(apart.x, apart.y) >= YggdrasilScreen.NODE.x, "%s and %s overlap" % [a, b])


func _sorted(ids: Array) -> Array:
	ids.sort()
	return ids


## Three arms from one point would be a rune that we do not want (D-006).
func test_branches_leave_the_trunk_at_different_heights() -> void:
	for forks: Array[float] in [TreeBranches.FORKS_ABOVE, TreeBranches.FORKS_BELOW]:
		for i: int in 3:
			for j: int in i:
				check(absf(forks[i] - forks[j]) >= 6.0, "%s" % [forks])
	check(TreeBranches.FORKS_ABOVE != TreeBranches.FORKS_BELOW, "crown and roots do not mirror each other")


## Bought when the branches ran elsewhere: they stay, and work.
func test_nodes_already_bought_are_kept() -> void:
	var content: Content = Content.load_default()
	var old: Dictionary = {"nest_egg": 2, "laguz": 1, "carpenters_eye": 1, "wandering_rune": 1}
	var tree: WorldTree = _tree(40, old)
	tree.repair(content)
	equal(tree.loadout.nodes, old as Dictionary[String, int], "all of them")
	equal(tree.available(content), 40 - 6 - 8 - 6 - 4, "at their price")
	equal([tree.is_known(content, "heritage"), tree.is_known(content, "odins_eye")], [true, false], "and they reveal what comes after them")
	check(Boons.of(content, tree.loadout).take_rune, "the effect")


func test_hard_hits() -> void:
	var content: Content = Content.load_default()
	var strong: Boons = Boons.of(content, Loadout.from_data({"nodes": {"hard_hitting": 1}}))
	for type: String in ["spearman", "brazier"]:
		var before: ShotProfile = ShotProfile.build(content, type, 1, [] as Array[String], Boons.new())
		var after: ShotProfile = ShotProfile.build(content, type, 1, [] as Array[String], strong)
		check(is_equal_approx(after.damage, before.damage * 1.06) and is_equal_approx(after.burn_dps, before.burn_dps * 1.06), type)


func test_texts_fit() -> void:
	var content: Content = Content.load_default()
	for language: String in ["it", "en"]:
		TranslationServer.set_locale(language)
		for id: String in content.yggdrasil:
			check(tr("node.%s.name" % id) != "node.%s.name" % id, id + " has a name")
			var effect: int = UiKit.line_count(tr("node.%s.effect" % id), TreePanel.TEXT.size.x)
			for said: String in ["node.%s.line" % id, "ratatoskr.poor"]:
				check(effect + UiKit.line_count(tr(said), TreePanel.TEXT.size.x) <= 3, "%s: %s with %s" % [language, id, said])
	TranslationServer.set_locale("it")


func test_the_tree_on_screen() -> void:
	for size: Vector2i in SIZES:
		var view := SubViewport.new()
		view.size = size
		(Engine.get_main_loop() as SceneTree).root.add_child(view)
		var player := ScreenPlayer.new(view, null, 1, "", "")
		var tree: WorldTree = player.battle.save.tree
		player.battle.save.progress.rubies = 18
		check(player.tap_button(tr("ui.yggdrasil")), "the button of the title")
		player.play(0.1)
		var screen := player.battle._cover as YggdrasilScreen
		check(screen != null and player.has_text(tr("ui.touch_a_node")), "%s: nothing is chosen" % size)
		equal([_closed(screen), player.has_text(tr("tree.coins"))], [22, false], "%s: shadows, without names" % size)
		check(player.tap_button("tree/node_nest_egg") and tree.loadout.nodes.is_empty(), "%s: a touch only explains" % size)
		check(player.tap_button("buy"), "%s: bought" % size)
		for i: int in 8:
			equal(_closed(screen), 22, "%s: shadows while it grows" % size)
			player.play(0.1)
		player.play(GROWTH - 0.8)
		equal([_closed(screen), player.has_text(tr("tree.coins"))], [16, true], "%s: six to choose from" % size)
		_check_view(player, screen, size)
		for button: Button in screen.find_children("*", "Button", true, false):
			check(not button.is_visible_in_tree() or minf(button.get_global_rect().size.x, button.get_global_rect().size.y) >= UiKit.TOUCH, "%s: small %s" % [size, button.get_global_rect()])
		check(player.tap_button("tree/node_war_horn") and player.tap_button("buy"), "%s: a root" % size)
		player.play(GROWTH)
		check(player.tap_button("tree/node_ragnarok"), "%s: what comes after it" % size)
		player.play(1.0)
		check(screen._zoom_buttons[2].disabled, "%s: the whole tree does not move, %s" % [size, screen._view.offset])
		var half: float = 21.0 * screen._view.scale
		var ring := Rect2(screen._view.to_screen(TreeBranches.place_of("ragnarok")) - Vector2.ONE * half, Vector2.ONE * half * 2.0)
		check(screen._window.get_global_rect().grow(1.0).encloses(ring), "%s: the chosen one is in sight, %s" % [size, ring])
		check(player.tap_button("buy") and player.has_text(tr("ratatoskr.poor")), "%s: too poor" % size)
		equal(tree.loadout.nodes, {"nest_egg": 1, "war_horn": 1} as Dictionary[String, int], "%s: one at a time" % size)
		view.free()


## A finger that slides moves the tree and chooses nothing, in every direction and at every
## scale; the buttons over the tree press nothing below.
func _check_view(player: ScreenPlayer, screen: YggdrasilScreen, size: Vector2i) -> void:
	var view: PanZoom = screen._view
	var whole: float = view.scale
	equal([whole, view.offset], [1.0 if size.y > 480 else 0.75, Vector2.ZERO], "%s: all of the tree at first" % size)
	check(screen._zoom_buttons[2].disabled, "%s: already whole" % size)
	for scale: float in PanZoom.STEPS:
		while view.scale < scale:
			check(player.tap_button("zoom_in"), "%s: larger than %.2f" % [size, view.scale])
			player.play(0.4)
		equal(view.scale, maxf(scale, whole), "%s: a step" % size)
		for id: String in ["second_thoughts", "nest_egg"]:
			var button: Button = ScreenPlayer._find_button(screen, "tree/node_" + id)
			check(minf(button.size.x, button.size.y) * view.scale >= UiKit.TOUCH, "%s: small at %.2f" % [size, view.scale])
			var from: Vector2 = button.get_global_rect().get_center()
			if not view.window.has_point(from):
				continue
			for way: Vector2 in [Vector2(0, 25), Vector2(-25, 0), Vector2(20, -20)]:
				var before: Vector2 = view.offset
				player.drag(from, from + way)
				check(view.offset.distance_to(before) > 5.0, "%s at %.2f: moved by %s" % [size, view.scale, way])
				player.play(0.6)
				equal([screen.node, screen._tree.loadout.nodes.size()], ["", 1], "%s: nothing chosen or bought" % size)
				from = button.get_global_rect().get_center()
	check(screen._zoom_buttons[1].disabled and not player.tap_button("zoom_in"), "%s: nothing larger" % size)
	check(player.tap_button("zoom_whole"), "%s: the whole tree" % size)
	player.play(0.4)
	equal([view.scale, view.offset, screen.node], [whole, Vector2.ZERO, ""], "%s: again as at first" % size)


func _closed(screen: YggdrasilScreen) -> int:
	return screen._nodes.get_children().filter(func(child: Node) -> bool: return child is Icon and child.animation == "closed").size()


func _won(tail: Dictionary = {}) -> Progress:
	var data: Dictionary = {"rubies": 11.0, "levels": {"fjord_01": {"easy": ["won"], "medium": ["won"]}, "fjord_02": {"easy": ["defeat"]}}}
	return Progress.from_data(data.merged(tail))


func test_who_has_already_won_receives_the_difference_once() -> void:
	var next: Content = Content.load_default()
	var progress: Progress = _won()
	equal([progress.settle(next), progress.rubies], [1, 12], "one more for medium")
	equal(progress.settle(next), 0, "not twice")
	var again: Progress = Progress.from_data(JSON.parse_string(JSON.stringify(progress.to_data())))
	equal([again.settle(next), again.rubies], [0, 12], "nor after closing the game")
	var older: Content = content_with({"rules.rubies.first_victory": {"medium": 7}})
	equal([again.settle(older), again.settle(next)], [0, 0], "nor going back to an older version")


func test_new_victories_are_paid_in_full_and_leave_nothing_to_settle() -> void:
	var next: Content = Content.load_default()
	var progress := Progress.new()
	for level: String in ["fjord_01", "fjord_02", "fjord_03"]:
		for difficulty: String in Difficulty.ALL:
			var simulation := Simulation.new(next, level, 1, {"difficulty": difficulty})
			simulation.state.phase = SimState.PHASE_WON
			simulation.state.vikings.clear()
			simulation.state.gold = 0
			progress.finish(simulation)
	equal([progress.rubies, progress.settle(next)], [78, 0], "the first victories alone, half of the tree")


func test_wrong_prizes_in_the_file() -> void:
	var next: Content = Content.load_default()
	for paid: Variant in [null, 3, [], {"fjord_01": 5}, {"fjord_01": {"medium": "x", "easy": INF}}]:
		equal(_won({"paid": paid}).settle(next), 1, "as if it were not there: %s" % [paid])
	equal(_won({"paid": {"fjord_01": {"easy": -1000000, "medium": 1e300}}}).settle(next), 4, "never more than the prize")


## The numbers are written in the texts too.
func test_texts_say_what_the_nodes_do() -> void:
	var content: Content = Content.load_default()
	var tree: Dictionary = content.yggdrasil
	var said: Dictionary = {
		"aim": "%d%%" % roundi(tree["aim"]["share"] * 100.0), "hard_hitting": "%d%%" % roundi(tree["hard_hitting"]["share"] * 100.0),
		"foundations": str(tree["foundations"]["discount"]), "rich_prey": str(tree["rich_prey"]["amount"]),
		"big_clan": str(tree["big_clan"]["discount"]), "heritage": str(tree["heritage"]["wave"]),
	}
	for language: String in ["it", "en"]:
		TranslationServer.set_locale(language)
		for id: String in said:
			check(tr("node.%s.effect" % id).contains(said[id]), "%s: %s of %s" % [language, said[id], id])
	TranslationServer.set_locale("it")


func test_the_rune_of_heritage_is_chosen_on_the_tree() -> void:
	var view := SubViewport.new()
	view.size = SIZES[1]
	(Engine.get_main_loop() as SceneTree).root.add_child(view)
	var player := ScreenPlayer.new(view, null, 1, "", "")
	var tree: WorldTree = player.battle.save.tree
	player.battle.save.progress.rubies = 22
	for id: String in ["nest_egg", "second_thoughts", "laguz", "heritage"]:
		check(tree.buy(Content.load_default(), id), id)
	player.tap_button(tr("ui.yggdrasil"))
	player.play(0.5)
	check(player.tap_button("tree/node_heritage") and player.tap_button(tr("rune.kenaz.name")), "the button with the rune")
	equal(tree.loadout.first_rune, "isa", "the next one")
	check(player.tap_button("back") and player.battle._cover is TitleScreen, "back to the title")
	view.free()


func test_the_note_fits() -> void:
	for language: String in ["it", "en"]:
		TranslationServer.set_locale(language)
		check(UiKit.text_width(tr("ui.prizes_raised").format({"rubies": 12})) <= BattleLayout.WIDTH - 12.0, language)
	TranslationServer.set_locale("it")
