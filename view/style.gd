class_name Style
extends RefCounted
## The look of a hand-colored copperplate engraving. Figure settings live here. Light and ground colors live in region.gd.

const LIFT := 1.25            # brightens the figures, because sheets lose light when drawn small
const RICH := 1.25            # deepens their color


static func art(sheet: String) -> String:
	return "res://assets/art/%s.png" % sheet


## Lines drawn on the ground. White does not show on paper, so pale marks turn to blue ink.
const GOLD := Color("ffcf5a")


static func mark(c: Color) -> Color:
	if c.is_equal_approx(Color(GOLD, c.a)):
		return c              # the lesson and the helper must stand out
	return Color("1f3f8f", c.a) if c.s < 0.4 else c.darkened(0.25)

