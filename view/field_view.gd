class_name FieldView
extends Node3D
## Draws the ground, woods, village and roads.
## GroundSheet draws the maps of fields, roads and woods when a battle opens. The plants follow, because they read those maps.

var terrain: BattleTerrain
var _sheet: GroundSheet
var _mat: ShaderMaterial


func build(t: BattleTerrain) -> void:
	terrain = t
	for c in get_children():
		c.queue_free()
	_ground()
	_woods()
	_village()
	_bridges()
	if DisplayServer.get_name() == "headless":
		_plants(null)
		return
	var sheet := _sheet
	var mat := _mat
	await sheet.ready_to_read
	if sheet != _sheet:
		return                       # another field has opened meanwhile
	# Keep plain pictures. They stay sharp far away, and the drawing boards can go.
	var lines := sheet.image(false)
	lines.generate_mipmaps()
	var map := sheet.image(true)
	mat.set_shader_parameter("lines", ImageTexture.create_from_image(lines))
	mat.set_shader_parameter("banks", ImageTexture.create_from_image(map))
	sheet.queue_free()
	_plants(map)


func at(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, terrain.height(p) + up, p.y)


func _ground() -> void:
	# The mesh runs past the playable field, so no hard edge shows at the horizon.
	var step := 10.0
	var pad := 60
	var nx := int(terrain.size.x / step) + pad * 2
	var nz := int(terrain.size.y / step) + pad * 2
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in nz + 1:
		for i in nx + 1:
			var p := Vector2(i - pad, j - pad) * step
			var h := terrain._raw_height(p)
			verts.append(Vector3(p.x, h, p.y))
			norms.append(Vector3(h - terrain._raw_height(p + Vector2(step, 0)), step, h - terrain._raw_height(p + Vector2(0, step))).normalized())
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			idx.append_array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_sheet = GroundSheet.new()
	add_child(_sheet)
	_sheet.draw(terrain)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://view/ground.gdshader")
	mat.set_shader_parameter("lines", _sheet.texture(false))
	mat.set_shader_parameter("plots", _sheet.plots)
	mat.set_shader_parameter("field", terrain.size)
	mat.set_shader_parameter("wash_of", Region.now.wash)
	mat.set_shader_parameter("mud", Region.now.mud)
	mat.set_shader_parameter("has_river", not terrain.rivers.is_empty())
	mat.set_shader_parameter("banks", _sheet.texture(true))
	mat.set_shader_parameter("water", Region.now.water)
	var spots := []
	for c in terrain.crossings.slice(0, 4):
		spots.append(Vector4(c.pos.x, c.pos.y, c.r, 0.0 if c.bridge else 1.0))
	while spots.size() < 4:
		spots.append(Vector4.ZERO)
	mat.set_shader_parameter("crossings", spots)
	var hills := []
	for h in terrain.hills.slice(0, 8):
		hills.append(Vector4(h.pos.x, h.pos.y, h.r, h.h))
	hills.resize(8)
	mat.set_shader_parameter("hills", hills.map(func(h): return h if h else Vector4.ZERO))
	mat.set_shader_parameter("origin", -Vector2(pad, pad) * step)
	mat.set_shader_parameter("span", terrain.size + Vector2(pad, pad) * step * 2.0)
	_mat = mat
	_add(mesh, mat)


func _add(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	add_child(m)
	return m


func _woods() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var spots := []           # [place, variant]
	for w in terrain.woods:
		var count := int(w.rx * w.ry * PI / 170.0)
		for i in count:
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf())
			var p: Vector2 = w.pos + Vector2(cos(a) * w.rx * r, sin(a) * w.ry * r).rotated(w.rot)
			spots.append([p, rng.randi() % 4 if rng.randf() < 0.82 else 6 + rng.randi() % 2])
	# Tall trees line the roads outside the field. Lone oaks and bushes stand beyond it.
	for road: PackedVector2Array in terrain.roads:
		for end in [[road[0], road[1]], [road[-1], road[-2]]]:
			var d: Vector2 = (end[0] - end[1]).normalized()
			for k in range(1, 24):
				for s in [-10.0, 10.0]:
					spots.append([end[0] + d * k * 22.0 + d.orthogonal() * s, 4 + (k % 2)])
	for i in 420:
		var p := Vector2(rng.randf_range(-560, terrain.size.x + 560), rng.randf_range(-560, terrain.size.y + 560))
		if not Rect2(Vector2(-25, -25), terrain.size + Vector2(50, 50)).has_point(p):
			if terrain.river_at(p).gap > 8.0:
				spots.append([p, rng.randi() % 4 if rng.randf() < 0.7 else 6 + rng.randi() % 2])
	# Mulberries edge the vineyards.
	for v in terrain.vines:
		for k in range(-6, 7):
			for s in [-1.0, 1.0]:
				spots.append([v.pos + Vector2(k / 6.0 * v.half.x, s * (v.half.y + 5.0)).rotated(v.rot), 0 if k % 2 else 2])
	var mats := Sprites.tree()
	var shade := Sprites.multi(self, spots.size(), mats[1])
	var trees := Sprites.multi(self, spots.size(), mats[0])
	var buf := Sprites.blank(spots.size())
	for i in spots.size():
		var p: Vector2 = spots[i][0]
		Sprites.put(buf, i, Vector3(p.x, terrain._raw_height(p), p.y), 0.0, spots[i][1], rng.randf_range(0.88, 1.06))
	shade.multimesh.buffer = buf
	trees.multimesh.buffer = buf


## Grass, flowers, hedges and standing wheat. They give the ground depth at close range.
func _plants(map: Image) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var spots := []           # [place, variant]
	for i in 5200:
		var p := Vector2(rng.randf_range(-120, terrain.size.x + 120), rng.randf_range(-120, terrain.size.y + 120))
		match _kind(map, p):
			0:
				spots.append([p, [0, 1, 2, 0, 1, 2, 3][rng.randi() % 7]])
			1:
				spots.append([p, [0, 1, 2, 3, 4][rng.randi() % 5]])
			4, 7:
				if rng.randf() < 0.3:
					spots.append([p, 1])
	# Reeds and long grass on the river banks.
	for river in terrain.rivers:
		var line: PackedVector2Array = river.line
		for i in line.size() - 1:
			var d := line[i + 1] - line[i]
			for k in int(d.length() / 4.0):
				for s in [-1.0, 1.0]:
					var p: Vector2 = line[i] + d.normalized() * k * 4.0 + d.normalized().orthogonal() * s * (river.w + rng.randf_range(0.5, 5.0))
					if rng.randf() < 0.6 and p.x > -120 and p.y > -120 and p.x < terrain.size.x + 120 and p.y < terrain.size.y + 120 and terrain.river_at(p).gap > 0.3 and terrain.crossing_at(p).is_empty() and not terrain.on_road(p):
						spots.append([p, [0, 1, 2, 2][rng.randi() % 4]])
	# Hedges divide some of the plots, with gaps where carts pass.
	for j in range(-4, 17):
		for i in range(-4, 17):
			for side in 2:
				if hash(Vector3i(i, j, side)) % 5 >= Region.now.hedges:
					continue
				var long := 90.0 if side else 130.0
				for k in int(long / 2.6):
					var u := k * 2.6 + rng.randf_range(-0.4, 0.4)
					if absf(u - long * 0.5) < 7.0 or u < 8.0 or u > long - 8.0:
						continue
					var p := (Vector2(i * 130.0, j * 90.0) + (Vector2(0, u) if side else Vector2(u, 0)) + Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))).rotated(-0.18)
					if p.x > -120 and p.y > -120 and p.x < terrain.size.x + 120 and p.y < terrain.size.y + 120 and _kind(map, p) < 5 and not terrain.on_road(p):
						spots.append([p, 7])
	# Vines hang between stakes, in rows with room for a cart.
	for v in terrain.vines:
		for j in range(ceili(-v.half.y / 7.0), floori(v.half.y / 7.0) + 1):
			for i in range(ceili(-v.half.x / 3.4), floori(v.half.x / 3.4) + 1):
				var p: Vector2 = v.pos + Vector2(i * 3.4, j * 7.0).rotated(v.rot)
				if not terrain.on_road(p) and not terrain.in_village(p):
					spots.append([p, 7])
	# Wheat stands in rows that follow the plots.
	for j in range(-8, 160 if Region.now.wheat else -8):
		for i in range(-40, 460):
			var p := Vector2(i * 3.9 + (j % 2) * 1.9, j * 7.5).rotated(-0.18) + Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.6, 0.6))
			if p.x > -120 and p.y > -120 and p.x < terrain.size.x + 120 and p.y < terrain.size.y + 120 and _kind(map, p) == 2 and not terrain.in_vines(p):
				spots.append([p, 5 + rng.randi() % 2])
	var buf := Sprites.blank(spots.size())
	for i in spots.size():
		var p: Vector2 = spots[i][0]
		Sprites.put(buf, i, Vector3(p.x, terrain._raw_height(p), p.y), 0.0, spots[i][1], rng.randf_range(0.86, 1.06))
	Sprites.multi(self, spots.size(), Sprites.tuft()).multimesh.buffer = buf


func _bridges() -> void:
	for c in terrain.crossings:
		if c.bridge:
			var b := _add(Buildings.bridge(c.w * 2.0 + 14.0, c.r * 2.0), Buildings.paint())
			# Lay the deck on both banks, so it does not sink into a slope.
			var x := at(c.pos + c.across * (c.w + 7.0)) - at(c.pos - c.across * (c.w + 7.0))
			var side: Vector2 = c.across.orthogonal() * -c.r
			var z := at(c.pos + side) - at(c.pos - side)
			var up := z.cross(x).normalized()
			b.transform = Transform3D(Basis(x.normalized(), up, x.normalized().cross(up)), (at(c.pos + c.across * (c.w + 7.0), 0.15) + at(c.pos - c.across * (c.w + 7.0), 0.15)) * 0.5)


func _kind(map: Image, p: Vector2) -> int:
	if map == null:
		return GroundSheet.plot_kind(Vector2i((p.rotated(0.18) / Vector2(130, 90)).floor()))
	var q := (p + Vector2(600, 600)) / 2.0
	if q.x < 0 or q.y < 0 or q.x >= map.get_width() or q.y >= map.get_height():
		return 0
	return roundi(map.get_pixelv(Vector2i(q)).r8 / 20.0)


func _village() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var paint := Buildings.paint()
	var mesh := Buildings.house()
	for v in terrain.villages:
		var church := _add(Buildings.church(), paint)
		church.transform = Transform3D(Basis(Vector3.UP, 0.5), at(v.pos + Vector2(26, -26), -0.4))
		for i in 11:
			var a := i * 2.4
			var p: Vector2 = v.pos + Vector2.from_angle(a) * (22.0 + 4.0 * i)
			if terrain.on_road(p) or p.distance_to(v.pos + Vector2(26, -26)) < 26.0:
				continue
			_add(mesh, paint).transform = Transform3D(Basis(Vector3.UP, a + rng.randf_range(-0.3, 0.3)), at(p, -0.4))
