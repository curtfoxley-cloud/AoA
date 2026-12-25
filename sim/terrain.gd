class_name BattleTerrain
extends RefCounted
## The ground. Hills, woods, vineyards, villages and roads, with the queries the battle needs.

const CELL := 10.0

var size := Vector2(1600, 1100)
var hills: Array = []      # {pos, r, h}
var woods: Array = []      # {pos, rx, ry, rot}
var vines: Array = []      # {pos, half, rot}, rows of vines on stakes
var rivers: Array = []     # {line, w, deep}. w is half the width. The line runs past the field at both ends.
var crossings: Array = []  # {pos, r, bridge, across}. r is half the width that troops can use. across is worked out in bake().
var keys: Array = []       # {pos, name}, the key ground both armies want
var villages: Array = []   # {pos, r}
var roads: Array = []      # PackedVector2Array
var _w := 0
var _d := 0
var _grid := PackedFloat32Array()


func bake() -> void:
	for c in crossings:
		var near := river_at(c.pos)
		c.across = near.along.orthogonal()
		c.deep = near.river.deep
		c.w = near.river.w
	_w = int(size.x / CELL) + 1
	_d = int(size.y / CELL) + 1
	_grid.resize(_w * _d)
	for j in _d:
		for i in _w:
			_grid[j * _w + i] = _raw_height(Vector2(i, j) * CELL)


func _raw_height(p: Vector2) -> float:
	var h := 1.6 * sin(p.x * 0.011) * cos(p.y * 0.013)
	for hill in hills:
		h += hill.h * exp(-p.distance_squared_to(hill.pos) / (hill.r * hill.r))
	return h


func height(p: Vector2) -> float:
	var x := clampf(p.x / CELL, 0.0, _w - 1.001)
	var y := clampf(p.y / CELL, 0.0, _d - 1.001)
	var i := int(x)
	var j := int(y)
	var fx := x - i
	var fy := y - j
	var k := j * _w + i
	return lerpf(lerpf(_grid[k], _grid[k + 1], fx), lerpf(_grid[k + _w], _grid[k + _w + 1], fx), fy)


## Rise per metre when moving from p in direction dir.
func slope(p: Vector2, dir: Vector2) -> float:
	return (height(p + dir * 12.0) - height(p - dir * 12.0)) / 24.0


func in_woods(p: Vector2) -> bool:
	for w in woods:
		var q: Vector2 = (p - w.pos).rotated(-w.rot)
		if (q.x * q.x) / (w.rx * w.rx) + (q.y * q.y) / (w.ry * w.ry) <= 1.0:
			return true
	return false


func in_vines(p: Vector2) -> bool:
	for v in vines:
		var q: Vector2 = (p - v.pos).rotated(-v.rot)
		if absf(q.x) <= v.half.x and absf(q.y) <= v.half.y:
			return true
	return false


# --- Water ------------------------------------------------------------------

## The closest river: {gap, point, along, river}. gap is the distance to its bank, below zero in the water.
func river_at(p: Vector2) -> Dictionary:
	var best := {"gap": INF}
	for river in rivers:
		var line: PackedVector2Array = river.line
		for i in line.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])
			var gap: float = q.distance_to(p) - river.w
			if gap < best.gap:
				best = {"gap": gap, "point": q, "along": (line[i + 1] - line[i]).normalized(), "river": river}
	return best


## The bridge or ford at a point, or an empty dictionary.
func crossing_at(p: Vector2) -> Dictionary:
	for c in crossings:
		var d: Vector2 = p - c.pos
		if absf(d.dot(c.across.orthogonal())) <= c.r and absf(d.dot(c.across)) <= c.w + 14.0:
			return c
	return {}


## True in water that this kind of regiment cannot enter. Guns need a bridge or a ford even at a stream.
func impassable(p: Vector2, guns := false) -> bool:
	if rivers.is_empty():
		return false
	var near := river_at(p)
	return near.gap < 0.0 and (near.river.deep or guns) and crossing_at(p).is_empty()


## True when troops wade: in a stream or on a ford.
func wading(p: Vector2) -> bool:
	if rivers.is_empty() or river_at(p).gap >= 0.0:
		return false
	return not crossing_at(p).get("bridge", false)


## True when a straight march from a to b runs into water that cannot be crossed there.
func barred(a: Vector2, b: Vector2, guns := false) -> bool:
	for river in rivers:
		if not river.deep and not guns:
			continue
		var line: PackedVector2Array = river.line
		for i in line.size() - 1:
			var hit = Geometry2D.segment_intersects_segment(a, b, line[i], line[i + 1])
			if hit != null and crossing_at(hit).is_empty():
				return true
	return false


## Moves a point out of the water, to the bank on its own side.
func dry(p: Vector2) -> Vector2:
	if rivers.is_empty():
		return p
	var near := river_at(p)
	if near.gap >= 10.0:
		return p
	var out: Vector2 = p - near.point
	if out.length_squared() < 0.01:
		out = near.along.orthogonal()
	return clamp_inside(near.point + out.normalized() * (near.river.w + 11.0))


## True when a march to the next point goes over a narrow crossing soon, so the regiment must be in column.
func defile(p: Vector2, next: Vector2) -> bool:
	for c in crossings:
		if c.deep and p.distance_squared_to(c.pos) < 12100.0 \
				and Geometry2D.get_closest_point_to_segment(c.pos, p, next).distance_squared_to(c.pos) < 2025.0:
			return true
	return false


func in_village(p: Vector2) -> bool:
	for v in villages:
		if p.distance_squared_to(v.pos) <= v.r * v.r:
			return true
	return false


func on_road(p: Vector2) -> bool:
	for road: PackedVector2Array in roads:
		for i in road.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, road[i], road[i + 1]).distance_squared_to(p) < 144.0:
				return true
	return false


func kind_at(p: Vector2) -> String:
	if not rivers.is_empty() and river_at(p).gap < 0.0:
		var c := crossing_at(p)
		return "Stream" if c.is_empty() else ("Bridge" if c.bridge else "Ford")
	if in_village(p):
		return "Village"
	if in_woods(p):
		return "Woods"
	if on_road(p):
		return "Road"
	if in_vines(p):
		return "Vineyard"
	return "High ground" if height(p) > 9.0 else "Open ground"


func speed_factor(p: Vector2, dir: Vector2, arm: int, form: int) -> float:
	var f := 1.0
	if wading(p):
		f = 0.55 if Formations.is_cavalry(arm) else 0.4
	elif in_woods(p):
		if form == Formations.Form.SKIRMISH:
			f = 0.85
		elif Formations.is_cavalry(arm):
			f = 0.35
		elif arm == Formations.Arm.ARTILLERY:
			f = 0.25
		else:
			f = 0.5
	elif in_village(p):
		f = 0.6
	elif (form == Formations.Form.COLUMN or form == Formations.Form.LIMBERED) and on_road(p):
		f = 1.25
	elif in_vines(p) and not on_road(p):
		if form != Formations.Form.SKIRMISH:
			f = 0.5 if Formations.is_cavalry(arm) else 0.7
	return f * (1.0 - clampf(slope(p, dir) * 3.0, -0.08, 0.5))


## Multiplier on casualties taken from fire. Lower is safer.
func cover_factor(p: Vector2) -> float:
	if wading(p):
		return 1.3
	if in_village(p):
		return 0.5
	if in_woods(p):
		return 0.62
	return 0.85 if in_vines(p) else 1.0


## True when ground and trees leave a clear view from a to b.
func clear_view(a: Vector2, b: Vector2) -> bool:
	var d := a.distance_to(b)
	if d < 30.0:
		return true
	var ha := height(a) + 3.0
	var hb := height(b) + 3.0
	var steps := clampi(int(d / 25.0), 3, 40)
	var trees := 0.0
	for i in range(1, steps):
		var t := i / float(steps)
		var p := a.lerp(b, t)
		if height(p) > lerpf(ha, hb, t):
			return false
		if in_woods(p):
			trees += d / steps
			if trees > 70.0:
				return false
	return true


func inside(p: Vector2) -> bool:
	return p.x >= 0.0 and p.y >= 0.0 and p.x <= size.x and p.y <= size.y


func clamp_inside(p: Vector2, margin := 30.0) -> Vector2:
	return p.clamp(Vector2(margin, margin), size - Vector2(margin, margin))
