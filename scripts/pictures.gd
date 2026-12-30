class_name Pictures
## Small drawings for the menus: a row of dots for a trait, and a map of an arena.

class Dots extends Control:
	var n := 0
	var paint := Color("35d3d6")

	func _init(count: int) -> void:
		n = count
		custom_minimum_size = Vector2(46, 10)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in 5:
			draw_rect(Rect2(i * 9.5, size.y / 2.0 - 4.0, 7.5, 8), paint if i < n else Color(1, 1, 1, 0.16))


class ArenaMap extends Control:
	const PAINT := {
		"tower": Color("5c7288"), "container": Color("2f8f93"), "car": Color("d8443a"), "boulder": Color("9aa190"), "log": Color("8d6641"),
		"mesa": Color("8f4a2c"), "house": Color("a8503c"), "hedge": Color("2f5c2a"), "fence": Color("ecd0a0"), "neon": Color("35d3d6"), "gate": Color("ffb02e"),
		"scrap": Color("8a5a3c"), "ice": Color("9cc4d8"), "rampart": Color("b0563c"), "pine": Color(0.45, 0.62, 0.6, 0.9),
		"tree": Color(0.2, 0.42, 0.16, 0.9), "steam": Color(1, 1, 1, 0.6), "dust": Color(0.98, 0.84, 0.6, 0.6),
	}
	var world: World
	var ground: Texture2D
	var neon: Color

	func _init(map: Dictionary, wide := 90.0) -> void:
		world = World.new(map, [], 1)
		neon = Color(map.get("neon", "35d3d6"))
		ground = load("res://art/%s/%s.webp" % ["levels" if world.level else "arenas", map.id])
		custom_minimum_size = Vector2(wide, wide * world.size.y / world.size.x)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true

	func _draw() -> void:
		var k := custom_minimum_size.x / world.size.x
		draw_texture_rect(ground, Rect2(Vector2.ZERO, custom_minimum_size), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
		for b in world.blocks + world.gates:
			draw_rect(b.rect.grow(4.0), neon if b.look == "neon" else PAINT[b.look])
		for c in world.covers:
			draw_circle(c.pos, c.r, PAINT[c.look])


## A drone, or a robot put together from its body and its guns
class Portrait extends Control:
	var id := ""

	func _init(what: String, wide := 54.0) -> void:
		id = what
		custom_minimum_size = Vector2(wide, wide)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var robot := Troops.ROBOTS.has(id)
		var walker: bool = robot and (id == "overseer" or Troops.ROBOTS[id].has("attacks"))
		for part: String in ([id, Troops.ROBOTS[id].gun] if walker and Troops.ROBOTS[id].has("gun") else [id] if walker else ["hull", "turret"] if robot else [id]):
			var pic: Texture2D = load("res://art/sprites/%s.png" % part)
			var n: Vector2 = pic.get_size() * size.x / (330.0 if robot and not walker else 300.0 * Troops.ROBOTS[id].body / 34.0 if walker and Troops.ROBOTS[id].has("gun") else maxf(pic.get_width(), pic.get_height()))
			draw_texture_rect(pic, Rect2((size - n) / 2.0, n), false, Troops.ROBOTS[id].tint if robot else Color.WHITE)
