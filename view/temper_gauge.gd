class_name TemperGauge
extends Control
## The gauge of a state, drawn as a brass rule with a pointer. The balance of the Republic has its zero in the middle.

var c: Campaign
var side := 0
var title_font: Font


func _init(campaign: Campaign, of_side: int, f: Font) -> void:
	c = campaign
	side = of_side
	title_font = f
	custom_minimum_size = Vector2(1160, 46)


func _draw() -> void:
	var both := Temper.id_of(side) == "republic"
	var x := Temper.level(c, side)
	var font := get_theme_font("font")
	var left := 250.0
	var w := size.x - left - 250.0
	if both:
		draw_string(title_font, Vector2(0, 30), "The regents", HORIZONTAL_ALIGNMENT_RIGHT, left - 20, 23, Palette.INK)
		draw_string(title_font, Vector2(left + w + 20, 30), "The House of Orange", HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color("a8541c"))
	else:
		draw_string(title_font, Vector2(0, 30), Temper.of(c, side).gauge, HORIZONTAL_ALIGNMENT_RIGHT, left - 20, 23, Palette.INK)
		draw_string(title_font, Vector2(left + w + 20, 30), "%s of 5" % str(snappedf(x, 0.5)).trim_suffix(".0"), HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Palette.INK)
	var bar := Rect2(left, 14, w, 18)
	draw_rect(bar, Color(Palette.INK, 0.22))
	var zero := left + (w * 0.5 if both else 0.0)
	var at := zero + x / Temper.TOP * (w * 0.5 if both else w)
	var col := (Color("c4672a") if x > 0.0 else Palette.FRANCE) if both else Palette.side(side)
	draw_rect(Rect2(minf(zero, at), 14, absf(at - zero), 18), col)
	draw_rect(bar, Palette.INK, false, 2.0)
	for i in range(1, 10 if both else 5):
		var tx := left + w * i / (10.0 if both else 5.0)
		draw_line(Vector2(tx, 14), Vector2(tx, 32), Color(Palette.INK, 0.6), 1.0 if tx != zero else 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(at, 34), Vector2(at - 8, 46), Vector2(at + 8, 46)]), Palette.INK)
