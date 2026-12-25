class_name Sprites
extends RefCounted
## Loads sprite sheets and builds the instanced nodes that draw them.
## Sheet layouts are set in tools/art/build.py.

const STRIDE := 20            # floats per figure: transform 12, colour 4, custom 4
const FOOT_STAND := 0
const FOOT_MARCH := 1         # 6 frames
const FOOT_AIM := 7
const FOOT_FIRE := 8
const FOOT_LOAD := 9          # 2 frames
const FOOT_CHARGE := 11       # 4 frames
const HORSE_GALLOP := 7       # 6 frames
const HORSE_FIGHT := 13       # 2 frames
const DEAD := 15

static var _all: Array = []   # every sprite material, so the camera angle can be shared


static func forget() -> void:
	_all.clear()


static func face_camera(yaw: float) -> void:
	for m: ShaderMaterial in _all:
		m.set_shader_parameter("view_yaw", yaw)


static func _dress(m: ShaderMaterial, cell: Vector2, grid: Vector2, foot: Vector2, texel: float, fixed_row: float) -> void:
	m.set_shader_parameter("cell", cell)
	m.set_shader_parameter("grid", grid)
	m.set_shader_parameter("foot", foot)
	m.set_shader_parameter("texel", texel)
	m.set_shader_parameter("fixed_row", fixed_row)


## Returns the figure's material and the material of the shadow it throws.
## tone: how much of the figure brightening to use. Plants go below zero, to look dull and dry.
static func pair(sheet: String, cell: Vector2, grid: Vector2, foot: Vector2, texel := 1.0 / 12.0, fixed_row := -1.0, pull := 3.0, tone := 1.0) -> Array:
	var tex: Texture2D = load(Region.art(sheet) if sheet in ["trees", "tufts"] else Style.art(sheet))
	var m := ShaderMaterial.new()
	m.shader = load("res://view/sprite.gdshader")
	_dress(m, cell, grid, foot, texel, fixed_row)
	m.set_shader_parameter("sheet", tex)
	m.set_shader_parameter("pull", pull)
	m.set_shader_parameter("mud", 2.4 * tone if fixed_row < 0.0 else 0.0)
	m.set_shader_parameter("lift", lerpf(1.0, Style.LIFT, tone))
	m.set_shader_parameter("rich", lerpf(1.0, Style.RICH, tone))
	_all.append(m)
	var s := ShaderMaterial.new()
	s.shader = load("res://view/cast.gdshader")
	_dress(s, cell, grid, foot, texel, fixed_row)
	s.set_shader_parameter("sheet", tex)
	s.set_shader_parameter("fall", Region.shadow_fall())
	s.set_shader_parameter("ink", Region.now.shade)
	return [m, s]


static func soldier(uniform: String) -> Array:
	return pair(uniform, Vector2(120, 120), Vector2(16, 8), Vector2(60, 21))


static func rider(uniform: String) -> Array:
	var mats := pair(uniform, Vector2(144, 144), Vector2(16, 8), Vector2(72, 39))
	var m: ShaderMaterial = mats[0]
	m.set_shader_parameter("has_coat", true)
	m.set_shader_parameter("coat_mask", load(Style.art(uniform + "_coat")))
	for part in 3:
		m.set_shader_parameter(["coat", "mane", "shank"][part], Coats.table(part))
	return mats


## state: a place in Nations.COATS.
static func cannon(state: int) -> Array:
	return pair(Nations.GUNS[state] + "_cannon", Vector2(144, 144), Vector2(2, 8), Vector2(72, 39))


static func flag(state: int) -> Array:
	return pair("flags", Vector2(96, 144), Vector2(4, Nations.COATS.size()), Vector2(21, 3), 0.08, state, 3.0, 0.2)


## A town's great building, drawn from eight sides.
static func landmark(town: String, wide: bool) -> Array:
	var mats := pair("landmark_" + town, Vector2(320, 320), Vector2(1, 8), Vector2(160, 66), 0.82 if wide else 0.6, -1.0, 4.0, 0.0)
	mats[0].set_shader_parameter("broad", true)
	mats[0].set_shader_parameter("mud", 0.0)
	return mats


static func tree() -> Array:
	return pair("trees", Vector2(192, 192), Vector2(8, 1), Vector2(96, 18), 0.10, 0, 3.0, -0.7)


## Grass, flowers, wheat, and hedges or vines.
static func tuft() -> ShaderMaterial:
	var m: ShaderMaterial = pair("tufts", Vector2(64, 64), Vector2(8, 1), Vector2(32, 2), 0.0625, 0, 0.8, -0.6)[0]
	return m


static func multi(parent: Node3D, count: int, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true          # the Compatibility renderer needs both, or tints go wrong
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = count
	for i in count:
		mm.set_instance_color(i, Color.WHITE)
	mm.custom_aabb = AABB(Vector3(-700, -50, -700), Vector3(3000, 200, 2500))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n


## Write one figure into a buffer.
static func put(buf: PackedFloat32Array, i: int, at: Vector3, facing: float, frame: int, tint: float, coat := 0.0) -> void:
	var k := i * STRIDE
	buf[k] = 1.0
	buf[k + 3] = at.x
	buf[k + 5] = 1.0
	buf[k + 7] = at.y
	buf[k + 10] = 1.0
	buf[k + 11] = at.z
	buf[k + 16] = facing
	buf[k + 17] = frame
	buf[k + 18] = tint
	buf[k + 19] = coat


static func blank(count: int) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(count * STRIDE)
	return b
