extends TestCase
## The news of each version, read from the title (D-068).

const SIZES: Array[Vector2i] = [Vector2i(270, 480), Vector2i(270, 585), Vector2i(360, 480)]

var _screen: SubViewport
var _player: ScreenPlayer


func _open(size: Vector2i) -> void:
	_screen = SubViewport.new()
	_screen.size = size
	(Engine.get_main_loop() as SceneTree).root.add_child(_screen)
	_player = ScreenPlayer.new(_screen)


func _window() -> NewsWindow:
	var found: Array[Node] = _player.battle.find_children("*", "NewsWindow", true, false).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())
	return found[0] if not found.is_empty() else null


## The file is written by hand: a mistake would leave friends without news.
func test_every_version_has_a_name_and_news() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(NewsWindow.CHANGELOG))
	var news: Array[Dictionary] = NewsWindow.read()
	check(data is Array and not news.is_empty() and news.size() == data.size(), "every entry can be read")
	var names: Array = news.map(func(entry: Dictionary) -> String: return entry["version"])
	for i: int in news.size():
		check(names[i] != "" and names.find(names[i]) == i, "a name of its own: " + names[i])
		check(not news[i]["notes"].is_empty(), names[i] + " says something")
		for note: Variant in news[i]["notes"]:
			check(note is String and note != "", "%s: %s" % [names[i], note])
			for letter: String in str(note):
				check(UiKit.SKALD.has_char(letter.unicode_at(0)), "%s: no picture for %s" % [names[i], letter])


## The date comes before the name (D-075). This also stops the publication of a name too long.
func test_the_date_and_the_name_fit_beside_the_sound() -> void:
	var names: Array = NewsWindow.read().map(func(entry: Dictionary) -> String: return entry["version"])
	for size: Vector2i in SIZES:
		_open(size)
		var title: TitleScreen = _player.battle._cover
		var sound: Rect2 = title._sound.get_parent().get_global_rect()
		for name: String in names + ["Ippopotamo Turchese"]:
			title._corner.get_node("version").free()
			title._add_version("26.12.31 " + name)
			var plate: Rect2 = title._corner.get_node("version").get_global_rect()
			check(plate.end.x <= sound.position.x, "%s: %s ends at %.0f, the sound starts at %.0f" % [size, name, plate.end.x, sound.position.x])
		_screen.free()
	for name: String in names + ["Ippopotamo Turchese"]:
		check(UiKit.text_width(name.to_upper(), UiKit.SAGA) <= NewsWindow.WIDTH - 2.0 * NewsWindow.MARGIN, name + " in the news")


func test_the_news_open_and_close() -> void:
	for size: Vector2i in SIZES:
		_open(size)
		_player.play(0.1)
		var news: Array[Dictionary] = NewsWindow.read()
		check(_player.has_text(news[0]["version"]), "a build without a name shows the first one")
		check(_player.tap_button("version") and _window() != null, "%s: a touch opens the news" % size)
		check(_player.has_text(news[0]["notes"][0]), "this version")
		var card: Rect2 = _window()._card.get_global_rect()
		check(Rect2(Vector2.ZERO, size).encloses(card), "%s: inside the screen, %s" % [size, card])
		_player.tap(card.get_center())
		check(_window() != null, "a touch on the text closes nothing")
		check(_player.tap_button("close") and _window() == null, "the cross")
		_player.tap_button("version")
		_player.tap(Vector2(size.x / 2.0, size.y - 40.0))
		check(_window() == null and _player.battle._cover is TitleScreen, "a touch outside closes and presses nothing below")
		_screen.free()


func test_the_older_versions_are_reached_with_a_finger() -> void:
	_open(SIZES[0])
	_player.tap_button("version")
	var window: NewsWindow = _window()
	var middle: Vector2 = window._card.get_global_rect().get_center()
	for i: int in 20:
		_player.drag(middle + Vector2(0, 60), middle - Vector2(0, 60))
	var last: Control = window._list.get_child(-1)
	check(window._window.get_global_rect().encloses(last.get_global_rect()), "the last line, %s in %s" % [last.get_global_rect(), window._window.get_global_rect()])
	for i: int in 20:
		_player.drag(middle - Vector2(0, 60), middle + Vector2(0, 60))
	equal(window._list.position.y, 0.0, "and back to the first")
	check(_window() == window, "dragging closes nothing")
	_screen.free()
