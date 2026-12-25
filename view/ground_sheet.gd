class_name GroundSheet
extends Node
## Draws the ground sheets of any battlefield on the graphics card. See ground_sheet.gdshader for what they hold.

signal ready_to_read

const PAD := 600.0
const PLOTS := 32             # the plot map covers plots -16 to 15 both ways

var plots: ImageTexture       # one pixel for each farm plot. Red: kind times 20. Green: a random shade.
var _ports := {}


func draw(t: BattleTerrain) -> void:
	var p := Image.create(PLOTS, PLOTS, false, Image.FORMAT_RGB8)
	for y in PLOTS:
		for x in PLOTS:
			var c := Vector2i(x, y) - Vector2i(PLOTS, PLOTS) / 2
			p.set_pixel(x, y, Color8(plot_kind(c) * 20, absi(hash(c * 7)) % 256, 0))
	plots = ImageTexture.create_from_image(p)
	var woods := []
	var turn := []
	for w in t.woods:
		woods.append(Vector4(w.pos.x, w.pos.y, w.rx, w.ry))
		turn.append(w.rot)
	var roads := []
	for r: PackedVector2Array in t.roads:
		for i in r.size() - 1:
			var a := r[i]
			var b := r[i + 1]
			if i == 0:
				a += (a - b).normalized() * PAD * 1.5
			if i == r.size() - 2:
				b += (b - a).normalized() * PAD * 1.5
			roads.append(Vector4(a.x, a.y, b.x, b.y))
	var river := []
	var wide := []
	for r in t.rivers:
		for i in r.line.size() - 1:
			river.append(Vector4(r.line[i].x, r.line[i].y, r.line[i + 1].x, r.line[i + 1].y))
			wide.append(r.w)
	assert(woods.size() <= 10 and roads.size() <= 24 and river.size() <= 16 and t.villages.size() <= 6)
	for map in [false, true]:
		var port := SubViewport.new()
		port.size = Vector2i((t.size + Vector2(PAD, PAD) * 2.0) / 2.0)
		port.disable_3d = true
		port.transparent_bg = true
		port.render_target_update_mode = SubViewport.UPDATE_ONCE
		var mat := ShaderMaterial.new()
		mat.shader = load("res://view/ground_sheet.gdshader")
		var values := {"map": map, "field": t.size, "plots": plots, "woods": _fill(woods, 10, Vector4.ZERO), "turn": _fill(turn, 10, 0.0), "wood_n": woods.size(),
			"towns": _fill(t.villages.map(func(v): return Vector3(v.pos.x, v.pos.y, v.r)), 6, Vector3.ZERO), "town_n": t.villages.size(),
			"roads": _fill(roads, 24, Vector4.ZERO), "road_n": roads.size(), "river": _fill(river, 16, Vector4.ZERO), "river_w": _fill(wide, 16, 0.0), "river_n": river.size()}
		for k in values:
			mat.set_shader_parameter(k, values[k])
		var plate := ColorRect.new()
		plate.size = port.size
		plate.material = mat
		port.add_child(plate)
		add_child(port)
		_ports[map] = port
	if DisplayServer.get_name() != "headless":
		_wait.call_deferred()


func texture(map: bool) -> Texture2D:
	return _ports[map].get_texture()


## The finished sheet as a picture, or null when nothing can draw.
func image(map: bool) -> Image:
	return texture(map).get_image() if DisplayServer.get_name() != "headless" else null


func _wait() -> void:
	for i in 2:
		await RenderingServer.frame_post_draw
	ready_to_read.emit()


static func _fill(list: Array, n: int, blank: Variant) -> Array:
	var out := list.duplicate()
	while out.size() < n:
		out.append(blank)
	return out


static func plot_kind(cell: Vector2i) -> int:
	return Region.now.crops[absi(hash(cell)) % 10]
