class_name Adjutant
extends AICommander
## The player's helper in battle. It watches the field with the eyes of the computer's commander, and gives one piece of
## advice at a time: who should do what, and why. It never gives an order. The player takes the advice with one press, or leaves it.
##
## A tip is {key, who, act, target, to, say, why, sharp}. "who" holds the ids. "sharp" marks a danger that cannot wait.

const LINGER := 26.0          # seconds of battle that a tip stays when nobody takes it
const REST := 70.0            # and then it is not given again for this long

var tip := {}
var shown_since := 0.0
var _staff_says := ""
var _staff_sure := false
var _staff_next := 0.0
var resting := {}             # key -> the time at which it may be given again


static func of(b: Battle) -> Adjutant:
	return Adjutant.new().setup(b, b.player)


## The advice for this moment, or an empty dictionary. A tip stays until it is no longer true or something worse comes up.
func look() -> Dictionary:
	var list := tips().filter(func(t): return battle.time >= resting.get(t.key, 0.0))
	var same := list.filter(func(t): return t.key == tip.get("key", ""))
	var next: Dictionary = {} if list.is_empty() else list[0]
	if not same.is_empty() and (not next.sharp or same[0].sharp):
		if battle.time - shown_since > LINGER and not same[0].sharp:
			resting[tip.key] = battle.time + REST
			list.erase(same[0])
			next = {} if list.is_empty() else list[0]
		else:
			next = same[0]
	if next.get("key", "") != tip.get("key", ""):
		shown_since = battle.time
	tip = next
	return tip


## Gives the orders of a tip. Returns the regiments that obey.
func carry_out(t: Dictionary) -> Array:
	var done := []
	resting[t.key] = battle.time + 20.0
	for id in t.who:
		var r := battle.unit(id)
		if not battle.can_order(r):
			continue
		battle.release(r)
		var ok := false
		match t.act:
			"form":
				if t.sharp:
					battle.order_halt(r)
				ok = battle.order_formation(r, t.form)
			"move":
				ok = battle.order_move(r, t.to, fwd.angle())
			"attack":
				ok = battle.order_attack(r, battle.unit(t.target))
			"charge":
				ok = battle.order_charge(r, battle.unit(t.target))
		if ok:
			done.append(r)
	return done


# --- What it sees -----------------------------------------------------------

## Everything worth saying now, the most pressing first.
func tips() -> Array:
	_update_contacts()
	var foes := _foes()
	var all := _mine()
	if all.is_empty():
		return []
	_face(all, foes)
	var plan := battle.current_play(side)
	# Regiments that take part in a disposition already have a commander.
	var free: Array = all.filter(func(r): return r.recoil <= 0.0 and r.melee_with.is_empty() and battle.can_order(r) and (plan == null or not r.id in plan.members))
	var out := []
	for look_for in [_horse_comes, _shaken, _guns_alone, _open_square, _ride, _steel, _word]:
		out.append_array(look_for.call(free, foes))
	if plan != null:
		out.append_array(_new_plan(plan))
	else:
		for look_for in [_no_plan, _idle_guns, _key_ground, _standstill]:
			out.append_array(look_for.call(free, foes))
	return out


func _face(all: Array, foes: Array) -> void:
	anchor = _centre(all)
	fwd = Vector2(0, 1.0 if side == 1 else -1.0)
	if not foes.is_empty() and _centre(foes).distance_to(anchor) > 1.0:
		fwd = (_centre(foes) - anchor).normalized()


func _tip(kind: String, r: Regiment, act: String, say: String, why: String, more := {}) -> Dictionary:
	return {"key": "%s:%d" % [kind, r.id if r else -1], "who": [r.id] if r else [], "act": act, "target": -1, "to": Vector2.INF, "form": -1,
		"say": say, "why": why, "sharp": false}.merged(more, true)


## Enemy horse that rides at this regiment. The warning comes early, because a square takes time to form.
func _rider(r: Regiment, foes: Array) -> Regiment:
	for o: Regiment in foes:
		if not o.is_cavalry() or o.state != Regiment.State.STEADY or o.recoil > 0.0 or not o.melee_with.is_empty():
			continue
		var gap := r.gap_to(o)
		var closing := o.velocity.dot((r.pos - o.pos).normalized())
		if gap < 95.0 or (closing > 4.0 and closing > o.velocity.length() * 0.85 and gap < 80.0 + closing * 24.0):
			return o
	return null


func _horse_comes(free: Array, foes: Array) -> Array:
	var out := []
	for r: Regiment in free:
		if not r.is_infantry():
			continue
		var ring: int = Formations.Form.COLUMN if r.able("mass") else Formations.Form.SQUARE
		if r.form == ring or r.next_form == ring:
			continue
		var o := _rider(r, foes)
		if o:
			out.append(_tip("square", r, "form", "%s: form %s now." % [r.name, Formations.FORM[ring].name.to_lower()],
				"%s rides at it. Horse breaks a line, but not a steady %s." % [o.name, Formations.FORM[ring].name.to_lower()], {"form": ring, "sharp": true}))
	return out


func _open_square(free: Array, foes: Array) -> Array:
	var out := []
	for r: Regiment in free:
		if r.form != Formations.Form.SQUARE or r.changing():
			continue
		var near := foes.any(func(o): return o.is_cavalry() and o.state == Regiment.State.STEADY and r.pos.distance_to(o.pos) < 420.0)
		if not near:
			out.append(_tip("open", r, "form", "%s: go back to line." % r.name, "The horse is gone. A square is slow, and cannon tear it up.", {"form": Formations.Form.LINE}))
	return out


func _shaken(free: Array, foes: Array) -> Array:
	var out := []
	for r: Regiment in free:
		if r.morale > 40.0 or r.is_artillery() or r.order == Regiment.Order.MOVE or r.form == Formations.Form.SQUARE:
			continue
		var o := _closest(r, foes)
		if o and r.gap_to(o) < 220.0:
			out.append(_tip("back", r, "move", "%s: pull it back." % r.name, "It is close to running. Out of range, the men get their nerve back.",
				{"to": battle.terrain.dry(battle.terrain.clamp_inside(r.pos - fwd * 190.0)), "sharp": true}))
	return out


func _guns_alone(free: Array, foes: Array) -> Array:
	var out := []
	for r: Regiment in free:
		if not r.is_artillery() or r.order == Regiment.Order.MOVE:
			continue
		var o := _closest(r, foes)
		if o == null or r.gap_to(o) > 190.0 or r.gap_to(o) < 70.0 or _mine().any(func(f): return f.is_infantry() and f.pos.distance_to(r.pos) < 170.0):
			continue
		out.append(_tip("guns", r, "move", "%s: pull the guns back." % r.name, "%s comes close, and no foot stands near to guard them." % o.name,
			{"to": battle.terrain.dry(battle.terrain.clamp_inside(r.pos - fwd * 220.0)), "sharp": true}))
	return out


func _ride(free: Array, foes: Array) -> Array:
	var out := []
	for r: Regiment in free:
		if not r.is_cavalry() or r.order == Regiment.Order.CHARGE or r.fatigue > 0.6 or r.morale < 55.0:
			continue
		var best: Regiment = null
		var top := 52.0
		for t in foes + battle.units.filter(func(u): return u.side != side and u.state == Regiment.State.ROUTING and u.seen):
			var s := charge_score(r, t, foes)
			if s > top:
				top = s
				best = t
		if best:
			out.append(_tip("ride", r, "charge", "%s: charge %s." % [r.name, best.name], _opening(r, best), {"target": best.id}))
	return out


## Why this enemy is open to a charge.
func _opening(r: Regiment, t: Regiment) -> String:
	if t.state == Regiment.State.ROUTING:
		return "They are running. Horse keeps them from coming back."
	if t.is_artillery():
		return "The guns are on the move and cannot fire." if t.form != Formations.Form.DEPLOYED else "Guns cannot turn fast enough to stop you."
	if t.side_hit_from(r.pos) > 0:
		return "Its flank is open. A charge from the side hits much harder."
	if t.changing():
		return "It is changing formation, and its ranks are open."
	if not t.melee_with.is_empty():
		return "It is busy with another fight."
	if t.state == Regiment.State.WAVERING or t.morale < 46.0:
		return "It is shaken. One push may break it."
	if t.form == Formations.Form.SKIRMISH:
		return "Its men are spread out, and cannot stand against horse."
	if t.is_cavalry():
		return "Your horse is stronger now. Strike first."
	return "It has just fired, and must load."


func _steel(free: Array, foes: Array) -> Array:
	var out := []
	for r: Regiment in free:
		if r.arm != Formations.Arm.LINE_INFANTRY or r.order == Regiment.Order.CHARGE or r.form == Formations.Form.SQUARE or r.morale < 55.0 or r.cohesion < 0.5 or r.fatigue > 0.65:
			continue
		for t: Regiment in foes:
			if t.is_cavalry() or t.morale > 44.0 or r.gap_to(t) > 115.0 or battle.terrain.barred(r.pos, t.pos):
				continue
			out.append(_tip("steel", r, "charge", "%s: charge %s with the bayonet." % [r.name, t.name], "It is shaken and close. Men in that state seldom wait for steel.", {"target": t.id}))
			break
	return out


func _word(_free: Array, _foes_seen: Array) -> Array:
	if not battle.can_cry(side) or not cry_fits():
		return []
	var w: Dictionary = Temper.CRIES[Temper.voice(battle, side)]
	return [_tip("cry", null, "cry", "Give the word: %s" % w.name, w.text)]


func _no_plan(_free: Array, _foes_seen: Array) -> Array:
	if battle.time > 25.0 or battle.units.any(func(r): return r.side == side and r.order != Regiment.Order.HOLD):
		return []
	return [_tip("plan", null, "plays", "Start with a plan for the whole army.", "A disposition sends every regiment to its place. You can still give orders to any of them.")]


## A disposition that no longer fits. The staff looks again every ten seconds, and speaks when it thinks the same twice.
func _new_plan(plan: AICommander) -> Array:
	if battle.time >= _staff_next:
		_staff_next = battle.time + 10.0
		# It knows the plan that runs, so a small gain is no reason to change.
		var staff := AICommander.new().setup(battle, side)
		staff.contacts = contacts.duplicate(true)
		staff.play = plan.play
		staff.posture = plan.posture
		staff.plan()
		var id := staff.play
		_staff_sure = id == _staff_says and id != plan.play
		_staff_says = id
	if not _staff_sure or _staff_says == plan.play or battle.time - plan.play_since < 60.0:
		return []
	var p := Playbook.read(_staff_says)
	return [_tip("change", null, "call", "Change the plan: %s." % p.name, p.text, {"play": _staff_says})]


func _idle_guns(free: Array, _foes_seen: Array) -> Array:
	for r: Regiment in free:
		if not r.is_artillery() or r.order != Regiment.Order.HOLD or r.changing() or battle.time - maxf(r.last_fired, 0.0) < 45.0 or r.hold_fire:
			continue
		var site := gun_site(r)
		if site.distance_to(r.pos) > 60.0:
			return [_tip("site", r, "move", "%s: move the guns." % r.name, "They see nothing to shoot at. The marked place has a better view.", {"to": site})]
	return []


func _key_ground(free: Array, _foes_seen: Array) -> Array:
	for i in battle.held.size():
		var at: Vector2 = battle.terrain.keys[i].pos
		if battle.held[i] == side or _mine().any(func(f): return f.order == Regiment.Order.MOVE and f.order_pos.distance_to(at) < Battle.KEY_REACH):
			continue
		if contacts.values().any(func(c): return c.pos.distance_to(at) < 190.0):
			continue
		var near: Regiment = null
		for r: Regiment in free:
			if r.is_infantry() and r.order == Regiment.Order.HOLD and r.pos.distance_to(at) < 480.0 and (near == null or r.pos.distance_to(at) < near.pos.distance_to(at)):
				# A regiment that already holds a flag stays there.
				if not range(battle.held.size()).any(func(k): return battle.terrain.keys[k].pos.distance_to(r.pos) < Battle.KEY_REACH):
					near = r
		if near:
			return [_tip("key%d" % i, near, "move", "%s: take %s." % [near.name, battle.terrain.keys[i].name], "No enemy guards that flag. An army behind on flags breaks sooner.", {"to": battle.terrain.dry(at)})]
	return []


func _standstill(free: Array, _foes_seen: Array) -> Array:
	var foot := free.filter(func(r): return r.arm == Formations.Arm.LINE_INFANTRY)
	if battle.time < 60.0 or foot.size() < 2 or foot.any(func(r): return r.order != Regiment.Order.HOLD or battle.time - maxf(r.last_fired, r.last_hit) < 45.0):
		return []
	return [_tip("still", null, "plays", "Your foot stands idle. Pick a disposition.", "The staff has marked the one that fits this moment.")]
