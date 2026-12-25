class_name Route
extends RefCounted
## Finds a way round friendly regiments, and over rivers. Battle asks for the next point on each march.
##
## Every solid friend is a thick segment. The four corners round it are places to turn.
## A* runs over those corners, and tests an edge only when it needs it.
## The next point is a plain field on the regiment, so a saved battle keeps its routes.

const REFRESH := 5            # ticks between new routes
const ROOM := 4.0             # metres left between regiments
const TURN_COST := 25.0       # metres a turn of one radian is worth. It keeps a regiment on the way it chose.


## True when these two friends may not share ground.
## Skirmishers slip through any formation, and beaten troops run back through their own lines.
static func solid(a: Regiment, b: Regiment) -> bool:
	return a != b and a.side == b.side and a.fighting() and b.fighting() \
		and a.recoil <= 0.0 and b.recoil <= 0.0 \
		and a.form != Formations.Form.SKIRMISH and b.form != Formations.Form.SKIRMISH


## The direction that takes a away from b.
static func away(a: Regiment, b: Regiment) -> Vector2:
	var sa := a.spine()
	var sb := b.spine()
	var c := Geometry2D.get_closest_points_between_segments(sa[0], sa[1], sb[0], sb[1])
	var n := c[0] - c[1]
	if n.length_squared() < 0.01:
		n = a.pos - b.pos
	if n.length_squared() < 0.01:
		n = Vector2.RIGHT
	return n.normalized()


## Where to head now, on the way to a goal. Returns the goal itself when the way is open.
static func next_point(units: Array[Regiment], terrain: BattleTerrain, r: Regiment, to: Vector2, ticks: int) -> Vector2:
	if ticks % REFRESH == r.id % REFRESH or r.route_to.distance_squared_to(to) > 100.0:
		r.route_to = to
		r.route_next = _straight_over(terrain, r.pos, _find(units, terrain, r, to))
		r.route_open = r.route_next == to
	return to if r.route_open else r.route_next


## On a bridge or a ford, go straight to the far bank before turning.
static func _straight_over(terrain: BattleTerrain, p: Vector2, next: Vector2) -> Vector2:
	if terrain.rivers.is_empty() or terrain.river_at(p).gap > 4.0:
		return next
	var c := terrain.crossing_at(p)
	if c.is_empty():
		return next
	var out: Vector2 = c.across * signf((next - c.pos).dot(c.across))
	return c.pos + out * (c.w + 24.0)


static func _find(units: Array[Regiment], terrain: BattleTerrain, r: Regiment, to: Vector2) -> Vector2:
	var walls := []           # [end, end, clearance]
	var nodes: Array[Vector2] = [r.pos, to]
	var clear := r.footprint().x * 0.5 + ROOM
	for o in units:
		if not solid(r, o):
			continue
		# A friend who marches ahead, the same way, will be gone in time.
		if o.velocity.length() > 1.0 and o.velocity.dot(to - r.pos) > 0.5 * o.velocity.length() * r.pos.distance_to(to):
			continue
		# When two marches meet, the one with the lower id holds its course.
		if o.velocity.length() > 1.0 and r.id < o.id:
			continue
		var s := o.spine()
		var full: float = s[2] + clear
		# The start and the goal must stay usable, even in the gap beside a friend.
		var near := minf(_reach(r.pos, s), _reach(to, s)) - 1.0
		walls.append([s[0], s[1], maxf(0.5, minf(full, near))])
		var axis: Vector2 = (s[1] - s[0]).normalized()
		var side := axis.orthogonal()
		var k := full + 1.0
		for p: Vector2 in [s[0] - axis * k + side * k, s[0] - axis * k - side * k, s[1] + axis * k + side * k, s[1] + axis * k - side * k]:
			if terrain.inside(p) and not terrain.impassable(p, true) and p.distance_squared_to(r.pos) > 9.0:
				nodes.append(p)
	var guns := r.is_artillery()
	for c in terrain.crossings:
		for s in [-1.0, 1.0]:
			var p: Vector2 = c.pos + c.across * s * (c.w + 24.0)
			if p.distance_squared_to(r.pos) > 9.0:
				nodes.append(p)
	if _open(walls, r.pos, to) and not terrain.barred(r.pos, to, guns):
		return to
	var cost := PackedFloat32Array()
	cost.resize(nodes.size())
	cost.fill(INF)
	cost[0] = 0.0
	var from := PackedInt32Array()
	from.resize(nodes.size())
	var closed := PackedByteArray()
	closed.resize(nodes.size())
	while true:
		var at := -1
		var least := INF
		for i in nodes.size():
			if closed[i] == 0 and cost[i] + nodes[i].distance_to(to) < least:
				least = cost[i] + nodes[i].distance_to(to)
				at = i
		if at < 0:
			return to         # shut in. March straight and wait at the obstacle.
		if at == 1:
			break
		closed[at] = 1
		for i in range(1, nodes.size()):
			var c := cost[at] + nodes[at].distance_to(nodes[i])
			if at == 0:
				c += TURN_COST * absf(angle_difference(r.facing, (nodes[i] - r.pos).angle()))
			if closed[i] == 0 and c < cost[i] and _open(walls, nodes[at], nodes[i]) and not terrain.barred(nodes[at], nodes[i], guns):
				cost[i] = c
				from[i] = at
	var step := 1
	while from[step] != 0:
		step = from[step]
	return nodes[step]


static func _reach(p: Vector2, s: Array) -> float:
	return Geometry2D.get_closest_point_to_segment(p, s[0], s[1]).distance_to(p)


static func _open(walls: Array, a: Vector2, b: Vector2) -> bool:
	for w in walls:
		var c := Geometry2D.get_closest_points_between_segments(a, b, w[0], w[1])
		if c[0].distance_squared_to(c[1]) < w[2] * w[2]:
			return false
	return true
