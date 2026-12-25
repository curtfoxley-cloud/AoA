class_name CourtCard
extends Button
## One German court: its trust, where that is heading and why, and what its division will do.

var id := ""
var c: Campaign
var title_font: Font
var flags: Texture2D = load(Style.art("flags"))


func _init(court: String, campaign: Campaign, f: Font) -> void:
	id = court
	c = campaign
	title_font = f
	custom_minimum_size = Vector2(398, 470)


static func color(stance: int) -> Color:
	return [Palette.GOOD.darkened(0.4), Palette.WARN.darkened(0.3), Palette.BAD.darkened(0.15), Palette.BAD.darkened(0.35)][stance]


func _draw() -> void:
	var l: Dictionary = Courts.LIST[id]
	var s: Dictionary = c.courts[id]
	var font := get_theme_font("font")
	var stance := Courts.stance(c, id)
	var w := size.x - 28
	var cell := Vector2(flags.get_width() / 4.0, flags.get_height() / float(Nations.COATS.size()))
	var row := Nations.COATS.find({"bavaria": "ba", "wurttemberg": "wu", "saxony": "sa"}[id])
	draw_texture_rect_region(flags, Rect2(size.x - 70, 6, 64, 64), Rect2(cell.x * 0.2, cell.y * (row + 0.1), cell.x * 0.72, cell.y * 0.58))
	draw_string(title_font, Vector2(14, 36), l.name, HORIZONTAL_ALIGNMENT_LEFT, w - 60, 28, Palette.INK)
	draw_string(font, Vector2(14, 60), l.king, HORIZONTAL_ALIGNMENT_LEFT, w - 60, 18, Palette.INK_SOFT)
	var y := 78.0
	# The bar shows trust now. The mark shows where it is heading.
	var bar := Rect2(14, y, w, 16)
	draw_rect(bar, Palette.INK)
	draw_rect(Rect2(bar.position + Vector2.ONE * 2, Vector2((w - 4) * s.trust / 100.0, 12)), color(stance).lightened(0.15))
	for t in [Courts.STANCE[0][0], Courts.STANCE[1][0], Courts.LEAVE]:
		draw_line(Vector2(14 + w * t / 100.0, y), Vector2(14 + w * t / 100.0, y + 16), Color("e9dcba"), 1.5)
	var to := Courts.heading(c, id)
	if stance < 3:
		var x := 14 + w * to / 100.0
		draw_colored_polygon(PackedVector2Array([Vector2(x - 7, y + 26), Vector2(x + 7, y + 26), Vector2(x, y + 16)]), Palette.INK)
	y += 48
	var word: String = ["Gone over to Austria", "Signed with you"][c.player] if stance == 3 else Courts.STANCE[stance][1]
	draw_string(title_font, Vector2(14, y), word, HORIZONTAL_ALIGNMENT_LEFT, w, 23, color(stance))
	if stance < 3:
		draw_string(font, Vector2(14, y), "Trust %d, heading for %d" % [roundi(s.trust), roundi(to)], HORIZONTAL_ALIGNMENT_RIGHT, w, 18, Palette.INK)
	y += 8
	var does: String = ["Its division fights for Austria.", "Its division is yours to lead."][c.player] if stance == 3 else Courts.STANCE[stance][2]
	if s.talks > 0 and stance < 3:
		does = ["It is talking to Vienna. It may sign within weeks.", "It is talking to you. It may sign within weeks."][c.player]
	draw_multiline_string(font, Vector2(14, y + 18), does, HORIZONTAL_ALIGNMENT_LEFT, w, 18, 2, Palette.INK)
	y += 62
	if stance < 3:
		for r in Courts.reasons(c, id).slice(0, 8):
			draw_string(font, Vector2(14, y), r[0], HORIZONTAL_ALIGNMENT_LEFT, w - 50, 18, Palette.INK_SOFT)
			draw_string(font, Vector2(14, y), "%+d" % r[1], HORIZONTAL_ALIGNMENT_RIGHT, w, 18, Palette.GOOD.darkened(0.4) if r[1] > 0 else Palette.BAD.darkened(0.2))
			y += 23
	var a := Courts.division(c, id)
	var where := "is on the march to %s" % Campaign.TOWNS[a.home].name if a.arrives else ("gathers behind the lines" if a.at == "" else "stands at %s" % Campaign.TOWNS[a.at].name)
	draw_multiline_string(font, Vector2(14, size.y - 60), l.wants if c.player == 0 else Courts.WANTS[id], HORIZONTAL_ALIGNMENT_LEFT, w, 18, 2, Palette.INK)
	draw_string(font, Vector2(14, size.y - 12), "%d men. The division %s." % [a.men(), where], HORIZONTAL_ALIGNMENT_LEFT, w, 17, Palette.INK_SOFT)
