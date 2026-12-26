class_name Battle
extends RefCounted
## The battle simulation. It has no scene nodes and no rendering.
##
## It advances in fixed ticks. The same start, seed and orders give the same battle.
## The player and the AI both act only through the order_* functions.

const TICK := 0.1
const BREAK_POINT := 0.35     # an army breaks when this share of its men is left in the fight
const KEY_WEIGHT := 0.05      # an army breaks this much sooner for each piece of key ground it is behind
const KEY_REACH := 70.0       # metres from key ground within which a regiment holds it
const HOLD_TO_WIN := 300.0    # seconds an army must hold all the key ground to win
const FRENCH := 0
const ENEMY := 1

var player := FRENCH          # the side the player leads
var terrain: BattleTerrain
var units: Array[Regiment] = []
var ai: Array = []            # AICommander instances
var rng := RandomNumberGenerator.new()
var time := 0.0
var ticks := 0
var winner := -1
var held: Array = []          # who holds each piece of key ground: a side, or -1
var groups: Array = []        # the player's four groups of regiment ids: foot, guns, horse, light
var all_since := -1.0         # when one army took the last piece of key ground
var cries := [Temper.TIMES, Temper.TIMES]     # words of command left to each side
var cry_next := [0.0, 0.0]    # when the next one can be given
var start_men := [0, 0]
var scenario := ""
var drill := false            # a lesson: nobody wins or loses it
## What happened since the view last looked. Not saved.
var events: Array = []
var _touching := {}           # active melee pairs


func setup(t: BattleTerrain, list: Array[Regiment], rng_seed: int) -> void:
	terrain = t
	units = list
	rng.seed = rng_seed
	for i in units.size():
		units[i].id = i
		start_men[units[i].side] += units[i].men
	var A := Formations.Arm
	for arms in [[A.LINE_INFANTRY], [A.ARTILLERY], [A.HEAVY_CAVALRY, A.LIGHT_CAVALRY], [A.LIGHT_INFANTRY]]:
		groups.append(units.filter(func(r): return r.side == player and r.arm in arms).map(func(r): return r.id))
	held.resize(terrain.keys.size())
	held.fill(-1)
	_update_sight()
	_update_keys()
	events.clear()


func unit(id: int) -> Regiment:
	return units[id] if id >= 0 and id < units.size() else null


## The regiments of one of the player's groups that can still fight.
func group(i: int) -> Array:
	return units.filter(func(r): return r.id in groups[i] and r.fighting())


# --- Orders -----------------------------------------------------------------

## The word of command of a side's own nation. It reaches every steady regiment of the right arm.
func can_cry(side: int) -> bool:
	return winner < 0 and cries[side] > 0 and time >= cry_next[side]


func order_cry(side: int) -> Array:
	if not can_cry(side):
		return []
	var w: Dictionary = Temper.CRIES[Temper.voice(self, side)]
	var who := units.filter(func(r): return r.side == side and r.fighting() and r.arm in w.arms)
	if who.is_empty():
		return []
	cries[side] -= 1
	cry_next[side] = time + Temper.PAUSE
	for r in who:
		r.cry = w.boons.duplicate()
		r.cry_after = w.after.duplicate()
		r.cry_until = time + w.seconds
		r.fatigue = minf(1.0, r.fatigue + w.tire * 0.3)
	events.append({"type": "cry", "side": side, "ids": who.map(func(r): return r.id)})
	return who


func _hush(r: Regiment) -> void:
	if r.cry.is_empty() or time < r.cry_until:
		return
	var w: Dictionary = Temper.CRIES[Temper.voice(self, r.side)]
	if r.cry == r.cry_after or r.cry_after.is_empty():
		r.fatigue = minf(1.0, r.fatigue + w.tire * 0.7) if r.cry != r.cry_after else r.fatigue
		r.cry = {}
	else:
		r.fatigue = minf(1.0, r.fatigue + w.tire * 0.7)
		r.cry = r.cry_after.duplicate()
		r.cry_until = time + w.seconds


func can_order(r: Regiment) -> bool:
	return winner < 0 and r.fighting() and r.recoil <= 0.0


func order_move(r: Regiment, to: Vector2, face := NAN) -> bool:
	if not can_order(r):
		return false
	r.legs.clear()
	r.pace = 0.0
	r.order = Regiment.Order.MOVE
	r.order_pos = terrain.dry(terrain.clamp_inside(to))
	r.order_facing = face
	r.order_target = -1
	if r.is_artillery():
		order_formation(r, Formations.Form.LIMBERED)
	return true


## Adds a march after the ones already ordered. With nothing to follow, it starts at once.
func queue_move(r: Regiment, to: Vector2, face := NAN) -> bool:
	if r.order != Regiment.Order.MOVE:
		return order_move(r, to, face)
	if not can_order(r) or r.legs.size() >= 8:
		return false
	r.legs.append([terrain.dry(terrain.clamp_inside(to)), face])
	return true


## The best speed of a regiment on open ground, in the formation it marches in.
func march_speed(r: Regiment) -> float:
	var form: int = Formations.Form.LIMBERED if r.is_artillery() else (r.next_form if r.changing() else r.form)
	return Formations.FORM[form].speed * Formations.ARM[r.arm].speed * r.boon("march")


## Marches a group. plan holds [regiment, place, facing]. Together: everyone keeps the pace of the slowest.
func march_group(plan: Array, together := true, queued := false) -> void:
	var slowest := INF
	for m in plan:
		slowest = minf(slowest, march_speed(m[0]))
	for m in plan:
		if queued:
			queue_move(m[0], m[1], m[2])
		else:
			order_move(m[0], m[1], m[2])
		m[0].pace = slowest if together and plan.size() > 1 else 0.0


func order_attack(r: Regiment, target: Regiment, at_range := 90.0) -> bool:
	if not can_order(r) or not target.on_field() or target.side == r.side:
		return false
	if r.is_cavalry():
		return order_charge(r, target)
	r.order = Regiment.Order.ATTACK
	r.hold_fire = false
	r.order_target = target.id
	r.order_range = at_range
	r.legs.clear()
	r.pace = 0.0
	return true


func order_charge(r: Regiment, target: Regiment) -> bool:
	if not can_order(r) or not target.on_field() or target.side == r.side:
		return false
	if r.is_artillery() or r.state == Regiment.State.WAVERING:
		return false
	if r.form == Formations.Form.SQUARE or r.form == Formations.Form.SKIRMISH:
		order_formation(r, Formations.Form.COLUMN)
	r.order = Regiment.Order.CHARGE
	r.order_target = target.id
	r.legs.clear()
	r.pace = 0.0
	return true


func order_halt(r: Regiment) -> bool:
	if not can_order(r):
		return false
	_halt(r)
	return true


## Tells a regiment to keep its loaded muskets quiet, or to fire at will again.
## An order to attack lifts it. So does a rout.
func order_hold_fire(r: Regiment, on: bool) -> bool:
	if not can_order(r) or Formations.ARM[r.arm].range <= 0.0:
		return false
	r.hold_fire = on
	return true


func order_formation(r: Regiment, form: int) -> bool:
	if not can_order(r) or not r.melee_with.is_empty():
		return false
	if not form in r.forms():
		return false
	if r.reform >= 0 and form != Formations.Form.COLUMN:
		if form != Formations.Form.SQUARE:
			r.reform = form       # take it after the crossing
			return true
		r.reform = -1
	if form == r.form or form == r.next_form:
		if form == r.form and r.changing():
			r.next_form = -1
		return true
	r.next_form = form
	r.form_left = Formations.FORM[form].time / r.quality() * r.boon("form")
	return true


## Calls a play for a side. With no ids, every regiment that can fight takes part.
func call_play(side: int, id: String, ids: Array = []) -> void:
	end_play(side)
	var c := AICommander.new().setup(self, side)
	c.called = true
	for r in units:
		if r.side == side and r.fighting() and (ids.is_empty() or r.id in ids):
			c.members.append(r.id)
			r.hold_fire = false
	c._pick_play(id)
	c.next_plan = time
	ai.append(c)


func end_play(side: int) -> void:
	var c := current_play(side)
	if c:
		ai.erase(c)
		for id in c.members:
			var r := unit(id)
			if r.fighting() and r.order == Regiment.Order.MOVE:
				order_halt(r)


## The commander who carries out the player's play, or null.
func current_play(side: int) -> AICommander:
	for c: AICommander in ai:
		if c.called and c.side == side:
			return c
	return null


## The play that the side's own staff would call now.
func suggest_play(side: int) -> String:
	var c := AICommander.new().setup(self, side)
	c._update_contacts()
	c.plan()
	return c.play


## Takes one regiment out of the play, because the player gave it an order.
func release(r: Regiment) -> void:
	var c := current_play(r.side)
	if c:
		c.members.erase(r.id)
		if c.members.is_empty():
			ai.erase(c)


func _halt(r: Regiment) -> void:
	r.order = Regiment.Order.HOLD
	r.order_target = -1
	r.order_facing = NAN
	r.legs.clear()
	r.pace = 0.0


# --- Tick -------------------------------------------------------------------

func step() -> void:
	if winner >= 0:
		return
	ticks += 1
	time = ticks * TICK
	if ticks % 5 == 0:
		_update_sight()
	for a in ai:
		if ticks % 10 == 1 + a.side * 5:
			a.think()
	for r in units:
		if r.on_field():
			_hush(r)
			_update_form(r)
			_move(r)
	_separate()
	_melee()
	for r in units:
		if r.fighting():
			_fire(r)
	for r in units:
		if r.on_field():
			_update_morale(r)
	if ticks % 5 == 0:
		_update_keys()
	_check_victory()


func _update_form(r: Regiment) -> void:
	if not r.changing():
		return
	r.form_left -= TICK
	if r.form_left <= 0.0:
		r.form = r.next_form
		r.next_form = -1
		r.cohesion = minf(r.cohesion, 0.9)


# --- Movement ---------------------------------------------------------------

func _move(r: Regiment) -> void:
	var before := r.pos
	var want := 0.0
	var data: Dictionary = Formations.FORM[r.form]
	var top: float = data.speed * Formations.ARM[r.arm].speed * r.boon("march")
	if r.state == Regiment.State.ROUTING:
		_flee(r)
		r.velocity = (r.pos - before) / TICK
		return
	if r.recoil > 0.0:
		r.recoil -= TICK
		var away := _away_from_enemies(r)
		_turn(r, away.angle(), 2.0)
		r.speed = move_toward(r.speed, top, 5.0 * TICK)
		r.pos += away * r.speed * _pace(r, away) * TICK
	elif not r.melee_with.is_empty() or r.changing():
		r.speed = 0.0
		if not r.melee_with.is_empty() and r.form != Formations.Form.SQUARE:
			var foe := unit(r.melee_with[0])
			_turn(r, (foe.pos - r.pos).angle(), 0.12)
	else:
		match r.order:
			Regiment.Order.MOVE:
				if not r.legs.is_empty() and r.pos.distance_to(r.order_pos) < 14.0:
					var leg: Array = r.legs.pop_front()
					r.order_pos = leg[0]
					r.order_facing = leg[1]
				want = _march(r, r.order_pos, r.order_facing, minf(top, r.pace) if r.pace > 0.0 else top)
			Regiment.Order.ATTACK:
				want = _press_attack(r, top)
			Regiment.Order.CHARGE:
				want = _press_charge(r, top)
			_:
				_face_threat(r)
		if want <= 0.0:
			r.speed = move_toward(r.speed, 0.0, 8.0 * TICK)
	r.pos = terrain.clamp_inside(r.pos, 5.0)
	_keep_clear(r, before)
	_keep_dry(r, before)
	if r.reform >= 0 and not r.changing() and r.melee_with.is_empty() and terrain.river_at(r.pos).gap > 30.0 \
			and (r.order == Regiment.Order.HOLD or not terrain.defile(r.pos, r.pos if r.route_open else r.route_next)):
		var back := r.reform
		r.reform = -1
		order_formation(r, back)
	r.velocity = (r.pos - before) / TICK
	var v := r.velocity.length()
	if v > 0.3:
		var effort := v / 5.0
		r.fatigue = minf(1.0, r.fatigue + 0.0011 * effort * effort * TICK * (0.45 if r.is_cavalry() else 1.0) * r.boon("wind"))
		if r.form == Formations.Form.LINE and (terrain.in_woods(r.pos) or terrain.in_village(r.pos) or terrain.in_vines(r.pos)):
			r.cohesion = maxf(0.45, r.cohesion - 0.025 * TICK)
		# A climb tires men and loosens their ranks.
		var climb := terrain.slope(r.pos, r.velocity / v)
		if climb > 0.03:
			r.fatigue = minf(1.0, r.fatigue + 0.05 * climb * TICK * (0.6 if r.is_cavalry() else 1.0) * r.boon("wind"))
			r.cohesion = maxf(0.5, r.cohesion - 0.15 * climb * TICK)
		if terrain.wading(r.pos):
			r.cohesion = maxf(0.45, r.cohesion - 0.04 * TICK)
	elif r.melee_with.is_empty():
		r.fatigue = maxf(0.0, r.fatigue - 0.004 * TICK)
		r.cohesion = minf(1.0, r.cohesion + 0.025 * r.quality() * r.boon("order") * TICK)


func _pace(r: Regiment, along: Vector2) -> float:
	return terrain.speed_factor(r.pos, along, r.arm, r.form) * (1.0 - 0.35 * r.fatigue)


func _turn(r: Regiment, to: float, rate: float) -> float:
	r.facing = rotate_toward(r.facing, to, rate * TICK)
	return absf(angle_difference(r.facing, to))


## Wheel toward a point and march at it. Returns the speed used.
func _march(r: Regiment, to: Vector2, face: float, top: float) -> float:
	var turn: float = Formations.FORM[r.form].turn * (1.6 if r.is_cavalry() else 1.0)
	var way := to - r.pos
	var dist := way.length()
	var last := true
	if dist >= 35.0:
		var next := Route.next_point(units, terrain, r, to, ticks)
		last = next == to
		way = next - r.pos
		dist = way.length()
	if r.is_artillery() and r.form == Formations.Form.DEPLOYED:
		order_formation(r, Formations.Form.LIMBERED)
		return 0.0
	if dist < 2.0 and last:
		r.speed = 0.0
		if is_nan(face) or _turn(r, face, turn) < 0.02:
			_halt(r)
			if r.is_artillery():
				order_formation(r, Formations.Form.DEPLOYED)
		return 0.0
	if r.form != Formations.Form.COLUMN and not r.is_artillery() and r.form != Formations.Form.SQUARE and terrain.defile(r.pos, r.pos + way):
		var form := r.form
		order_formation(r, Formations.Form.COLUMN)
		r.reform = form
		return 0.0
	var along := way / maxf(dist, 0.01)
	if dist < 35.0 and last:
		# Close to the mark, dress the ranks by side-stepping.
		if not is_nan(face):
			_turn(r, face, turn)
		r.speed = minf(top * 0.55, dist / TICK)
		r.pos += along * minf(dist, r.speed * _pace(r, along) * TICK)
		return r.speed
	var off := _turn(r, along.angle(), turn)
	if off > 0.7:
		r.speed = move_toward(r.speed, 0.0, 6.0 * TICK)
		return 0.0
	r.speed = move_toward(r.speed, top * cos(off), 3.0 * TICK)
	r.pos += r.dir() * minf(dist, r.speed * _pace(r, r.dir()) * TICK)
	return r.speed


## Friends are solid. A step that would carry a regiment into a friend slides along it, or stops.
func _keep_clear(r: Regiment, before: Vector2) -> void:
	if not r.fighting() or r.pos == before:
		return
	var step := r.pos - before
	for o in units:
		if not Route.solid(r, o) or r.pos.distance_squared_to(o.pos) > 40000.0:
			continue
		var gap := r.gap_to(o)
		if gap >= 0.0:
			continue
		var now := r.pos
		r.pos = before
		if gap >= r.gap_to(o) - 0.001:
			r.pos = now              # already touching, and this step does not make it worse
			continue
		var wall := Route.away(r, o)
		step -= wall * minf(0.0, step.dot(wall))
		r.pos = before + step
		if r.gap_to(o) < minf(0.0, gap) - 0.001:
			r.pos = before
			return


## Deep water stops a march. Beaten men try to swim, and some drown.
func _keep_dry(r: Regiment, before: Vector2) -> void:
	if r.pos == before or not terrain.impassable(r.pos, r.is_artillery()):
		return
	if r.state == Regiment.State.ROUTING:
		r.pos = before.lerp(r.pos, 0.35)
		var lost := _roll(r.men * 0.012 * TICK)
		if lost > 0:
			if r.last_swim < time - 30.0:
				events.append({"type": "swim", "id": r.id})
			r.last_swim = time
			hurt(r, lost, null, 0.0)
		return
	var near := terrain.river_at(r.pos)
	if near.gap >= terrain.river_at(before).gap:
		return                   # on the way out
	var slide: Vector2 = before + near.along * (r.pos - before).dot(near.along)
	r.pos = before if terrain.impassable(slide, r.is_artillery()) else slide


func _press_attack(r: Regiment, top: float) -> float:
	var t := unit(r.order_target)
	if t == null or not t.fighting() or not visible_to(t, r.side):
		_halt(r)
		return 0.0
	var turn: float = Formations.FORM[r.form].turn
	var aim := (t.nearest_point(r.pos) - r.pos).angle()
	if r.is_artillery():
		if r.pos.distance_to(t.pos) < 850.0 and terrain.clear_view(r.pos, t.pos):
			if r.form != Formations.Form.DEPLOYED:
				if _turn(r, aim, turn) < 0.1:
					order_formation(r, Formations.Form.DEPLOYED)
			else:
				_turn(r, aim, turn)
			return 0.0
		return _march(r, t.pos, NAN, top)
	if r.form == Formations.Form.SQUARE:
		return 0.0
	if r.gap_to(t) <= r.order_range and terrain.clear_view(r.pos, t.pos):
		_turn(r, aim, turn)
		return 0.0
	return _march(r, t.nearest_point(r.pos), NAN, top)


func _press_charge(r: Regiment, top: float) -> float:
	var t := unit(r.order_target)
	if t == null or not t.on_field() or not visible_to(t, r.side):
		_halt(r)
		return 0.0
	if r.form == Formations.Form.SQUARE or r.form == Formations.Form.SKIRMISH:
		order_formation(r, Formations.Form.COLUMN)
		return 0.0
	var gap := r.gap_to(t)
	var close := 170.0 if r.is_cavalry() else 55.0
	var burst := 1.0
	if gap < close and r.fatigue < 0.85:
		burst = 1.8 if r.is_cavalry() else 1.7
		r.fatigue = minf(1.0, r.fatigue + (0.012 if r.is_cavalry() else 0.006) * TICK)
	var aim := t.nearest_point(r.pos)
	if gap > close or terrain.barred(r.pos, aim):
		aim = Route.next_point(units, terrain, r, aim, ticks)
	var off := _turn(r, (aim - r.pos).angle(), Formations.FORM[r.form].turn * (2.2 if r.is_cavalry() else 1.6))
	if off > 0.7:
		r.speed = move_toward(r.speed, 0.0, 6.0 * TICK)
		return 0.0
	r.speed = move_toward(r.speed, top * burst, 3.5 * TICK)
	r.pos += r.dir() * r.speed * _pace(r, r.dir()) * TICK
	return r.speed


## A regiment with no orders turns to meet an enemy it can shoot.
func _face_threat(r: Regiment) -> void:
	if r.form == Formations.Form.SQUARE or r.is_cavalry() or r.form == Formations.Form.LIMBERED:
		return
	if ticks % 5 != 0:
		return
	if _pick_target(r) != null:
		return
	var best: Regiment = null
	var reach: float = Formations.ARM[r.arm].range
	for o in units:
		if o.side != r.side and o.fighting() and o.seen and o.melee_with.is_empty():
			var d := r.pos.distance_to(o.nearest_point(r.pos))
			if d < reach and terrain.clear_view(r.pos, o.pos):
				reach = d
				best = o
	if best != null:
		_turn(r, (best.pos - r.pos).angle(), Formations.FORM[r.form].turn * 5.0)


func _away_from_enemies(r: Regiment) -> Vector2:
	var push := Vector2(0, 1.0 if r.side == FRENCH else -1.0) * 0.8
	for o in units:
		if o.side != r.side and o.fighting():
			var d := r.pos - o.pos
			var l := maxf(20.0, d.length())
			if l < 350.0:
				push += d / l * (110.0 / l)
	return push.normalized()


func _flee(r: Regiment) -> void:
	r.rout_time += TICK
	var way := _away_from_enemies(r)
	_turn(r, way.angle(), 2.5)
	r.speed = move_toward(r.speed, 12.0 if r.is_cavalry() else 6.6, 6.0 * TICK)
	r.pos += r.dir() * r.speed * (1.0 - 0.3 * r.fatigue) * TICK
	if not terrain.inside(r.pos):
		r.state = Regiment.State.GONE
		r.escaped = true
		r.pos = terrain.clamp_inside(r.pos, 0.0)
		events.append({"type": "left", "id": r.id})


## Friendly regiments that overlap ease apart.
func _separate() -> void:
	for i in units.size():
		var a := units[i]
		if not a.fighting():
			continue
		for j in range(i + 1, units.size()):
			var b := units[j]
			if not Route.solid(a, b) or a.pos.distance_squared_to(b.pos) > 40000.0:
				continue
			var gap := a.gap_to(b)
			if gap >= 0.0:
				continue
			var n := Route.away(a, b) * minf(3.0 * TICK, -gap * 0.5)
			var a_moves := _can_shift(a)
			var b_moves := _can_shift(b)
			if a_moves:
				a.pos = _ease(a, n * (1.0 if b_moves else 2.0))
			if b_moves:
				b.pos = _ease(b, -n * (1.0 if a_moves else 2.0))


func _ease(r: Regiment, by: Vector2) -> Vector2:
	var p := terrain.clamp_inside(r.pos + by, 5.0)
	return r.pos if terrain.impassable(p, r.is_artillery()) else p


func _can_shift(r: Regiment) -> bool:
	return r.melee_with.is_empty() and r.form != Formations.Form.DEPLOYED


# --- Sight ------------------------------------------------------------------

func visible_to(r: Regiment, side: int) -> bool:
	return r.side == side or r.seen


func _update_sight() -> void:
	for r in units:
		if not r.on_field():
			continue
		r.seen = false
		var hidden := terrain.in_woods(r.pos) and time - r.last_fired > 6.0
		for o in units:
			if o.side == r.side or not o.on_field():
				continue
			var d := o.pos.distance_to(r.pos)
			if hidden and d > 160.0:
				continue
			if d < 1300.0 and terrain.clear_view(o.pos, r.pos):
				r.seen = true
				break


# --- Fire -------------------------------------------------------------------

func in_arc(r: Regiment, p: Vector2) -> bool:
	if r.form == Formations.Form.SQUARE:
		return true
	var arc := 0.30 if r.is_artillery() else (1.0 if r.form == Formations.Form.SKIRMISH else 0.60)
	return absf(angle_difference(r.facing, (p - r.pos).angle())) <= arc


func _can_hit(r: Regiment, t: Regiment) -> bool:
	if not t.on_field() or not t.seen or not t.melee_with.is_empty():
		return false
	var p := t.nearest_point(r.pos)
	var d := r.pos.distance_to(p)
	if d > Formations.ARM[r.arm].range or not in_arc(r, p):
		return false
	if not terrain.clear_view(r.pos, p):
		return false
	var high := terrain.height(r.pos) - 5.0
	for f in units:
		if f == r or f.side != r.side or not f.on_field() or f.form == Formations.Form.SKIRMISH:
			continue
		var s := f.spine()
		if Geometry2D.segment_intersects_segment(r.pos, p, s[0], s[1]) != null:
			# Guns on a rise can fire over friends who are well below them.
			if r.is_artillery() and terrain.height(f.pos) < high and r.pos.distance_to(f.pos) > 70.0:
				continue
			return false
	return true


func _pick_target(r: Regiment) -> Regiment:
	if r.order == Regiment.Order.ATTACK or r.order == Regiment.Order.CHARGE:
		var t := unit(r.order_target)
		if t != null and _can_hit(r, t):
			return t
	var best: Regiment = null
	var best_score := 0.0
	for t in units:
		if t.side == r.side or not t.on_field():
			continue
		var d := r.pos.distance_to(t.nearest_point(r.pos))
		if d > Formations.ARM[r.arm].range:
			continue
		var score := expected_loss(r, t, d)
		if t.state == Regiment.State.ROUTING:
			score *= 0.2
		if score > best_score and _can_hit(r, t):
			best = t
			best_score = score
	return best


## Average casualties from one volley at distance d.
func expected_loss(r: Regiment, t: Regiment, d: float) -> float:
	var target: Dictionary = Formations.FORM[t.form]
	var arm: Dictionary = Formations.ARM[r.arm]
	var steady := r.boon("aim") * r.quality() * (0.4 + 0.6 * r.cohesion) * (1.0 - 0.35 * r.fatigue)
	if r.state == Regiment.State.WAVERING:
		steady *= 0.6
	var cover := terrain.cover_factor(t.pos)
	var hit := t.side_hit_from(r.pos)
	# A deep column gives cannon shot more to hit.
	var shot: float = target.shot * (t.boon("deep") if t.form == Formations.Form.COLUMN else 1.0)
	var above := 1.0 + clampf((terrain.height(r.pos) - terrain.height(t.pos)) * 0.03, -0.25, 0.25)
	if r.is_artillery():
		# Shot fired up a hill strikes the slope or flies over the crest.
		steady *= minf(1.1, above)
		var guns := ceilf(r.men / float(Formations.MEN_PER_GUN))
		if d < Formations.CANISTER_RANGE:
			return guns * lerpf(4.2, 1.5, d / Formations.CANISTER_RANGE) * steady * cover * target.musket
		var enfilade := 1.7 if hit == 1 and t.form == Formations.Form.LINE else 1.0
		return guns * lerpf(0.95, 0.35, d / 900.0) * steady * cover * shot * enfilade
	var aim: float = lerpf(0.062, 0.010, clampf((d - 10.0) / (arm.range - 10.0), 0.0, 1.0)) * arm.aim
	if r.form == Formations.Form.SKIRMISH:
		aim *= r.boon("loose")
	var loss: float = r.men * Formations.FORM[r.form].fire * aim * steady * cover * above * target.musket * (1.35 if hit > 0 else 1.0)
	if r.form == Formations.Form.LINE and r.able("guns"):
		loss += 2.0 * LIGHT_GUN * lerpf(4.2, 1.5, d / Formations.CANISTER_RANGE) * steady * cover * target.musket
	return loss


const LIGHT_GUN := 0.45       # a regiment's light gun, against a gun of a battery
const SAVED_FULL := 10.0      # seconds of waiting that make a full saved volley
const SAVED_GAIN := 0.35      # what it adds at 40 m or less


func _fire(r: Regiment) -> void:
	var arm: Dictionary = Formations.ARM[r.arm]
	if arm.range <= 0.0 or Formations.FORM[r.form].fire <= 0.0:
		return
	var moving := r.speed > 0.3
	if r.reload > 0.0:
		r.reload -= TICK * r.quality() * r.boon("load") * (0.4 if moving else 1.0)
		return
	if r.hold_fire:
		r.saved = minf(SAVED_FULL, r.saved + TICK)
		return
	if (moving and r.form != Formations.Form.SKIRMISH) or r.changing() or not r.melee_with.is_empty() or r.recoil > 0.0:
		return
	if ticks % 3 != r.id % 3:
		return
	var t := _pick_target(r)
	if t == null:
		return
	r.reload = arm.reload * rng.randf_range(0.92, 1.08)
	r.last_fired = time
	var d := r.pos.distance_to(t.nearest_point(r.pos))
	# Muskets loaded in calm, and fired together at close range, do the most harm. Far off, waiting gains nothing.
	var saved := 1.0
	if r.is_infantry():
		saved += SAVED_GAIN * r.saved / SAVED_FULL * clampf(1.0 - (d - 40.0) / 60.0, 0.0, 1.0)
	r.saved = 0.0
	var loss := _roll(expected_loss(r, t, d) * saved * rng.randf_range(0.7, 1.3))
	events.append({"type": "volley", "id": r.id, "target": t.id, "loss": mini(loss, t.men), "canister": d < Formations.CANISTER_RANGE})
	var shock := saved
	if r.is_artillery():
		# Shot from two batteries at once shakes men more than the same shot from one.
		shock = 2.1 if t.shelled_by >= 0 and t.shelled_by != r.id and time - t.last_shelled < 25.0 else 1.35
		t.shelled_by = r.id
		t.last_shelled = time
	hurt(t, loss, r, shock)


func _roll(x: float) -> int:
	return int(x) + (1 if rng.randf() < x - floorf(x) else 0)


## Remove men and shake the rest. This is the only place men are lost.
func hurt(t: Regiment, loss: int, by: Regiment, fright: float) -> void:
	loss = clampi(loss, 0, t.men)
	t.last_hit = time
	if loss == 0:
		return
	t.men -= loss
	if by != null:
		by.kills += loss
		fright *= [1.0, 1.6, 2.0][t.side_hit_from(by.pos)]
	t.cohesion = maxf(0.3, t.cohesion - 0.6 * loss / float(t.max_men))
	t.morale -= 170.0 * loss / float(t.max_men) * fright / t.quality() * (0.8 if _supported(t) else 1.0) * t.boon("nerve") * Nations.raw_nerve(Nations.of(t.uniform), t.experience)
	if t.colonel != "" and t.fate == 0 and rng.randf() < 0.55 * loss / float(t.max_men) * t.boon("risk"):
		_colonel_falls(t)
	if t.men < t.max_men * 0.12:
		t.state = Regiment.State.GONE
		t.escaped = false
		t.morale = 0.0
		t.melee_with.clear()
		events.append({"type": "destroyed", "id": t.id})


## The regiment feels the loss at once, and fights on without what the colonel gave it.
func _colonel_falls(r: Regiment) -> void:
	r.fate = 2 if rng.randf() < 0.4 else 1
	r.boons = r.plain_boons.duplicate()
	r.morale -= 7.0
	events.append({"type": "colonel", "id": r.id, "killed": r.fate == 2})


func _supported(r: Regiment) -> bool:
	for f in units:
		if f != r and f.side == r.side and f.state == Regiment.State.STEADY and f.pos.distance_squared_to(r.pos) < 160.0 * 160.0:
			return true
	return false


# --- Melee ------------------------------------------------------------------

func _melee() -> void:
	var now := {}
	for r in units:
		r.melee_with.clear()
	for a in units:
		if a.side != FRENCH or not a.on_field():
			continue
		for b in units:
			if b.side == a.side or not b.on_field() or a.pos.distance_squared_to(b.pos) > 32000.0:
				continue
			if a.recoil > 0.0 or b.recoil > 0.0 or (not a.fighting() and not b.fighting()):
				continue
			var key := a.id * 1000 + b.id
			if a.gap_to(b) > (6.0 if _touching.has(key) else 2.0):
				continue
			if not _touching.has(key):
				_impact(a, b)
			if a.recoil > 0.0 or b.recoil > 0.0 or not a.on_field() or not b.on_field():
				continue
			now[key] = true
			a.melee_with.append(b.id)
			b.melee_with.append(a.id)
	_touching = now
	for key in now:
		_fight(units[key / 1000], units[key % 1000])


func _impact(a: Regiment, b: Regiment) -> void:
	if a.fighting() and b.fighting():
		var a_charges := a.order == Regiment.Order.CHARGE
		var b_charges := b.order == Regiment.Order.CHARGE
		events.append({"type": "impact", "id": a.id, "target": b.id})
		if a_charges:
			_shock(a, b)
		if b_charges:
			_shock(b, a)


## The moment a charge strikes home.
func _shock(by: Regiment, on: Regiment) -> void:
	if not by.fighting() or not on.fighting():
		return
	var brace: float = Formations.FORM[on.form].brace
	if on.is_infantry() and on.form == Formations.Form.COLUMN and by.is_cavalry():
		brace *= on.boon("mass")
	if on.changing():
		brace = minf(brace, 0.5)
	brace *= 0.5 + 0.5 * on.cohesion
	var angle := [1.0, 1.5, 1.9] as Array
	var force: float = angle[on.side_hit_from(by.pos)] * (0.5 + by.morale / 160.0)
	force *= 1.0 + clampf(-terrain.slope(by.pos, by.dir()) * 2.0, -0.3, 0.3)
	if by.is_cavalry():
		force *= clampf(by.speed / 13.0, 0.2, 1.3) * (1.25 if by.arm == Formations.Arm.HEAVY_CAVALRY else 0.95)
		if on.is_infantry() and brace > 2.0 and on.morale > 25.0:
			# A steady square throws the horsemen back.
			hurt(by, _roll(by.men * rng.randf_range(0.05, 0.10)), on, 1.0)
			by.morale -= 18.0
			by.cohesion = maxf(0.3, by.cohesion - 0.35)
			on.morale -= 3.0
			if by.on_field():
				by.recoil = 13.0
				_halt(by)
			events.append({"type": "repulsed", "id": by.id, "target": on.id})
			return
		if on.is_cavalry():
			on.morale -= 11.0 * force
		else:
			on.morale -= 21.0 * force / (brace * on.quality())
			hurt(on, _roll(on.men * 0.035 * force), by, 0.7)
	else:
		on.morale -= 11.0 * force * Formations.FORM[by.form].melee / on.quality()
	on.cohesion = maxf(0.3, on.cohesion - 0.15 * force)


func melee_power(r: Regiment, against: Regiment) -> float:
	var p: float = r.men * Formations.ARM[r.arm].melee * Formations.FORM[r.form].melee
	p *= r.boon("steel") * r.quality() * (0.4 + 0.6 * r.cohesion) * (1.0 - 0.4 * r.fatigue) * (0.5 + r.morale / 160.0)
	if r.form == Formations.Form.COLUMN and r.is_infantry():
		p *= r.boon("column")
		if against.is_cavalry() and r.shuts_out_horse():
			p *= 2.2
	p *= [1.0, 0.65, 0.45][r.side_hit_from(against.pos)]
	if r.is_infantry() and r.form == Formations.Form.SQUARE and against.is_cavalry():
		p *= 4.0
	if r.is_infantry() and terrain.in_village(r.pos):
		p *= 1.4
	if terrain.wading(r.pos):
		p *= 0.7
	return p * (1.0 + clampf((terrain.height(r.pos) - terrain.height(against.pos)) * 0.05, -0.25, 0.25))


func _fight(a: Regiment, b: Regiment) -> void:
	if not a.on_field() or not b.on_field():
		return
	if a.state == Regiment.State.ROUTING or b.state == Regiment.State.ROUTING:
		# Pursuit. The hunters cut down men who cannot fight back.
		var prey := a if a.state == Regiment.State.ROUTING else b
		var hunter := b if prey == a else a
		hurt(prey, _roll(hunter.men * (0.02 if hunter.is_cavalry() else 0.004) * TICK), hunter, 0.0)
		return
	var pa := melee_power(a, b) / a.melee_with.size()
	var pb := melee_power(b, a) / b.melee_with.size()
	var share := pa / maxf(1.0, pa + pb)
	hurt(b, _roll(pa * 0.0042 * TICK), a, 0.5)
	hurt(a, _roll(pb * 0.0042 * TICK), b, 0.5)
	a.morale -= 4.2 * (1.0 - share) * (1.0 - share) * 2.0 * TICK / a.quality()
	b.morale -= 4.2 * share * share * 2.0 * TICK / b.quality()
	for r in [a, b]:
		r.fatigue = minf(1.0, r.fatigue + 0.006 * TICK)
		r.cohesion = maxf(0.3, r.cohesion - 0.008 * TICK)
		r.last_hit = time


# --- Morale -----------------------------------------------------------------

func _update_morale(r: Regiment) -> void:
	var calm := time - r.last_hit
	var cap := (76.0 + 24.0 * r.experience) - 75.0 * (1.0 - r.men / float(r.max_men))
	if r.state == Regiment.State.ROUTING:
		if calm > 4.0 and _nearest_enemy_distance(r) > 190.0:
			r.morale += 1.5 * r.quality() * r.boon("rally") * TICK
		if r.morale > 36.0 and r.rout_time > 15.0 and r.routs < 3 and r.men > r.max_men * 0.25:
			r.state = Regiment.State.WAVERING
			r.speed = 0.0
			r.cohesion = 0.4
			_halt(r)
			events.append({"type": "rally", "id": r.id})
		return
	if calm > 7.0 and r.melee_with.is_empty() and r.morale < cap:
		r.morale = minf(cap, r.morale + (0.9 if calm > 20.0 else 0.45) * r.quality() * TICK)
	r.morale = minf(r.morale, maxf(cap, BREAK_FLOOR))
	if r.morale <= Regiment.BREAK:
		_rout(r)
	elif r.state == Regiment.State.STEADY and r.morale < Regiment.WAVER:
		r.state = Regiment.State.WAVERING
		if r.order == Regiment.Order.CHARGE and r.melee_with.is_empty():
			_halt(r)
		events.append({"type": "waver", "id": r.id})
	elif r.state == Regiment.State.WAVERING and r.morale > Regiment.WAVER + 7.0:
		r.state = Regiment.State.STEADY


const BREAK_FLOOR := 20.0


func _rout(r: Regiment) -> void:
	r.state = Regiment.State.ROUTING
	r.routs += 1
	r.rout_time = 0.0
	r.morale = 6.0
	r.next_form = -1
	r.recoil = 0.0
	r.hold_fire = false
	r.saved = 0.0
	_halt(r)
	if r.form == Formations.Form.DEPLOYED:
		r.form = Formations.Form.LIMBERED
	elif r.is_infantry():
		r.form = Formations.Form.COLUMN
	events.append({"type": "rout", "id": r.id})
	for f in units:
		if f == r or not f.fighting():
			continue
		var d := f.pos.distance_to(r.pos)
		if d < 220.0:
			if f.side == r.side:
				f.morale -= 7.0 * (1.0 - d / 330.0) / f.quality()
			else:
				f.morale += 5.0
	for id in r.melee_with:
		var foe := unit(id)
		if foe.order == Regiment.Order.CHARGE and foe.is_infantry():
			_halt(foe)


func _nearest_enemy_distance(r: Regiment) -> float:
	var best := 9999.0
	for o in units:
		if o.side != r.side and o.fighting():
			best = minf(best, o.pos.distance_to(r.pos))
	return best


# --- Result -----------------------------------------------------------------

## Share of an army's starting men who are still in the fight.
func strength(side: int) -> float:
	var n := 0
	for r in units:
		if r.side == side and r.fighting():
			n += r.men
	return n / float(maxi(1, start_men[side]))


## The share of its men at which an army breaks. It rises when the enemy holds more key ground.
func break_point(side: int) -> float:
	return BREAK_POINT + KEY_WEIGHT * maxi(0, held.count(1 - side) - held.count(side))


## Key ground goes to the army that stands on it alone. It stays with that army until the enemy does the same.
func _update_keys() -> void:
	for i in held.size():
		var here := [false, false]
		for r in units:
			if r.fighting() and r.nearest_point(terrain.keys[i].pos).distance_to(terrain.keys[i].pos) < KEY_REACH:
				here[r.side] = true
		if here[0] != here[1]:
			var side := 0 if here[0] else 1
			if held[i] != side:
				held[i] = side
				events.append({"type": "key", "key": i, "side": side})
	var one: bool = not held.is_empty() and held[0] >= 0 and held.count(held[0]) == held.size()
	if not one:
		all_since = -1.0
	elif all_since < 0.0:
		all_since = time


## Seconds until an army wins by holding all the key ground, or -1.
func hold_left() -> float:
	return maxf(0.0, HOLD_TO_WIN - (time - all_since)) if all_since >= 0.0 else -1.0


func _check_victory() -> void:
	if drill:
		return
	var f := strength(FRENCH)
	var e := strength(ENEMY)
	var f_left := f - break_point(FRENCH)
	var e_left := e - break_point(ENEMY)
	if f_left < 0.0 or e_left < 0.0:
		winner = FRENCH if f_left >= e_left else ENEMY
		events.append({"type": "end", "winner": winner})
	elif hold_left() == 0.0:
		winner = held[0]
		events.append({"type": "end", "winner": winner})


## An army leaves the field. It loses the battle and keeps the men it has.
func concede(side: int) -> void:
	if winner < 0:
		winner = 1 - side
		events.append({"type": "end", "winner": winner})


func losses(side: int) -> int:
	var n := 0
	for r in units:
		if r.side == side:
			n += r.max_men - r.men
	return n


# --- Saving -----------------------------------------------------------------

func to_dict() -> Dictionary:
	var u := []
	for r in units:
		u.append(r.to_dict())
	var c := []
	for a in ai:
		c.append(a.to_dict())
	return {"scenario": scenario, "drill": drill, "player": player, "ticks": ticks, "winner": winner, "start_men": start_men.duplicate(), "cries": cries.duplicate(), "cry_next": cry_next.duplicate(), "held": held.duplicate(), "groups": groups.duplicate(true), "all_since": all_since,
		"rng_seed": rng.seed, "rng_state": rng.state, "touching": _touching.duplicate(), "units": u, "ai": c}


static func from_dict(d: Dictionary) -> Battle:
	var b := Battle.new()
	b.scenario = d.scenario
	b.drill = d.get("drill", false)
	b.player = d.get("player", FRENCH)
	b.terrain = Scenarios.terrain(d.scenario)
	if b.drill:
		b.terrain.keys = []       # a lesson has no flags
	b.ticks = d.ticks
	b.time = b.ticks * TICK
	b.winner = d.winner
	b.start_men = d.start_men.duplicate()
	b.cries = d.get("cries", [0, 0]).duplicate()
	b.cry_next = d.get("cry_next", [0.0, 0.0]).duplicate()
	b.held = d.get("held", []).duplicate()
	b.held.resize(b.terrain.keys.size())
	for i in b.held.size():
		if b.held[i] == null:
			b.held[i] = -1            # an older save
	b.all_since = d.get("all_since", -1.0)
	b.groups = d.get("groups", [[], [], [], []]).duplicate(true)
	b.rng.seed = d.rng_seed
	b.rng.state = d.rng_state
	b._touching = d.touching.duplicate()
	for u in d.units:
		b.units.append(Regiment.from_dict(u))
	for a in d.ai:
		b.ai.append(AICommander.from_dict(a, b))
	return b
