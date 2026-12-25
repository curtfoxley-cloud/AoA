class_name ReformCard
extends Button
## One reform on the ministry's desk: what it gives, what it costs, and where it stands.

var id := ""
var c: Campaign
var title_font: Font


func _init(reform: String, campaign: Campaign, f: Font) -> void:
	id = reform
	c = campaign
	title_font = f
	custom_minimum_size = Vector2(398, 154)


func _draw() -> void:
	var r: Dictionary = Reforms.LIST[id]
	var font := get_theme_font("font")
	var block := c.reform_block(id)
	var done: bool = id in c.decreed[c.seat()]
	var now: bool = c.decree[c.seat()].get("id", "") == id
	var ink := Palette.INK if block == "" or done or now else Palette.INK_SOFT
	if r.has("arms"):
		UnitCard.icon_for(self, r.arms[0], Rect2(14, 14, 34, 23), ink)
	else:
		# A wagon wheel: the reform works for the whole state.
		draw_arc(Vector2(31, 26), 12, 0, TAU, 24, ink, 2.5)
		for k in 4:
			var d := Vector2.from_angle(k * PI / 4) * 12
			draw_line(Vector2(31, 26) - d, Vector2(31, 26) + d, ink, 1.5)
	draw_string(title_font, Vector2(58, 34), r.name, HORIZONTAL_ALIGNMENT_LEFT, size.x - 66, 24, ink)
	var y := 60.0
	for line in [[r.gain, Palette.GOOD.darkened(0.4)], [r.cost, Palette.BAD.darkened(0.25)]]:
		draw_multiline_string(font, Vector2(14, y), line[0], HORIZONTAL_ALIGNMENT_LEFT, size.x - 26, 19, 2, line[1])
		y += font.get_multiline_string_size(line[0], HORIZONTAL_ALIGNMENT_LEFT, size.x - 26, 19).y
	var foot := block
	var col := Palette.INK_SOFT
	if done:
		foot = drilled(c, id)
		col = Palette.FRANCE
	elif now:
		foot = "Under way. " + block
		col = Palette.WARN.darkened(0.15)
	elif block == "":
		foot = price(c, id)
		col = Palette.INK
	elif block == "One at a time":
		foot = price(c, id) + ". The current decree comes first"
	draw_string(font, Vector2(14, size.y - 10), foot, HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, 18, col)
	if done or now:
		draw_rect(Rect2(3, 3, size.x - 6, size.y - 6), col, false, 2.5)


static func price(c: Campaign, id: String) -> String:
	var p := c.reform_price(id)
	var w: int = Reforms.LIST[id].weeks
	var span := "%d week%s" % [w, "" if w == 1 else "s"]
	if c.lead == "":
		return "%d will, %s" % [p.will, span]
	var parts := ["%d,000 %s" % [p.gold, c.coin()]] if p.gold > 0 else []
	if p.will > 0:
		parts.append("%d %s" % [p.will, c.heart()])
	return " and ".join(parts) + ", " + span


static func drilled(c: Campaign, id: String) -> String:
	if not Reforms.needs_drill(id):
		return "At work"
	var has := c.own_armies(c.seat())
	var all := has.size()
	has = has.filter(func(a): return id in a.reforms)
	if c.lead != "":
		return "Drilled by your corps" if has.size() > 0 else "Ready. Your corps has not drilled it yet"
	match has.size():
		0:
			return "Ready. No %s has drilled it yet" % ["army", "corps"][c.player]
		1:
			return "Drilled by %s" % has[0].named()
	return "Drilled by both armies" if all == 2 else "Drilled by %d of %d corps" % [has.size(), all]
