class_name Palette
extends RefCounted
## Colours shared by the field and the interface.

const PAPER := Color("c9bb98")
const PAPER_DARK := Color("a89a76")
const INK := Color("1c2233")
const INK_SOFT := Color("3b3a40")
const FRANCE := Color("2b4678")
const AUSTRIA := Color("a87a26")
const NEUTRAL := Color("7d7568")
const GOOD := Color("3f6a35")
const WARN := Color("a8661a")
const BAD := Color("8f2c22")


static func side(s: int) -> Color:
	return [FRANCE, AUSTRIA, NEUTRAL][s]


static func morale(m: float) -> Color:
	return GOOD if m >= 55.0 else (WARN if m >= 35.0 else BAD)


static func morale_word(r: Regiment) -> String:
	match r.state:
		Regiment.State.ROUTING:
			return "Routing"
		Regiment.State.GONE:
			return "Off the field" if r.escaped else "Destroyed"
		Regiment.State.WAVERING:
			return "Wavering"
	if r.morale > 80.0:
		return "Eager"
	return "Steady" if r.morale > 55.0 else "Shaken"
