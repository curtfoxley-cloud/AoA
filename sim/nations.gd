class_name Nations
extends RefCounted
## How the soldiers of each state fight, before any general or reform adds to it. It holds in every battle.
##
## Each state has a strength and a price, and both rest on the record of 1809. docs/reforms.md has the sources.
## Numbers multiply, like boons. Some keys only say what a regiment can do:
##   mass   resistance of a column to horse. Above 1, a steady column stands against a charge.
##   loose  aim in skirmish order
## heavy: only heavy horse. guns: batteries. battery: the size of a battery against a French one.

const FOOT := [Formations.Arm.LINE_INFANTRY, Formations.Arm.LIGHT_INFANTRY]

const CHARACTER := [
	{"name": "France", "text": "French officers know their trade. Regiments change formation fast, and their columns hit hard. The guns are few and good. The best men are in Spain, so new recruits shake sooner under fire.",
		"foot": {"form": 0.88, "column": 1.10}, "guns": {"aim": 1.06}, "raw_nerve": 1.12},
	{"name": "Austria", "text": "Austrian foot can stand in a closed mass, and a steady mass throws back horse. The same men skirmish poorly and change formation slowly. Batteries have more guns than the French, with a lighter punch. Cuirassiers wear iron only in front.",
		"foot": {"mass": 2.8, "loose": 0.82, "form": 1.10, "order": 1.08}, "heavy": {"steel": 0.94}, "guns": {"aim": 0.92}, "raw_nerve": 1.0},
	{"name": "Bavaria", "text": "The Bavarians fight on their own land, so losses shake them a little less. Their generals are slow to change a plan, and so are their regiments.",
		"foot": {"nerve": 0.95, "form": 1.06}, "raw_nerve": 1.0},
	{"name": "Württemberg", "text": "The king's jägers shoot well, and his foot keeps good order. The regiments are small, and new recruits shake sooner.",
		"foot": {"loose": 1.08, "order": 1.06}, "raw_nerve": 1.08},
	{"name": "Saxony", "text": "Saxon foot still drills by the old book. It changes formation slowly and shakes sooner. Its heavy horse is among the best in Europe.",
		"foot": {"form": 1.12, "nerve": 1.05}, "horse": {"steel": 1.10}, "raw_nerve": 1.05},
	# The war of 1747. All foot of that time fights in line and drills slowly. A column is only for the road.
	{"name": "France in 1747", "war": "1747", "text": "The French trust the bayonet more than the musket. They hit hard and shoot unevenly. Their light troops are the best in the field.",
		"foot": {"form": 1.12, "column": 0.88, "steel": 1.06, "aim": 0.96}, "raw_nerve": 1.05,
		"also": {"1757": ["France", "The French still trust the bayonet more than the musket. The baggage is long, and the discipline is short."]}},
	{"name": "The Dutch Republic", "war": "1747", "text": "Dutch foot drills well and has not fought for thirty years. It shoots steadily and shakes sooner. Dutch horse is weak.",
		"foot": {"form": 1.12, "column": 0.88, "aim": 1.05, "nerve": 1.06}, "horse": {"steel": 0.92}, "raw_nerve": 1.08},
	{"name": "Hesse-Kassel", "war": "1747", "text": "War is what this state sells, so its regiments are ready for it. They load fast and keep their ranks.",
		"foot": {"form": 1.04, "column": 0.88, "load": 1.06, "order": 1.10, "nerve": 0.96}, "raw_nerve": 1.0},
	{"name": "Britain", "war": "1747", "text": "British foot fires by platoons, so some part of the line is always loaded. British horse charges hard and stops late.",
		"foot": {"form": 1.12, "column": 0.88, "load": 1.10}, "horse": {"steel": 1.06}, "raw_nerve": 1.0},
	{"name": "Austria in 1747", "war": "1747", "text": "Vienna's foot is steady and slow. Its Croats and hussars fight a small war of their own.",
		"foot": {"form": 1.16, "column": 0.88, "nerve": 0.96, "loose": 1.06}, "raw_nerve": 1.0,
		"also": {"1757": ["Austria", "Vienna's foot is steady, and it has learned a new drill. The batteries have more guns and better ones. Croats own every wood and hedge."]}},
	{"name": "Frankfurt", "war": "1747", "text": "The city's battalions know their own walls and each other. They shoot well at a mark, and they have not seen a battle.",
		"foot": {"form": 1.12, "column": 0.88, "aim": 1.05, "nerve": 1.04}, "raw_nerve": 1.08},
	# The war of 1757.
	{"name": "Prussia", "war": "1757", "text": "Prussian foot loads faster than any other and turns like a machine. Prussian horse charges home at a gallop. The light troops are poor, and the Croats know it.",
		"foot": {"form": 0.94, "column": 0.88, "load": 1.12, "order": 1.12, "nerve": 0.96, "loose": 0.80}, "horse": {"steel": 1.10}, "raw_nerve": 1.0},
	{"name": "The Empire", "war": "1757", "text": "Many small states have sent small contingents. A few regiments are good. The rest met each other last week.",
		"foot": {"form": 1.20, "column": 0.88, "nerve": 1.12, "aim": 0.94}, "horse": {"steel": 0.90}, "guns": {"aim": 0.92}, "raw_nerve": 1.10},
]
const GUNS := ["fr", "au", "ba", "wu", "sa", "fr", "au", "ba", "au", "au", "au", "ba", "au"]     # whose cannon a state shows. Several states share one.
const TEAMS := {"ao": "nl", "gb": "nl", "hk": "nl", "ff": "nl", "pr": "nl", "re": "nl"}     # and whose gun teams
const COATS := ["fr", "au", "ba", "wu", "sa", "fo", "nl", "hk", "gb", "ao", "ff", "pr", "re"]     # the first letters of a uniform name the state


## The states of the war on the table: [name, text].
static func present() -> Array:
	var out := []
	for n in CHARACTER:
		if n.get("also", {}).has(Wars.id):
			out.append(n.also[Wars.id])
		elif Wars.fits(n):
			out.append([n.name, n.text])
	return out


## The state a regiment comes from. An ally keeps its own character on either side.
static func of(uniform: String) -> int:
	return maxi(0, COATS.find(uniform.left(2)))


## Size of a battery. The Austrians brought more guns for each thousand men, and lighter ones.
static func crew(uniform: String) -> int:
	return roundi(Formations.ARM[Formations.Arm.ARTILLERY].men * (1.25 if uniform == "au_gun" else 1.0))


## How much more losses shake a green regiment.
static func raw_nerve(state: int, xp: float) -> float:
	return CHARACTER[state].raw_nerve if xp < 0.5 else 1.0


static func boon(state: int, arm: int, what: String) -> float:
	var c: Dictionary = CHARACTER[state]
	if arm <= Formations.Arm.LIGHT_INFANTRY:
		return c.foot.get(what, 1.0)
	if Formations.is_cavalry(arm):
		return c.get("horse", {}).get(what, 1.0) * (c.get("heavy", {}).get(what, 1.0) if arm == Formations.Arm.HEAVY_CAVALRY else 1.0)
	return c.get("guns", {}).get(what, 1.0)


## The drivers and horses that pull a battery.
static func team(uniform: String) -> String:
	return TEAMS.get(uniform.left(2), uniform.left(2)) + "_team"
