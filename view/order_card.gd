class_name OrderCard
extends Button
## One order from the Emperor, Napoleon or Francis, on the tree: the goal, the reward, and where it stands.

var id := ""
var c: Campaign
var title_font: Font


func _init(order: String, campaign: Campaign, f: Font) -> void:
	id = order
	c = campaign
	title_font = f
	custom_minimum_size = Vector2(398, 126)


## "done", "refused", "promised", "open" or "sealed".
static func state(c: Campaign, id: String) -> String:
	if id in c.deeds:
		return "done"
	if id in c.refused:
		return "refused"
	if c.promises.has(id):
		return "promised"
	return "open" if Orders.open_on(c, Orders.LIST[id].road) == id else "sealed"


func _draw() -> void:
	var o: Dictionary = Orders.LIST[id]
	var font := get_theme_font("font")
	var s := state(c, id)
	var ink := Palette.INK if s in ["open", "promised", "done"] else Palette.INK_SOFT
	draw_string(title_font, Vector2(14, 29), o.name, HORIZONTAL_ALIGNMENT_LEFT, size.x - 60, 23, ink)
	draw_multiline_string(font, Vector2(14, 53), o.ask, HORIZONTAL_ALIGNMENT_LEFT, size.x - 26, 18, 2, ink)
	draw_string(font, Vector2(14, 95), "Reward: " + o.reward.name, HORIZONTAL_ALIGNMENT_LEFT, size.x - 26, 18, Palette.GOOD.darkened(0.4) if s != "refused" else ink)
	var p := Orders.progress(c, id)
	var count := "" if p[1] == 1 or s in ["done", "refused"] else "  %d of %d" % p
	var foot: String = {"done": "Carried out", "refused": "Refused", "sealed": "Sealed", "open": "Waits for your answer"}.get(s, "")
	var col := {"done": Palette.FRANCE, "open": Palette.WARN.darkened(0.3)}.get(s, ink) as Color
	if s == "promised":
		foot = "Promised by %s." % c.date(c.promises[id].due).trim_suffix(" %d" % Wars.now.year)
		col = Palette.WARN.darkened(0.3)
	elif s == "open" and id in c.broken:
		foot = "You broke your word. It can still be done."
		col = Palette.BAD.darkened(0.2)
	draw_string(font, Vector2(14, size.y - 10), foot + (count if s != "sealed" else ""), HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, 17, col)
	if s in ["done", "promised", "open"]:
		draw_rect(Rect2(3, 3, size.x - 6, size.y - 6), col, false, 2.5)
	# The seal: whole on an order still closed, broken open on the others.
	var at := Vector2(size.x - 27, 25)
	var wax := Color("8f2c22")
	if s == "sealed":
		draw_circle(at, 13, wax)
		draw_arc(at, 9, 0, TAU, 24, wax.lightened(0.3), 1.5)
	elif s == "done":
		# A laurel for an order carried out.
		for k in 5:
			for side in [-1.0, 1.0]:
				var a: float = PI * 0.5 + side * (0.4 + k * 0.5)
				draw_circle(at + Vector2.from_angle(a) * 11.0, 3.2, Color("a8791c"))
