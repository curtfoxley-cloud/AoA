class_name MarksView
extends MeshInstance3D
## Ground marks: selection boxes, order arrows, fire arcs, and the ghost of a planned move.

var field: FieldView
var _im := ImmediateMesh.new()
var _open := false


func _init() -> void:
	mesh = _im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	material_override = m
	custom_aabb = AABB(Vector3(-600, -50, -600), Vector3(2800, 200, 2300))


func begin() -> void:
	_im.clear_surfaces()
	_open = false


func finish() -> void:
	if _open:
		_im.surface_end()


func line(a: Vector2, b: Vector2, half: float, col: Color) -> void:
	if not _open:
		_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		_open = true
	col = Style.mark(col)
	var d := b - a
	var n := maxi(1, int(d.length() / 9.0))
	var s := d.normalized().orthogonal() * half
	for k in n:
		var p := a + d * k / n
		var q := a + d * (k + 1.0) / n
		for v in [p - s, p + s, q + s, p - s, q + s, q - s]:
			_im.surface_set_color(col)
			_im.surface_add_vertex(field.at(v, 0.9))


func ring(pos: Vector2, reach: float, half: float, col: Color) -> void:
	for i in 40:
		if i % 2 == 0:
			line(pos + Vector2.from_angle(i * TAU / 40.0) * reach, pos + Vector2.from_angle((i + 1) * TAU / 40.0) * reach, half, col)


func box(pos: Vector2, facing: float, size: Vector2, half: float, col: Color) -> void:
	var d := Vector2.from_angle(facing)
	var r := Vector2.from_angle(facing + PI * 0.5)
	var h := size * 0.5 + Vector2(3, 3)
	var c := [pos - r * h.x + d * h.y, pos + r * h.x + d * h.y, pos + r * h.x - d * h.y, pos - r * h.x - d * h.y]
	for i in 4:
		line(c[i], c[(i + 1) % 4], half, col)
	# A chevron shows the front.
	var tip := pos + d * (h.y + 11.0)
	line(tip, pos + d * (h.y + 3.0) - r * 9.0, half, col)
	line(tip, pos + d * (h.y + 3.0) + r * 9.0, half, col)


func arrow(a: Vector2, b: Vector2, half: float, col: Color) -> void:
	if a.distance_to(b) < 14.0:
		return
	var d := (b - a).normalized()
	line(a, b, half, col)
	line(b, b - d.rotated(0.5) * 13.0, half, col)
	line(b, b - d.rotated(-0.5) * 13.0, half, col)


func arc(pos: Vector2, facing: float, spread: float, reach: float, col: Color) -> void:
	var last := pos + Vector2.from_angle(facing - spread) * reach
	line(pos + Vector2.from_angle(facing - spread) * 12.0, last, 0.5, col)
	for i in range(1, 11):
		var p := pos + Vector2.from_angle(facing - spread + spread * 2.0 * i / 10.0) * reach
		line(last, p, 0.5, col)
		last = p
	line(pos + Vector2.from_angle(facing + spread) * 12.0, last, 0.5, col)
