class_name Style
extends RefCounted
## The look of a hand-colored copperplate engraving. Figure settings live here. Light and ground colors live in region.gd.

const LIFT := 1.25            # brightens the figures, because sheets lose light when drawn small
const RICH := 1.25            # deepens their color


static func art(sheet: String) -> String:
	return "res://assets/art/%s.png" % sheet


## Lines drawn on the ground. White does not show on paper, so pale marks turn to blue ink.
static func mark(c: Color) -> Color:
	return Color("1f3f8f", c.a) if c.s < 0.4 else c.darkened(0.25)

