class_name Pilot extends RefCounted
## A simple player for the tests. It finds its way around buildings, keeps its distance and dodges bullets.

const CELL := 32.0
var grid := AStarGrid2D.new()


func _init(w: World) -> void:
	grid.region = Rect2i(0, 0, int(w.size.x / CELL), int(w.size.y / CELL))
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = Vector2(CELL, CELL) / 2.0
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			var at := (Vector2(x, y) + Vector2(0.5, 0.5)) * CELL
			grid.set_point_solid(Vector2i(x, y), w.clear_of(at, 24.0) != at)


func fly(w: World) -> void:
	var you := w.you
	var goal: Robot = null
	for r in w.robots:
		if r.hp > 0 and (goal == null or r.pos.distance_to(you.pos) < goal.pos.distance_to(you.pos)):
			goal = r
	var to := w.start
	if goal:
		to = goal.pos - Vector2.UP.rotated(goal.heading) * 190.0   # behind it
	if not w.repairs.is_empty() and you.hp < 4:
		to = w.repairs[0]
	var way := _path(w, you.pos, to)
	var dodge := Vector2.ZERO
	for s in w.shots:
		if s.team == you.team:
			continue
		var off := you.pos - s.pos
		var ahead := off.dot(s.vel.normalized())
		var side := off - s.vel.normalized() * ahead
		if ahead > -5.0 and ahead < 130.0 and side.length() < 34.0:
			dodge += (side.normalized() if side.length() > 1.0 else s.vel.normalized().orthogonal()) * (1.5 - ahead / 130.0)
	you.move = (way + dodge * 2.0).limit_length(1.0)
	var foe := w.nearest_enemy(you.pos, you.team)
	var at := Vector2.INF
	if foe and foe.pos.distance_to(you.pos) < 300.0:
		at = foe.pos + foe.vel * 0.25
	elif goal and goal.pos.distance_to(you.pos) < 430.0:
		at = goal.pos
	you.turn = (at - you.pos).normalized() if at != Vector2.INF else Vector2.ZERO


func _path(w: World, a: Vector2, b: Vector2) -> Vector2:
	if a.distance_to(b) < 24.0:
		return Vector2.ZERO
	b = w.clear_of(b, 26.0)
	var cell := func(p: Vector2) -> Vector2i: return Vector2i((p / CELL).floor()).clamp(Vector2i.ZERO, grid.region.size - Vector2i.ONE)
	var path := grid.get_point_path(cell.call(a), cell.call(b), true)
	return (path[1] - a).normalized() if path.size() > 1 else (b - a).normalized()
