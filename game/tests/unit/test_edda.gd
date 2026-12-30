extends TestCase
## G-15 and G-31: what has been met, and the pages that tell about it.

const SIZES: Array[Vector2i] = [Vector2i(270, 480), Vector2i(270, 585), Vector2i(360, 480)]

var _screen: SubViewport
var _player: ScreenPlayer
var _battle: Battle


func _open(size: Vector2i) -> void:
	_screen = SubViewport.new()
	_screen.size = size
	(Engine.get_main_loop() as SceneTree).root.add_child(_screen)
	_player = ScreenPlayer.new(_screen, null, 1, "", "")
	_battle = _player.battle


func _meet_everything() -> void:
	var content: Content = Content.load_default()
	for entry: Array in EddaScreen.entries(content):
		_battle.save.seen.add(entry[0], entry[1])
	for rune: String in content.runes:
		_battle.save.seen.add("elite", rune)


func _edda() -> EddaScreen:
	_player.tap_button(tr("encyclopedia.title"))
	return _battle._cover as EddaScreen


## Touches a button of the book and waits for the page to turn.
func _press(button_name: String) -> void:
	check(_player.tap_button(button_name), "no button " + button_name)
	_player.play(0.4)


func _choose(kind: String, id: String) -> void:
	var index: EddaIndex = _battle._cover._left.get_child(0)
	_player.tap(index.place_of(kind, id))
	_player.play(0.4)


func test_a_match_teaches() -> void:
	var seen := Seen.new()
	var simulation := Simulation.new(content_with(ELITES_ALWAYS), "fjord_01", 1)
	seen.start(simulation)
	equal(seen.ids("tower"), ["spearman"], "tower of the start")
	check(seen.ids("enemy").is_empty(), "nobody has come yet")
	simulation.apply({"type": "start_wave"})
	simulation.step(200)
	SimRunes.fall(simulation.state, 0, Vector2.ZERO)
	for event: Dictionary in simulation.take_events():
		seen.learn(event)
	equal(seen.ids("enemy"), ["skiff"], "enemies")
	equal([seen.ids("elite"), seen.ids("rune")], [[simulation.state.planned_runes[0]], [simulation.state.planned_runes[0]]], "the elite and its rune")
	equal(Seen.from_data(seen.to_data()).to_data(), seen.to_data(), "saved and read")
	equal(Seen.from_data({"enemy": ["skiff", "draugr"]}).ids("enemy"), ["skiff", "eel"], "met with its old name (D-055)")
	for data: Variant in [null, 3, [], {"tower": 5}, {"tower": [1, null, "a/b", {}]}]:
		check(Seen.from_data(data).ids("tower").is_empty(), "wrong data: %s" % [data])


func test_pages_turn_and_missing_ones_are_torn() -> void:
	_open(SIZES[1])
	_battle.save.seen.add("tower", "archer")
	var edda: EddaScreen = _edda()
	var content: Content = Content.load_default()
	check(_player.has_text("2/%d" % content.towers_in_play().size()) and _player.has_text("0/%d" % content.enemies_in_play().size()), "two towers are known")
	check(_player.has_text(tr("encyclopedia.count").format({"known": 2, "all": EddaScreen.entries(content).size()})), "in all")
	_choose("tower", "archer")
	equal(edda.page, 2, "a touch goes to its page")
	check(_player.has_text(tr("tower.archer.name")) and _player.has_text("3"), "name and number")
	_press("next")
	equal(edda.page, 3, "the next one")
	check(_player.has_text(tr("encyclopedia.missing_tower")) and not _player.has_text(tr("tower.catapult.name")), "torn")
	_press("previous")
	equal(edda.page, 2, "back")
	_player.drag(Vector2(200, 300), Vector2(100, 300))
	_player.play(0.4)
	equal(edda.page, 3, "a swipe turns too")
	_press("close")
	equal(edda.page, 0, "to the index")
	_choose("rune", "uruz")
	equal(EddaScreen.entries(Content.load_default())[edda.page - 1], ["rune", "uruz"], "small things too")
	check(_player.has_text(tr("encyclopedia.missing_rune")), "a rune to be found")
	_press("close")
	_press("close")
	check(_battle._cover is TitleScreen, "and to the title")
	_edda()
	_press("previous")
	check(_battle._cover is TitleScreen, "also before the first page")
	_screen.free()


func test_a_touch_waits_for_the_page() -> void:
	_open(SIZES[0])
	var edda: EddaScreen = _edda()
	_player.tap_button("next")
	_player.tap_button("next")
	equal(edda.page, 1, "one page at a time")
	_player.play(0.4)
	_player.tap_button("next")
	equal(edda.page, 2, "now it turns")
	_screen.free()


## Every page opens and keeps its texts above the arrows, inside the paper.
func test_every_page_fits() -> void:
	var content: Content = Content.load_default()
	for language: String in ["it", "en"]:
		TranslationServer.set_locale(language)
		_open(SIZES[0])
		_meet_everything()
		var edda: EddaScreen = _edda()
		for i: int in EddaScreen.entries(content).size():
			edda.page = i + 1
			edda._settle()
			var page: EddaPage = edda._left.get_child(0)
			check(page.bottom <= edda._paper.end.y - EddaScreen.ARROW_TOP + 4.0, "%s %s: down to %d" % [language, page.id, page.bottom])
			for label: Label in page.find_children("*", "Label", true, false):
				check(not label.text.contains("{") and not label.text.contains("encyclopedia."), "%s %s: %s" % [language, page.id, label.text])
				if label.autowrap_mode == TextServer.AUTOWRAP_OFF and label.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT:
					var font: Font = label.get_theme_font("font")
					var text: String = label.text.to_upper() if label.uppercase else label.text
					check(label.position.x + UiKit.text_width(text, font) <= EddaPage.LEFT + EddaPage.WIDTH + 4.0, "%s %s, too long: %s" % [language, page.id, label.text])
		_screen.free()
	TranslationServer.set_locale("it")


## Who is hit lights up for an instant, not until the page is turned.
func test_a_hit_does_not_stay_white() -> void:
	var scene := EddaScene.new(Content.load_default(), "tower", "archer", EddaPage.SCENE.size)
	var lit: int = 0
	for i: int in 200:
		scene.advance(i * 0.05)
		lit += int(scene._simulation.state.enemies.any(func(enemy: Enemy) -> bool: return scene._actors.feel.is_lit(enemy.id)))
	check(lit > 0 and lit < 100, "white for %d moments of 200" % lit)
	scene.free()


## G-15: what is written is what the game does, in seconds of a clock.
func test_numbers_come_from_the_data() -> void:
	var content: Content = Content.load_default()
	_open(SIZES[1])
	_meet_everything()
	var edda: EddaScreen = _edda()
	var pace: float = content.rules["pace"]
	var all: Array[Array] = EddaScreen.entries(content)
	for i: int in all.size():
		var id: String = all[i][1]
		var expected: Array[float] = []
		match all[i][0]:
			"tower":
				expected.append(content.towers[id]["cost"])
				for grade: Dictionary in content.towers[id]["grades"]:
					expected.append_array([grade["damage"], grade["range"], grade["cooldown"] / pace, grade["burn_dps"] * pace, grade["push"]])
			"enemy":
				var enemy: Dictionary = content.enemies[id]
				expected.append_array([enemy["vikings"], enemy["gold"], enemy["speed"] * pace])
				if enemy["segments"].is_empty():
					expected.append(enemy["hp"])
			_:
				continue
		edda.page = i + 1
		edda._settle()
		for value: float in expected:
			check((value == 0.0 and all[i][0] == "tower") or _player.has_text(UiKit.number(value)), "%s: no %s" % [id, value])
	equal(RealTime.fill("{dps} {damage_ratio} {duration}", {"dps": 2.0, "damage_ratio": 0.2, "duration": 3.0}, content), "1,5 15% 4", "all three depend on time")
	_screen.free()


func test_buttons_are_large_and_inside() -> void:
	for size: Vector2i in SIZES:
		_open(size)
		_meet_everything()
		var edda: EddaScreen = _edda()
		for page: int in [0, 1, 20]:
			edda.page = page
			edda._settle()
			for button: Button in edda.find_children("*", "Button", true, false):
				var rect: Rect2 = button.get_global_rect()
				check(Rect2(Vector2.ZERO, size).encloses(rect) and minf(rect.size.x, rect.size.y) >= UiKit.TOUCH, "%s %s: %s %s" % [size, page, button.name, rect])
		_screen.free()
