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
	for family: String in EncyclopediaScreen.TABS:
		for entry: Array in EncyclopediaScreen.entries(content, family):
			_battle.save.seen.add(entry[0], entry[1])
	for rune: String in content.runes:
		_battle.save.seen.add("elite", rune)


func _button(button_name: String) -> Button:
	return _battle._cover.find_child(button_name, true, false) as Button


func _tap(button_name: String) -> void:
	var button: Button = _button(button_name)
	check(button != null, "no button " + button_name)
	if button != null:
		_player.tap(button.get_global_rect().get_center())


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
	for data: Variant in [null, 3, [], {"tower": 5}, {"tower": [1, null, "a/b", {}]}]:
		check(Seen.from_data(data).ids("tower").is_empty(), "wrong data: %s" % [data])


func test_unknown_things_stay_shapes() -> void:
	_open(SIZES[1])
	_battle.save.seen.add("tower", "archer")
	_player.tap_button(tr("encyclopedia.title"))
	check(_battle._cover is EncyclopediaScreen, "the pages")
	check(_player.has_text("2/9") and _player.has_text("???"), "two towers are known")
	_tap("tower_catapult")
	check(_battle._cover is EncyclopediaScreen, "nothing to read yet")
	_tap("tower_archer")
	check(_battle._cover is EntryScreen and _player.has_text(tr("tower.archer.name")), "an entry")
	check(_button("next") == null and _button("previous") != null, "only what is known is next")
	_player.tap_button("back")
	check(_battle._cover is EncyclopediaScreen, "back to the pages")
	_player.tap_button("back")
	check(_battle._cover is TitleScreen, "and to the title")
	_screen.free()


## Every entry opens, moves for a while and keeps its panel within the screen.
func test_every_entry_fits() -> void:
	var content: Content = Content.load_default()
	for language: String in ["it", "en"]:
		TranslationServer.set_locale(language)
		_open(SIZES[0])
		_meet_everything()
		for family: String in EncyclopediaScreen.TABS:
			for entry: Array in EncyclopediaScreen.entries(content, family):
				for key: String in ["name", "desc", "line"]:
					var full: String = "%s.%s.%s" % [entry[0], entry[1], key]
					check(tr(full) != full, "%s: no text for %s" % [language, full])
				var page := EntryScreen.new(content, _battle.save.seen, _battle.sounds, entry[0], entry[1])
				_battle.cover(page)
				page.advance(0.0)
				page.advance(0.1)
				var paper := Control.new()
				var height: float = page._fill(paper)
				paper.free()
				check(height < 200.0, "%s %s: %d high" % [language, entry, height])
		_screen.free()
	TranslationServer.set_locale("it")


func test_buttons_are_large_and_inside() -> void:
	for size: Vector2i in SIZES:
		_open(size)
		_meet_everything()
		_player.tap_button(tr("encyclopedia.title"))
		for tab: String in EncyclopediaScreen.TABS:
			_player.tap_button(tr("encyclopedia." + tab))
			equal(_battle._cover.tab, tab, "tab")
			for button: Button in _battle._cover.find_children("*", "Button", true, false):
				var rect: Rect2 = button.get_global_rect()
				check(Rect2(Vector2.ZERO, size).encloses(rect) and minf(rect.size.x, rect.size.y) >= UiKit.TOUCH, "%s %s: %s %s" % [size, tab, button.name, rect])
		_screen.free()
