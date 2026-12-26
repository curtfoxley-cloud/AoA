class_name AICommander
extends RefCounted
## Runs one army. It sees only what its regiments can see, and it acts only
## through the same Battle.order_* calls that the player uses.
##
## The same code carries out plays for the player. Then "called" is true: the play sets the posture,
## and only the regiments in "members" take part. See playbook.gd.
##
## Two layers:
##   plan()  every 12 s. Compares strength, picks a posture and a weak sector, gives roles.
##   think() every 1 s. Each regiment acts on its role and on the threats close to it.

enum Posture { ATTACK, DEFEND, WITHDRAW }
enum Role { MAIN, PIN, RESERVE, SCREEN, FLANK_LEFT, FLANK_RIGHT, GUNS }

const PLAN_EVERY := 12.0
const MEMORY := 45.0          # seconds a lost contact is remembered

var side := 1
var battle: Battle
var posture := Posture.ATTACK
var focus := 0.0              # lateral position of the main effort, metres from centre
var anchor := Vector2.ZERO    # centre of our battle line
var fwd := Vector2.DOWN       # toward the enemy
var roles := {}               # id -> Role
var slots := {}               # id -> Vector2, place in the battle line
var contacts := {}            # enemy id -> {pos, time}
var square_until := {}        # id -> time
var recovering := {}          # id -> true
var idle_guns := {}           # id -> seconds with nothing to shoot
var next_plan := 0.0
var play := ""                # id in Playbook.PLAYS
var play_since := 0.0
var called := false           # the player called this play
var members: Array = []       # ids that take part in a called play
var ground := Vector2.ZERO    # the place to hold, for plays that hold one
var battery_target := -1      # the enemy that a grand battery pounds
var turn := 0                 # which half steps back, in a retreat by halves
var decisions: Array = []     # recent choices, newest last, for tests and debugging


func setup(b: Battle, s: int) -> AICommander:
	battle = b
	side = s
	fwd = Vector2(0, 1.0 if s == 1 else -1.0)
	anchor = _centre(_mine())
	return self


func to_dict() -> Dictionary:
	var d := {}
	for k in ["side", "posture", "focus", "anchor", "fwd", "roles", "slots", "contacts", "square_until", "recovering", "idle_guns", "next_plan", "decisions", "play", "play_since", "called", "members", "ground", "turn", "battery_target"]:
		var v = get(k)
		d[k] = v.duplicate(true) if v is Dictionary or v is Array else v
	return d


static func from_dict(d: Dictionary, b: Battle) -> AICommander:
	var a := AICommander.new()
	a.battle = b
	for k in d:
		var v = d[k]
		a.set(k, v.duplicate(true) if v is Dictionary or v is Array else v)
	return a


func _note(id: int, what: String) -> void:
	if not decisions.is_empty() and decisions[-1].id == id and decisions[-1].what == what:
		return
	decisions.append({"t": battle.time, "id": id, "what": what})
	if decisions.size() > 200:
		decisions.pop_front()


# --- Knowledge --------------------------------------------------------------

func _mine() -> Array:
	return battle.units.filter(func(r): return r.side == side and r.fighting() and (not called or r.id in members))


func _foes() -> Array:
	return battle.units.filter(func(r): return r.side != side and r.fighting() and r.seen)


func _centre(list: Array) -> Vector2:
	var c := Vector2.ZERO
	for r in list:
		c += r.pos
	return c / maxf(1.0, list.size())


func _power(r: Regiment) -> float:
	var worth := 1.0
	if r.is_cavalry():
		worth = 1.9
	elif r.is_artillery():
		worth = 3.4
	return r.men * worth * r.quality() * (0.3 + r.morale / 115.0)


func _update_contacts() -> void:
	for r in battle.units:
		if r.side == side:
			continue
		if not r.fighting():
			contacts.erase(r.id)
		elif r.seen:
			contacts[r.id] = {"pos": r.pos, "time": battle.time}
	for id in contacts.keys():
		if battle.time - contacts[id].time > MEMORY:
			contacts.erase(id)


# --- Plan -------------------------------------------------------------------

func think() -> void:
	_update_contacts()
	if battle.time >= next_plan:
		next_plan = battle.time + PLAN_EVERY
		plan()
		if not called and battle.can_cry(side):
			_cry()
	var foes := _foes()
	for r: Regiment in _mine():
		if r.recoil > 0.0 or not r.melee_with.is_empty():
			continue
		if r.is_cavalry():
			_cavalry(r, foes)
		elif r.is_artillery():
			_guns(r, foes)
		else:
			_infantry(r, foes)


## The nation's word of command. A word for the attack comes when the foot is close. A word for the defense comes under fire.
func _cry() -> void:
	if cry_fits():
		battle.order_cry(side)
		_note(-1, "cry " + Temper.CRIES[Temper.voice(battle, side)].name)


func cry_fits() -> bool:
	var w: Dictionary = Temper.CRIES[Temper.voice(battle, side)]
	var strikes: bool = w.boons.get("steel", 1.0) > 1.05
	var ready := 0
	for r in _mine():
		if not r.arm in w.arms or r.state != Regiment.State.STEADY:
			continue
		var near := INF
		for t in _foes():
			near = minf(near, r.pos.distance_to(t.pos))
		if near < (170.0 if strikes else 130.0) and (posture == Posture.ATTACK or not strikes) and (strikes or battle.time - r.last_hit < 15.0):
			ready += 1
	return ready >= (1 if w.arms.size() == 1 else 3)


func plan() -> void:
	var mine := _mine()
	if mine.is_empty():
		return
	var foot := mine.filter(func(r): return r.arm == Formations.Arm.LINE_INFANTRY)
	var ours := 0.0
	for r in mine:
		ours += _power(r)
	var theirs := 0.0
	var enemy_centre := Vector2.ZERO
	for id in contacts:
		var p := _power(battle.unit(id))
		theirs += p
		enemy_centre += contacts[id].pos * p
	if theirs > 0.0:
		enemy_centre /= theirs
	else:
		enemy_centre = Vector2(battle.terrain.size.x * 0.5, battle.terrain.size.y * (0.85 if side == 1 else 0.15))

	# If they hold more key ground, go where they hold it.
	var lost := []
	for i in battle.held.size():
		if battle.held[i] == 1 - side:
			lost.append(battle.terrain.keys[i].pos)
	if lost.size() > battle.held.count(side):
		var here := _centre(mine)
		lost.sort_custom(func(a, b): return a.distance_squared_to(here) < b.distance_squared_to(here))
		enemy_centre = enemy_centre.lerp(lost[0], 0.4)

	var ratio := ours / maxf(1.0, theirs)
	var was := posture
	# An army that waits too long loses patience, so two cautious commanders cannot stand off for ever.
	var quiet := battle.time
	for r in mine:
		if r.is_infantry():
			quiet = minf(quiet, battle.time - maxf(r.last_fired, r.last_hit))
	var nerve := 0.12 * maxf(0.0, quiet / 60.0 - 1.0)
	if called:
		posture = Posture.DEFEND if Playbook.read(play).posture == "defend" else Posture.ATTACK
	elif ratio < 0.45 - nerve:
		posture = Posture.WITHDRAW
	elif ratio < (0.72 if was == Posture.ATTACK else 0.9) - nerve:
		posture = Posture.DEFEND
	else:
		posture = Posture.ATTACK
	if not called and battle.held.size() > 0 and lost.size() == battle.held.size():
		posture = Posture.ATTACK      # the battle is lost if we wait
	# An army that was placed on strong ground lets the enemy come. It leaves only a beaten enemy no rest.
	var stand := standing()
	if stand:
		# Enemies out of sight still count. It knows how many regiments it has seen leave the field.
		var hidden := battle.units.filter(func(r): return r.side != side and r.fighting() and not contacts.has(r.id)).size()
		ratio = ours / maxf(1.0, theirs + hidden * ours / mine.size())
	if stand and posture == Posture.ATTACK and ratio < (1.5 if was == Posture.DEFEND else 1.25) and not (battle.held.size() > 0 and lost.size() == battle.held.size()):
		posture = Posture.DEFEND
	if posture != was:
		_note(-1, "posture " + Posture.keys()[posture])

	anchor = _centre(foot if not foot.is_empty() else mine)
	fwd = (enemy_centre - anchor).normalized()
	if fwd == Vector2.ZERO:
		fwd = Vector2(0, 1.0 if side == 1 else -1.0)
	var lat := fwd.orthogonal()
	if not called:
		_pick_play(Playbook.suggest(self, posture))
	var p := Playbook.read(play)
	if p.echelon:
		posture = Posture.DEFEND
	elif p.heights and ground == Vector2.ZERO:
		ground = high_ground()

	if stand and posture == Posture.DEFEND and not p.echelon:
		ground = Ground.stand(battle.scenario)
	elif stand and ground == Ground.stand(battle.scenario):
		ground = Vector2.ZERO

	# Probe three sectors. Strike where the enemy is weakest and the ground is kindest.
	var best := INF
	var pick := focus
	for s in {"left": [240.0], "right": [-240.0], "centre": [0.0], "wing": [-240.0, 240.0]}.get(p.focus, [-240.0, 0.0, 240.0]):
		var at: Vector2 = battle.terrain.clamp_inside(enemy_centre + lat * s)
		var cost := 0.0
		for id in contacts:
			cost += _power(battle.unit(id)) * exp(-pow(contacts[id].pos.distance_to(at) / 190.0, 2.0))
		cost += 45.0 * maxf(0.0, battle.terrain.height(at) - battle.terrain.height(anchor))
		if battle.terrain.in_village(at) or battle.terrain.in_woods(at):
			cost += 350.0
		elif battle.terrain.in_vines(at):
			cost += 150.0
		if is_equal_approx(s, focus):
			cost -= 300.0
		if cost < best:
			best = cost
			pick = s
	var pounded := battle.unit(battery_target)
	if p.guns == "mass" and pounded != null and pounded.on_field():
		# The foot goes in where the guns have pounded.
		pick = clampf((pounded.pos - anchor).dot(lat), -240.0, 240.0)
	if absf(pick - focus) > 1.0:
		focus = pick
		_note(-1, "focus %d" % int(focus))
	_assign(mine, foot, lat, p)
	if not p.echelon:
		_claim(mine)


## True for the commander whose army holds the ground on a campaign battlefield. The player's own orders come first.
func standing() -> bool:
	if called or not Ground.is_id(battle.scenario):
		return false
	var g := Ground.read(battle.scenario)
	return g.holder == side and g.kind != "open"


func _pick_play(id: String) -> void:
	if id == play:
		return
	play = id
	play_since = battle.time
	ground = Vector2.ZERO
	slots.erase(-1)
	battery_target = -1
	_note(-1, "play " + Playbook.read(id).get("name", id))


## The best hill or cover close to our line.
func high_ground() -> Vector2:
	var best := anchor
	var top := -INF
	var lat := fwd.orthogonal()
	for i in range(-3, 4):
		for j in range(-3, 3):
			var p := battle.terrain.clamp_inside(anchor + lat * i * 80.0 + fwd * j * 70.0, 80.0)
			var score := battle.terrain.height(p) * 5.0 - p.distance_to(anchor) * 0.12
			if battle.terrain.in_woods(p) or battle.terrain.in_village(p):
				score -= 40.0
			if battle.terrain.river_at(p).gap < 40.0:
				score -= 40.0
			for k in battle.terrain.keys:
				if p.distance_to(k.pos) < 90.0:
					score += 25.0
			if score > top:
				top = score
				best = p
	return best


## True while the guns still prepare the attack.
func preparing() -> bool:
	if battle.time - play_since >= Playbook.read(play).prep:
		return false
	# The guns have done their work when the regiment they pound begins to shake.
	var t := battle.unit(battery_target)
	return t == null or t.morale > 60.0


## The role of a battalion that stands x metres to the left of the middle of the line.
func _role_at(x: float, p: Dictionary) -> int:
	if p.guns == "mass":
		return Role.MAIN if absf(x - clampf(focus, -125.0, 125.0)) <= 130.0 else Role.PIN
	if p.focus == "centre":
		return Role.MAIN if absf(x) <= 70.0 else Role.PIN
	return Role.MAIN if focus == 0.0 or signf(x) == signf(focus) or absf(x) < 1.0 else Role.PIN


func _assign(mine: Array, foot: Array, lat: Vector2, p: Dictionary) -> void:
	roles.clear()
	var line: Array = foot.duplicate()
	line.sort_custom(func(a, b): return a.pos.dot(lat) < b.pos.dot(lat))
	# With four or more battalions, hold back the one farthest from the main effort.
	if line.size() >= 4 and p.reserve:
		var spare: Regiment = line[0]
		for r in line:
			if absf((r.pos - anchor).dot(lat) - focus) > absf((spare.pos - anchor).dot(lat) - focus):
				spare = r
		line.erase(spare)
		roles[spare.id] = Role.RESERVE
	var n := line.size()
	# The line steps forward together. It waits for the slowest battalion.
	# One that is stuck far behind does not hold up the rest.
	var rear := INF
	var depths := []
	for i in n:
		var depth: float = (line[i].pos - anchor).dot(fwd)
		if _role_at((i - (n - 1) * 0.5) * 125.0, p) == Role.PIN:
			depth += p.pin_back
		depths.append(depth)
	if n > 0:
		depths.sort()
		rear = maxf(depths[0], depths[n / 2] - 100.0)
	var front := (0.0 if rear == INF else rear) + 90.0
	if posture == Posture.DEFEND:
		front = 0.0
	elif posture == Posture.WITHDRAW:
		front = -220.0
	if preparing():
		front = 0.0
	turn += 1
	var shift: float = focus * p.shift if posture == Posture.ATTACK else 0.0
	for i in n:
		var r: Regiment = line[i]
		var x := (i - (n - 1) * 0.5) * 125.0
		slots[r.id] = battle.terrain.clamp_inside(anchor + lat * (x + shift) + fwd * front)
		if ground != Vector2.ZERO:
			slots[r.id] = battle.terrain.clamp_inside(ground + lat * x)
		roles[r.id] = _role_at(x, p)
		if roles[r.id] == Role.PIN and posture == Posture.ATTACK:
			slots[r.id] = battle.terrain.clamp_inside(slots[r.id] - fwd * p.pin_back)
		if p.echelon:
			slots[r.id] = battle.terrain.clamp_inside(r.pos - fwd * (170.0 if (i + turn / 3) % 2 == 0 else 0.0))
	var horse := []
	for r in mine:
		if r.is_cavalry():
			horse.append(r)
		elif r.is_artillery():
			roles[r.id] = Role.GUNS
		elif r.arm == Formations.Arm.LIGHT_INFANTRY:
			roles[r.id] = Role.SCREEN
			var s := signf((r.pos - anchor).dot(lat))
			slots[r.id] = battle.terrain.clamp_inside(anchor + lat * s * (n * 62.0 + 60.0) + fwd * (front + 50.0))
	horse.sort_custom(func(a, b): return a.pos.dot(lat) < b.pos.dot(lat))
	for i in horse.size():
		var left := i == 0 if horse.size() > 1 else focus < 0.0
		var r: Regiment = horse[i]
		roles[r.id] = Role.FLANK_LEFT if left else Role.FLANK_RIGHT
		slots[r.id] = battle.terrain.clamp_inside(anchor + lat * (-1.0 if left else 1.0) * (n * 62.0 + 90.0) + fwd * (front - 130.0))
		if p.horse == "mass":
			slots[r.id] = battle.terrain.clamp_inside(anchor + lat * (focus * (0.5 + p.shift) + (-58.0 if left else 58.0)) + fwd * (front - 150.0))
		if p.echelon:
			slots[r.id] = battle.terrain.clamp_inside(anchor + lat * (-1.0 if left else 1.0) * (n * 62.0 + 90.0) - fwd * 200.0)
	if p.guns == "mass" and not slots.has(-1):
		_mass_guns(mine, lat)
	for r in mine:
		if roles.get(r.id) == Role.RESERVE:
			slots[r.id] = battle.terrain.clamp_inside(anchor + lat * focus * 0.35 + fwd * (front - 190.0))


## Gives the batteries places side by side, on ground that sees the main effort.
func _mass_guns(mine: Array, lat: Vector2) -> void:
	var guns := mine.filter(func(r): return r.is_artillery())
	if guns.is_empty():
		return
	slots[-1] = Vector2.ZERO     # done once for each play
	var now := _centre(guns)
	var best := anchor
	var top := -INF
	for i in range(-2, 3):
		for j in range(-1, 3):
			var c: Vector2 = battle.terrain.clamp_inside(anchor + lat * (focus * 0.5 + i * 60.0) + fwd * j * 60.0, 70.0)
			var score := battle.terrain.height(c) * 1.5 - absf(i) * 3.0 - c.distance_to(now) * 0.08
			for k in guns.size():
				var at: Vector2 = c + lat * (k - (guns.size() - 1) * 0.5) * 100.0
				if battle.terrain.in_woods(at) or battle.terrain.in_village(at) or battle.terrain.river_at(at).gap < 25.0:
					score -= 60.0
				for id in contacts:
					var d: float = at.distance_to(contacts[id].pos)
					if d < 300.0:
						score -= 20.0
					elif d < 800.0 and battle.terrain.clear_view(at, contacts[id].pos):
						score += 6.0
			if score > top:
				top = score
				best = c
	# Guns that already see the enemy stay where they are. Their shot can meet without moving.
	if guns.all(func(g): return contacts.keys().any(func(id): return g.pos.distance_to(contacts[id].pos) < 760.0 and battle.terrain.clear_view(g.pos, contacts[id].pos))):
		for g in guns:
			slots[g.id] = g.pos
		return
	guns.sort_custom(func(a, b): return a.pos.dot(lat) < b.pos.dot(lat))
	for k in guns.size():
		slots[guns[k].id] = battle.terrain.clamp_inside(best + lat * (k - (guns.size() - 1) * 0.5) * 100.0)


## The light infantry and the reserve look for key ground that is not ours and is lightly held.
func _claim(mine: Array) -> void:
	var taken := {}
	for r: Regiment in mine:
		if r.is_artillery() or r.is_cavalry() or not roles.get(r.id) in [Role.SCREEN, Role.RESERVE]:
			continue
		var best := -1
		var near := 650.0
		for i in battle.held.size():
			if battle.held[i] == side or taken.has(i):
				continue
			var at: Vector2 = battle.terrain.keys[i].pos
			var guard := 0.0
			for id in contacts:
				if contacts[id].pos.distance_to(at) < 160.0:
					guard += _power(battle.unit(id))
			var d := r.pos.distance_to(at)
			if d < near and guard < _power(r) * 1.2:
				near = d
				best = i
		if best >= 0:
			taken[best] = true
			slots[r.id] = battle.terrain.dry(battle.terrain.keys[best].pos)
			_note(r.id, "take " + battle.terrain.keys[best].name)


# --- Shared pieces ----------------------------------------------------------

func _go(r: Regiment, to: Vector2) -> void:
	to = battle.terrain.dry(to)
	if r.pos.distance_to(to) < 18.0:
		if r.order == Regiment.Order.MOVE:
			return
		if absf(angle_difference(r.facing, fwd.angle())) > 0.2:
			battle.order_move(r, r.pos, fwd.angle())
		return
	if r.order == Regiment.Order.MOVE and r.order_pos.distance_to(to) < 25.0:
		return
	battle.order_move(r, to, fwd.angle())


## Enemy horse that could strike this regiment soon.
func _horse_threat(r: Regiment, foes: Array) -> Regiment:
	for o: Regiment in foes:
		if not o.is_cavalry() or o.state != Regiment.State.STEADY or o.recoil > 0.0 or not o.melee_with.is_empty():
			continue
		var gap := r.gap_to(o)
		if gap > 300.0:
			continue
		var closing := o.velocity.dot((r.pos - o.pos).normalized())
		if (closing > 4.0 and gap < 60.0 + closing * 17.0) or gap < 90.0:
			return o
	return null


func _fall_back(r: Regiment) -> void:
	if not recovering.has(r.id):
		recovering[r.id] = true
		_note(r.id, "fall back")
	if r.is_infantry() and r.form == Formations.Form.LINE:
		battle.order_formation(r, Formations.Form.COLUMN)
	_go(r, battle.terrain.clamp_inside(r.pos - fwd * 120.0))


func _friends_on(t: Regiment, but: Regiment) -> int:
	var n := 0
	for f in _mine():
		if f != but and f.order_target == t.id:
			n += 1
	return n


# --- Infantry ---------------------------------------------------------------

func _infantry(r: Regiment, foes: Array) -> void:
	var F := Formations.Form
	var threat := _horse_threat(r, foes)
	if threat != null:
		square_until[r.id] = battle.time + 9.0
		# Foot that knows the closed mass forms it faster, and can still march in it.
		var ring := F.COLUMN if r.able("mass") else F.SQUARE
		if r.form != ring and r.next_form != ring:
			battle.order_halt(r)
			battle.order_formation(r, ring)
			_note(r.id, ("mass" if ring == F.COLUMN else "square") + " against " + threat.name)
		return
	if r.able("mass") and battle.time < square_until.get(r.id, 0.0):
		return
	if r.form == F.SQUARE or r.next_form == F.SQUARE:
		if battle.time < square_until.get(r.id, 0.0):
			return
		battle.order_formation(r, F.LINE)
		return
	if recovering.has(r.id):
		if r.morale > 58.0:
			recovering.erase(r.id)
			_note(r.id, "return to the line")
		else:
			var near := _closest(r, foes)
			if near != null and r.gap_to(near) < 260.0:
				_fall_back(r)
			return
	if r.state == Regiment.State.WAVERING or posture == Posture.WITHDRAW:
		_fall_back(r)
		return

	var light := r.arm == Formations.Arm.LIGHT_INFANTRY
	var role: int = roles.get(r.id, Role.PIN)
	var target := _infantry_target(r, foes)
	var gap := r.gap_to(target) if target != null else INF
	var engage := 330.0
	var p := Playbook.read(play)
	if posture == Posture.DEFEND or role == Role.RESERVE or preparing():
		engage = 170.0
	elif role == Role.PIN and p.pin_back > 0.0:
		engage = 230.0
	# On strong ground the line stays where it is. It fires at what comes, and charges only what is close.
	var stands := standing() and posture == Posture.DEFEND and not light
	if stands:
		engage = 135.0
		# A battalion with nothing before it wheels on an enemy that presses its neighbor.
		if target != null and gap < 300.0 and _mine().any(func(f): return f != r and f.is_infantry() and f.gap_to(target) < 130.0 and f.pos.distance_to(r.pos) < 260.0) \
				and not foes.any(func(o): return o != target and o.is_infantry() and r.gap_to(o) < 200.0):
			engage = 300.0
	var columns: bool = p.columns and role == Role.MAIN and not light and not preparing()
	if target == null or gap > engage:
		var to: Vector2 = slots.get(r.id, r.pos)
		if light:
			battle.order_formation(r, F.SKIRMISH)
		elif (gap > 380.0 or columns) and r.pos.distance_to(to) > 60.0:
			battle.order_formation(r, F.COLUMN)
		else:
			battle.order_formation(r, F.LINE)
		if r.order == Regiment.Order.ATTACK or r.order == Regiment.Order.CHARGE:
			battle.order_halt(r)
		_go(r, to)
		return

	# Cold steel when the enemy is shaken, exposed, or already in a fight.
	var shaken := target.morale < 46.0
	var exposed := target.side_hit_from(r.pos) > 0
	var ready := r.morale > 52.0 and r.cohesion > 0.5 and r.fatigue < 0.7
	if not light and ready and gap < (60.0 if stands else 120.0) and not battle.terrain.barred(r.pos, target.pos) and ((columns and target.morale < 66.0) or shaken or exposed or not target.melee_with.is_empty()):
		if r.order != Regiment.Order.CHARGE:
			battle.order_charge(r, target)
			_note(r.id, "bayonet charge on " + target.name)
		return
	if r.order == Regiment.Order.CHARGE and r.order_target == target.id and ready:
		return
	battle.order_formation(r, F.SKIRMISH if light else (F.COLUMN if columns and gap > 110.0 and target.morale < 66.0 else F.LINE))
	var stand := 75.0 if role == Role.MAIN else 105.0
	if light:
		stand = 125.0
	if posture == Posture.DEFEND:
		stand = 130.0
	if r.order != Regiment.Order.ATTACK or r.order_target != target.id:
		battle.order_attack(r, target, stand)
		_note(r.id, "attack " + target.name)


func _infantry_target(r: Regiment, foes: Array) -> Regiment:
	var best: Regiment = null
	var top := -INF
	for t: Regiment in foes:
		if t.is_cavalry() and t.melee_with.is_empty():
			continue
		var gap := r.gap_to(t)
		if gap > 480.0:
			continue
		var score := -gap
		score += (100.0 - t.morale) * 0.7
		score += 50.0 if t.side_hit_from(r.pos) > 0 else 0.0
		score -= 80.0 * maxi(0, _friends_on(t, r) - 1)
		score -= 200.0 * absf(angle_difference(r.facing, (t.pos - r.pos).angle())) / PI
		# Fight what lies ahead of our own place in the line.
		score -= 0.6 * absf((t.pos - slots.get(r.id, r.pos)).dot(fwd.orthogonal()))
		if t.id == r.order_target:
			score += 55.0
		if score > top:
			top = score
			best = t
	return best


func _closest(r: Regiment, foes: Array) -> Regiment:
	var best: Regiment = null
	var d := INF
	for t: Regiment in foes:
		var g := r.gap_to(t)
		if g < d:
			d = g
			best = t
	return best


# --- Cavalry ----------------------------------------------------------------

func _cavalry(r: Regiment, foes: Array) -> void:
	if r.order == Regiment.Order.CHARGE:
		var t := battle.unit(r.order_target)
		# Break off if the prey has formed square in time.
		if t.is_infantry() and t.shuts_out_horse() and t.state == Regiment.State.STEADY and r.gap_to(t) > 25.0:
			battle.order_halt(r)
			_note(r.id, "break off from square")
		else:
			return
	if recovering.has(r.id):
		if r.morale > 58.0 and r.fatigue < 0.45:
			recovering.erase(r.id)
			_note(r.id, "return to the line")
		else:
			_go(r, _refuge(r))
			return
	if r.state == Regiment.State.WAVERING or r.fatigue > 0.75 or posture == Posture.WITHDRAW:
		recovering[r.id] = true
		_note(r.id, "regroup")
		_go(r, _refuge(r))
		return
	var best: Regiment = null
	var top := 40.0
	var p := Playbook.read(play)
	if p.horse == "hold" or battle.time - play_since < p.horse_wait:
		top = 52.0            # only a very good chance is worth breaking the plan
	for t in battle.units:
		if t.side == side or not t.on_field() or not t.seen:
			continue
		var score := charge_score(r, t, foes)
		if p.horse == "mass" and _friends_on(t, r) > 0:
			score += 60.0     # they ride at the same mark
		if score > top:
			top = score
			best = t
	if best != null:
		battle.order_formation(r, Formations.Form.LINE)
		if battle.order_charge(r, best):
			_note(r.id, "charge " + best.name)
		return
	_go(r, slots.get(r.id, r.pos))


## How good a charge looks. Above 40 is worth ordering.
func charge_score(r: Regiment, t: Regiment, foes: Array) -> float:
	var gap := r.gap_to(t)
	if gap > 420.0 or battle.terrain.barred(r.pos, t.pos):
		return -INF
	var score := 45.0 - gap * 0.12
	if t.state == Regiment.State.ROUTING:
		return score - 5.0 if gap < 200.0 else -INF
	var hit := t.side_hit_from(r.pos)
	if t.is_infantry():
		if t.shuts_out_horse() or t.next_form == Formations.Form.SQUARE:
			return -INF
		score += [-28.0, 22.0, 34.0][hit]
		score += 26.0 if t.form == Formations.Form.SKIRMISH else 0.0
		score += 18.0 if t.changing() else 0.0
		score += 15.0 if time_since_fired(t) < 6.0 else 0.0
	elif t.is_artillery():
		score += 28.0 if hit > 0 else (-12.0 if t.form == Formations.Form.DEPLOYED else 24.0)
	else:
		score += 26.0 * (r.men * r.morale / maxf(1.0, t.men * t.morale) - 0.85)
		score += 20.0 if t.order == Regiment.Order.CHARGE else 0.0
		score += 20.0 if hit > 0 else 0.0
	score += 24.0 if t.state == Regiment.State.WAVERING else 0.0
	score += 22.0 if not t.melee_with.is_empty() else 0.0
	score -= 45.0 * _friends_on(t, r)
	if battle.terrain.in_woods(t.pos) or battle.terrain.in_village(t.pos):
		score -= 45.0
	elif battle.terrain.in_vines(t.pos):
		score -= 20.0
	# Do not ride into the guns' or a second battalion's fire.
	for o: Regiment in foes:
		if o != t and not o.is_cavalry() and o.pos.distance_to(t.pos) < 170.0 and battle.in_arc(o, r.pos):
			score -= 9.0
	return score


func time_since_fired(t: Regiment) -> float:
	return battle.time - t.last_fired


func _refuge(r: Regiment) -> Vector2:
	return battle.terrain.clamp_inside(anchor + fwd.orthogonal() * signf((r.pos - anchor).dot(fwd.orthogonal())) * 150.0 - fwd * 260.0)


# --- Artillery --------------------------------------------------------------

## The grand battery picks one enemy near the main effort, and stays on it until it breaks.
func _pick_battery_target(foes: Array) -> void:
	var now := battle.unit(battery_target)
	var guns := _mine().filter(func(r): return r.is_artillery())
	var seen := func(t): return guns.any(func(g): return g.pos.distance_to(t.pos) < 800.0 and battle.terrain.clear_view(g.pos, t.pos))
	if now != null and now.fighting() and now in foes and now.melee_with.is_empty() and seen.call(now):
		return
	battery_target = -1
	var top := -INF
	for t: Regiment in foes:
		if not t.is_infantry() or not t.melee_with.is_empty() or not seen.call(t):
			continue
		var score: float = -absf((t.pos - anchor).dot(fwd.orthogonal()) - focus) - t.morale * 2.0
		for g in guns:
			score -= g.pos.distance_to(t.pos) * 0.4
		if score > top:
			top = score
			battery_target = t.id


func _guns(r: Regiment, foes: Array) -> void:
	if Playbook.read(play).guns == "mass" and slots.has(r.id) and battle.time - play_since < 60.0 and r.pos.distance_to(slots[r.id]) > 30.0:
		if r.order != Regiment.Order.MOVE and not r.changing():
			_note(r.id, "join the grand battery")
			battle.order_move(r, slots[r.id], fwd.angle())
		return
	var near := _closest(r, foes)
	if near != null and r.form == Formations.Form.DEPLOYED and near.is_infantry():
		var gap := r.gap_to(near)
		var guarded := false
		for f in _mine():
			if f.is_infantry() and f.pos.distance_to(r.pos) < 170.0:
				guarded = true
		if gap > 110.0 and gap < 170.0 and not guarded:
			_note(r.id, "pull the guns back")
			battle.order_move(r, battle.terrain.clamp_inside(r.pos - fwd * 220.0), fwd.angle())
			return
	if r.order == Regiment.Order.MOVE:
		return
	var massed: bool = Playbook.read(play).guns == "mass"
	if massed:
		_pick_battery_target(foes)
	var best: Regiment = null
	var top := 0.0
	for t: Regiment in foes:
		var d := r.pos.distance_to(t.pos)
		if d > 840.0 or not battle.terrain.clear_view(r.pos, t.pos):
			continue
		var score := battle.expected_loss(r, t, d) / float(t.max_men)
		score *= 1.5 if t.id == r.order_target else 1.0
		score *= 5.0 if massed and t.id == battery_target else 1.0
		score *= 0.25 if not t.melee_with.is_empty() else 1.0
		if score > top:
			top = score
			best = t
	if best != null and battle.time - maxf(r.last_fired, 0.0) < 40.0:
		idle_guns[r.id] = 0.0
		if r.order != Regiment.Order.ATTACK or r.order_target != best.id:
			battle.order_attack(r, best)
			_note(r.id, "bombard " + best.name)
		return
	idle_guns[r.id] = idle_guns.get(r.id, 0.0) + 1.0
	if idle_guns[r.id] > 12.0 and not r.changing():
		idle_guns[r.id] = 0.0
		r.last_fired = maxf(r.last_fired, battle.time - 5.0)
		var site := gun_site(r)
		if standing() and posture == Posture.DEFEND and battle.terrain.height(site) < battle.terrain.height(r.pos) - 2.0:
			site = r.pos              # do not leave the heights for a better view
		if site.distance_to(r.pos) > 60.0:
			_note(r.id, "move the guns")
			battle.order_move(r, site, fwd.angle())
	elif r.form != Formations.Form.DEPLOYED and not r.changing():
		battle.order_formation(r, Formations.Form.DEPLOYED)


## The best nearby ground for a battery: high, open, with enemies in view and range.
func gun_site(r: Regiment) -> Vector2:
	var best := r.pos
	var top := -INF
	var lat := fwd.orthogonal()
	for i in range(-3, 4):
		for j in range(-1, 4):
			var p: Vector2 = battle.terrain.clamp_inside(r.pos + lat * i * 90.0 + fwd * j * 80.0)
			if battle.terrain.in_woods(p) or battle.terrain.in_village(p) or battle.terrain.river_at(p).gap < 25.0:
				continue
			var score := battle.terrain.height(p) * 1.2 - p.distance_to(r.pos) * 0.02
			for id in contacts:
				var d: float = p.distance_to(contacts[id].pos)
				if d < 280.0:
					score -= 14.0
				elif d < 750.0 and battle.terrain.clear_view(p, contacts[id].pos):
					score += 5.0
			for f in _mine():
				if f != r and f.pos.distance_to(p) < 70.0:
					score -= 10.0
			if score > top:
				top = score
				best = p
	return best


## One short line on what the play is doing now.
func status() -> String:
	var p := Playbook.read(play)
	if preparing():
		return "The guns prepare the attack."
	if battle.time - play_since < p.horse_wait:
		return "The foot goes in first."
	if p.echelon:
		return "Half march. Half cover."
	return "Holding the ground." if posture == Posture.DEFEND else "Attacking."
