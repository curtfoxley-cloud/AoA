class_name PlayCard
extends Button
## One play in the playbook: a small battle plan, a name and a line of text.

const SHEET := Vector2(190, 114)       # the drawing, at 1.9 pixels to a unit
const RED := Color("8f2c22")

var play := {}
var tag := ""                 # "Suggested" or "In use"
var title_font: Font
var side := 0                 # who gives the order. His own line stands at the bottom.


func _init(id: String, note: String, f: Font, ours := 0) -> void:
	side = ours
	play = Playbook.read(id)
	tag = note
	title_font = f
	custom_minimum_size = Vector2(214, 250)


func _p(x: float, y: float) -> Vector2:
	return Vector2((size.x - SHEET.x) * 0.5, 12) + Vector2(x, y) * 1.9


func _draw() -> void:
	var paper := Rect2(_p(0, 0), SHEET)
	draw_rect(paper, Color("d8cba8"))
	draw_rect(paper, Palette.INK_SOFT, false, 1.0)
	var edge := [Color("15233f"), Color("6b4c14")]
	# The enemy line, at the top.
	for i in 4:
		_block("foot", 20 + i * 20, 9, Palette.side(1 - side), edge[1 - side])
	for a in play.picture[1]:
		_arrow(a)
	for u in play.picture[0]:
		_block(u[0], u[1], u[2], Palette.side(side), edge[side])
	var y := paper.end.y + 26
	var px := 21
	while title_font.get_string_size(play.name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > size.x - 20:
		px -= 1
	draw_string(title_font, Vector2(12, y), play.name, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.INK)
	draw_multiline_string(get_theme_font("font"), Vector2(12, y + 21), play.text, HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, 17, 3, Palette.INK)
	if tag != "":
		var w := get_theme_font("font").get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 12
		draw_rect(Rect2(12, size.y - 29, w, 21), Palette.GOOD if tag == "Suggested" else Palette.INK)
		draw_string(get_theme_font("font"), Vector2(18, size.y - 13), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)


func _block(kind: String, x: float, y: float, col: Color, edge: Color) -> void:
	var s: Vector2 = {"foot": Vector2(28, 8), "column": Vector2(13, 20), "horse": Vector2(24, 11), "guns": Vector2(26, 9)}[kind]
	var r := Rect2(_p(x, y) - s * 0.5, s)
	match kind:
		"guns":
			for k in 3:
				draw_circle(_p(x, y) + Vector2((k - 1) * 9.0, 0), 3.4, col)
		"horse":
			draw_rect(r, Color("d8cba8"))
			draw_colored_polygon(PackedVector2Array([r.position + Vector2(0, s.y), r.position + Vector2(s.x, 0), r.end]), col)
			draw_rect(r, edge, false, 1.5)
		_:
			draw_rect(r, col)
			draw_rect(r, edge, false, 1.5)


func _arrow(a: Array) -> void:
	var from := _p(a[0], a[1])
	var to := _p(a[-2], a[-1])
	var bend := _p(a[2], a[3]) if a.size() > 4 else (from + to) * 0.5
	var pts := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		pts.append(from.lerp(bend, t).lerp(bend.lerp(to, t), t))
	draw_polyline(pts, RED, 2.0, true)
	var d := (pts[12] - pts[10]).normalized()
	draw_colored_polygon(PackedVector2Array([to + d * 3.0, to - d * 7.0 + d.orthogonal() * 4.5, to - d * 7.0 - d.orthogonal() * 4.5]), RED)
