class_name Figure
extends Control
## The portrait of a tower or of an enemy, whole: with every piece of a serpent and
## the tower that a guardian brings.

## Places of the pieces of a serpent, tail first.
const SERPENT: Array[Array] = [["tail", Vector2(27, -30)], ["body", Vector2(17, -19)], ["head", Vector2(-3, 0)]]

var _icons: Array[Icon] = []
var _is_animated := true


## With a `tint` only the shape is seen.
static func tower(parent: Control, at: Vector2, id: String, tint: Color = Color.TRANSPARENT) -> Figure:
	var figure: Figure = _create(parent, at)
	figure._add("towers/" + id, Vector2.ZERO, "idle_1", tint)
	return figure


static func enemy(parent: Control, at: Vector2, id: String, content: Content, tint: Color = Color.TRANSPARENT) -> Figure:
	var figure: Figure = _create(parent, at)
	var back: SpriteSheet = SpriteSheet.find("enemies/%s_back" % id)
	if back != null and SpriteSheet.find("enemies/" + id) == null:
		# Its halves and its tower move together only in a match.
		figure._is_animated = false
		figure._add("enemies/%s_back" % id, Vector2.ZERO, "down", tint)
		var brought: String = tower_of(id, content)
		if SpriteSheet.find("carried/" + brought) != null:
			figure._add("carried/" + brought, EnemyPainter.mount_of(back, back.frame_at(back.pick(["down"]), 0.0), false), "idle", tint)
		if SpriteSheet.find("enemies/%s_front" % id) != null:
			figure._add("enemies/%s_front" % id, Vector2.ZERO, "down", tint)
	elif not content.enemies[id]["segments"].is_empty():
		for piece: Array in SERPENT:
			figure._add("enemies/%s_%s" % [id, piece[0]], piece[1], "down", tint)
	else:
		figure._add("enemies/" + id, Vector2.ZERO, "down", tint)
	return figure


## A tower that a guardian can bring, always the same.
static func tower_of(guardian: String, content: Content) -> String:
	for level: String in content.levels:
		for wave: Dictionary in Loadout.new().entrust(content, content.levels[level], 0)["waves"]:
			if wave["guardian"].get("enemy", "") == guardian:
				return wave["guardian"]["unlocks"]
	return ""


func advance(now: float) -> void:
	if _is_animated:
		for icon: Icon in _icons:
			icon.seconds = now


static func _create(parent: Control, at: Vector2) -> Figure:
	var figure := Figure.new()
	figure.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(figure)
	figure.position = at
	return figure


func _add(sprite: String, at: Vector2, animation: String, tint: Color) -> void:
	var icon: Icon = Icon.create(self, at, sprite, animation)
	if tint.a > 0.0:
		UiKit.silhouette(icon, tint)
		_is_animated = false
	_icons.append(icon)
