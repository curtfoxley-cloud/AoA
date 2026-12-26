class_name TroopsView
extends Node3D
## Draws the regiments, their dead, and the smoke, as sprites in a 3D field.
## Each figure keeps its own position and walks to its place in the ranks.
## The view reads the simulation. It never changes it.

const PUFFS := 800
const DEAD_MAX := 320         # fallen figures kept per uniform

var battle: Battle
var field: FieldView
var show_all := false
var _bodies: Array = []       # one Body per regiment
var _smoke: MultiMesh
var _smoke_mat: ShaderMaterial
var _next_puff := 0
var _dead := {}               # uniform -> {mm, next}
var _clock := 0.0


## A set of sprites and the shadows under them. Both use the same instance data.
class Crowd:
	var figures: MultiMeshInstance3D
	var shadows: MultiMeshInstance3D
	var buf: PackedFloat32Array

	func _init(parent: Node3D, count: int, mats: Array) -> void:
		shadows = Sprites.multi(parent, count, mats[1])
		figures = Sprites.multi(parent, count, mats[0])
		buf = Sprites.blank(count)

	func show(on: bool) -> void:
		figures.visible = on
		shadows.visible = on

	func send(n: int) -> void:
		for m: MultiMesh in [figures.multimesh, shadows.multimesh]:
			m.buffer = buf
			m.visible_instance_count = n


class Body:
	var r: Regiment
	var men: Crowd
	var guns: Crowd
	var teams: Crowd
	var flag: MultiMeshInstance3D
	var at := PackedVector2Array()
	var face := PackedFloat32Array()
	var slots := PackedVector2Array()
	var gun_at := PackedVector2Array()
	var team_at := PackedVector2Array()
	var form := -1
	var count := -1
	var coat := PackedFloat32Array()   # horse colors, all zero for men on foot
	var from := Vector2.ZERO
	var from_face := 0.0
	var step := 0.0           # metres marched, to keep feet in time with the ground
	var fresh := true
	var held := 0.0           # battle time since the last update
	var wait := 0             # frames since then
	var men_were := -1
	var still := false        # every man stands in his place


const CALM_WAIT := 6          # frames between updates of a regiment that stands and does not fight
const AWAY_WAIT := 10         # the same for a regiment outside the picture
const FAR_WAIT := 2           # and for all of them, if the camera is high
const FAR := 330.0


func build(b: Battle, f: FieldView) -> void:
	battle = b
	field = f
	for c in get_children():
		c.queue_free()
	_bodies.clear()
	_dead.clear()
	_next_puff = 0
	for r in b.units:
		var body := Body.new()
		body.r = r
		body.from = r.pos
		body.from_face = r.facing
		var n := Formations.figures(r.max_men, r.arm)
		if r.is_cavalry():
			body.men = Crowd.new(self, n, Sprites.rider(r.uniform))
		else:
			body.men = Crowd.new(self, n, Sprites.soldier(r.uniform))
		if r.is_artillery():
			var g := ceili(r.max_men / float(Formations.MEN_PER_GUN))
			body.guns = Crowd.new(self, g, Sprites.cannon(Nations.of(r.uniform)))
			body.teams = Crowd.new(self, g, Sprites.rider(Nations.team(r.uniform)))
		else:
			body.flag = Sprites.multi(self, 1, Sprites.flag(Nations.of(r.uniform))[0])
		_bodies.append(body)
		if not _dead.has(r.uniform):
			var d := Sprites.multi(self, DEAD_MAX, (Sprites.rider(r.uniform) if r.is_cavalry() else Sprites.soldier(r.uniform))[0])
			d.multimesh.visible_instance_count = 0
			_dead[r.uniform] = {"mm": d.multimesh, "next": 0}
	_smoke_mat = ShaderMaterial.new()
	_smoke_mat.shader = load("res://view/smoke.gdshader")
	_smoke_mat.render_priority = 1
	var s := Sprites.multi(self, PUFFS, _smoke_mat)
	_smoke = s.multimesh
	(_smoke.mesh as QuadMesh).size = Vector2(2, 2)
	for i in PUFFS:
		_smoke.set_instance_custom_data(i, Color(-1000, 0, 1, 0))


## Call just before each simulation tick, so motion can be smoothed between ticks.
func remember() -> void:
	for b: Body in _bodies:
		b.from = b.r.pos
		b.from_face = b.r.facing


## Put every figure straight into its place. Used after a jump in time.
func settle() -> void:
	for b: Body in _bodies:
		b.fresh = true


func seen(r: Regiment) -> bool:
	return r.on_field() and (r.side == battle.player or r.seen or show_all)


## alpha: how far we are between the last tick and the next. dt: battle time passed.
func update(dt: float, alpha: float) -> void:
	_clock += dt
	_smoke_mat.set_shader_parameter("now", _clock)
	var cam := get_viewport().get_camera_3d()
	var planes: Array[Plane] = cam.get_frustum() if cam else []
	var far := cam != null and cam.global_position.y > FAR
	for b: Body in _bodies:
		b.held += dt
		b.wait += 1
		var on := seen(b.r)
		if b.men.figures.visible == on and not b.fresh:
			# Nothing new to show: hidden, or the clock stands still.
			if not on or b.held <= 0.0:
				b.held = b.held if on else 0.0
				continue
			if b.wait < (AWAY_WAIT if _away(b.r, planes) else (CALM_WAIT if _calm(b) else (FAR_WAIT if far else 1))):
				continue
		_update_body(b, b.held, alpha)
		b.held = 0.0
		b.wait = 0


## A regiment with nothing to show but a man who shifts his musket.
func _calm(b: Body) -> bool:
	var r := b.r
	return b.still and r.speed < 0.05 and r.melee_with.is_empty() and not r.changing() and r.state != Regiment.State.ROUTING and battle.time - r.last_fired > 1.0 and r.men == b.men_were


func _away(r: Regiment, planes: Array[Plane]) -> bool:
	var p := field.at(r.pos)
	for q in planes:
		if q.distance_to(p) > 110.0:
			return true
	return false


func _update_body(b: Body, dt: float, alpha: float) -> void:
	var r := b.r
	var show := seen(r)
	b.men.show(show)
	if b.guns:
		b.guns.show(show)
		b.teams.show(show)
	if b.flag:
		b.flag.visible = show and r.state != Regiment.State.ROUTING
	if not show:
		b.fresh = true
		return
	var pos := b.from.lerp(r.pos, alpha)
	var facing := lerp_angle(b.from_face, r.facing, alpha)
	var form := r.next_form if r.changing() else r.form
	var n := Formations.figures(r.men, r.arm)
	if b.at.size() > n:
		_drop(b, b.at.size() - n)
	if form != b.form or n != b.count:
		b.slots = Formations.slots(r.arm, form, r.men)
		if form != b.form and b.form >= 0 and not b.fresh:
			_reseat(b, pos, facing)
		b.form = form
		b.count = n
	var dir := Vector2.from_angle(facing)
	var right := Vector2.from_angle(facing + PI * 0.5)
	var horse := r.is_cavalry()
	if b.fresh:
		b.fresh = false
		b.at.resize(n)
		b.face.resize(n)
		for i in n:
			b.men.buf[i * Sprites.STRIDE + 7] = 0.0
			b.at[i] = pos + right * b.slots[i].x + dir * b.slots[i].y
			b.face[i] = facing
		b.coat.resize(n)
		for i in n:
			b.coat[i] = Coats.pick(r.uniform, r.id, i) if horse else 0.0
		b.gun_at.clear()
		b.team_at.clear()
	var routing := r.state == Regiment.State.ROUTING
	var fighting := not r.melee_with.is_empty()
	var reach := (r.speed * 1.5 + (9.0 if horse else 5.5)) * dt
	var square := r.form == Formations.Form.SQUARE and not r.changing()
	b.step += r.speed * dt
	b.still = true
	b.men_were = r.men
	var ground := field.terrain
	var buf := b.men.buf
	var moving := r.speed > 0.5
	for i in n:
		var s := b.slots[i]
		if routing:
			# A broken regiment is a loose crowd.
			s = s * 1.9 + Vector2(sin(i * 7.13) * 9.0, sin(i * 3.77) * 14.0)
		elif fighting:
			s.y += sin(_clock * 2.0 + i * 1.7) * 1.6
		var goal := pos + right * s.x + dir * s.y
		var to := goal - b.at[i]
		var dist := to.length()
		var moved := minf(dist, reach)
		var f := facing
		if dist > 0.01:
			b.at[i] += to / dist * moved
			if dist - moved > 0.05:
				b.still = false
		if dist > 2.5 and moved > 0.0:
			f = to.angle()
		elif square:
			f = facing + (0.0 if absf(s.y) >= absf(s.x) else PI * 0.5 * signf(s.x)) + (PI if absf(s.y) >= absf(s.x) and s.y < 0.0 else 0.0)
		b.face[i] = rotate_toward(b.face[i], f, 7.0 * dt)
		var p := b.at[i]
		var going := moved > 0.6 * dt and dt > 0.0 or moving
		# The same as Sprites.put, written out here because it runs for every man.
		var k := i * Sprites.STRIDE
		buf[k] = 1.0
		buf[k + 5] = 1.0
		buf[k + 10] = 1.0
		buf[k + 3] = p.x
		if moved > 0.0 or buf[k + 7] == 0.0:
			buf[k + 7] = ground.height(p)
		buf[k + 11] = p.y
		buf[k + 16] = b.face[i]
		buf[k + 17] = _horse_frame(b, i, going, routing, fighting) if horse else _foot_frame(b, i, going, routing, fighting, square)
		buf[k + 18] = 0.94 + 0.1 * absf(sin(i * 5.3))
		buf[k + 19] = b.coat[i]
	b.men.send(n)
	if b.guns:
		_update_guns(b, pos, dir, right, form, dt)
	if b.flag and n > 0:
		# The colours stand at the centre of the front rank.
		var fp := r.footprint()
		var p := pos + dir * (fp.y * 0.5 - 1.5 if r.form != Formations.Form.SQUARE else 0.0)
		b.flag.multimesh.set_instance_transform(0, Transform3D(Basis(), field.at(p)))
		b.flag.multimesh.set_instance_custom_data(0, Color(0, int(_clock * 6.0 + r.id) % 4, 1, 0))


func _foot_frame(b: Body, i: int, going: bool, routing: bool, fighting: bool, square: bool) -> int:
	var r := b.r
	var fast := routing or r.order == Regiment.Order.CHARGE and r.speed > 5.0
	if fast and going:
		return Sprites.FOOT_CHARGE + posmod(int(_clock * 9.0 + i * 1.7), 4)
	if fighting:
		return Sprites.FOOT_CHARGE + posmod(int(_clock * 3.5 + i * 2.3), 4) if i % 3 else Sprites.FOOT_AIM + posmod(int(_clock * 1.3 + i), 2)
	if going:
		# The whole regiment keeps step. Skirmishers do not.
		var pace := _clock * 7.0 if r.speed < 0.5 else b.step * 1.5
		return Sprites.FOOT_MARCH + posmod(int(pace + (i * 1.3 if r.form == Formations.Form.SKIRMISH else 0.0)), 6)
	if r.is_artillery():
		if r.form == Formations.Form.DEPLOYED and not r.changing() and r.reload > 0.0 and i % 4 < 2:
			return Sprites.FOOT_AIM + posmod(int(_clock * 2.0 + i), 2)
		return Sprites.FOOT_STAND
	if r.changing():
		return Sprites.FOOT_STAND
	var since := battle.time - r.last_fired
	if since < 0.45 + 0.35 * absf(sin(i * 9.7)):
		return Sprites.FOOT_FIRE
	if r.reload > 2.5 and since < 20.0:
		return Sprites.FOOT_LOAD + posmod(int(_clock * 1.6 + i * 0.77), 2)
	if since < 22.0 or square:
		return Sprites.FOOT_AIM
	return Sprites.FOOT_STAND


func _horse_frame(b: Body, i: int, going: bool, routing: bool, fighting: bool) -> int:
	if fighting:
		return Sprites.HORSE_FIGHT + posmod(int(_clock * 2.6 + i * 1.9), 2)
	if going and (routing or b.r.speed > 9.5):
		return Sprites.HORSE_GALLOP + posmod(int(_clock * 11.0 + i * 1.7), 6)
	if going:
		return Sprites.FOOT_MARCH + posmod(int(_clock * 8.0 + i * 1.7), 6)
	return Sprites.FOOT_STAND


func _update_guns(b: Body, pos: Vector2, dir: Vector2, right: Vector2, form: int, dt: float) -> void:
	var r := b.r
	var guns := mini(b.guns.figures.multimesh.instance_count, ceili(r.men / float(Formations.MEN_PER_GUN)))
	var fresh := b.gun_at.size() < guns
	if fresh:
		b.gun_at.resize(guns)
		b.team_at.resize(guns)
	var limbered := form == Formations.Form.LIMBERED
	var since := battle.time - r.last_fired
	var reach := (r.speed * 1.5 + 4.0) * dt
	for g in guns:
		var s := Formations.gun_slot(form, g, guns)
		var goal := pos + right * s.x + dir * s.y
		# Horses pull from the front. When the guns are in action the teams wait behind.
		var post := goal + dir * (8.5 if limbered else -24.0)
		b.gun_at[g] = goal if fresh else b.gun_at[g].move_toward(goal, reach)
		var was := b.team_at[g]
		b.team_at[g] = post if fresh else was.move_toward(post, reach * 1.6)
		var kick := not limbered and since < 0.5 + 0.2 * sin(g * 3.1)
		var yaw := dir.angle() + (PI if limbered else 0.0)
		Sprites.put(b.guns.buf, g, field.at(b.gun_at[g]), yaw, 1 if kick else 0, 1.0)
		var walks := not fresh and was.distance_to(b.team_at[g]) > 0.3 * dt and dt > 0.0
		Sprites.put(b.teams.buf, g, field.at(b.team_at[g]), dir.angle(), Sprites.FOOT_MARCH + posmod(int(_clock * 8.0 + g), 6) if walks else 0, 1.0, Coats.pick(r.uniform.left(2) + "_team", r.id, g))
	b.guns.send(guns)
	b.teams.send(guns)


## When the formation changes, send each man to a nearby place, not across the regiment.
func _reseat(b: Body, pos: Vector2, facing: float) -> void:
	var men := []
	for i in b.at.size():
		men.append([(b.at[i] - pos).rotated(-facing), i])
	var places := []
	for s in b.slots:
		places.append(s)
	men.sort_custom(func(x, y): return x[0].y < y[0].y)
	places.sort_custom(func(x, y): return x.x < y.x)
	var at := PackedVector2Array()
	var face := PackedFloat32Array()
	var coat := PackedFloat32Array()
	var slots := PackedVector2Array()
	for i in mini(men.size(), places.size()):
		at.append(b.at[men[i][1]])
		face.append(b.face[men[i][1]])
		coat.append(b.coat[men[i][1]])
		slots.append(places[i])
	for i in at.size():
		b.men.buf[i * Sprites.STRIDE + 7] = 0.0
	b.at = at
	b.face = face
	b.coat = coat
	b.slots = slots


func _drop(b: Body, n: int) -> void:
	for k in n:
		var i := randi() % b.at.size()
		var last := b.at.size() - 1
		_corpse(b.r.uniform, b.at[i], b.coat[i])
		b.men.buf[i * Sprites.STRIDE + 7] = 0.0      # another man takes this place
		b.at[i] = b.at[last]
		b.face[i] = b.face[last]
		b.coat[i] = b.coat[last]
		b.coat.resize(last)
		b.at.resize(last)
		b.face.resize(last)


func _corpse(uniform: String, p: Vector2, coat: float) -> void:
	var d: Dictionary = _dead[uniform]
	var i: int = d.next % DEAD_MAX
	d.next += 1
	d.mm.visible_instance_count = mini(DEAD_MAX, d.next)
	d.mm.set_instance_transform(i, Transform3D(Basis(), field.at(p)))
	d.mm.set_instance_custom_data(i, Color(randf() * TAU, Sprites.DEAD, 0.8, coat))


func volley(e: Dictionary) -> void:
	var r := battle.unit(e.id)
	var t := battle.unit(e.target)
	if not seen(r):
		return
	var fp := r.footprint()
	var dir := r.dir()
	var right := r.right()
	if r.is_artillery():
		var guns := ceili(r.men / float(Formations.MEN_PER_GUN))
		for g in guns:
			var p := r.pos + right * Formations.gun_slot(r.form, g, guns).x + dir * 9.0
			_puff(p, 3.2, 2.4, 0.22, 1)
			for k in 3:
				_puff(p + dir * (k * 3.0 + 1.0) + right * randf_range(-1, 1), 3.0, 4.0, randf_range(3.5, 6.0), 0)
		if not e.canister:
			for k in 5:
				_puff(t.pos + Vector2(randf_range(-30, 30), randf_range(-12, 12)), 1.0, 2.6, 0.9, 2)
		return
	var n := clampi(int(fp.x / 4.5), 4, 30)
	for k in n:
		var x := ((k + randf()) / n - 0.5) * fp.x
		var out := dir
		var p := r.pos + right * x + dir * (fp.y * 0.5 + 4.5)
		if r.form == Formations.Form.SQUARE:
			out = (t.pos - r.pos).normalized()
			p = r.pos + out * (fp.y * 0.55 + 4.0) + out.orthogonal() * x
		_puff(p, 3.9, 0.8, randf_range(0.12, 0.3), 1)
		_puff(p + out * randf_range(0.5, 2.0), 3.9, randf_range(2.2, 3.8), randf_range(3.0, 6.0), 0)


func _puff(p: Vector2, up: float, size: float, life: float, kind: int) -> void:
	_smoke.set_instance_transform(_next_puff, Transform3D(Basis().scaled(Vector3.ONE * size), field.at(p, up)))
	_smoke.set_instance_custom_data(_next_puff, Color(_clock, randf(), life, kind))
	_next_puff = (_next_puff + 1) % PUFFS
