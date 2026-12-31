class_name Nav extends RefCounted
## Finds ways around walls, for pilots that no person flies.

const CELL := 24.0
const ROOM := 23.0             ## how far from a wall a pilot stays

var grid := AStarGrid2D.new()
var _layout := -1
var room := ROOM
var tramples := false        ## it walks right through anything that breaks
var exact := false           ## near() looks for the very nearest place, so that a big robot at a corner doesn't turn back and forth


## Look at the walls again if one has broken or a gate has moved.
func update(w: World) -> void:
	if _layout == w.layout:
		return
	_layout = w.layout
	if grid.region.size == Vector2i.ZERO:
		grid.region = Rect2i(Vector2i.ZERO, Vector2i((w.size / CELL).floor()))
		grid.cell_size = Vector2(CELL, CELL)
		grid.offset = Vector2(CELL, CELL) / 2.0
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.update()
	grid.fill_solid_region(grid.region, false)
	for i in w.walls.size():
		if tramples and w.blocks[i].hp > 0 and not w.blocks[i].strong:
			continue
		var wide := w.walls[i].grow(room)
		var a := Vector2i(((wide.position / CELL) - Vector2(0.5, 0.5)).ceil())
		var b := Vector2i(((wide.end / CELL) - Vector2(0.5, 0.5)).floor())
		grid.fill_solid_region(Rect2i(a, b - a + Vector2i.ONE).intersection(grid.region))


func cell(at: Vector2) -> Vector2i:
	return Vector2i((at / CELL).floor()).clamp(Vector2i.ONE, grid.region.size - Vector2i(2, 2))


func open(at: Vector2) -> bool:
	return not grid.is_point_solid(cell(at))


## The nearest open place to this one
func near(at: Vector2) -> Vector2:
	var c := cell(at)
	if not grid.is_point_solid(c):
		return grid.get_point_position(c)
	for r in range(1, 8):
		var best := Vector2.INF
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var n := c + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == r and grid.region.has_point(n) and not grid.is_point_solid(n):
					var place := grid.get_point_position(n)
					if not exact:
						return place
					if at.distance_squared_to(place) < at.distance_squared_to(best):
						best = place
		if best != Vector2.INF:
			return best
	return at


func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	return grid.get_point_path(cell(near(from)), cell(near(to)), true)
