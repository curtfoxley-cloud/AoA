class_name Buildings
extends RefCounted
## Farmhouses and a church, built from flat faces with one drawn texture.
## The texture has four square tiles in a row: long wall, gable wall, roof, stone.

const TILE := 8.0             # metres of wall per tile


static func paint() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.88, 0.84, 0.78)
	m.albedo_texture = load(Region.art("house"))
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.metallic_specular = 0.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## A face with corners a (top left), b (top right), c (bottom right), d (bottom left).
static func _face(st: SurfaceTool, tile: int, a: Vector3, b: Vector3, c: Vector3, d: Vector3, size := Vector2.ONE, tint := Color.WHITE) -> void:
	var n := (b - a).cross(d - a).normalized() * -1.0
	var uv := [Vector2(0, 0), Vector2(size.x, 0), size, Vector2(0, size.y)]
	var p := [a, b, c, d]
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_normal(n)
		st.set_color(tint)
		st.set_uv(Vector2((tile + clampf(uv[i].x, 0.004, 0.996)) / 4.0, clampf(uv[i].y, 0.004, 0.996)))
		st.add_vertex(p[i])


static func _walls(st: SurfaceTool, w: float, h: float, l: float, tile_long: int, tile_end: int, off := Vector3.ZERO) -> void:
	var k := maxi(1, roundi(l / TILE))
	for s in [-1.0, 1.0]:
		for i in k:
			var z0: float = (-l * 0.5 + l * i / k) * s
			var z1: float = (-l * 0.5 + l * (i + 1) / k) * s
			_face(st, tile_long, off + Vector3(w * 0.5 * s, h, z1), off + Vector3(w * 0.5 * s, h, z0), off + Vector3(w * 0.5 * s, 0, z0), off + Vector3(w * 0.5 * s, 0, z1))
		_face(st, tile_end, off + Vector3(-w * 0.5 * s, h, l * 0.5 * s), off + Vector3(w * 0.5 * s, h, l * 0.5 * s), off + Vector3(w * 0.5 * s, 0, l * 0.5 * s), off + Vector3(-w * 0.5 * s, 0, l * 0.5 * s))


static func _roof(st: SurfaceTool, w: float, h: float, l: float, rise: float) -> void:
	var o := w * 0.5 + 0.8
	var e := l * 0.5 + 0.8
	var drop := h - 0.8 * rise / (w * 0.5)
	var k := maxi(1, roundi(l / TILE))
	for s in [-1.0, 1.0]:
		for i in k:
			var z0: float = (-e + 2.0 * e * i / k) * s
			var z1: float = (-e + 2.0 * e * (i + 1) / k) * s
			_face(st, 2, Vector3(0, h + rise, z1), Vector3(0, h + rise, z0), Vector3(o * s, drop, z0), Vector3(o * s, drop, z1))
		var z: float = l * 0.5 * s
		_face(st, 3, Vector3(0, h + rise, z), Vector3(0, h + rise, z), Vector3(w * 0.5, h, z), Vector3(-w * 0.5, h, z), Vector2(0.12, 0.1), Color("f7ecd2"))


static func house() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_walls(st, 10.0, 8.5, 17.0, 0, 1)
	_roof(st, 10.0, 8.5, 17.0, 3.6 if Region.now.church == "tower" else 6.5)
	_walls(st, 1.4, 4.0, 1.4, 3, 3, Vector3(2.0, 11.5, 4.0))
	return st.commit()


## A timber bridge along x. The deck lies almost flat on the banks, because troops walk at ground level.
static func bridge(long: float, wide: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var wood := Color("a07a52")
	var n := int(long / 1.1)
	for i in n:
		var x0 := -long * 0.5 + i * long / n
		var x1 := x0 + long / n - 0.12
		var z := wide * 0.5 + rng.randf_range(-0.25, 0.25)
		_face(st, 3, Vector3(x0, 0.28, -z), Vector3(x1, 0.28, -z), Vector3(x1, 0.28, z), Vector3(x0, 0.28, z), Vector2(0.1, 0.06), wood.darkened(rng.randf_range(0.0, 0.28)))
	for s in [-1.0, 1.0]:
		var z: float = s * wide * 0.5
		# The dark side of the deck, posts and a rail.
		_face(st, 3, Vector3(-long * 0.5, 0.28, z), Vector3(long * 0.5, 0.28, z), Vector3(long * 0.5, -1.2, z), Vector3(-long * 0.5, -1.2, z), Vector2(0.1, 0.06), Color("4a372a"))
		for y in [0.95, 1.55]:
			_beam(st, Vector3(-long * 0.5, y, z), Vector3(long * 0.5, y, z), 0.13, Color("8a6846"))
		for i in 9:
			var x := -long * 0.5 + long * i / 8.0
			_beam(st, Vector3(x, -0.6, z), Vector3(x, 1.75, z), 0.17, Color("75573b"))
	return st.commit()


static func _beam(st: SurfaceTool, a: Vector3, b: Vector3, half: float, tint: Color) -> void:
	var d := (b - a).normalized()
	var u := (Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).cross(d).normalized() * half
	var v := d.cross(u)
	for k in 4:
		var p := u.rotated(d, k * PI * 0.5) + v.rotated(d, k * PI * 0.5)
		var q := u.rotated(d, (k + 1) * PI * 0.5) + v.rotated(d, (k + 1) * PI * 0.5)
		_face(st, 3, a + p, b + p, b + q, a + q, Vector2(0.1, 0.06), tint.darkened(0.12 * k))


static func church() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_walls(st, 12.0, 11.0, 24.0, 3, 3)
	_roof(st, 12.0, 11.0, 24.0, 8.0)
	for k in 3:
		_walls(st, 7.5, 8.0, 7.5, 3, 3, Vector3(0, k * 8.0, 14.0))
	if Region.now.church == "tower":
		# A tall square bell tower with a low pyramid roof.
		for k in 2:
			_walls(st, 7.5, 8.0, 7.5, 3, 3, Vector3(0, 24.0 + k * 8.0, 14.0))
		for i in 4:
			var a := Vector3(4.4, 40.0, 0).rotated(Vector3.UP, 0) + Vector3(0, 0, 4.4)
			var lo := a.rotated(Vector3.UP, i * PI * 0.5) + Vector3(0, 0, 14.0)
			var hi := a.rotated(Vector3.UP, (i + 1) * PI * 0.5) + Vector3(0, 0, 14.0)
			var tip := Vector3(0, 47.0, 14.0)
			_face(st, 2, tip, tip, hi, lo)
		return st.commit()
	# The onion dome common along the Danube.
	var ring := [[4.4, 24.0], [4.6, 24.8], [3.2, 26.2], [4.3, 28.4], [4.0, 30.4], [2.2, 32.2], [0.7, 33.8], [0.25, 37.5]]
	for j in ring.size() - 1:
		for i in 8:
			var a := (i + 0.5) * TAU / 8.0
			var b := (i + 1.5) * TAU / 8.0
			var lo: Array = ring[j]
			var hi: Array = ring[j + 1]
			var c := Vector3(0, 0, 14.0)
			_face(st, 3, c + Vector3(cos(a) * hi[0], hi[1], sin(a) * hi[0]), c + Vector3(cos(b) * hi[0], hi[1], sin(b) * hi[0]),
				c + Vector3(cos(b) * lo[0], lo[1], sin(b) * lo[0]), c + Vector3(cos(a) * lo[0], lo[1], sin(a) * lo[0]), Vector2(0.12, 0.1), Color("6fae94") if i % 2 else Color("63a088"))
	return st.commit()
