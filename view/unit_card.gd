class_name UnitCard
extends Button
## One regiment of the player on the bottom bar.

var r: Regiment
var chosen := false
var lift := 0.0           # 1 when just picked, then falls to 0
var font: Font


func _init(reg: Regiment) -> void:
	r = reg
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(112, 92)
	flat = true
	font = load("res://assets/fonts/AlegreyaSans-Bold.ttf")


func _process(dt: float) -> void:
	lift = move_toward(lift, 0.0, dt * 5.0)


func _draw() -> void:
	draw_set_transform(Vector2(0, -10.0 * lift))
	var gone := not r.on_field()
	var bg := Palette.PAPER if chosen else Palette.PAPER_DARK
	if gone:
		bg = Palette.PAPER_DARK.darkened(0.35)
	elif r.state == Regiment.State.ROUTING:
		bg = bg.lerp(Palette.BAD, 0.35)
	elif r.state == Regiment.State.WAVERING:
		bg = bg.lerp(Palette.WARN, 0.4)
	draw_rect(Rect2(Vector2.ZERO, size), bg)
	draw_rect(Rect2(0, 0, size.x, 5), Palette.side(r.side))
	if chosen:
		draw_rect(Rect2(Vector2(1.5, 1.5), size - Vector2(3, 3)), Palette.INK, false, 3.0)
	icon_for(self, r.arm, Rect2(8, 12, 32, 22), Palette.INK)
	draw_string(font, Vector2(46, 31), str(r.men), HORIZONTAL_ALIGNMENT_LEFT, size.x - 48, 21, Palette.INK)
	if r.fighting() and r.order != Regiment.Order.HOLD:
		# A badge shows that the regiment is carrying out an order.
		var c := Vector2(size.x - 16, 23)
		draw_circle(c, 11, [Palette.FRANCE, Palette.FRANCE, Palette.WARN, Palette.BAD][r.order])
		draw_line(c - Vector2(6, 0), c + Vector2(5, 0), Color.WHITE, 2.5)
		draw_polyline(PackedVector2Array([c + Vector2(0, -5), c + Vector2(6, 0), c + Vector2(0, 5)]), Color.WHITE, 2.5)
	if r.fighting() and r.hold_fire:
		# A crossed-out ball: loaded, and waiting for the word.
		var c := Vector2(size.x - 16, 47)
		draw_circle(c, 9, Palette.PAPER)
		draw_circle(c, 5, Palette.INK)
		draw_arc(c, 9, 0, TAU, 24, Palette.BAD, 2.5)
		draw_line(c + Vector2(-6, 6), c + Vector2(6, -6), Palette.BAD, 2.5)
	var room := size.x - (34 if r.hold_fire else 12)
	draw_string(font, Vector2(8, 56), r.name, HORIZONTAL_ALIGNMENT_LEFT, room, CampRow.fit(font, r.name, room, 18), Palette.INK)
	var word: String = Palette.morale_word(r) if r.state != Regiment.State.STEADY else Formations.FORM[r.next_form if r.changing() else r.form].name
	if r.state == Regiment.State.STEADY:
		word = {"Unlimber": "Deployed", "Limber": "Limbered"}.get(word, word)
	draw_string(font, Vector2(8, 74), word, HORIZONTAL_ALIGNMENT_LEFT, size.x - 12, 16, Palette.INK_SOFT)
	var w := size.x - 16
	draw_rect(Rect2(8, 80, w, 6), Color(Palette.INK, 0.25))
	if not gone:
		draw_rect(Rect2(8, 80, w * clampf(r.morale / 100.0, 0, 1), 6), Palette.morale(r.morale))


## Simple arm symbols: crossed belts, sabre stroke, or shot.
static func icon_for(c: CanvasItem, arm: int, b: Rect2, col: Color) -> void:
	c.draw_rect(b, col, false, 2.0)
	var e := b.end
	match arm:
		Formations.Arm.LINE_INFANTRY:
			c.draw_line(b.position, e, col, 2.0)
			c.draw_line(Vector2(b.position.x, e.y), Vector2(e.x, b.position.y), col, 2.0)
		Formations.Arm.LIGHT_INFANTRY:
			c.draw_line(b.position, e, col, 2.0)
			c.draw_line(Vector2(b.position.x, e.y), Vector2(e.x, b.position.y), col, 2.0)
			c.draw_circle(b.get_center() - Vector2(0, b.size.y * 0.32), 2.6, col)
		Formations.Arm.HEAVY_CAVALRY:
			c.draw_colored_polygon(PackedVector2Array([Vector2(b.position.x, e.y), Vector2(e.x, b.position.y), e]), col)
		Formations.Arm.LIGHT_CAVALRY:
			c.draw_line(Vector2(b.position.x, e.y), Vector2(e.x, b.position.y), col, 2.0)
		Formations.Arm.ARTILLERY:
			c.draw_circle(b.get_center(), b.size.y * 0.27, col)
