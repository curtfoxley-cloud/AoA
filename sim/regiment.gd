class_name Regiment
extends RefCounted
## One regiment: its identity, its men, and its condition.
## All plain fields are saved. See to_dict().

enum State { STEADY, WAVERING, ROUTING, GONE }
enum Order { HOLD, MOVE, ATTACK, CHARGE }

const WAVER := 35.0
const BREAK := 14.0

var id := 0
var side := 0
var name := ""
var arm := 0
var uniform := ""
var men := 0
var max_men := 0
var experience := 0.5
var boons := {}           # small effects of its leaders. See Leaders.
var plain_boons := {}     # the same without the colonel, for when the colonel falls
var colonel := ""         # empty if nobody with a name leads it
var character := ""       # the colonel's trait, in words
var cry := {}             # what the word of command does to it now. See Temper.CRIES.
var cry_until := 0.0
var cry_after := {}       # and what follows, for the same time again
var fate := 0             # of the colonel: 0 in command, 1 wounded, 2 killed

var pos := Vector2.ZERO
var facing := 0.0
var velocity := Vector2.ZERO
var speed := 0.0

var form := 0
var next_form := -1
var form_left := 0.0
var reform := -1          # formation to take again after a narrow crossing

var state := State.STEADY
var morale := 80.0
var cohesion := 1.0
var fatigue := 0.0
var reload := 0.0
var hold_fire := false    # it loads, but waits for the word
var saved := 0.0          # seconds it has stood loaded and waiting. A saved volley hits harder.
var routs := 0
var rout_time := 0.0
var escaped := false      # left the field alive, rather than destroyed

var order := Order.HOLD
var order_pos := Vector2.ZERO
var order_facing := NAN
var legs: Array = []      # later marches: [place, facing], in order
var pace := 0.0           # m/s, the most this march may reach. 0 means no limit.
var order_target := -1
var order_range := 90.0

var route_to := Vector2.INF     # the goal that the current route was found for
var route_next := Vector2.ZERO  # the next point on the way round friends
var route_open := true          # no friend stands in the way

var melee_with: Array = []
var recoil := 0.0         # seconds left of falling back after a failed charge
var last_hit := -100.0
var last_swim := -100.0
var last_fired := -100.0
var shelled_by := -1       # the last battery that hit it, and when
var last_shelled := -100.0
var kills := 0
var seen := true          # visible to the other side


func to_dict() -> Dictionary:
	var d := {}
	for p in get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var v = get(p.name)
			d[p.name] = v.duplicate() if v is Array or v is Dictionary else v
	return d


static func from_dict(d: Dictionary) -> Regiment:
	var r := Regiment.new()
	for k in d:
		r.set(k, d[k].duplicate() if d[k] is Array or d[k] is Dictionary else d[k])
	return r


func dir() -> Vector2:
	return Vector2.from_angle(facing)


func right() -> Vector2:
	return Vector2.from_angle(facing + PI * 0.5)


func boon(what: String) -> float:
	return boons.get(what, 1.0) * cry.get(what, 1.0) * Nations.boon(Nations.of(uniform), arm, what)


## True for a boon that gives an ability, not a percentage: "open", "mass" and "guns".
func able(what: String) -> bool:
	return boon(what) > 1.5


## The formations this regiment knows. Reforms can add one.
func forms() -> Array:
	var f: Array = Formations.ARM[arm].forms
	return f + [Formations.Form.SKIRMISH] if arm == Formations.Arm.LINE_INFANTRY and able("open") else f


## True if horse cannot break in: a square, or a steady mass.
func shuts_out_horse() -> bool:
	return form == Formations.Form.SQUARE or (form == Formations.Form.COLUMN and is_infantry() and able("mass") and not changing() and cohesion > 0.65)


func form_name() -> String:
	if form == Formations.Form.COLUMN and is_infantry() and able("mass"):
		return "Mass"
	return {"Unlimber": "Deployed", "Limber": "Limbered"}.get(Formations.FORM[form].name, Formations.FORM[form].name)


func quality() -> float:
	return 0.8 + 0.4 * experience


func is_cavalry() -> bool:
	return Formations.is_cavalry(arm)


func is_infantry() -> bool:
	return Formations.is_infantry(arm)


func is_artillery() -> bool:
	return arm == Formations.Arm.ARTILLERY


func fighting() -> bool:
	return state == State.STEADY or state == State.WAVERING


func on_field() -> bool:
	return state != State.GONE


func changing() -> bool:
	return next_form >= 0


func footprint() -> Vector2:
	return Formations.footprint(arm, form, men)


## The regiment's footprint as a thick segment: [end_a, end_b, radius].
func spine() -> Array:
	var fp := footprint()
	var axis := right()
	var long := fp.x
	var short := fp.y
	if fp.y > fp.x:
		axis = dir()
		long = fp.y
		short = fp.x
	var half := maxf(0.5, (long - short) * 0.5)
	return [pos - axis * half, pos + axis * half, short * 0.5]


## Empty ground between two regiments, in metres. Zero or less means contact.
func gap_to(o: Regiment) -> float:
	var a := spine()
	var b := o.spine()
	var c := Geometry2D.get_closest_points_between_segments(a[0], a[1], b[0], b[1])
	return c[0].distance_to(c[1]) - a[2] - b[2]


func nearest_point(p: Vector2) -> Vector2:
	var s := spine()
	return Geometry2D.get_closest_point_to_segment(p, s[0], s[1])


## 0 for an attack on the front, 1 on a flank, 2 on the rear. A square has no flank.
func side_hit_from(p: Vector2) -> int:
	if form == Formations.Form.SQUARE and not changing():
		return 0
	var off := absf(angle_difference(facing, (p - pos).angle()))
	if off < 1.05:
		return 0
	return 1 if off < 2.3 else 2
