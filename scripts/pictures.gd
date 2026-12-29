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
		"tree": Color(0.2, 0.42, 0.16, 0.9), "steam": Color(1, 1, 1, 0.6), "dust": Color(0.98, 0.84, 0.6, 0.6),
	}
	var world: World
	var ground: Texture2D

	func _init(map: Dictionary) -> void:
		world = World.new(map, [], 1)
		ground = load("res://art/arenas/%s.webp" % map.id)
		custom_minimum_size = Vector2(90, 90.0 * world.size.y / world.size.x)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true

	func _draw() -> void:
		var k := custom_minimum_size.x / world.size.x
		draw_texture_rect(ground, Rect2(Vector2.ZERO, custom_minimum_size), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
		for b in world.blocks + world.gates:
			draw_rect(b.rect.grow(4.0), PAINT[b.look])
		for c in world.covers:
			draw_circle(c.pos, c.r, PAINT[c.look])
