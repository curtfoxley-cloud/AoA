class_name Coats
extends RefCounted
## Horse colors. Each horse keeps its own.
## Sources: French cuirassiers rode blacks and dark bays where they could. Peacetime rules gave each French
## squadron one color (black, bay, chestnut, grey), but few colonels kept to them by 1805, so the hussars are mixed.
## Austrian light horses were mostly dark bay, brown or black. Cuirassier trumpeters in France, and trumpeters of
## Austrian chevauxlegers, rode greys. The mixes for the French hussar trumpeter, the Austrian cuirassiers,
## the dragoons of both armies and the gun teams are our own guess.

enum { NONE, BLACK, DARK_BROWN, DARK_BAY, BAY, CHESTNUT, LIVER, GREY }

## Coat, mane and tail, lower legs. Bays have black points. Chestnuts do not.
const COLORS := [
	["ffffff", "ffffff", "ffffff"],
	["332e2d", "242020", "2c2726"],
	["46332a", "2b2220", "33261f"],
	["583a2a", "2a211f", "35271f"],
	["754b30", "2c2220", "38281f"],
	["80502f", "8f623c", "754a2d"],
	["59382a", "61402f", "543528"],
	["b8b2a6", "9d988f", "98938a"],
]
## How many of each in a hundred, in the order of the list above, from BLACK on.
const MIX := {
	"fr_heavy": [44, 20, 36, 0, 0, 0, 0],
	"fr_hussar": [10, 12, 18, 28, 20, 8, 4],
	"au_heavy": [48, 32, 20, 0, 0, 0, 0],
	"au_light_horse": [20, 34, 38, 8, 0, 0, 0],
	"fr_dragoon": [8, 16, 24, 30, 16, 6, 0],
	"au_dragoon": [24, 32, 32, 12, 0, 0, 0],
	"gb_heavy": [0, 0, 0, 0, 0, 0, 100],       # the Scots Greys
	"fr_team": [6, 20, 24, 28, 14, 8, 0],
	"au_team": [8, 26, 26, 26, 8, 6, 0],
}
const LIKE := {"heavy": "au_dragoon", "light_horse": "au_light_horse", "team": "au_team", "horse": "au_dragoon", "hussar": "fr_hussar"}     # the German states, and all horse of 1747: our guess


## The number sent to the sprite shader: the whole part is the color, the rest is a small change of shade.
static func pick(uniform: String, regiment: int, i: int) -> float:
	var h := absi(hash(Vector2i(regiment + 31, i)))
	var shade := (h / 101 % 90) / 100.0
	if i == 0 and not uniform.ends_with("team"):
		return GREY + shade            # the trumpeter
	var n := h % 100
	var mix: Array = MIX[uniform if MIX.has(uniform) else LIKE[uniform.substr(3)]]
	for k in mix.size():
		n -= mix[k]
		if n < 0:
			return k + 1 + shade
	return BAY + shade


static func table(part: int) -> PackedColorArray:
	var out := PackedColorArray()
	for c in COLORS:
		out.append(Color(c[part]))
	return out
