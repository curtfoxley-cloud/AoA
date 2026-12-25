class_name PurseCard
extends Button
## One thing the purse can buy: a regiment from Hesse-Kassel, a loan, or another use of money.

var heading := ""
var lines := []            # [text, color]
var foot := ["", Palette.INK]
var arm := -1
var title_font: Font
var marked := false        # it is under way, so it has a frame


func _init(name_: String, lines_: Array, foot_: Array, f: Font, wide: float, tall: float, arm_ := -1, marked_ := false) -> void:
	heading = name_
	lines = lines_
	foot = foot_
	title_font = f
	arm = arm_
	marked = marked_
	custom_minimum_size = Vector2(wide, tall)


func _draw() -> void:
	var font := get_theme_font("font")
	var w := size.x - 24
	var x := 12.0
	if arm >= 0:
		UnitCard.icon_for(self, arm, Rect2(12, 13, 32, 22), Palette.INK)
		x = 52.0
	# A long name gets smaller letters.
	var px := 23
	while px > 16 and title_font.get_string_size(heading, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > size.x - x - 8:
		px -= 1
	draw_string(title_font, Vector2(x, 32), heading, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.INK)
	var y := 58.0
	for l in lines:
		draw_multiline_string(font, Vector2(12, y), l[0], HORIZONTAL_ALIGNMENT_LEFT, w, 18, -1, l[1])
		y += font.get_multiline_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, w, 18).y + 2.0
	draw_string(font, Vector2(12, size.y - 11), foot[0], HORIZONTAL_ALIGNMENT_LEFT, w, 18, foot[1])
	if marked:
		draw_rect(Rect2(3, 3, size.x - 6, size.y - 6), Palette.FRANCE, false, 2.5)
