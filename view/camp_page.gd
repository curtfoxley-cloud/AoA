class_name CampPage
extends Control
## The sheet beside the regiments: the story of the one in focus.

var war: Division
var i := 0
var title_font: Font
var font: Font


func _init(w: Division, tf: Font, f: Font) -> void:
	war = w
	title_font = tf
	font = f
	custom_minimum_size = Vector2(400, 410)
	mouse_filter = MOUSE_FILTER_IGNORE


func _para(y: float, s: String, px := 18, col := Palette.INK) -> float:
	draw_multiline_string(font, Vector2(16, y), s, HORIZONTAL_ALIGNMENT_LEFT, size.x - 30, px, -1, col)
	return y + font.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, size.x - 30, px).y + 3.0


func _draw() -> void:
	var r: Dictionary = war.regiments[i]
	draw_rect(Rect2(Vector2.ZERO, size), Color("d8cba8"))
	draw_rect(Rect2(Vector2.ZERO, size), Palette.INK_SOFT, false, 1.0)
	draw_string(title_font, Vector2(16, 36), r.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Palette.INK)
	var y := _para(60, "%s. %d of %d men." % [Formations.ARM[r.arm].name, r.men, r.full], 18, Palette.INK_SOFT)
	var now := roundi(r.xp * 100)
	var then := roundi(war.mixed_xp(r) * 100)
	y = _para(y, "Experience %d%s" % [now, ". With the recruits, %d." % then if then != now else "."])
	y += 8
	if not r.choices.is_empty():
		y = _para(y, "The colonel fell. Press A to name another.", 19, Palette.BAD)
	elif r.colonel.is_empty():
		y = _para(y, "No colonel.")
	else:
		var t: Dictionary = Leaders.TRAITS[r.colonel.trait]
		y = _para(y, "Colonel %s" % r.colonel.name, 21)
		if r.colonel.out:
			y = _para(y, "Wounded. He misses the next battle, unless the division rests.", 18, Palette.BAD)
		y = _para(y, "%s. %s" % [t.name, t.text], 18, Palette.INK_SOFT)
	y += 8
	if not r.last.is_empty():
		y = _para(y, "Last battle: lost %d men, and %d came back. Caused %d casualties." % [r.last.lost, r.last.back, r.last.kills])
	if r.battles > 0:
		y = _para(y, "In %d battle%s: %d casualties caused, %d men lost for good." % [r.battles, "" if r.battles == 1 else "s", r.kills, r.lost])
	if not r.honors.is_empty():
		y += 6
		y = _para(y, "Honors: " + "; ".join(r.honors) + ". Its men waver a little less.", 18, Color("6b4c10"))
	if r.get("guard", false):
		y = _para(y + 6, "A regiment of the Guard.", 19, Color("6b4c10"))
	if r.get("eagle", false):
		y = _para(y + 6, "Its eagle is lost. The men want it back.", 18, Palette.BAD)
	var army := war as CampaignArmy
	if army:
		var known := army.reforms.filter(func(id): return r.arm in Reforms.LIST[id].get("arms", []))
		if not known.is_empty():
			y = _para(y + 6, "Drilled: " + ", ".join(known.map(func(id): return Reforms.LIST[id].name)) + ".", 18, Palette.FRANCE)
	if r.men + r.draft < r.full * Division.LEAST:
		_para(y + 6, "Too weak to fight. It stays in camp.", 18, Palette.BAD)
