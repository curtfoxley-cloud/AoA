class_name Formations
extends RefCounted
## Unit arms, formations, and the numbers that define them.
## This file is data plus geometry. It holds no battle state.
##
## Units: metres, seconds, radians. One figure on screen stands for MEN_PER_FIGURE men.

enum Arm { LINE_INFANTRY, LIGHT_INFANTRY, HEAVY_CAVALRY, LIGHT_CAVALRY, ARTILLERY }
enum Form { LINE, COLUMN, SQUARE, SKIRMISH, DEPLOYED, LIMBERED }

const MEN_PER_FIGURE := 5
const MEN_PER_RIDER := 10     # a mounted figure is larger, so it stands for more men
const MEN_PER_GUN := 20

## speed: m/s. turn: rad/s. fire: share of men who can fire at one target.
## musket / shot: vulnerability to musketry and to artillery (1.0 is a line).
## melee: fighting power. brace: resistance to a cavalry charge.
const FORM := {
	Form.LINE: {"name": "Line", "speed": 3.4, "turn": 0.28, "fire": 0.70, "musket": 1.0, "shot": 1.0, "melee": 0.9, "brace": 0.75, "time": 9.0},
	Form.COLUMN: {"name": "Column", "speed": 5.6, "turn": 0.95, "fire": 0.16, "musket": 1.15, "shot": 1.9, "melee": 1.2, "brace": 0.85, "time": 7.0},
	Form.SQUARE: {"name": "Square", "speed": 1.1, "turn": 0.30, "fire": 0.20, "musket": 1.35, "shot": 2.3, "melee": 0.7, "brace": 4.0, "time": 11.0},
	Form.SKIRMISH: {"name": "Skirmish", "speed": 5.2, "turn": 1.40, "fire": 0.45, "musket": 0.45, "shot": 0.30, "melee": 0.5, "brace": 0.35, "time": 6.0},
	Form.DEPLOYED: {"name": "Unlimber", "speed": 0.0, "turn": 0.14, "fire": 1.0, "musket": 0.55, "shot": 0.55, "melee": 0.4, "brace": 0.3, "time": 14.0},
	Form.LIMBERED: {"name": "Limber", "speed": 5.4, "turn": 0.70, "fire": 0.0, "musket": 0.9, "shot": 1.2, "melee": 0.2, "brace": 0.2, "time": 12.0},
}

const ARM := {
	Arm.LINE_INFANTRY: {"name": "Line infantry", "men": 600, "speed": 1.0, "melee": 1.0, "range": 140.0, "aim": 1.0, "reload": 14.0, "forms": [Form.LINE, Form.COLUMN, Form.SQUARE]},
	Arm.LIGHT_INFANTRY: {"name": "Light infantry", "men": 500, "speed": 1.1, "melee": 0.9, "range": 170.0, "aim": 1.35, "reload": 14.0, "forms": [Form.LINE, Form.COLUMN, Form.SQUARE, Form.SKIRMISH]},
	Arm.HEAVY_CAVALRY: {"name": "Heavy cavalry", "men": 300, "speed": 2.4, "melee": 3.0, "range": 0.0, "aim": 0.0, "reload": 0.0, "forms": [Form.LINE, Form.COLUMN]},
	Arm.LIGHT_CAVALRY: {"name": "Light cavalry", "men": 300, "speed": 2.8, "melee": 2.2, "range": 0.0, "aim": 0.0, "reload": 0.0, "forms": [Form.LINE, Form.COLUMN]},
	Arm.ARTILLERY: {"name": "Foot artillery", "men": 160, "speed": 1.0, "melee": 0.4, "range": 900.0, "aim": 1.0, "reload": 9.0, "forms": [Form.DEPLOYED, Form.LIMBERED]},
}

const CANISTER_RANGE := 260.0


static func is_cavalry(arm: int) -> bool:
	return arm == Arm.HEAVY_CAVALRY or arm == Arm.LIGHT_CAVALRY


static func is_infantry(arm: int) -> bool:
	return arm == Arm.LINE_INFANTRY or arm == Arm.LIGHT_INFANTRY


## Figures on screen for a regiment.
static func figures(men: int, arm: int = Arm.LINE_INFANTRY) -> int:
	return ceili(men / float(MEN_PER_RIDER if is_cavalry(arm) else MEN_PER_FIGURE))


## Frontage (x) and depth (y) of a regiment in metres.
static func footprint(arm: int, form: int, men: int) -> Vector2:
	var n := maxi(1, figures(men))
	if arm == Arm.ARTILLERY:
		var guns := maxi(1, ceili(men / float(MEN_PER_GUN)))
		return Vector2(guns * 11.0, 12.0) if form == Form.DEPLOYED else Vector2(16.0, guns * 9.0)
	if is_cavalry(arm):
		if form == Form.COLUMN:
			return Vector2(6 * 3.2, maxf(1.0, ceilf(n / 6.0)) * 5.4)
		return Vector2(maxf(3.0, ceilf(n / 2.0)) * 3.2, 11.0)
	match form:
		Form.COLUMN:
			return Vector2(10 * 2.2, maxf(1.0, ceilf(n / 10.0)) * 2.8)
		Form.SQUARE:
			var side := maxf(4.0, ceilf(n / 8.0)) * 2.2 + 4.0
			return Vector2(side, side)
		Form.SKIRMISH:
			return Vector2(maxf(3.0, ceilf(n / 3.0)) * 4.2, 24.0)
	return Vector2(maxf(3.0, ceilf(n / 3.0)) * 2.2, 8.0)


## Local figure positions. x is to the regiment's right, y is to its front.
static func slots(arm: int, form: int, men: int) -> PackedVector2Array:
	var n := figures(men, arm)
	var out := PackedVector2Array()
	if n <= 0:
		return out
	var fp := footprint(arm, form, men)
	if arm == Arm.ARTILLERY:
		# Crew stand behind and beside each gun.
		var guns := maxi(1, ceili(men / float(MEN_PER_GUN)))
		for i in n:
			var g := i % guns
			var k := i / guns
			var o := gun_slot(form, g, guns)
			out.append(o + Vector2(-3.9 if k % 2 == 0 else 3.9, -0.5 - 4.5 * (k / 2)))
		return out
	if form == Form.SQUARE:
		# Two ranks on each of four faces.
		var per := maxi(1, ceili(n / 8.0))
		var h := fp.x * 0.5
		for i in n:
			var face := i % 4
			var k := i / 4
			var rank := k / per
			var t := ((k % per) + 0.5) / per * 2.0 - 1.0
			var p := Vector2(t * (h - 2.0), h - 1.0 - rank * 2.4)
			out.append(p.rotated(face * PI * 0.5))
		return out
	var cols := 10
	var dx := 2.2
	var dy := 2.8
	if is_cavalry(arm):
		cols = 4 if form == Form.COLUMN else maxi(3, ceili(n / 2.0))
		dx = 4.8 if form == Form.COLUMN else 6.4
		dy = 7.2
	elif form == Form.LINE:
		cols = maxi(3, ceili(n / 3.0))
	elif form == Form.SKIRMISH:
		cols = maxi(3, ceili(n / 3.0))
		dx = 4.2
		dy = 9.0
	var rows := ceili(n / float(cols))
	for i in n:
		var row := i / cols
		var in_row := mini(cols, n - row * cols)
		var x := ((i % cols) - (in_row - 1) * 0.5) * dx
		var y := ((rows - 1) * 0.5 - row) * dy
		if form == Form.SKIRMISH:
			x += sin(i * 12.9898) * 1.4
			y += sin(i * 78.233) * 2.6
		out.append(Vector2(x, y))
	return out


static func gun_slot(form: int, g: int, guns: int) -> Vector2:
	if form == Form.DEPLOYED:
		return Vector2((g - (guns - 1) * 0.5) * 11.0, 2.0)
	return Vector2(-4.0 if g % 2 == 0 else 4.0, ((guns - 1) * 0.5 - g) * 9.0)
