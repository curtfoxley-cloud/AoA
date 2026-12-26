class_name CampRow
extends Button
## One regiment in camp. Left and right plan its recruits.

signal shift(steps: int)

var war: Division
var i := 0
var title_font: Font
var font: Font
var touch := false
var _held := 0.0

const STEP := 20
const BAR_X := 262.0
const BAR_W := 190.0


func _init(w: Division, index: int, tf: Font, f: Font, fingers: bool) -> void:
	war = w
	i = index
	title_font = tf
	font = f
	touch = fingers
	custom_minimum_size = Vector2(680, 42)
	mouse_entered.connect(grab_focus)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _gui_input(e: InputEvent) -> void:
	for d in [["ui_left", -1], ["ui_right", 1]]:
		if e.is_action(d[0]):
			accept_event()
			if e.is_action_pressed(d[0]):
				_held = 0.0
				shift.emit(d[1])
	var press: bool = e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
	if press and e.position.x > size.x - 92.0:
		accept_event()
		grab_focus()
		shift.emit(-1 if e.position.x < size.x - 46.0 else 1)


func _process(dt: float) -> void:
	if not has_focus():
		return
	var way := int(Input.is_action_pressed("ui_right")) - int(Input.is_action_pressed("ui_left"))
	_held = _held + minf(dt, 0.05) if way != 0 else 0.0
	if _held > 0.4:
		_held -= 0.09
		shift.emit(way)


static func grade(xp: float) -> String:
	return "Raw" if xp < 0.45 else ("Trained" if xp < 0.65 else ("Seasoned" if xp < 0.8 else "Veteran"))


## The largest letters, up to px, that let a name fit its place.
static func fit(f: Font, s: String, w: float, px: int) -> int:
	while px > 13 and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w:
		px -= 1
	return px


func _say(x: float, s: String, px := 19, col := Palette.INK, w := -1.0) -> void:
	draw_string(font, Vector2(x, 28), s, HORIZONTAL_ALIGNMENT_LEFT, w, fit(font, s, w, px) if w > 0.0 else px, col)


func _draw() -> void:
	var r: Dictionary = war.regiments[i]
	draw_rect(Rect2(Vector2.ZERO, size), Palette.PAPER if has_focus() else Palette.PAPER_DARK)
	if has_focus():
		draw_rect(Rect2(Vector2(1.5, 1.5), size - Vector2(3, 3)), Palette.FRANCE, false, 3.0)
	UnitCard.icon_for(self, r.arm, Rect2(10, 10, 32, 22), Palette.INK)
	_say(52, r.name, 20, Palette.INK, 130)
	_say(186, grade(war.mixed_xp(r)), 17, Palette.INK_SOFT)
	# Men with the colors, planned recruits, and empty places.
	draw_rect(Rect2(BAR_X, 13, BAR_W, 16), Color(Palette.INK, 0.2))
	var k: float = BAR_W / r.full
	draw_rect(Rect2(BAR_X, 13, r.men * k, 16), Palette.side(war.side) if "side" in war else Palette.FRANCE)
	draw_rect(Rect2(BAR_X + r.men * k, 13, r.draft * k, 16), Palette.GOOD)
	draw_rect(Rect2(BAR_X, 13, BAR_W, 16), Palette.INK, false, 1.5)
	_say(BAR_X + BAR_W + 10, "%d%s" % [r.men, " +%d" % r.draft if r.draft > 0 else ""], 19, Palette.BAD if r.men + r.draft < r.full * Division.LEAST else Palette.INK)
	if not r.choices.is_empty():
		draw_rect(Rect2(548, 9, 40, 24), Palette.BAD)
		_say(560, "!", 20, Color.WHITE)
	elif not r.honors.is_empty():
		_star(Vector2(556, 21), 8.0)
		_say(568, str(r.honors.size()), 18, Palette.INK_SOFT)
	for b in [[-1, size.x - 90.0], [1, size.x - 44.0]]:
		var can: bool = r.draft > 0 if b[0] < 0 else (r.men + r.draft < r.full and war.recruits >= Division.price(r.arm))
		var box := Rect2(b[1], 4, 40, 34)
		var col := Palette.INK if can else Color(Palette.INK, 0.3)
		draw_rect(box, col, false, 1.5)
		draw_line(box.get_center() - Vector2(7, 0), box.get_center() + Vector2(7, 0), col, 3.0)
		if b[0] > 0:
			draw_line(box.get_center() - Vector2(0, 7), box.get_center() + Vector2(0, 7), col, 3.0)


func _star(c: Vector2, s: float) -> void:
	var pts := PackedVector2Array()
	for n in 10:
		pts.append(c + Vector2.from_angle(-PI / 2 + n * PI / 5) * (s if n % 2 == 0 else s * 0.45))
	draw_colored_polygon(pts, Color("8a6414"))
