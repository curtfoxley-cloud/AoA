class_name Nations
extends RefCounted
## How the soldiers of each state fight, before any general or reform adds to it. It holds in every battle.
##
## Each state has a strength and a price, and both rest on the record of 1809. docs/reforms.md has the sources.
## Numbers multiply, like boons. Some keys only say what a regiment can do:
##   mass   resistance of a column to horse. Above 1, a steady column stands against a charge.
##   loose  aim in skirmish order

const FOOT := [Formations.Arm.LINE_INFANTRY, Formations.Arm.LIGHT_INFANTRY]

const CHARACTER := [
	{"name": "France", "text": "French officers know their trade, so regiments change formation faster. The best men are in Spain, so new recruits shake sooner under fire.",
		"foot": {"form": 0.88}, "raw_nerve": 1.08},
	{"name": "Austria", "text": "Austrian foot can stand in a closed mass, and a steady mass throws back horse. The same men are poor skirmishers.",
		"foot": {"mass": 2.8, "loose": 0.85}, "raw_nerve": 1.0},
	{"name": "Bavaria", "text": "The Bavarians fight on their own land, so losses shake them a little less. Their generals are slow to change a plan, and so are their regiments.",
		"foot": {"nerve": 0.95, "form": 1.06}, "raw_nerve": 1.0},
	{"name": "Württemberg", "text": "The king's jägers shoot well, and his foot keeps good order. The regiments are small, and new recruits shake sooner.",
		"foot": {"loose": 1.08, "order": 1.06}, "raw_nerve": 1.08},
	{"name": "Saxony", "text": "Saxon foot still drills by the old book. It changes formation slowly and shakes sooner. Its heavy horse is among the best in Europe.",
		"foot": {"form": 1.12, "nerve": 1.05}, "horse": {"steel": 1.10}, "raw_nerve": 1.05},
]
const COATS := ["fr", "au", "ba", "wu", "sa"]     # the first letters of a uniform name the state


## The state a regiment comes from. An ally keeps its own character on either side.
static func of(uniform: String) -> int:
	return maxi(0, COATS.find(uniform.left(2)))


## How much more losses shake a green regiment.
static func raw_nerve(state: int, xp: float) -> float:
	return CHARACTER[state].raw_nerve if xp < 0.5 else 1.0


static func boon(state: int, arm: int, what: String) -> float:
	var c: Dictionary = CHARACTER[state]
	return c.foot.get(what, 1.0) if arm <= Formations.Arm.LIGHT_INFANTRY else (c.get("horse", {}).get(what, 1.0) if Formations.is_cavalry(arm) else 1.0)
