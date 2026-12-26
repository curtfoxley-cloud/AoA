extends SceneTree
## Small test runner. Exit code 0 means every test passed.
## godot --headless -s tests/run_tests.gd [-- name filter]
## godot --headless -s tests/run_tests.gd -- part 1 4      runs every fourth test, so four runs side by side cover all

const A := Formations.Arm
const F := Formations.Form
const S := Regiment.State
const O := Regiment.Order

var _failed := 0
var _checks := 0
var _name := ""


func _init() -> void:
	var filter := OS.get_cmdline_user_args()
	var ran := 0
	var n := 0
	var parts: bool = filter.size() == 3 and filter[0] == "part"
	for m in get_script().get_script_method_list():
		if not m.name.begins_with("test_"):
			continue
		n += 1
		if n % int(filter[2]) == int(filter[1]) - 1 if parts else (filter.is_empty() or filter[0] in m.name):
			_name = m.name
			var before := _checks
			call(m.name)
			if _checks == before:
				ok(false, "test ran no checks")
			ran += 1
	print("%d tests, %d checks, %d failed" % [ran, _checks, _failed])
	quit(1 if _failed > 0 or ran == 0 else 0)


func ok(cond: bool, what: String) -> void:
	_checks += 1
	if not cond:
		_failed += 1
		print("FAIL %s: %s" % [_name, what])


# --- Helpers ----------------------------------------------------------------

func flat() -> BattleTerrain:
	var t := BattleTerrain.new()
	t.bake()
	for i in t._grid.size():
		t._grid[i] = 0.0
	return t


func reg(side: int, arm: int, pos: Vector2, facing: float, form: int, xp := 0.6) -> Regiment:
	return Scenarios._make_at(side, arm, pos, facing, form, xp)


func field(list: Array[Regiment], t: BattleTerrain = null, s := 1) -> Battle:
	var b := Battle.new()
	b.scenario = Scenarios.DANUBE
	b.setup(t if t else flat(), list, s)
	return b


func run(b: Battle, seconds: float, until := Callable()) -> void:
	for i in int(seconds / Battle.TICK):
		b.step()
		if until.is_valid() and until.call():
			return


# --- Movement and formation -------------------------------------------------

func test_move_order_reaches_the_mark_and_facing() -> void:
	var r := reg(0, A.LINE_INFANTRY, Vector2(400, 800), Scenarios.NORTH, F.COLUMN)
	var b := field([r, reg(1, A.LINE_INFANTRY, Vector2(1500, 50), Scenarios.SOUTH, F.LINE)])
	b.order_move(r, Vector2(700, 600), 0.0)
	var start := r.pos
	b.step()
	ok(r.pos.distance_to(start) < 2.0, "does not teleport")
	run(b, 120)
	ok(r.pos.distance_to(Vector2(700, 600)) < 4.0, "arrives, is at %s" % r.pos)
	ok(absf(angle_difference(r.facing, 0.0)) < 0.05, "faces as ordered")
	ok(r.order == O.HOLD, "holds after arriving")


func test_column_marches_faster_than_line() -> void:
	var d := []
	for f in [F.LINE, F.COLUMN]:
		var r := reg(0, A.LINE_INFANTRY, Vector2(800, 900), Scenarios.NORTH, f)
		var b := field([r, reg(1, A.LINE_INFANTRY, Vector2(100, 50), Scenarios.SOUTH, F.LINE)])
		b.order_move(r, Vector2(800, 300))
		run(b, 30)
		d.append(900.0 - r.pos.y)
	ok(d[1] > d[0] * 1.4, "column %s, line %s" % [d[1], d[0]])


func test_woods_and_hills_slow_troops() -> void:
	var t := flat()
	t.woods = [{"pos": Vector2(800, 700), "rx": 200.0, "ry": 200.0, "rot": 0.0}]
	ok(t.speed_factor(Vector2(800, 700), Vector2.UP, A.LINE_INFANTRY, F.LINE) < 0.6, "woods slow a line")
	ok(t.speed_factor(Vector2(800, 700), Vector2.UP, A.LIGHT_INFANTRY, F.SKIRMISH) > 0.8, "skirmishers pass through woods")
	var h := BattleTerrain.new()
	h.hills = [{"pos": Vector2(800, 500), "r": 150.0, "h": 25.0}]
	h.bake()
	ok(h.speed_factor(Vector2(800, 600), Vector2.UP, A.LINE_INFANTRY, F.LINE) < 0.85, "uphill is slow")


func test_formation_change_takes_time() -> void:
	var r := reg(0, A.LINE_INFANTRY, Vector2(800, 900), Scenarios.NORTH, F.LINE)
	var b := field([r, reg(1, A.LINE_INFANTRY, Vector2(100, 50), Scenarios.SOUTH, F.LINE)])
	ok(b.order_formation(r, F.SQUARE), "order accepted")
	run(b, 2)
	ok(r.form == F.LINE and r.changing(), "still forming at 2 s")
	run(b, 15)
	ok(r.form == F.SQUARE, "in square at 17 s")
	ok(not b.order_formation(r, F.SKIRMISH), "line infantry cannot skirmish")


func test_every_formation_has_one_place_per_figure() -> void:
	for arm in Formations.ARM:
		for form in Formations.ARM[arm].forms:
			for men in [int(Formations.ARM[arm].men), 137, 21, 4]:
				var s := Formations.slots(arm, form, men)
				ok(s.size() == Formations.figures(men, arm), "arm %d form %d men %d" % [arm, form, men])
				var seen := {}
				for p in s:
					seen[p.snapped(Vector2(0.1, 0.1))] = true
				ok(seen.size() == s.size(), "no shared places: arm %d form %d men %d" % [arm, form, men])


# --- Fire -------------------------------------------------------------------

func test_volley_removes_men_and_morale() -> void:
	var a := reg(0, A.LINE_INFANTRY, Vector2(800, 600), Scenarios.NORTH, F.LINE)
	var e := reg(1, A.LINE_INFANTRY, Vector2(800, 500), Scenarios.SOUTH, F.LINE)
	var b := field([a, e])
	var m := e.morale
	run(b, 40)
	ok(e.men < e.max_men and a.men < a.max_men, "both lose men")
	ok(e.morale < m, "morale falls")
	ok(a.kills == e.max_men - e.men, "kills match losses")


func test_no_fire_out_of_range_or_behind() -> void:
	var a := reg(0, A.LINE_INFANTRY, Vector2(800, 600), Scenarios.NORTH, F.LINE)
	var far := reg(1, A.LINE_INFANTRY, Vector2(800, 400), Scenarios.NORTH, F.LINE)
	var b := field([a, far])
	run(b, 30)
	ok(far.men == far.max_men, "no hits at 200 m")
	ok(not b.in_arc(a, a.pos + Vector2(0, 80)), "rear is outside the arc")


func test_reload_limits_rate_of_fire() -> void:
	var a := reg(0, A.LINE_INFANTRY, Vector2(800, 600), Scenarios.NORTH, F.LINE)
	var e := reg(1, A.LINE_INFANTRY, Vector2(800, 500), Scenarios.SOUTH, F.LINE)
	var b := field([a, e])
	run(b, 30)
	var n := b.events.filter(func(x): return x.type == "volley" and x.id == 0).size()
	ok(n >= 2 and n <= 4, "%d volleys in 30 s" % n)


func test_friends_block_fire() -> void:
	var a := reg(0, A.LINE_INFANTRY, Vector2(800, 600), Scenarios.NORTH, F.LINE)
	var f := reg(0, A.LINE_INFANTRY, Vector2(800, 560), Scenarios.NORTH, F.LINE)
	var e := reg(1, A.LINE_INFANTRY, Vector2(800, 490), Scenarios.SOUTH, F.LINE)
	var b := field([a, f, e])
	ok(not b._can_hit(a, e), "rear line is masked")
	ok(b._can_hit(f, e), "front line can fire")


func test_formation_and_cover_change_losses() -> void:
	var gun := reg(0, A.ARTILLERY, Vector2(800, 900), Scenarios.NORTH, F.DEPLOYED)
	var e := reg(1, A.LINE_INFANTRY, Vector2(800, 400), Scenarios.SOUTH, F.LINE)
	var t := flat()
	var b := field([gun, e], t)
	var line := b.expected_loss(gun, e, 500)
	e.form = F.SQUARE
	ok(b.expected_loss(gun, e, 500) > line * 2.0, "shot tears a square")
	e.form = F.SKIRMISH
	ok(b.expected_loss(gun, e, 500) < line * 0.4, "skirmishers are a poor target")
	e.form = F.LINE
	t.villages = [{"pos": e.pos, "r": 60.0}]
	ok(b.expected_loss(gun, e, 500) < line * 0.6, "walls protect")
	t.villages = []
	ok(b.expected_loss(gun, e, 150) > line * 2.0, "canister is deadlier than shot")


func test_hill_blocks_sight() -> void:
	var t := BattleTerrain.new()
	t.hills = [{"pos": Vector2(800, 500), "r": 100.0, "h": 25.0}]
	t.bake()
	var a := reg(0, A.ARTILLERY, Vector2(800, 800), Scenarios.NORTH, F.DEPLOYED)
	var e := reg(1, A.LINE_INFANTRY, Vector2(800, 200), Scenarios.SOUTH, F.LINE)
	var b := field([a, e], t)
	ok(not e.seen, "hidden behind the hill")
	run(b, 20)
	ok(e.men == e.max_men, "guns cannot hit what they cannot see")


# --- Cavalry ----------------------------------------------------------------

func charge_against(form: int, facing: float) -> Array:
	var h := reg(0, A.HEAVY_CAVALRY, Vector2(800, 800), Scenarios.NORTH, F.LINE)
	var e := reg(1, A.LINE_INFANTRY, Vector2(800, 500), facing, form)
	var b := field([h, e])
	b.order_charge(h, e)
	run(b, 60, func(): return h.state == S.ROUTING or e.state == S.ROUTING or h.recoil > 0.0)
	return [h, e, b]


func test_square_repulses_cavalry() -> void:
	var r := charge_against(F.SQUARE, Scenarios.SOUTH)
	ok(r[0].recoil > 0.0, "horse recoils")
	ok(r[1].fighting() and r[1].morale > 60.0, "square stands")
	ok(r[0].men < r[0].max_men, "horse loses men")


func test_cavalry_breaks_line_from_the_rear() -> void:
	var r := charge_against(F.LINE, Scenarios.NORTH)
	ok(r[1].state == S.ROUTING or r[1].state == S.GONE, "line breaks")
	ok(r[0].fighting(), "horse still fights")


# --- Morale -----------------------------------------------------------------

func test_rout_flees_then_rallies() -> void:
	var a := reg(0, A.LINE_INFANTRY, Vector2(800, 500), Scenarios.NORTH, F.LINE)
	var e := reg(1, A.LINE_INFANTRY, Vector2(800, 250), Scenarios.SOUTH, F.LINE)
	var f := reg(0, A.LINE_INFANTRY, Vector2(200, 900), Scenarios.NORTH, F.LINE)
	var b := field([a, e, f])
	a.morale = 5.0
	b.step()
	ok(a.state == S.ROUTING, "breaks")
	ok(not b.order_move(a, Vector2(800, 100)), "ignores orders")
	run(b, 10)
	ok(a.pos.y > 530.0, "runs from the enemy")
	run(b, 120, func(): return a.fighting())
	ok(a.fighting(), "rallies once safe")


func test_flank_fire_hurts_morale_more() -> void:
	var drops := []
	for p in [Vector2(800, 400), Vector2(1000, 500)]:
		var e := reg(1, A.LINE_INFANTRY, p, Scenarios.SOUTH, F.LINE)
		var a := reg(0, A.LINE_INFANTRY, Vector2(800, 500), Scenarios.NORTH, F.LINE)
		var b := field([a, e])
		var m := a.morale
		b.hurt(a, 30, e, 1.0)
		drops.append(m - a.morale)
	ok(drops[1] > drops[0] * 1.4, "%s" % [drops])


func test_battle_ends_with_a_winner() -> void:
	var a := reg(0, A.LINE_INFANTRY, Vector2(800, 600), Scenarios.NORTH, F.LINE)
	var e := reg(1, A.LINE_INFANTRY, Vector2(800, 500), Scenarios.SOUTH, F.LINE)
	var b := field([a, e])
	e.morale = 1.0
	b.step()
	ok(b.winner == 0, "France wins")
	var t := b.ticks
	b.step()
	ok(b.ticks == t, "the clock stops")


# --- AI ---------------------------------------------------------------------

func with_ai(list: Array[Regiment], t: BattleTerrain = null) -> Battle:
	var b := field(list, t)
	b.ai.append(AICommander.new().setup(b, 1))
	return b


func test_ai_forms_square_against_a_charge() -> void:
	var h := reg(0, A.LIGHT_CAVALRY, Vector2(800, 850), Scenarios.NORTH, F.LINE)
	var e := reg(1, A.LINE_INFANTRY, Vector2(800, 400), Scenarios.SOUTH, F.LINE)
	var b := with_ai([h, e])
	b.order_charge(h, e)
	run(b, 60, func(): return e.shuts_out_horse())
	ok(e.form == F.COLUMN and e.shuts_out_horse(), "Austrian foot closes into a mass in time")
	var h2 := reg(1, A.LIGHT_CAVALRY, Vector2(800, 850), Scenarios.NORTH, F.LINE)
	var f := reg(0, A.LINE_INFANTRY, Vector2(800, 400), Scenarios.SOUTH, F.LINE)
	b = field([h2, f])
	b.ai.append(AICommander.new().setup(b, 0))
	b.order_charge(h2, f)
	run(b, 60, func(): return f.form == F.SQUARE)
	ok(f.form == F.SQUARE, "French foot forms square in time")


func test_ai_cavalry_leaves_squares_alone() -> void:
	var sq := reg(0, A.LINE_INFANTRY, Vector2(800, 600), Scenarios.NORTH, F.SQUARE)
	var h := reg(1, A.HEAVY_CAVALRY, Vector2(800, 350), Scenarios.SOUTH, F.LINE)
	var b := with_ai([sq, h])
	run(b, 30)
	ok(h.order != O.CHARGE and h.men == h.max_men - sq.kills and h.recoil <= 0.0, "no charge on a square")


func test_ai_cavalry_takes_an_open_flank() -> void:
	var line := reg(0, A.LINE_INFANTRY, Vector2(800, 600), 0.0, F.LINE)
	var h := reg(1, A.HEAVY_CAVALRY, Vector2(800, 350), Scenarios.SOUTH, F.LINE)
	var b := with_ai([line, h])
	run(b, 5)
	ok(h.order == O.CHARGE and h.order_target == line.id, "charges the flank")


func test_ai_pulls_back_wavering_infantry() -> void:
	var a := reg(0, A.LINE_INFANTRY, Vector2(800, 600), Scenarios.NORTH, F.LINE)
	var e := reg(1, A.LINE_INFANTRY, Vector2(800, 480), Scenarios.SOUTH, F.LINE)
	var g := reg(1, A.LINE_INFANTRY, Vector2(500, 300), Scenarios.SOUTH, F.LINE)
	var b := with_ai([a, e, g])
	e.morale = 30.0
	run(b, 25)
	ok(e.pos.y < 470.0 or e.state == S.ROUTING, "leaves the firing line, y %s" % e.pos.y)
	ok(b.ai[0].decisions.any(func(d): return d.what == "fall back"), "by decision")


func test_ai_defends_when_outnumbered() -> void:
	var list: Array[Regiment] = [reg(1, A.LINE_INFANTRY, Vector2(800, 300), Scenarios.SOUTH, F.LINE), reg(1, A.LINE_INFANTRY, Vector2(950, 300), Scenarios.SOUTH, F.LINE)]
	for i in 3:
		list.append(reg(0, A.LINE_INFANTRY, Vector2(650 + i * 150, 800), Scenarios.NORTH, F.LINE))
	var b := with_ai(list)
	run(b, 20)
	ok(b.ai[0].posture == AICommander.Posture.DEFEND, "defends")


func test_ai_does_not_know_what_it_cannot_see() -> void:
	var t := BattleTerrain.new()
	t.hills = [{"pos": Vector2(800, 500), "r": 100.0, "h": 25.0}]
	t.bake()
	var b := with_ai([reg(0, A.LINE_INFANTRY, Vector2(800, 850), Scenarios.NORTH, F.LINE), reg(1, A.LINE_INFANTRY, Vector2(800, 200), Scenarios.SOUTH, F.LINE)], t)
	run(b, 1)
	ok(b.ai[0].contacts.is_empty(), "no contact through a hill")


func test_ai_attacks_a_passive_player() -> void:
	var b := Scenarios.start(Scenarios.DANUBE, 5)
	run(b, 900, func(): return b.losses(0) > 600)
	ok(b.losses(0) > 600, "the Austrians come on: %d French losses" % b.losses(0))


# --- Saving -----------------------------------------------------------------

func test_save_and_load_continue_the_same_battle() -> void:
	var path := "user://test.sav"
	SaveGame.clear(path)
	var b := Scenarios.start(Scenarios.DANUBE, 9, true)
	run(b, 330)
	ok(SaveGame.write(b, path), "writes")
	var c := SaveGame.read(path)
	ok(c != null, "reads")
	run(b, 60)
	run(c, 60)
	ok(var_to_str(b.to_dict()) == var_to_str(c.to_dict()), "both copies agree after another minute")
	SaveGame.clear(path)


func test_damaged_save_falls_back_to_the_backup() -> void:
	var path := "user://test2.sav"
	SaveGame.clear(path)
	var b := Scenarios.start(Scenarios.DANUBE, 2)
	run(b, 5)
	SaveGame.write(b, path)
	run(b, 5)
	SaveGame.write(b, path)
	var f := FileAccess.open(path, FileAccess.READ_WRITE)
	f.seek(400)
	f.store_64(0)
	f.close()
	var c := SaveGame.read(path)
	ok(c != null and c.ticks == 50, "loads the earlier save")
	SaveGame.clear(path)
	ok(SaveGame.read(path) == null, "no save gives null")


func test_horse_colors_follow_the_regiment() -> void:
	for u in Coats.MIX:
		ok(Coats.MIX[u].reduce(func(a, b): return a + b) == 100, u + " mix adds up to 100")
	var heavy := range(1, 200).map(func(i): return int(Coats.pick("fr_heavy", 5, i)))
	ok(heavy.all(func(c): return c in [Coats.BLACK, Coats.DARK_BROWN, Coats.DARK_BAY]), "cuirassiers ride dark horses")
	ok(int(Coats.pick("fr_heavy", 5, 0)) == Coats.GREY, "their trumpeter rides a grey")
	ok(Coats.pick("fr_hussar", 6, 9) == Coats.pick("fr_hussar", 6, 9), "a horse keeps its color")


# --- Friends do not share ground ---------------------------------------------

## Runs until every regiment holds. Returns the deepest overlap between friends, in metres.
func deepest_overlap(b: Battle, seconds: float) -> float:
	var worst := 0.0
	for i in int(seconds / Battle.TICK):
		b.step()
		for x in b.units:
			for y in b.units:
				if x.id < y.id and Route.solid(x, y):
					worst = maxf(worst, -x.gap_to(y))
	return worst


func test_a_column_goes_round_a_line_in_its_way() -> void:
	var a := reg(0, A.LINE_INFANTRY, Vector2(700, 900), Scenarios.NORTH, F.COLUMN)
	var wall := reg(0, A.LINE_INFANTRY, Vector2(700, 700), Scenarios.NORTH, F.LINE)
	var b := field([a, wall, reg(1, A.LINE_INFANTRY, Vector2(1500, 50), Scenarios.SOUTH, F.LINE)])
	b.order_move(a, Vector2(700, 500), Scenarios.NORTH)
	var worst := deepest_overlap(b, 160)
	ok(worst < 1.0, "never shares ground, overlap %.1f m" % worst)
	ok(a.pos.distance_to(Vector2(700, 500)) < 5.0, "arrives, is at %s" % a.pos)
	ok(wall.pos.distance_to(Vector2(700, 700)) < 3.0, "the line holds its place")


func test_marches_that_cross_do_not_overlap() -> void:
	for pair in [[F.LINE, F.LINE], [F.COLUMN, F.LINE], [F.COLUMN, F.COLUMN]]:
		for turn in [PI, PI * 0.5, 2.4]:
			var c := Vector2(800, 550)
			var d1 := Vector2(0, 180)
			var d2 := d1.rotated(turn)
			var x := reg(0, A.LINE_INFANTRY, c + d1, (-d1).angle(), pair[0])
			var y := reg(0, A.LINE_INFANTRY, c + d2, (-d2).angle(), pair[1])
			var b := field([x, y, reg(1, A.LINE_INFANTRY, Vector2(1550, 50), Scenarios.SOUTH, F.LINE)])
			b.order_move(x, c - d1)
			b.order_move(y, c - d2)
			var worst := deepest_overlap(b, 300)
			var tag := "forms %s, angle %.1f" % [pair, turn]
			ok(worst < 6.0, "%s: overlap %.1f m" % [tag, worst])
			ok(x.pos.distance_to(c - d1) < 6.0 and y.pos.distance_to(c - d2) < 6.0, "%s: both arrive, at %s and %s" % [tag, x.pos, y.pos])


func test_skirmishers_pass_through_friends() -> void:
	var s := reg(0, A.LIGHT_INFANTRY, Vector2(700, 800), Scenarios.NORTH, F.SKIRMISH)
	var b := field([s, reg(0, A.LINE_INFANTRY, Vector2(700, 700), Scenarios.NORTH, F.LINE), reg(1, A.LINE_INFANTRY, Vector2(1500, 50), Scenarios.SOUTH, F.LINE)])
	b.order_move(s, Vector2(700, 600))
	run(b, 60)
	ok(s.pos.distance_to(Vector2(700, 600)) < 5.0, "walks straight through, is at %s" % s.pos)


# --- Plays ------------------------------------------------------------------

func test_every_play_moves_the_army_by_orders() -> void:
	for side in 2:
		for id in Playbook.of(side):
			ok(Playbook.PLAYS.has(id), id + " exists")
	for id in Playbook.of(0):
		var b := Scenarios.start(Scenarios.DANUBE, 3)
		b.call_play(0, id)
		run(b, 40)
		ok(b.units.slice(0, 9).any(func(r): return r.order != Regiment.Order.HOLD), id + " gives orders")


func test_an_order_takes_a_regiment_out_of_a_play() -> void:
	var b := Scenarios.start(Scenarios.DANUBE, 3)
	b.call_play(0, "general_advance", [0, 1])
	b.release(b.unit(0))
	b.order_move(b.unit(0), Vector2(300, 1000))
	run(b, 30)
	ok(b.unit(0).order_pos == Vector2(300, 1000), "the player's order stands")
	ok(b.unit(1).order == Regiment.Order.MOVE, "the other regiment still plays")
	ok(b.unit(2).order == Regiment.Order.HOLD, "a regiment outside the play waits")
	b.release(b.unit(1))
	ok(b.current_play(0) == null, "a play with nobody in it ends")


func test_a_play_survives_saving() -> void:
	var b := Scenarios.start("laber_1809", 4)
	b.call_play(0, "grand_battery")
	run(b, 45)
	var path := "user://test3.sav"
	ok(SaveGame.write(b, path), "saves")
	var c := SaveGame.read(path)
	ok(c.scenario == "laber_1809" and c.terrain.woods.size() == b.terrain.woods.size(), "the battlefield comes back")
	ok(c.current_play(0) != null and c.current_play(0).play == "grand_battery", "the play comes back")
	run(b, 40)
	run(c, 40)
	ok(var_to_str(b.to_dict()) == var_to_str(c.to_dict()), "both copies agree after 40 seconds")
	SaveGame.clear(path)


func test_a_retreat_moves_half_at_a_time() -> void:
	var b := Scenarios.start(Scenarios.DANUBE, 3)
	for i in 4:
		b.unit(i).pos.y = 700.0
	b.call_play(0, "fall_back")
	run(b, 20)
	var moving := range(4).filter(func(i): return b.unit(i).velocity.length() > 0.5).size()
	ok(moving > 0 and moving < 4, "%d of 4 battalions march" % moving)


# --- Battlefields -------------------------------------------------------------

func test_every_battlefield_is_fit_to_fight_on() -> void:
	for id in Scenarios.LIST:
		var b := Scenarios.start(id, 1)
		ok(b.units.size() == 19, id + " has both armies")
		for r in b.units:
			ok(b.terrain.inside(r.pos) and not b.terrain.in_woods(r.pos) and not b.terrain.in_village(r.pos), "%s: %s starts on open ground" % [id, r.name])
			for o in b.units:
				ok(not Route.solid(r, o) or r.gap_to(o) > 0.0, "%s: %s has room beside %s" % [id, r.name, o.name])
		for sheet in ["trees", "tufts", "house"]:
			ok(ResourceLoader.exists("res://assets/art/%s_%s.png" % [sheet, Scenarios.region(id)]), "%s has its %s" % [id, sheet])


func test_vines_slow_horse_more_than_foot() -> void:
	var t := Scenarios.terrain("piave_1809")
	var p: Vector2 = t.vines[0].pos
	var foot := t.speed_factor(p, Vector2.UP, A.LINE_INFANTRY, F.LINE)
	var horse := t.speed_factor(p, Vector2.UP, A.HEAVY_CAVALRY, F.LINE)
	ok(horse < foot and foot < 0.9, "foot %.2f, horse %.2f" % [foot, horse])
	ok(t.cover_factor(p) < 1.0, "vines give a little cover")


# --- Rivers -------------------------------------------------------------------

## Flat ground with a deep river from west to east at y 550, a bridge at x 800, and a ford at x 1200.
func river_field(deep := true) -> BattleTerrain:
	var t := flat()
	t.rivers = [{"w": 16.0, "deep": deep, "line": PackedVector2Array([Vector2(-700, 550), Vector2(2300, 550)])}]
	t.crossings = [{"pos": Vector2(800, 550), "r": 12.0, "bridge": true}, {"pos": Vector2(1200, 550), "r": 28.0, "bridge": false}]
	t.bake()
	for i in t._grid.size():
		t._grid[i] = 0.0
	return t


func test_a_march_over_a_river_uses_the_bridge() -> void:
	for arm in [A.LINE_INFANTRY, A.LIGHT_CAVALRY, A.ARTILLERY]:
		var r := reg(0, arm, Vector2(600, 750), Scenarios.NORTH, F.LIMBERED if arm == A.ARTILLERY else F.LINE)
		var b := field([r, reg(1, A.LINE_INFANTRY, Vector2(1550, 50), Scenarios.SOUTH, F.LINE)], river_field())
		b.order_move(r, Vector2(600, 350), Scenarios.NORTH)
		var swam := false
		var formed := false
		for i in 3000:
			b.step()
			swam = swam or b.terrain.impassable(r.pos, true)
			formed = formed or (b.terrain.river_at(r.pos).gap < 0.0 and r.form in [F.COLUMN, F.LIMBERED])
		ok(not swam, "arm %d never enters deep water" % arm)
		ok(formed, "arm %d crosses in column" % arm)
		ok(r.pos.distance_to(Vector2(600, 350)) < 6.0, "arm %d arrives, is at %s" % [arm, r.pos])
		if arm != A.ARTILLERY:
			ok(r.form == F.LINE, "arm %d goes back into line" % arm)


func test_foot_wades_a_stream_and_guns_do_not() -> void:
	var foot := reg(0, A.LINE_INFANTRY, Vector2(400, 620), Scenarios.NORTH, F.COLUMN)
	var guns := reg(0, A.ARTILLERY, Vector2(600, 620), Scenarios.NORTH, F.LIMBERED)
	var b := field([foot, guns, reg(1, A.LINE_INFANTRY, Vector2(1550, 50), Scenarios.SOUTH, F.LINE)], river_field(false))
	b.order_move(foot, Vector2(400, 480))
	b.order_move(guns, Vector2(600, 480))
	var least := 1.0
	var wet := false
	for i in 2000:
		b.step()
		least = minf(least, foot.cohesion)
		wet = wet or b.terrain.impassable(guns.pos, true)
	ok(foot.pos.distance_to(Vector2(400, 480)) < 5.0, "foot goes straight over")
	ok(least < 0.9, "wading costs order: %.2f" % least)
	ok(not wet and guns.pos.distance_to(Vector2(600, 480)) < 8.0, "guns go by the bridge, are at %s" % guns.pos)


func test_two_regiments_share_one_bridge() -> void:
	var x := reg(0, A.LINE_INFANTRY, Vector2(740, 700), Scenarios.NORTH, F.LINE)
	var y := reg(0, A.LINE_INFANTRY, Vector2(860, 700), Scenarios.NORTH, F.LINE)
	var b := field([x, y, reg(1, A.LINE_INFANTRY, Vector2(1550, 50), Scenarios.SOUTH, F.LINE)], river_field())
	b.order_move(x, Vector2(740, 400), Scenarios.NORTH)
	b.order_move(y, Vector2(860, 400), Scenarios.NORTH)
	var worst := deepest_overlap(b, 300)
	ok(worst < 6.0, "they take turns, overlap %.1f m" % worst)
	ok(x.pos.distance_to(Vector2(740, 400)) < 6.0 and y.pos.distance_to(Vector2(860, 400)) < 6.0, "both cross, at %s and %s" % [x.pos, y.pos])


func test_no_order_ends_in_the_water() -> void:
	var r := reg(0, A.LINE_INFANTRY, Vector2(600, 750), Scenarios.NORTH, F.COLUMN)
	var b := field([r, reg(1, A.LINE_INFANTRY, Vector2(1550, 50), Scenarios.SOUTH, F.LINE)], river_field())
	b.order_move(r, Vector2(600, 552))
	ok(b.terrain.river_at(r.order_pos).gap > 5.0, "the mark moves to the bank")
	run(b, 60)
	ok(r.pos.y > 560.0, "it stops on the near side")


# --- Key ground ---------------------------------------------------------------

func key_battle() -> Battle:
	var t := flat()
	t.keys = [{"pos": Vector2(400, 800), "name": "a"}, {"pos": Vector2(800, 550), "name": "b"}, {"pos": Vector2(1200, 300), "name": "c"}]
	return field([reg(0, A.LINE_INFANTRY, Vector2(400, 800), Scenarios.NORTH, F.COLUMN), reg(0, A.LINE_INFANTRY, Vector2(800, 850), Scenarios.NORTH, F.COLUMN),
		reg(1, A.LINE_INFANTRY, Vector2(1200, 300), Scenarios.SOUTH, F.LINE)], t)


func test_key_ground_changes_hands_and_moves_the_breaking_point() -> void:
	var b := key_battle()
	ok(b.held == [0, -1, 1], "each side holds where it stands: %s" % [b.held])
	ok(is_equal_approx(b.break_point(1), Battle.BREAK_POINT), "even ground, normal breaking point")
	b.order_move(b.unit(1), Vector2(800, 550))
	run(b, 90)
	ok(b.held == [0, 0, 1], "the French take the middle")
	ok(is_equal_approx(b.break_point(1), Battle.BREAK_POINT + Battle.KEY_WEIGHT), "the Austrians break sooner")
	ok(is_equal_approx(b.break_point(0), Battle.BREAK_POINT), "the French do not")
	b.unit(1).pos = Vector2(800, 900)
	run(b, 2)
	ok(b.held[1] == 0, "ground stays taken when the men move on")


func test_holding_all_key_ground_wins() -> void:
	var b := key_battle()
	b.unit(1).pos = Vector2(800, 550)
	b.unit(2).pos = Vector2(1500, 60)
	run(b, 1)
	b.unit(0).pos = Vector2(1200, 330)
	b.unit(0).facing = 0.0
	run(b, 2)
	ok(b.hold_left() > 0.0, "the clock runs")
	run(b, Battle.HOLD_TO_WIN + 5.0)
	ok(b.winner == 0, "France wins by ground")


# --- Finer orders -------------------------------------------------------------

func test_queued_marches_follow_in_order() -> void:
	var r := reg(0, A.LINE_INFANTRY, Vector2(400, 900), Scenarios.NORTH, F.COLUMN)
	var b := field([r, reg(1, A.LINE_INFANTRY, Vector2(1550, 50), Scenarios.SOUTH, F.LINE)])
	b.queue_move(r, Vector2(400, 750))
	b.queue_move(r, Vector2(600, 750))
	b.queue_move(r, Vector2(600, 600), 0.0)
	var first := INF
	var second := INF
	for i in 1500:
		b.step()
		first = minf(first, r.pos.distance_to(Vector2(400, 750)))
		second = minf(second, r.pos.distance_to(Vector2(600, 750)))
	ok(first < 15.0 and second < 15.0, "it passes both turning points: %.0f m, %.0f m" % [first, second])
	ok(r.pos.distance_to(Vector2(600, 600)) < 4.0 and absf(r.facing) < 0.05, "it ends at the last mark, facing east")
	b.queue_move(r, Vector2(600, 500))
	b.queue_move(r, Vector2(700, 500))
	b.order_halt(r)
	ok(r.legs.is_empty(), "a halt clears the queue")


func test_a_group_marches_at_one_pace() -> void:
	var foot := reg(0, A.LINE_INFANTRY, Vector2(500, 900), Scenarios.NORTH, F.LINE)
	var horse := reg(0, A.LIGHT_CAVALRY, Vector2(700, 900), Scenarios.NORTH, F.LINE)
	var b := field([foot, horse, reg(1, A.LINE_INFANTRY, Vector2(1550, 50), Scenarios.SOUTH, F.LINE)])
	var plan := [[foot, Vector2(500, 500), Scenarios.NORTH], [horse, Vector2(700, 500), Scenarios.NORTH]]
	b.march_group(plan)
	run(b, 60)
	ok(absf(foot.pos.y - horse.pos.y) < 12.0, "side by side: %.0f and %.0f" % [foot.pos.y, horse.pos.y])
	b.march_group(plan, false)
	run(b, 15)
	ok(horse.pos.y < foot.pos.y - 30.0, "in a hurry, the horse goes ahead")


func test_a_drawn_line_keeps_its_width_and_folds_when_narrow() -> void:
	var main: GDScript = load("res://view/main.gd")
	var sel := []
	for i in 4:
		sel.append(reg(0, A.LINE_INFANTRY, Vector2(300 + i * 120, 900), Scenarios.NORTH, F.LINE))
	var c := Vector2(800, 600)
	var wide: Array = main.line_up(sel, c, Scenarios.NORTH, 600.0)
	var xs := wide.map(func(m): return m[1].x)
	ok(absf((xs.max() - xs.min() + sel[0].footprint().x) - 600.0) < 2.0, "four battalions fill 600 m")
	ok(wide.all(func(m): return absf(m[1].y - 600.0) < 0.1), "they stand in one line")
	var narrow: Array = main.line_up(sel, c, Scenarios.NORTH, 200.0)
	var ys := {}
	for m in narrow:
		ys[roundi(m[1].y)] = true
	ok(ys.size() == 2 or ys.size() == 3, "a narrow line folds, rows: %d" % ys.size())
	for i in 4:
		sel[i].pos = narrow[i][1]
	for m in narrow:
		m[0].pos = m[1]
	for x in sel:
		for y in sel:
			ok(x == y or x.gap_to(y) > 0.0, "nobody shares ground")


# --- The war ------------------------------------------------------------------

func _fought(w: War, winner := 0) -> Battle:
	var b := w.march()
	for r in b.units:
		b.hurt(r, int(r.men * (0.3 if r.side == winner else 0.45)), null, 0.0)
	b.winner = winner
	return b


func test_regiments_carry_their_losses_and_experience() -> void:
	var w := War.begin("friant", 5)
	var xp: float = w.regiments[0].xp
	var b := _fought(w)
	b.units[0].kills = 250
	w.finish(b)
	var r: Dictionary = w.regiments[0]
	ok(r.men > 420 and r.men < 600, "180 lost and some came back: %d" % r.men)
	ok(r.xp > xp, "it learned")
	ok(r.honors.size() == 1, "it earned an honor")
	ok(w.wins == 1 and w.stage == 1, "the war moves on")
	var next := w.march()
	ok(next.units[0].men == r.men and next.units[0].name == "33e Ligne", "the same men stand in the next battle")
	ok(next.scenario == "piave_1809", "on the next field")


func test_a_defeat_costs_more_men() -> void:
	var back := []
	for winner in [0, 1]:
		var w := War.begin("friant", 5)
		var b := w.march()
		b.hurt(b.units[0], 200, null, 0.0)
		b.winner = winner
		w.finish(b)
		back.append(w.regiments[0].last.back)
	ok(back[0] > back[1], "fewer come back after a defeat: %s" % [back])


func test_recruits_are_limited_and_thin_out_experience() -> void:
	var w := War.begin("friant", 5)
	w.regiments[0].men = 300
	w.regiments[5].men = 100
	var had := w.recruits
	ok(w.give(5, 50) == 50 and w.recruits == had - 100, "a trooper costs two recruits")
	ok(w.give(5, -50) == -50 and w.recruits == had, "a plan can be undone")
	w.give(0, 1000)
	ok(w.recruits == 0 and w.regiments[0].draft == had, "no more than the depot holds")
	var xp: float = w.regiments[0].xp
	w.march()
	ok(w.regiments[0].xp < xp and w.regiments[0].men == 300 + had, "recruits dilute experience")


func test_rest_helps_both_sides() -> void:
	var w := War.begin("friant", 5)
	var foe := w.foe
	var had := w.recruits
	w.regiments[0].colonel.out = true
	ok(w.rest() and not w.rest(), "once in each camp")
	ok(w.recruits > had and w.foe > foe and not w.regiments[0].colonel.out, "recruits come, colonels heal, Austrians gain")


func test_boons_are_small_and_work() -> void:
	for id in Leaders.TRAITS:
		for k in Leaders.TRAITS[id].boons:
			var v: float = Leaders.TRAITS[id].boons[k]
			if k in ["march", "form", "nerve", "aim", "steel"]:
				ok(absf(v - 1.0) <= 0.1001, "%s stays subtle" % id)
	var plain := reg(0, A.LINE_INFANTRY, Vector2(400, 900), Scenarios.NORTH, F.COLUMN)
	var fast := reg(0, A.LINE_INFANTRY, Vector2(700, 900), Scenarios.NORTH, F.COLUMN)
	fast.boons = {"march": 1.06, "nerve": 0.93}
	var b := field([plain, fast, reg(1, A.LINE_INFANTRY, Vector2(1550, 50), Scenarios.SOUTH, F.LINE)])
	b.order_move(plain, Vector2(400, 400))
	b.order_move(fast, Vector2(700, 400))
	run(b, 40)
	ok(fast.pos.y < plain.pos.y - 5.0, "the hard marcher is ahead")
	plain.morale = 80.0
	fast.morale = 80.0
	b.hurt(plain, 60, null, 1.0)
	b.hurt(fast, 60, null, 1.0)
	ok(fast.morale > plain.morale, "the cool regiment is shaken less")


func test_a_fallen_colonel_takes_his_boon_along() -> void:
	var fell := 0
	for s in 60:
		var w := War.begin("friant", s)
		var b := w.march()
		var u: Regiment = b.units[0]
		b.hurt(u, 250, null, 0.0)
		if u.fate > 0:
			fell += 1
			ok(u.boons == u.plain_boons, "the boon is gone")
		b.winner = 0
		w.finish(b)
		if u.fate == 2:
			ok(w.regiments[0].choices.size() == 2 and w.regiments[0].choices[0].trait != w.regiments[0].choices[1].trait, "two officers to choose from")
			w.appoint(0, 1)
			ok(w.vacancies().find(0) < 0, "the post is filled")
	ok(fell > 5 and fell < 35, "colonels fall now and then: %d of 60" % fell)


func test_a_war_ends_at_three_and_survives_saving() -> void:
	var path := "user://test_war.sav"
	SaveGame.clear(path)
	var w := War.begin("new_man", 9)
	ok(w.general.traits.size() == 2 and w.general.name != "", "the invented general has a name and two traits")
	var n := 0
	while w.result() < 0 and n < 6:
		w.finish(_fought(w, n % 2))
		n += 1
		ok(SaveGame.write(null, path, w), "saves the camp")
		w = SaveGame.read_war(path)
	ok(n == 5 and w.result() == 0, "three victories to two defeats: %d battles" % n)
	SaveGame.clear(path)
	# A war battle resumes exactly.
	var a := War.begin("broussier", 3)
	var b := a.march()
	run(b, 20)
	SaveGame.write(b, path, a)
	var c := SaveGame.read(path)
	run(b, 30)
	run(c, 30)
	ok(b.to_dict().hash() == c.to_dict().hash(), "the saved battle goes on the same way")
	SaveGame.clear(path)


func test_a_ruined_regiment_stays_in_camp() -> void:
	var w := War.begin("friant", 5)
	w.regiments[2].men = 50
	var b := w.march()
	ok(b.units.filter(func(r): return r.side == 0).size() == 8, "eight regiments march")
	b.winner = 1
	w.finish(b)
	ok(w.regiments[2].men == 50 and w.regiments[2].battles == 0, "the ninth is untouched")


# --- The campaign map -------------------------------------------------------

func _campaign(s := 3) -> Campaign:
	var c := Campaign.begin("saint_hilaire", s, false)
	c.seen = CampaignEvents.LIST.keys()          # no events, unless a test wants them
	return c


## Plays the Austrian turn. Battles are left to the generals.
func _week(c: Campaign) -> void:
	c.end_week()
	var guard := 0
	while (c.foes_move or not c.pending.is_empty()) and guard < 40:
		guard += 1
		if not c.pending.is_empty():
			c.leave_it()
		else:
			c.next_step()
	ok(guard < 40, "the week comes to an end")


func test_campaign_map_is_sound() -> void:
	for r in Campaign.ROADS:
		ok(Campaign.TOWNS.has(r[0]) and Campaign.TOWNS.has(r[1]) and r[0] != r[1], "road %s to %s joins two towns" % r)
	for t in Campaign.TOWNS:
		ok(Campaign.distance("ulm", t) < 99, "%s can be reached" % t)
		ok(Region.ALL.has(Campaign.TOWNS[t].region), "%s has the look of a region" % t)


func test_campaign_armies_march_one_road_and_can_force_a_second() -> void:
	var c := _campaign()
	var a: CampaignArmy = c.armies[0]
	ok(c.march(a, "vienna") == "" and a.at == "augsburg", "nobody marches past the next town")
	ok(c.march(a, "munich") == "moved" and a.at == "munich", "one road is a week's march")
	var men := a.men()
	ok(c.can_march(a, "landshut") == 2, "a second road is a forced march")
	c.march(a, "landshut")
	ok(a.men() < men and a.men() > men * 0.93 and a.tired > 0, "a forced march costs men")
	ok(c.can_march(a, "passau") == 0, "a third march is refused")
	_week(c)
	if a.at == "landshut":
		c.march(a, "munich")
		ok(c.can_march(a, "augsburg") == 0, "tired men cannot force another march")


func test_campaign_towns_change_hands() -> void:
	var c := _campaign()
	c.armies[4].at = "graz"
	c.armies[1].at = "udine"
	var men := c.march(c.armies[1], "trieste")
	ok(men == "moved" and c.owner.trieste == 0, "marching in takes a town")
	ok(c.will[1] < 100.0, "Austria's will falls with it")
	ok(c.can_march(c.armies[1], "laibach") == 0, "a hostile town takes the rest of the week")


func test_campaign_supply_follows_roads() -> void:
	var c := _campaign()
	for a in c.armies:
		if a.side == 1:
			a.at = "raab" if a == c.armies[2] else ("graz" if a == c.armies[3] else "pressburg")
	var w := c.wagons(0)
	ok(w.passau[0] == 3 and not w.has("linz"), "wagons reach Passau, and no Austrian town")
	c.owner.linz = 0
	c.owner.krems = 0
	ok(c.wagons(0).has("linz") and not c.wagons(0).has("krems"), "Krems is five roads from Ulm, so wagons do not reach it")
	var a: CampaignArmy = c.armies[0]
	a.at = "krems"
	ok(not c.fed(a) and not c.can_build(a), "an army there goes hungry and cannot build")
	a.at = "linz"
	ok(c.build(a) and c.wagons(0).has("krems"), "a depot at Linz feeds Krems")
	c.armies[2].at = "linz"
	a.at = "krems"
	ok(not c.wagons(0).has("krems"), "an enemy army on the depot stops the wagons")


func test_campaign_hunger_costs_men_and_morale() -> void:
	var c := _campaign()
	for i in [2, 3, 4]:
		c.armies[i].at = ["graz", "raab", "pressburg"][i - 2]
	var a: CampaignArmy = c.armies[0]
	a.at = "krems"
	c.owner.krems = 0
	var men := a.men()
	for i in Temper.LIVES:
		c._feed(0)
	ok(a.hungry == 0 and a.men() == men and a.lives == Temper.LIVES, "a French army lives off the land first")
	c._feed(0)
	c._feed(0)
	ok(a.hungry == 2 and a.men() < men * 0.93, "two hungry weeks: %d of %d" % [a.men(), men])
	c.armies[2].at = "budweis"
	c.pending = {"att": 0, "def": 2, "at": "budweis", "from": "krems"}
	var b := c.open_battle()
	var sad: float = b.units.filter(func(r): return r.side == 0)[0].morale
	a.hungry = 0
	ok(c.open_battle().units[0].morale > sad + 5.0, "hungry men fight with lower morale")


func test_ground_covers_every_town_and_road() -> void:
	for t in Campaign.TOWNS:
		ok(Ground.AT.has(t) and History.PLACES.has(t), t + " has ground and history")
		for n in Ground.AT[t].roads:
			ok(n in Campaign.neighbors(t), "a road joins %s and %s" % [t, n])


func test_ground_puts_the_defender_on_it() -> void:
	for region in Region.ALL:
		for kind in Ground.KINDS:
			for holder in 2:
				var id := Ground.id_of(kind, region, holder, "linz" + region)
				var b := Scenarios.start_with(id, Scenarios.armies(id), 3)
				var foot := b.units.filter(func(r): return r.arm == Formations.Arm.LINE_INFANTRY)
				var mean := func(side: int, what: Callable) -> float:
					var l := foot.filter(func(r): return r.side == side)
					return l.reduce(func(n, r): return n + what.call(r), 0.0) / l.size()
				var y0: float = mean.call(0, func(r): return r.pos.y)
				ok(y0 > mean.call(1, func(r): return r.pos.y) + 400.0, id + ": the French start in the south")
				for r in b.units:
					ok(b.terrain.inside(r.pos) and not b.terrain.impassable(r.pos, true), "%s: %s stands on dry ground" % [id, r.name])
				var rise: float = mean.call(holder, func(r): return b.terrain.height(r.pos)) - mean.call(1 - holder, func(r): return b.terrain.height(r.pos))
				if kind in ["hill", "pass"]:
					ok(rise > 9.0, "%s: the holder stands %d m higher" % [id, roundi(rise)])
				if kind == "river":
					ok(b.terrain.barred(Vector2(560, 900), Vector2(560, 200)), id + ": the river lies between the armies")
				for key in b.terrain.keys:
					ok(b.terrain.inside(key.pos), id + ": key ground is on the field")


func test_ground_same_name_gives_same_field() -> void:
	var id := Ground.id_of("river", "danube", 0, "krems")
	var b := Scenarios.start(id, 4)
	for i in 40:
		b.step()
	var back := Battle.from_dict(b.to_dict())
	ok(back.scenario == id and back.terrain.crossings.size() == b.terrain.crossings.size(), "a saved battle comes back on the same ground")
	for i in 60:
		var p := Vector2(i * 26.0, i * 18.0)
		ok(is_equal_approx(back.terrain.height(p), b.terrain.height(p)), "same height at %s" % p)


func test_ground_changes_the_odds_both_ways() -> void:
	var c := _campaign()
	var a: CampaignArmy = c.armies[0]
	var e: CampaignArmy = c.armies[2]
	var flat := c.odds(a, e)
	ok(c.odds(a, e, "krems", "linz") < flat - 0.05, "it is harder to attack over the Danube")
	ok(c.odds(e, a, "krems", "linz") < c.odds(e, a), "the river helps whoever stands behind it")
	c.pending = {"att": 0, "def": 2, "at": "krems", "from": "linz"}
	ok(Ground.read(c.battlefield()).kind == "river" and Ground.read(c.battlefield()).holder == 1, "the battle is fought on that ground")
	ok(is_equal_approx(c.pending_odds(), c.odds(a, e, "krems", "linz")), "the battle menu shows the map's odds")


func test_height_helps_fire_and_steel() -> void:
	var t := BattleTerrain.new()
	t.hills = [{"pos": Vector2(800, 400), "r": 130.0, "h": 20.0}]
	t.bake()
	var F := Formations.Form
	var up := Scenarios._make_at(0, 0, Vector2(800, 400), PI / 2, F.LINE, 0.6)
	var low := Scenarios._make_at(1, 0, Vector2(800, 490), -PI / 2, F.LINE, 0.6)
	var b := Battle.new()
	b.setup(t, [up, low] as Array[Regiment], 1)
	ok(b.expected_loss(up, low, 90.0) > b.expected_loss(low, up, 90.0) * 1.25, "fire from the crest hits harder")
	ok(b.melee_power(up, low) > b.melee_power(low, up) * 1.2, "steel from the crest hits harder")


func test_ai_holds_its_ground() -> void:
	var id := Ground.id_of("hill", "danube", 1, "brunn")
	var b := Scenarios.start(id, 5)
	for i in 1800:
		b.step()
	ok(b.ai[0].posture == AICommander.Posture.DEFEND, "nobody attacks, so it stays")
	var line := b.units.filter(func(r): return r.side == 1 and r.arm == Formations.Arm.LINE_INFANTRY)
	var up := line.filter(func(r): return b.terrain.height(r.pos) > 9.0).size()
	ok(up >= line.size() - 1, "the line keeps the heights, and one battalion waits behind: %d of %d" % [up, line.size()])


func test_history_quotes_name_their_speaker() -> void:
	for page in [History.CAMPAIGN] + History.PLACES.values() + History.FIELDS.keys().map(History.field):
		ok(not page.text.is_empty(), "every page says something")
		for w in page.words:
			ok(w.size() == 2 and w[1].length() > 8 and "18" in w[1], "a source and a year: " + w[1])


func test_campaign_battle_writes_back_to_both_armies() -> void:
	var c := _campaign()
	c.armies[2].at = "passau"
	c.owner.passau = 1
	var a: CampaignArmy = c.armies[0]
	a.at = "landshut"
	ok(c.march(a, "passau") == "battle" and a.at == "landshut", "an enemy army stops the march")
	ok(c.can_march(a, "munich") == 0, "nothing else moves until the battle is settled")
	var b := c.open_battle()
	ok(b.units.filter(func(r): return r.side == 0).size() == 9 and b.units.filter(func(r): return r.side == 1).size() == 10, "every regiment takes the field")
	ok(b.units[0].name == a.regiments[0].name and b.units[0].men == a.regiments[0].men, "the map's own regiments fight")
	var foe: CampaignArmy = c.armies[2]
	var ir: Regiment = b.units.filter(func(r): return r.side == 1)[0]
	ir.men -= 200
	b.units[0].men -= 100
	b.concede(1)
	var before := foe.regiments[0].men as int
	var r := c.resolve(b)
	ok(r.winner == 0 and a.at == "passau" and c.owner.passau == 1 and Siege.of(c, a) == "passau", "the winner lies down before the fortress")
	ok(foe.regiments[0].men < before and foe.regiments[0].battles == 1, "Austrian losses last too")
	ok(a.regiments[0].men < 600 and foe.at in ["linz", ""], "the loser falls back to its own side")


func test_campaign_trapped_army_breaks_up_and_returns() -> void:
	var c := _campaign()
	var foe: CampaignArmy = c.armies[2]
	foe.at = "ingolstadt"
	c.owner.ingolstadt = 1
	c.armies[0].at = "augsburg"
	c.pending = {"att": 0, "def": 2, "at": "ingolstadt", "from": "augsburg"}
	ok(not c.can_fall_back(), "no Austrian town is near")
	var men := foe.men()
	c._settle_battle(0, [300, 300], [])
	ok(foe.at == "" and foe.men() < men * 0.55, "a trapped army loses half its men")
	_week(c)
	_week(c)
	ok(foe.at != "" and c.owner[foe.at] == 1, "it gathers again in its own land: %s" % foe.at)


func test_campaign_only_one_army_in_a_town() -> void:
	for s in 12:
		var c := Campaign.begin("friant", s, false)
		for w in 8:
			for a in c.side_armies(0):
				if c.pending.is_empty() and c.event.is_empty():
					var to := MapCommander.choose(c, a)
					if to != "" and c.march(a, to) == "battle":
						c.leave_it()
			if not c.event.is_empty():
				CampaignEvents.answer(c, 0)
			if c.result() < 0:
				_week(c)
			var at := c.armies.map(func(a): return a.at).filter(func(t): return t != "")
			for t in at:
				ok(at.count(t) == 1, "seed %d: one army in %s" % [s, t])
				ok(c.owner[t] == c.army_at(t).side or Siege.of(c, c.army_at(t)) == t, "seed %d: an army holds the town it stands in" % s)
			for a in c.armies:
				for r in a.regiments:
					ok(r.men >= 0 and r.men + r.draft <= r.full, "men stay within bounds")


func test_campaign_commander_guards_vienna_and_shuns_slaughter() -> void:
	var c := _campaign()
	# A strong French army one road from an open Vienna. The nearest corps should stand in front of it.
	c.armies[0].at = "krems"
	c.owner.krems = 0
	c.owner.linz = 0
	c.armies[2].at = "brunn"
	c.armies[3].at = "salzburg"
	c.armies[4].at = "villach"
	c.foes_move = true
	ok(MapCommander.choose(c, c.armies[2]) in ["vienna", "krems"], "the corps at Brünn turns to Vienna: %s" % MapCommander.choose(c, c.armies[2]))
	c.armies[2].thin(0.8)
	ok(MapCommander.choose(c, c.armies[2]) != "krems", "a wreck of a corps does not attack")


func test_campaign_events_can_all_be_answered() -> void:
	for id in CampaignEvents.LIST:
		var e: Dictionary = CampaignEvents.LIST[id]
		for k in e.choices.size():
			var c := _campaign(7)
			c.event = {"id": id, "army": 0, "reg": c.armies[0].regiments[1].name}
			c.decree[0] = {"id": "officers", "left": 1}
			c.armies[0].reforms = ["skirmish"]
			ok(CampaignEvents.text(c).length() > 40 and not "%s" in CampaignEvents.text(c), "%s has a text" % id)
			var out := Campaign.from_dict(c.to_dict())
			var said := CampaignEvents.answer(c, k)
			ok(c.event.is_empty(), "%s, choice %d closes the event" % [id, k])
			ok(said == CampaignEvents.answer(out, k), "%s, choice %d gives the same result after loading" % [id, k])


func test_campaign_tyrol_can_be_won_back() -> void:
	var c := _campaign()
	for a in c.side_armies(1):
		a.at = ["graz", "raab", "pressburg"][c.armies.find(a) - 2]
	c.event = {"id": "tyrol", "army": 0}
	CampaignEvents.answer(c, 0)
	ok(c.owner.innsbruck == 1, "Innsbruck falls")
	c._close_week()
	ok(c.owner.innsbruck == 1, "one week is not enough")
	c._close_week()
	ok(c.owner.innsbruck == 0, "it returns after two weeks")


func test_campaign_survives_saving() -> void:
	var path := "user://test_campaign.sav"
	var c := Campaign.begin("new_man", 11, false)
	c.march(c.armies[0], "munich")
	_week(c)
	ok(SaveGame.write(null, path, null, c), "the campaign is written")
	var d := SaveGame.read_campaign(path)
	ok(d != null and var_to_str(d.to_dict()) == var_to_str(c.to_dict()), "it comes back the same")
	ok(SaveGame.read(path) == null, "and holds no battle")
	c.event = {}
	d.event = {}
	for i in 3:
		_week(c)
		_week(d)
		c.event = {}
		d.event = {}
	ok(var_to_str(d.to_dict()) == var_to_str(c.to_dict()), "both copies live the same weeks")
	SaveGame.clear(path)


func test_campaign_ends() -> void:
	var c := _campaign()
	c.shift_will(1, -200.0)
	ok(c.result() == 0 and c.ending() != "", "a broken Austria gives up")
	c = _campaign()
	c.week = Campaign.WEEKS
	ok(c.result() == 1, "a truce without Vienna is a defeat")
	c.owner.vienna = 0
	ok(c.result() == 0, "a truce with Vienna is a victory")
	ok(Campaign.begin("friant", 1, false).date() == "10 April 1809", "the war starts on 10 April")


# --- Hold fire --------------------------------------------------------------

func test_hold_fire_waits_for_the_word() -> void:
	var a := reg(0, A.LINE_INFANTRY, Vector2(700, 600), -PI / 2, F.LINE)
	var b := reg(1, A.LINE_INFANTRY, Vector2(700, 510), PI / 2, F.COLUMN)
	var w := field([a, b])
	b.hold_fire = true
	ok(w.order_hold_fire(a, true), "infantry can hold its fire")
	run(w, 40.0)
	ok(b.men == b.max_men and a.hold_fire, "nobody falls while it waits")
	ok(a.reload <= 0.0, "the muskets are loaded")
	w.order_hold_fire(a, false)
	run(w, 2.0)
	ok(b.men < b.max_men, "the volley comes as soon as the word is given")
	w.order_hold_fire(a, true)
	w.order_attack(a, b)
	ok(not a.hold_fire, "an order to attack lifts it")
	ok(not w.order_hold_fire(reg(0, A.LIGHT_CAVALRY, Vector2(100, 100), 0, F.LINE), true), "horse has no fire to hold")


func test_a_saved_volley_hits_harder_up_close_only() -> void:
	for gap in [45.0, 125.0]:
		var lost := [0, 0]
		for s in 40:
			for saved in 2:
				var a := reg(0, A.LINE_INFANTRY, Vector2(700, 600), -PI / 2, F.LINE)
				var b := reg(1, A.LINE_INFANTRY, Vector2(700, 600 - gap), PI / 2, F.LINE)
				var w := field([a, b], null, s)
				b.hold_fire = true
				a.saved = Battle.SAVED_FULL * saved
				run(w, 0.5)
				lost[saved] += b.max_men - b.men
		var gain: float = lost[1] / float(lost[0])
		ok(gain > 1.2 if gap < 60.0 else absf(gain - 1.0) < 0.1, "at %d m a saved volley does %.2f times the harm" % [gap, gain])


# --- Nations and reforms ----------------------------------------------------

func test_a_mass_stands_against_horse_and_a_french_column_does_not() -> void:
	var r := charge_against(F.COLUMN, Scenarios.SOUTH)
	ok(r[0].recoil > 0.0 and r[1].fighting(), "horse recoils from an Austrian mass")
	var h := reg(1, A.HEAVY_CAVALRY, Vector2(800, 800), Scenarios.NORTH, F.LINE)
	var e := reg(0, A.LINE_INFANTRY, Vector2(800, 500), Scenarios.SOUTH, F.COLUMN)
	var b := field([h, e])
	b.order_charge(h, e)
	run(b, 60, func(): return h.recoil > 0.0 or e.state == S.ROUTING or not e.melee_with.is_empty())
	ok(h.recoil <= 0.0, "a French column does not throw it back")


func test_reforms_change_the_fight() -> void:
	var line := reg(0, A.LINE_INFANTRY, Vector2(700, 600), Scenarios.NORTH, F.LINE)
	var foe := reg(1, A.LINE_INFANTRY, Vector2(700, 520), Scenarios.SOUTH, F.LINE)
	var gun := reg(1, A.ARTILLERY, Vector2(700, 200), Scenarios.SOUTH, F.DEPLOYED)
	var b := field([line, foe, gun])
	var give := func(id: String, arm := A.LINE_INFANTRY) -> void: line.boons = Reforms.boons([id], arm)
	ok(not b.order_formation(line, F.SKIRMISH), "line foot cannot skirmish")
	give.call("skirmish")
	ok(b.order_formation(line, F.SKIRMISH) and F.SKIRMISH in line.forms(), "after the skirmish school it can")
	line.next_form = F.LINE
	line.form_left = 0.0
	line.boons = {}
	var plain := b.expected_loss(line, foe, 80.0)
	give.call("regiment_guns")
	var with := b.expected_loss(line, foe, 80.0) / plain
	ok(with > 1.1 and with < 1.5, "light guns add to the volley: %.2f" % with)
	line.form = F.COLUMN
	line.boons = {}
	var shot := b.expected_loss(gun, line, 400.0)
	var push := b.melee_power(line, foe)
	give.call("columns")
	ok(b.expected_loss(gun, line, 400.0) > shot * 1.15 and b.melee_power(line, foe) > push * 1.15, "deep columns hit harder and suffer more")


func test_reform_takes_a_decree_weeks_and_drill() -> void:
	var c := _campaign()
	var w: float = c.will[0]
	ok(c.start_reform("fire_drill") and c.will[0] == w - 5, "the decree costs will")
	ok(not c.start_reform("officers"), "one at a time")
	ok(c.reform_block("columns") != "", "and it rules out its rival")
	var a: CampaignArmy = c.armies[0]
	var b: CampaignArmy = c.armies[1]
	c._close_week()
	ok(a.reforms.is_empty(), "not yet")
	b.steps = 1
	c._close_week()
	ok("fire_drill" in a.reforms and not "fire_drill" in b.reforms, "the army that stays drills it, the one that marches does not")
	ok(a.boons(a.regiments[0]).get("load", 1.0) > 1.1 and not a.boons(a.regiments[6]).has("load"), "foot gets it, horse does not")
	c.pending = {"att": 0, "def": 2, "at": "linz", "from": "passau"}
	ok(c.open_battle().unit(0).boon("load") > 1.1, "it reaches the battle")
	c.pending = {}
	c.shaken[0] = 2
	ok(c.reform_price("regiment_guns").will == 2, "a defeat halves the price")


func test_state_reforms_work_at_once() -> void:
	var c := _campaign()
	var far := c.wagons(0).size()
	c.depots[0] = ["milan"]
	for t in ["treviso", "udine", "trieste", "laibach"]:
		c.owner[t] = 0
	far = c.wagons(0).size()
	c.grant(0, "wagon_train")
	ok(c.wagons(0).size() > far, "wagons go one road farther")
	c.grant(0, "march_battalions")
	ok(c.armies[0].raw > Division.RAW, "recruits arrive better trained")
	ok(c.to_drill(c.armies[0]).is_empty(), "nothing to drill")


func test_old_campaign_saves_still_load() -> void:
	var d := _campaign().to_dict()
	for k in ["decree", "decreed", "shaken"]:
		d.erase(k)
	for a in d.armies:
		a.erase("reforms")
		a.erase("raw")
	var c := Campaign.from_dict(d)
	ok(c.decreed == [[], []] and c.armies[0].reforms.is_empty(), "missing fields get their defaults")
	_week(c)


func test_austria_reforms_after_defeats() -> void:
	var begun := [0, 0]
	for k in 2:
		for s in 30:
			var c := _campaign(s + 1)
			c.shaken[1] = 3 if k else 0
			c._work_on_reforms(1)
			begun[k] += int(not c.decree[1].is_empty())
	ok(begun[1] > begun[0] + 8, "a beaten Austria reforms: %s" % [begun])


func test_a_regiment_can_win_its_eagle_back() -> void:
	var c := _campaign(5)
	c.seen = CampaignEvents.LIST.keys().filter(func(id): return not id.begins_with("eagle"))
	var a: CampaignArmy = c.armies[0]
	var r: Dictionary = a.regiments[2]
	r.last = {"lost": 300, "back": 100, "kills": 50}
	var got := 0
	for s in 20:
		c.week += 1
		a.fight = {"week": c.week - 1, "won": false}
		CampaignEvents.draw(c)
		if not c.event.is_empty():
			break
	ok(c.event.get("id") == "eagle" and c.event.reg == r.name, "a battered regiment loses its eagle")
	CampaignEvents.answer(c, 0)
	ok(r.eagle and a.boons(r).get("steel", 1.0) > 1.05, "it fights harder")
	c = Campaign.from_dict(c.to_dict())
	a = c.armies[0]
	c.week += 1
	a.fight = {"week": c.week - 1, "won": true}
	CampaignEvents.draw(c)
	ok(c.event.get("id") == "eagle_back", "a victory returns it")
	CampaignEvents.answer(c, 1)
	ok(not a.regiments[2].eagle and a.boons(a.regiments[2]).nerve < 0.95, "and the story ends")


func test_a_story_goes_on() -> void:
	var c := _campaign(5)
	c.event = {"id": "schill", "army": 0}
	CampaignEvents.answer(c, 0)
	c = Campaign.from_dict(c.to_dict())
	for k in 2:
		c._close_week()
		ok(c.event.is_empty(), "nothing yet")
	c._close_week()
	ok(c.event.get("id") == "stralsund", "the end of the story comes after three weeks")


func test_events_feed_reforms() -> void:
	var c := _campaign(5)
	c.start_reform("fire_drill")
	CampaignEvents.apply(c, {"delay": [0, 2]}, c.armies[0])
	ok(c.decree[0].left == 4, "colonels can slow a reform")
	CampaignEvents.apply(c, {"grant": "masses"}, c.armies[0])
	c.armies[1].steps = 1
	c._close_week()
	ok("masses" in c.armies[0].reforms and not "masses" in c.armies[1].reforms, "a captured book can be drilled")
	CampaignEvents.apply(c, {"spread": true}, c.armies[0])
	ok("masses" in c.armies[1].reforms, "and sergeants can spread it")
	ok(not "masses" in Reforms.of(0), "but no decree brings it")


# --- Orders from the Emperor ------------------------------------------------

func test_orders_open_one_after_another_and_reward() -> void:
	var c := _campaign()
	ok(Orders.open_on(c, 0) == "inn" and c.can_answer("inn") and not c.can_answer("danube"), "only the first order of a road is open")
	var w: float = c.will[0]
	ok(c.answer_order("inn", 1) and c.promises.inn.due == 3, "sooner means three weeks, not five")
	ok(not c.answer_order("inn", 0), "one answer")
	c.will[0] = 50.0
	c.take("salzburg", 0)
	var had: float = c.will[0]
	c.check_orders()
	ok("inn" in c.deeds and c.will[0] == had + 7.0 and c.laurels == [["inn", "early"]], "the promise is kept")
	var light: Dictionary = c.armies[1].regiments[4]
	ok(c.armies[1].boons(light, false).get("aim", 1.0) > 1.07, "both armies have the reward")
	ok(Orders.open_on(c, 0) == "danube", "the next order opens")
	c = Campaign.from_dict(c.to_dict())
	ok(c.armies[1].boons(light, false).get("aim", 1.0) > 1.07 and c.deeds == ["inn"], "it survives saving")
	ok(w == 100.0, "and starts at full will")


func test_orders_can_be_broken_or_refused() -> void:
	var c := _campaign()
	c.answer_order("trieste", 1)
	for i in 3:
		ok(c.promises.has("trieste"), "week %d: still time" % i)
		c._close_week()
	ok(c.broken == ["trieste"] and c.will[0] < 93.0, "a broken promise costs will: %s" % c.will[0])
	c.answer_order("trieste", 0)
	c.laurels.clear()
	c.promises.clear()
	c.take("trieste", 0)
	c.check_orders()
	ok("trieste" in c.deeds and c.laurels[0][1] == "done", "the deed still earns its reward later")
	var w: float = c.will[0]
	ok(c.answer_order("blood", 2) and c.will[0] == w - 4.0 and Orders.open_on(c, 2) == "school", "refusing costs will and opens the next")
	ok(not "blood" in c.deeds, "and earns nothing")


func test_every_order_can_be_carried_out() -> void:
	var c := _campaign()
	for a in c.side_armies(1):
		a.at = "brunn" if a == c.armies[2] else ""
	for t in Campaign.TOWNS:
		if t != "brunn":
			c.owner[t] = 0
	c.armies[0].at = "vienna"
	c.armies[1].at = "graz"
	c.armies[0].reforms = ["skirmish", "officers"]
	c.armies[1].reforms = ["skirmish"]
	c.armies[0].fight = {"week": 0, "won": true, "holding": true}
	c.armies[0].wins = 2
	for i in 5:
		c.armies[1].regiments[i % 2].honors.append("Raab")
	for r in c.armies[1].regiments:
		r.xp = 0.8
	c.check_orders()
	ok(c.deeds.size() == Orders.LIST.values().filter(func(o): return o.get("side", 0) == 0).size(), "all of them: %s" % [c.deeds])
	ok("officers" in c.armies[1].reforms, "the armies share their reforms")
	ok(c.armies[1].regiments[0].get("guard", false) and c.armies[1].regiments[0].marks.steel > 1.09, "the most honored regiment joins the Guard")
	ok(c.stragglers(0) == 0.02 and c.stragglers(1) == 0.04 and c.raw(0) > 0.4, "state rewards work")
	c.grant(0, "remounts")
	c.grant(0, "horse_teams")
	c._drill(c.armies[0])
	ok(c.to_drill(c.armies[0]).is_empty(), "two reforms in one week")
	var plain := _campaign()
	plain.pending = {"att": 1, "def": 2, "at": "linz", "from": "passau"}
	c.pending = plain.pending.duplicate()
	ok(c.open_battle().unit(7).boon("load") > plain.open_battle().unit(7).boon("load") + 0.09, "the arsenal reaches the battle")


# --- The Confederation of the Rhine ------------------------------------------

func _rhine() -> Campaign:
	var c := Campaign.begin("saint_hilaire", 7)
	c.seen = CampaignEvents.LIST.keys()
	return c


func test_courts_send_their_divisions() -> void:
	var c := _rhine()
	ok(c.courts.size() == 3 and c.own_armies(0).size() == 2, "three courts, two armies of our own")
	for id in Courts.LIST:
		var a := Courts.division(c, id)
		ok(a.side == 0 and a.regiments.size() == 9 and a.men() > 1500, "%s sends a division" % id)
		ok(a.regiments[0].uniform.left(2) == {"bavaria": "ba", "wurttemberg": "wu", "saxony": "sa"}[id], "%s wears its own coat" % id)
		ok(Nations.of(a.regiments[0].uniform) >= 2, "%s has its own character" % id)
		ok(Courts.stance(c, id) == 0, "%s starts loyal" % id)
	var names := {}
	for a in c.armies:
		for r in a.regiments:
			ok(not names.has(r.name) or "att" in r.name, "one regiment, one place: %s" % r.name)
			names[r.name] = true
	ok(Courts.division(c, "saxony").at == "", "the Saxons are still on the march")
	for i in 3:
		Courts.week(c)
	ok(_campaign().courts.is_empty() and _campaign().ending() != "", "a campaign without courts still works")


func test_trust_follows_its_reasons() -> void:
	var c := _rhine()
	var sum := 0
	for r in Courts.reasons(c, "bavaria"):
		sum += r[1]
	ok(is_equal_approx(sum, Courts.heading(c, "bavaria")), "the screen shows the whole sum")
	var calm := Courts.heading(c, "bavaria")
	c.will = [50.0, 90.0]
	ok(Courts.heading(c, "bavaria") < calm, "a losing France is trusted less")
	c.will = [100.0, 100.0]
	Courts.set_levy(c, "bavaria", 2)
	ok(Courts.heading(c, "bavaria") == calm - 14, "a heavy levy costs trust")
	ok(Courts.recruits(c, "bavaria") > 130, "and brings more recruits")
	c.courts.bavaria.levy = 1
	c.owner.munich = 1
	ok(Courts.heading(c, "bavaria") == calm - 8, "a lost town costs trust")
	c.courts.bavaria.trust = 90.0
	var before := Courts.heading(c, "bavaria")
	Courts.week(c)
	ok(c.courts.bavaria.trust < 90.0 and c.courts.bavaria.trust > before, "trust moves part of the way each week")


func test_a_wavering_court_holds_back() -> void:
	var c := _rhine()
	var a := Courts.division(c, "bavaria")
	a.at = "passau"
	c.armies[3].at = "krems"
	c.owner.linz = 1
	ok(c.can_march(a, "linz") > 0, "a loyal division marches on the enemy")
	c.courts.bavaria.trust = 35.0
	ok(c.can_march(a, "linz") == 0 and Courts.refuses(c, a, "linz") != "", "an uneasy one does not")
	ok(c.can_march(a, "landshut") > 0, "it still moves on friendly ground")
	ok(Courts.recruits(c, "bavaria") == 65, "half its recruits stay home")
	c.courts.bavaria.trust = 20.0
	ok(c.can_march(a, "landshut") == 0 and Courts.recruits(c, "bavaria") == 0, "a court that holds back does neither")


func test_promises_are_kept_or_broken() -> void:
	var c := _rhine()
	ok(Courts.act(c, "bavaria", "promise") and not Courts.act(c, "bavaria", "promise"), "one promise")
	c.owner.salzburg = 0
	Courts.week(c)
	ok(c.courts.bavaria.promise == "kept", "Salzburg fell in time")
	c = _rhine()
	Courts.act(c, "saxony", "promise")
	c.owner.budweis = 1
	c.week = c.courts.saxony.due
	var was: float = c.courts.saxony.trust
	Courts.week(c)
	ok(c.courts.saxony.promise == "broken" and c.courts.saxony.trust < was - 11.0, "a broken promise hurts")
	c = _rhine()
	var calm := Courts.heading(c, "bavaria")
	Courts.act(c, "wurttemberg", "promise")
	ok(c.courts.wurttemberg.promise == "kept" and Courts.heading(c, "bavaria") < calm - 13.0, "Ulm for one king is a loss for the other")


func test_letters_and_threats() -> void:
	var c := _rhine()
	c.courts.bavaria.trust = 40.0
	ok(Courts.act(c, "bavaria", "letter") and c.will[0] == 96.0 and c.courts.bavaria.trust > 46.0, "a letter costs will and wins trust")
	ok(not Courts.act(c, "bavaria", "letter"), "not twice in a row")
	var calm := Courts.heading(c, "saxony")
	ok(Courts.act(c, "saxony", "threat") and Courts.heading(c, "saxony") > calm, "fear works at once")
	for i in 4:
		Courts.week(c)
	ok(Courts.reasons(c, "saxony").any(func(r): return r[1] == Courts.GRUDGE) and c.courts.saxony.fear == 0, "the grudge stays")


func test_a_court_changes_sides_and_returns() -> void:
	var c := _rhine()
	var a := Courts.division(c, "bavaria")
	c.will = [20.0, 95.0]
	c.courts.bavaria.levy = 2
	c.courts.bavaria.trust = 5.0
	Courts.week(c)
	Courts.week(c)
	ok(a.side == 0 and c.courts.bavaria.talks == 2, "two weeks of talks come first")
	Courts.week(c)
	ok(a.side == 1 and c.owner[a.at] == 1 and Courts.stance(c, "bavaria") == 3, "then it signs with Austria, where it stands")
	ok(c.will[0] <= 12.0 and a in c.side_armies(1) and not a in c.own_armies(0), "France feels it")
	ok("Bavaria" in c.ending(), "the ending tells it")
	ok(not Courts.act(c, "bavaria", "letter") and not Courts.act(c, "bavaria", "back"), "a losing France cannot buy it back")
	a.at = "passau"
	c.owner.passau = 1
	c.will = [90.0, 40.0]
	ok(Courts.act(c, "bavaria", "back") and a.side == 0 and c.owner.passau == 0, "a winning one can")


func test_courts_are_saved() -> void:
	var c := _rhine()
	Courts.act(c, "bavaria", "promise")
	c.courts.saxony.trust = 33.0
	var d: Dictionary = JSON.parse_string(JSON.stringify(c.to_dict()))
	var e := Campaign.from_dict(d)
	ok(e.courts.bavaria.promise == "given" and e.courts.saxony.trust == 33.0, "trust and promises come back")
	ok(Courts.division(e, "saxony") != null and Courts.division(e, "saxony").arrives, "and so do the divisions")
	d.erase("courts")
	ok(Campaign.from_dict(d).courts.is_empty(), "an old save loads without courts")


func test_a_german_division_fights() -> void:
	var c := _rhine()
	var a := Courts.division(c, "saxony")
	a.at = "linz"
	c.armies[3].at = "krems"
	c.pending = {"att": c.armies.find(a), "def": 3, "at": "krems", "from": "linz"}
	var b := c.open_battle()
	var mine := b.units.filter(func(u): return u.side == 0)
	ok(mine.size() == 9 and mine.all(func(u): return u.uniform.left(2) == "sa"), "the Saxons take the field")
	for u in mine:
		ok((u.arm == Formations.Arm.ARTILLERY) == ("gun" in u.uniform), "%s has the coat of its arm" % u.name)
	for i in 600:
		b.step()
	ok(b.time > 59.0, "a minute passes")


# --- Austria ----------------------------------------------------------------

func test_austria_moves_first_and_france_answers() -> void:
	var c := Campaign.begin("charles", 7, true, 1)
	ok(c.own_armies(1).size() == 5, "five corps of its own")
	ok(c.own_armies(1).all(func(a): return a.regiments.all(func(r): return r.colonel.get("name", "") in Leaders.FAMILY_AUSTRIA)), "Austrian colonels")
	ok(absf(c.own_armies(1)[0].nation.get("order", 1.0) - Campaign.NATIONS[1].boons.get("order", 1.0) * 1.10) < 0.001, "the commander touches every corps")
	var corps := c.army_at("salzburg")
	ok(c.can_march(corps, "munich") > 0, "a corps may march")
	ok(Campaign.neighbors(c.armies[0].at).all(func(t): return c.can_march(c.armies[0], t) == 0), "the French may not, yet")
	c.event = {}
	c.end_week()
	ok(c.queue.all(func(i): return c.armies[i].side == 0) and not c.queue.is_empty(), "then the French move")


func test_an_austrian_battle_is_fought_from_the_north() -> void:
	var c := Campaign.begin("john", 3, true, 1)
	var foe: CampaignArmy = c.armies[0]
	var mine: CampaignArmy = c.army_at("salzburg")
	foe.at = "munich"
	var man := mine.men()
	ok(c.march(mine, "munich") == "battle", "the attack starts a battle")
	var b := c.open_battle()
	ok(b.player == 1 and b.ai.size() == 1 and b.ai[0].side == 0, "the computer leads the French")
	ok(not b.groups.is_empty() and b.units.filter(func(r): return r.side == 1).size() > 5, "the player has regiments")
	b.call_play(1, Playbook.of(1)[0], [])
	ok(b.current_play(1) != null, "an Austrian disposition can be ordered")
	b.end_play(1)
	var copy := Battle.from_dict(b.to_dict())
	ok(copy.player == 1, "a saved battle remembers the side")
	b.concede(1)
	ok(b.winner == 0, "leaving the field loses it")
	var r := c.resolve(b)
	ok(r.winner == 0 and not r.rows.is_empty() and r.rows[0].name in mine.regiments.map(func(x): return x.name), "the report lists our corps")
	ok(mine.men() <= man and mine.at != "munich", "and it falls back")


func test_every_austrian_order_can_be_carried_out() -> void:
	var c := Campaign.begin("charles", 5, true, 1)
	c.event = {}
	var all := Orders.LIST.keys().filter(func(id): return Orders.LIST[id].get("side", 0) == 1 and Orders.LIST[id].get("war", "1809") == "1809")
	ok(all.size() == 12 and range(3).all(func(k): return Orders.on(k, 1).size() == 4), "twelve orders on three roads")
	ok(c.answer_order("au_munich", 1), "an order can be promised")
	ok(not c.can_answer("inn"), "a French order cannot")
	c.will[1] = 70.0
	var will: float = c.will[1]
	c.owner.munich = 1
	c.check_orders()
	ok("au_munich" in c.deeds and c.will[1] > will, "and a kept word lifts Austria")
	for t in ["regensburg", "augsburg", "ulm", "udine", "innsbruck", "verona", "milan"]:
		c.owner[t] = 1
	for a in c.own_armies(1):
		a.reforms = ["live_fire"]
		a.at = a.home if a.at == "" else a.at
		for r in a.regiments:
			r.men = r.full
			r.honors = ["Aspern"]
	c.own_armies(1)[0].fight = {"week": 0, "won": true, "holding": true, "stood": true}
	for i in 5:
		c.check_orders()
	ok(all.all(func(id): return id in c.deeds), "all of them: %s" % [c.deeds])
	ok(c.own_armies(1).any(func(a): return a.regiments.any(func(r): return r.get("guard", false))), "a regiment of grenadiers")
	ok(c.stragglers(1) < Campaign.begin("charles", 5, true, 1).stragglers(1) and c.stragglers(0) == Campaign.begin("friant", 5).stragglers(0), "state rewards help Austria alone")


func test_austrian_events_can_all_be_answered() -> void:
	var all := CampaignEvents.LIST.keys().filter(func(id): return CampaignEvents.LIST[id].get("side", 0) == 1)
	for id in all:
		for k in CampaignEvents.LIST[id].choices.size():
			var c := Campaign.begin("charles", 11, true, 1)
			c.decree[1] = {"id": "live_fire", "left": 2}
			c.own_armies(1)[0].reforms = ["massed_guns"]
			c.own_armies(1)[0].fight = {"week": 0, "won": true, "stood": true}
			c.event = {"id": id, "army": 2, "reg": "1st Line", "court": "bavaria"}
			ok(not "%" in CampaignEvents.text(c).replace("%%", ""), "%s has a whole text" % id)
			CampaignEvents.answer(c, k)
			ok(c.event.is_empty(), "%s takes answer %d" % [id, k])
			if id == "au_envoy" and k == 0:
				ok(c.result() == 1, "signing ends the war")
	for s in 12:
		for side in 2:
			var c := Campaign.begin("charles" if side == 1 else "friant", s, true, side)
			c.week = 3 + s
			CampaignEvents.draw(c)
			ok(c.event.is_empty() or CampaignEvents.LIST[c.event.id].get("side", 0) == side, "each side draws its own events")


func test_austria_can_win_a_court_over() -> void:
	var c := Campaign.begin("charles", 9, true, 1)
	c.event = {}
	var before := Courts.heading(c, "bavaria")
	var will: float = c.will[1]
	ok(Courts.block(c, "bavaria", "offer") == "" and Courts.act(c, "bavaria", "offer"), "an offer can be made")
	ok(Courts.heading(c, "bavaria") < before and c.will[1] < will, "it lowers trust in France, at a price")
	ok(not Courts.act(c, "bavaria", "offer"), "only once")
	ok(Courts.act(c, "saxony", "silver") and not Courts.act(c, "saxony", "silver"), "silver needs a rest between chests")
	ok(Courts.act(c, "saxony", "appeal") and not Courts.act(c, "saxony", "appeal"), "an appeal works once")
	c.courts.saxony.trust = 1.0
	for i in 8:
		c.courts.saxony.trust = 1.0
		Courts.week(c)
	ok(c.courts.saxony.left and Courts.division(c, "saxony").side == 1, "a court without trust signs with Austria")
	ok(Courts.division(c, "saxony") in c.side_armies(1) and Courts.words(c, "saxony").is_empty(), "and its division is ours")


func test_austria_wins_and_loses() -> void:
	var c := Campaign.begin("john", 2, true, 1)
	c.will[0] = 0.0
	ok(c.result() == 1 and "Paris" in c.ending(), "a tired France loses")
	c = Campaign.begin("john", 2, true, 1)
	c.week = Campaign.WEEKS
	ok(c.result() == 1 and "never fell" in c.ending(), "Vienna held until the truce")
	c.owner.vienna = 0
	ok(c.result() == 0 and "dictates" in c.ending(), "or not")


func test_an_austrian_campaign_is_saved() -> void:
	var c := Campaign.begin("new_chief", 21, true, 1)
	Courts.act(c, "wurttemberg", "offer")
	var d := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	ok(d.player == 1 and d.chief.name == c.chief.name and d.courts.wurttemberg.offer, "side, commander and offers are kept")
	ok(is_equal_approx(d.own_armies(1)[0].nation.get("order", 1.0), c.own_armies(1)[0].nation.get("order", 1.0)), "the commander still helps after a load")
	var old := Campaign.begin("friant", 4).to_dict()
	old.erase("player")
	old.erase("chief")
	for id in old.courts:
		for k in ["offer", "paid", "stir", "stirred"]:
			old.courts[id].erase(k)
	var e := Campaign.from_dict(old)
	Courts.week(e)
	ok(e.player == 0, "an old save is a French campaign")


func test_the_line_can_skirmish_once_the_third_rank_learns() -> void:
	var c := Campaign.begin("charles", 8, true, 1)
	var a: CampaignArmy = c.army_at("salzburg")
	c.armies[0].at = "munich"
	a.reforms = ["third_rank"]
	c.march(a, "munich")
	var b := c.open_battle()
	ok(b.units.filter(func(r): return r.side == 1 and r.arm == Formations.Arm.LINE_INFANTRY).all(func(r): return Formations.Form.SKIRMISH in r.forms()), "white coats in open order")


# --- The war of 1747 --------------------------------------------------------

func _dutch(s := 5) -> Campaign:
	var c := Campaign.begin_1747(s)
	c.event = {}
	return c


func test_only_one_war_is_on_the_table() -> void:
	var c := _dutch()
	ok(Campaign.TOWNS.has("breda") and not Campaign.TOWNS.has("vienna"), "the Low Countries")
	ok(c.player == 1 and c.side_armies(0).size() == 4 and c.own_armies(1).size() == 4, "eight armies")
	ok(Orders.any(c) and c.courts.is_empty(), "instructions from The Hague, and no Confederation yet")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(c.to_dict()))
	var old := Campaign.begin("friant", 3)
	ok(Campaign.TOWNS.has("vienna") and Orders.any(old) and old.purse.is_empty(), "1809 comes back whole")
	var d := Campaign.from_dict(kept)
	ok(Campaign.TOWNS.has("breda") and d.date() == "17 April 1747", "a save puts its own war on the table")
	ok(d.armies[4].state == "nl" and d.armies[4].at == "breda", "the armies stand where they stood")
	Campaign.use("1809")


func test_the_map_of_1747_is_whole() -> void:
	var c := _dutch()
	var flags := {}
	for t in Campaign.TOWNS:
		var w: Dictionary = Campaign.TOWNS[t]
		ok(not Campaign.neighbors(t).is_empty(), t + " has a road")
		ok(not History.place(t).text.is_empty(), t + " has a page of history")
		ok(w.side == Wars.NEUTRAL or Ground.AT.has(t), t + " has ground")
		ok(FileAccess.file_exists("res://assets/art/trees_%s.png" % w.region), "the countryside is drawn")
	for page in [History.war()] + Campaign.TOWNS.keys().map(History.place):
		for w in page.words:
			ok(w.size() == 2 and w[1].length() > 8, "every quotation has a speaker")
	for a in c.armies:
		for r in a.regiments:
			ok(FileAccess.file_exists("res://assets/art/%s.png" % r.uniform), r.uniform + " is drawn")
		flags[a.state] = true
	ok(flags.size() == 4, "four flags")
	Campaign.use("1809")


func test_neutral_places_stay_neutral() -> void:
	var c := _dutch()
	var a: CampaignArmy = c.own_armies(1)[3]
	a.at = "aachen"
	ok(c.can_march(a, "frankfurt") == 0, "no army enters Frankfurt")
	for i in 8:
		c.end_week()
		while c.foes_move:
			c.next_step()
			if not c.pending.is_empty():
				c.leave_it()
		c.event = {}
	ok(c.owner.kassel == Wars.NEUTRAL and c.owner.frankfurt == Wars.NEUTRAL, "and nobody took one")
	Campaign.use("1809")


func test_a_hired_regiment_comes_fights_and_goes_home() -> void:
	var c := _dutch()
	var a: CampaignArmy = c.own_armies(1)[0]
	var n := a.regiments.size()
	var gold: int = c.purse.gold
	ok(Purse.hire(c, "mansbach", a) and c.purse.gold == gold - Purse.CORPS.mansbach.levy, "the levy money is paid at once")
	ok(a.regiments.size() == n and not Purse.hire(c, "mansbach", a), "it needs a week on the road, and is hired only once")
	Purse.week(c)
	ok(a.regiments.size() == n + 1 and a.regiments[-1].hired == "mansbach" and a.regiments[-1].uniform == "hk_line", "then it joins")
	var d := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	ok(Purse.regiment(d, Purse.contract(d, "mansbach")).get("name", "") == "Mansbach", "a save keeps the contract")
	var r := Purse.regiment(c, Purse.contract(c, "mansbach"))
	r.men -= 200
	r.lost += 200
	gold = c.purse.gold
	var due := Purse.due(c)
	Purse.week(c)
	ok(c.purse.gold == gold + Purse.income(c) - due - 10, "200 dead men cost 10,000 guilders")
	ok(r.men == r.full - 100, "the landgrave sends a man for every second one")
	for i in Purse.TERM:
		Purse.week(c)
	ok(a.regiments.size() == n and c.purse.home.has("mansbach"), "after its term it marches home")
	r.xp = 0.9
	Purse.hire(c, "mansbach", a)
	Purse.week(c)
	ok(a.regiments[-1].name == "Mansbach" and a.regiments[-1].xp > 0.7, "hired again, it is the same regiment")
	Campaign.use("1809")


func test_an_unpaid_regiment_leaves() -> void:
	var c := _dutch()
	var a: CampaignArmy = c.own_armies(1)[0]
	Purse.hire(c, "donop", a)
	Purse.week(c)
	var n := a.regiments.size()
	c.purse.gold = -500
	Purse.week(c)
	ok(a.regiments[-1].get("sulks", false) and a.boons(a.regiments[-1]).nerve > 1.0, "it loses heart")
	ok(a.regiments.size() == n, "it waits one week")
	c.purse.gold = -500
	Purse.week(c)
	ok(a.regiments.size() == n - 1 and c.purse.arrears > 0, "then it goes, and the landgrave remembers the sum")
	c.purse.gold = 1000
	ok(Purse.levy(c, "donop") > Purse.CORPS.donop.levy, "which he adds to the next price")
	Campaign.use("1809")


func test_two_guests_fill_an_army() -> void:
	var c := _dutch()
	c.purse.gold = 1000
	var a: CampaignArmy = c.own_armies(1)[0]
	ok(Purse.hire(c, "donop", a) and Purse.hire(c, "mansbach", a), "two regiments find room")
	ok(not a in Purse.hosts(c) and not Purse.hire(c, "dragoons", a), "a third does not")
	Campaign.use("1809")


func test_loans_come_back() -> void:
	var c := _dutch()
	var gold: int = c.purse.gold
	ok(Purse.borrow(c, 100) and c.purse.gold == gold + 100 and Purse.debt(c) == 115, "100 now is 115 later")
	var trust: float = c.purse.credit
	for i in Purse.LOAN_WEEKS:
		Purse.week(c)
	ok(Purse.debt(c) == 0 and c.purse.credit > trust, "paid on time, and trusted more")
	Purse.borrow(c, 200)
	trust = c.purse.credit
	var will: float = c.will[1]
	c.purse.gold = -500
	Purse.week(c)
	ok(c.purse.credit < trust - 10.0 and c.will[1] < will and Purse.debt(c) > 200, "a missed payment costs trust and will, and the debt grows")
	c.purse.credit = 20.0
	ok(not Purse.borrow(c, 100), "without trust nobody lends")
	Campaign.use("1809")


func test_tax_and_recruits() -> void:
	var c := _dutch()
	var gold: int = c.purse.gold
	ok(Purse.tax(c) and c.purse.gold == gold + Purse.TAX and c.will[1] < 100.0, "a war tax trades will for money")
	ok(not Purse.tax(c), "not twice in a month")
	var a: CampaignArmy = c.own_armies(1)[1]
	a.thin(0.3)
	var men := a.men()
	ok(Purse.recruit(c, a), "recruits can be bought")
	a.settle()
	ok(a.men() > men, "and they fill the ranks")
	var earns := Purse.income(c)
	c.owner.rotterdam = 0
	ok(Purse.income(c) == earns - Campaign.TOWNS.rotterdam.tax, "a lost town pays no more")
	Campaign.use("1809")


func test_events_and_reforms_of_1747() -> void:
	var c := _dutch()
	for id in CampaignEvents.book():
		var e: Dictionary = CampaignEvents.book()[id]
		ok(Wars.fits(e), id + " belongs to this war")
		for i in e.choices.size():
			var d := _bank(i + 2) if id.begins_with("ff_") else _dutch(i + 2)
			d.event = {"id": id, "army": 4, "reg": d.armies[4].regiments[0].name}
			ok(CampaignEvents.text(d) != "", id + " has words")
			CampaignEvents.answer(d, i)
			ok(d.event.is_empty(), "%s takes answer %d" % [id, i])
	c = _dutch()
	ok(Reforms.of(1).size() == 6 and Reforms.of(0).size() == 3, "each side has its reforms")
	ok(c.start_reform("platoons"), "a decree can be signed")
	Campaign.use("1809")


func test_a_battle_of_1747() -> void:
	var c := _dutch()
	var a: CampaignArmy = c.army_at("maastricht")
	Purse.hire(c, "mansbach", a)
	Purse.week(c)
	c.armies[2].at = "liege"
	ok(c.march(a, "liege") == "battle", "an attack on Liège")
	var b := c.open_battle()
	ok(b.player == 1 and b.units.any(func(r): return r.uniform == "hk_line"), "the Hessians are on the field")
	for r in b.units:
		ok(b.terrain.inside(r.pos) if b.terrain.has_method("inside") else r.pos.x > 0.0 and r.pos.y > 0.0, "every regiment has a place")
	for i in range(1, b.units.size()):
		for j in i:
			ok(b.units[i].pos.distance_to(b.units[j].pos) > 25.0, "%s does not stand on %s" % [b.units[i].name, b.units[j].name])
	b.concede(0)
	var report: Dictionary = c.resolve(b)
	ok(report.winner == 1 and c.owner.liege == 1, "the town changes hands")
	Campaign.use("1809")


func test_the_dutch_war_ends() -> void:
	var c := _dutch()
	c.week = Campaign.WEEKS
	ok(c.result() == 1 and "Maastricht stands" in c.ending(), "Maastricht held")
	c.owner.maastricht = 0
	ok(c.result() == 0, "or lost")
	Campaign.use("1809")


func test_france_marches_on_after_a_victory_and_austria_does_not() -> void:
	for side in 2:
		var c := Campaign.begin("friant", 5)
		c.event = {}
		var a: CampaignArmy = c.own_armies(side)[0]
		var foe: CampaignArmy = c.own_armies(1 - side)[0]
		for x: CampaignArmy in c.armies:
			if x != a and x != foe and x.side != 2:
				x.at = ""
		foe.at = "linz"
		a.at = "krems"
		a.steps = 1
		c.pending = {"att": c.armies.find(a), "def": c.armies.find(foe), "at": "linz", "from": "krems"}
		var b := c.open_battle()
		var before: float = c.temper[0]
		b.concede(1 - side)
		c.resolve(b)
		ok(a.at == "linz" and a.steps == (1 if side == 0 else 2), "side %d has %d steps behind it" % [side, a.steps])
		if side == 0:
			ok(c.temper[0] > before, "a victory lifts the élan")
			ok(foe.away <= 1, "a broken Austrian corps gathers in a week")


func test_an_austrian_corps_digs_in_and_leaves_its_ditches_behind() -> void:
	var c := Campaign.begin("charles", 5, true, 1)
	var a: CampaignArmy = c.own_armies(1)[0]
	var french: CampaignArmy = c.own_armies(0)[0]
	var before := c.odds(french, a, a.at)
	Temper.week(c)
	Temper.week(c)
	Temper.week(c)
	ok(a.dug == Temper.DUG_TOP and french.dug == 0, "two weeks, and never the French")
	ok(c.odds(french, a, a.at) < before, "the odds know it")
	for t in Campaign.neighbors(a.at):
		if c.army_at(t) == null and c.can_march(a, t):
			c.march(a, t)
			break
	ok(a.dug == 0, "a corps that marches has no ditches")


func test_the_gauge_of_each_state() -> void:
	var c := Campaign.begin("friant", 5)
	Temper.tilt(c, 0, -9.0)
	ok(c.temper[0] == 0.0, "élan has a floor")
	var will: float = c.will[0]
	Temper.week(c)
	ok(c.will[0] < will, "Paris loses heart without it")
	ok(Temper.block(c, 0, "bulletin") != "" and not Temper.act(c, 0, "bulletin"), "no bulletin without élan")
	c.temper[0] = 5.0
	Temper.share(c)
	var a: CampaignArmy = c.own_armies(0)[0]
	ok(a.boons(a.regiments[0]).get("steel", 1.0) > 1.04, "it reaches the regiments")
	will = c.will[0]
	ok(Temper.act(c, 0, "bulletin") and c.will[0] > will and c.temper[0] == 3.0, "a bulletin")
	ok(not Temper.act(c, 0, "bulletin"), "but not two")
	ok(Temper.act(c, 0, "night") and c.night, "a night march")
	var d := Campaign.begin("charles", 5, true, 1)
	d.temper[1] = 0.0
	var corps: CampaignArmy = d.own_armies(1)[0]
	corps.steps = 1
	corps.tired = 0
	ok(Campaign.neighbors(corps.at).all(func(t): return not d.can_march(corps, t)), "without order there is no forced march")
	d.temper[1] = 5.0
	d.own_armies(1)[1].dug = 0
	ok(Temper.act(d, 1, "redoubts") and d.own_armies(1)[1].dug == 2, "redoubts")
	var e := Campaign.from_dict(d.to_dict())
	ok(e.temper == d.temper and e.acted == d.acted and e.own_armies(1)[1].dug == 2, "all of it is saved")


func test_the_dutch_open_the_sluices() -> void:
	var c := _dutch()
	var t: String = Temper.wet(c)[0]
	var tax := Purse.income(c)
	var gold: int = c.purse.gold
	ok(Temper.act(c, 1, "sluices", t) and c.flooded.has(t) and c.purse.gold < gold, "%s is flooded" % t)
	ok(Purse.income(c) < tax, "and pays no more taxes")
	var a: CampaignArmy = c.own_armies(0)[0]
	var own: CampaignArmy = c.own_armies(1)[0]
	for x in c.armies:
		if x.at == t:
			x.at = ""
	var next: String = Campaign.neighbors(t)[0]
	a.at = next
	a.steps = 0
	ok(not c.can_march(a, t), "the French cannot march in")
	a.at = "liege"
	own.at = next
	own.steps = 0
	ok(c.can_march(own, t), "the Dutch can")
	for i in Temper.FLOOD:
		Temper.week(c)
	ok(c.flooded.is_empty() and not t in Temper.wet(c), "the water falls, and does not come twice")
	c.temper[1] = 5.0
	ok(Temper.boons(c, 1).nerve < 1.0, "Orange steadies the men")
	c.temper[1] = -5.0
	ok(Temper.taxes(c) == 10 and Temper.boons(c, 1).nerve > 1.0, "the regents bring money")
	Campaign.use("1809")


func test_the_hague_has_twelve_instructions() -> void:
	var c := _dutch()
	ok(Orders.any(c) and range(3).all(func(k): return Orders.on(k, 1).size() == 4), "three roads of four")
	c.week = 6
	c.drowned = ["sluis", "hulst"]
	c.purse.credit = 90.0
	c.purse.gold = 400
	c.temper[1] = 5.0
	c.purse.hired = [{"id": "mansbach", "here": true, "army": 0}, {"id": "donop", "here": true, "army": 0}]
	for t in ["antwerp", "namur", "liege"]:
		c.owner[t] = 1
	for a in c.own_armies(1):
		a.reforms = ["live_fire"]
		for r in a.regiments:
			r.honors = ["Lauffeld"]
	c.own_armies(1)[0].fight = {"week": 0, "won": true, "holding": true, "stood": true}
	c.own_armies(1)[0].wins = 1
	for i in 6:
		c.check_orders()
	var all := Orders.LIST.keys().filter(func(id): return Orders.LIST[id].get("war", "") == "1747")
	ok(all.size() == 12 and all.all(func(id): return id in c.deeds), "all can be done: %s" % [c.deeds])
	Campaign.use("1809")


func test_a_word_of_command() -> void:
	var b := Scenarios.start(Scenarios.LIST.keys()[0], 3)
	var foot: Regiment = b.units.filter(func(r): return r.side == 0 and r.arm == Formations.Arm.LINE_INFANTRY)[0]
	var cold := foot.boon("steel")
	ok(Temper.voice(b, 0) == "fr" and Temper.voice(b, 1) == "au", "each side has its own")
	var who := b.order_cry(0)
	ok(foot in who and foot.boon("steel") > cold * 1.2 and b.cries[0] == 1, "the foot hears it")
	ok(b.order_cry(0).is_empty(), "the next must wait")
	var copy := Battle.from_dict(b.to_dict())
	ok(copy.cries == b.cries and copy.unit(foot.id).cry == foot.cry, "it is saved")
	var tired := foot.fatigue
	b.time += 41.0
	b._hush(foot)
	ok(foot.cry.is_empty() and foot.fatigue > tired, "it ends, and the men are tired")
	b.time += 60.0
	ok(not b.order_cry(0).is_empty() and not b.can_cry(0), "twice in a battle")
	for id in Temper.CRIES:
		ok(Temper.CRIES[id].arms.size() > 0 and Temper.CRIES[id].text != "", id)


func test_austrian_batteries_have_more_guns() -> void:
	var c := Campaign.begin("friant", 5)
	var fr: Dictionary = c.own_armies(0)[0].regiments.filter(func(r): return r.arm == Formations.Arm.ARTILLERY)[0]
	var au: Dictionary = c.own_armies(1)[0].regiments.filter(func(r): return r.arm == Formations.Arm.ARTILLERY)[0]
	ok(au.full > fr.full, "%d and %d men" % [au.full, fr.full])
	ok(Nations.boon(Nations.of("au_gun"), Formations.Arm.ARTILLERY, "aim") < Nations.boon(Nations.of("fr_gun"), Formations.Arm.ARTILLERY, "aim"), "with a lighter punch")


func _bank(at := 5) -> Campaign:
	var c := Campaign.begin_frankfurt(at)
	c.event = {}
	return c


func test_the_banker_lends() -> void:
	var c := _bank()
	var a := Banker.corps(c)
	ok(c.leads(a) and c.mine() == [a] and c.seat() == 2 and a.at == "frankfurt", "one corps, at home")
	ok(c.side_armies(0).size() == 4 and c.side_armies(1).size() == 4, "the corps and the raiders are no part of the two sides")
	ok(Banker.lend(c, "gb", 80) == "signed" and c.bank.gold == Banker.START - 80, "the silver leaves the chest")
	var t: Dictionary = c.bank.trains[0]
	var will: float = c.will[1]
	c.will[1] = 60.0
	t.at = t.to
	Banker._arrive(c, t)
	ok(c.bank.trains.is_empty() and c.bank.loans.size() == 1 and c.will[1] > 60.0, "the loan starts when it arrives, and London takes heart")
	c.will[1] = will
	var back := Campaign.from_dict(c.to_dict())
	ok(back.lead == "ff" and back.bank.loans.size() == 1 and Banker.wealth(back) == Banker.wealth(c), "it is all in the save")
	var l: Dictionary = c.bank.loans[0]
	var gold: int = c.bank.gold
	var due := Banker.called(l)
	ok(Banker.call_in(c, 0) and c.bank.gold == gold + due and due < l.owed and c.bank.loans.is_empty(), "a loan called in brings less")
	ok(c.will[1] < will, "and shakes London")
	ok(Banker.lend(c, "gb", 5000) == "", "nobody lends what is not there")
	Campaign.use("1809")


func test_silver_moves_and_the_corps_rides_along() -> void:
	var c := _bank()
	Banker.lend(c, "gb", 40)
	Banker.lend(c, "nl", 80)
	var a := Banker.corps(c)
	for i in 40:
		c.bank.moved = false
		a.steps = 0
		var s := Banker.road(c)
		if not s.is_empty():
			break
	ok(a.at != "frankfurt", "the corps left with the wagons")
	for t in c.bank.trains:
		ok(t.at != "frankfurt", "every train moves")
	ok(Banker.road(c).is_empty(), "only once a week")
	Campaign.use("1809")


func test_a_raid_is_a_real_battle() -> void:
	for win in [1, 0]:
		var c := _bank()
		Banker.lend(c, "nl", 80)
		var t: Dictionary = c.bank.trains[0]
		t.at = "aachen"
		var a := Banker.corps(c)
		a.at = "aachen"
		var b := Banker.band(c)
		Banker._muster(c, b, 0)
		c.bank.prey = t.id
		c.pending = {"att": c.armies.find(b), "def": c.armies.find(a), "at": "aachen", "from": "liege"}
		ok(Banker.raided(c) and c.can_fall_back(), "the player may leave the wagons")
		var f := c.open_battle()
		ok(f.units.size() == a.regiments.size() + b.regiments.size(), "both bands take the field")
		f.concede(1 - win)
		var free: float = c.will[2]
		c.resolve(f)
		ok(c.pending.is_empty() and c.bank.trains.size() == win, "the silver is safe" if win else "the silver is gone")
		ok((c.will[2] > free) == (win == 1), "the city hears of it")
	Campaign.use("1809")


func test_a_whole_war_for_frankfurt() -> void:
	var c := _bank(8)
	var guard := 0
	while c.result() < 0 and guard < 2000:
		guard += 1
		if not c.event.is_empty():
			CampaignEvents.answer(c, 0)
		elif not c.pending.is_empty():
			ok(c.leads(c.defender()), "only fights for the wagons ask the player") if Banker.raided(c) else null
			c.leave_it()
		elif c.foes_move:
			c.next_step()
		else:
			for id in Banker.COURTS:
				Banker.lend(c, id, 40)
			c.end_week()
	ok(c.result() >= 0 and guard < 2000, "the war ends")
	Campaign.use("1809")


func _kassel(at := 5) -> Campaign:
	var c := Campaign.begin_kassel(at)
	c.event = {}
	return c


func test_the_regent_rents_out_a_regiment() -> void:
	var c := _kassel()
	var a := Landgrave.corps(c)
	ok(c.leads(a) and c.mine() == [a] and c.seat() == 2 and a.regiments.size() == 10, "one corps, ten regiments")
	var o := Landgrave.offer(c, "donop", "gb")
	var gold: int = c.kassel.gold
	ok(Landgrave.rent(c, "donop", "gb") == "signed", "London signs")
	ok(c.kassel.gold == gold + o.levy and a.regiments.size() == 9, "and pays at once")
	var host: CampaignArmy = c.armies[Landgrave.deal(c, "donop").army]
	ok(host.general.id == "cumberland", "the Duke of Cumberland gets it")
	Landgrave.week(c)
	ok(host.regiments.any(func(r): return r.get("kassel", "") == "donop"), "it arrives")
	var back := Campaign.from_dict(c.to_dict())
	ok(back.lead == "hk" and back.kassel.deals.size() == 1 and back.will.size() == 3 and Landgrave.regiment(back, back.kassel.deals[0]).name == "Donop", "it is all in the save")
	var r := Landgrave.regiment(c, Landgrave.deal(c, "donop"))
	r.men -= 100
	r.lost += 100
	gold = c.kassel.gold
	var calm: float = c.will[2]
	Landgrave.week(c)
	ok(c.kassel.gold == gold + Landgrave.weekly(c) + 5 and c.will[2] < calm + Landgrave.CALM, "the dead are paid for, and mourned")
	for i in Landgrave.TERM:
		Landgrave.week(c)
	ok(c.kassel.deals.is_empty() and a.regiments.size() == 10, "it comes home")
	Campaign.use("1809")


func test_the_regent_may_ask_for_more() -> void:
	var said := {}
	for s in 30:
		var c := _kassel(s)
		c.rng.seed = s
		var o := Landgrave.offer(c, "grenadiers", "nl")
		var how := Landgrave.rent(c, "grenadiers", "nl", true)
		said[how] = true
		if how == "signed":
			ok(c.kassel.gold == Landgrave.START + roundi(o.levy * Landgrave.MORE), "a third more")
		else:
			ok(Landgrave.buyer_block(c, "nl") != "" and Landgrave._in_corps(c, "grenadiers").size() > 0, "the envoy has left")
	ok(said.has("signed") and said.has("refused"), "it goes both ways")
	var c := _kassel()
	for id in Landgrave.CORPS:
		Landgrave.rent(c, id, "nl")
		Landgrave.rent(c, id, "gb")
		Landgrave.rent(c, id, "ao")
	ok(Landgrave.corps(c).regiments.size() >= Landgrave.KEEP_BACK, "the corps keeps its last regiments")
	Campaign.use("1809")


func test_hessians_do_not_fight_hessians() -> void:
	var c := _kassel()
	Landgrave.rent(c, "kanitz", "fo")
	Landgrave.week(c)
	var h := Landgrave.deal(c, "kanitz")
	var saxe: CampaignArmy = c.armies[h.army]
	var a := Landgrave.corps(c)
	saxe.at = "liege"
	a.at = "maastricht"
	c.pending = {"att": c.armies.find(saxe), "def": c.armies.find(a), "at": "maastricht", "from": "liege"}
	Landgrave.clause(c)
	ok(Landgrave.concerned(c), "the player takes the field")
	var b := c.open_battle()
	ok(not b.units.any(func(r): return r.side == 0 and r.name == "Kanitz"), "Kanitz stays in camp")
	ok(Temper.voice(b, 1) == "hk", "the corps has its own word of command")
	b.concede(0)
	c.resolve(b)
	ok(Landgrave.regiment(c, Landgrave.deal(c, "kanitz")).men > 0, "and lives")
	Campaign.use("1809")


func test_allies_march_by_themselves_when_kassel_plays() -> void:
	var c := _kassel(8)
	var moved := false
	var guard := 0
	while c.result() < 0 and guard < 2000:
		guard += 1
		if not c.event.is_empty():
			CampaignEvents.answer(c, 0)
		elif not c.pending.is_empty():
			ok(Landgrave.concerned(c), "only battles with Hessians ask the player")
			c.leave_it()
		elif c.foes_move:
			var s := c.next_step()
			if not s.is_empty() and c.armies[s.army].side == 1:
				moved = true
				ok(not c.leads(c.armies[s.army]), "the corps waits for its orders")
		else:
			c.end_week()
	ok(moved and c.result() >= 0, "the war ends")
	ok(c.ending() != "" and Orders.any(c) == false, "with a verdict")
	Campaign.use("1809")


func test_the_verdict_on_the_regent() -> void:
	var c := _kassel()
	c.kassel.gold = 900
	c.week = Campaign.WEEKS
	ok(c.won(), "rich and whole")
	for r in Landgrave.corps(c).regiments:
		r.men = 100
	ok(not c.won(), "rich and empty")
	var d := _kassel()
	d.will[2] = 0.0
	ok(d.result() >= 0 and not d.won(), "without patience the war is over")
	ok(d.reform_price("hk_rods").gold > 0 and Reforms.of(2).size() == 6, "six reforms, paid in thalers")
	d.will[2] = 80.0
	d.kassel.gold = 200
	ok(d.start_reform("hk_rods") and d.kassel.gold < 200, "one is signed")
	Campaign.use("1809")


func test_landmarks_stand_where_they_should() -> void:
	var cells := {}
	for t in Landmarks.LIST:
		var l: Dictionary = Landmarks.LIST[t]
		cells[l.cell] = true
		ok(Wars.LIST.values().any(func(w): return w.towns.has(t)), "%s is a town on a map" % t)
		ok(ResourceLoader.exists("res://assets/art/landmark_%s.png" % t), "%s has its picture" % t)
		ok(l.cell >= 0 and l.cell < Landmarks.COLUMNS * Landmarks.ROWS and l.name != "" and l.note != "", "%s has a cell, a name and a story" % t)
	ok(cells.size() == Landmarks.LIST.size(), "no two landmarks share a picture")
	for holder in 2:
		var id := Ground.id_of("river", "danube", holder, "vienna") + ":vienna"
		var size := Scenarios.start(id, 3, true).terrain.size
		var at := Ground.town_at(id, size)
		ok(Ground.town_of(id) == "vienna", "the battlefield names its town")
		ok(not Rect2(Vector2.ZERO, size).has_point(at) and (at.y < 0.0) == (holder == 1), "the town lies behind the holder, off the field")
	# A save from before the landmarks has no town in its name. It must still open, and as the same field.
	var old := Ground.id_of("hill", "bavaria", 1, "ulm")
	ok(Ground.town_of(old) == "" and Ground.field(old).hills[0].pos == Ground.field(old + ":ulm").hills[0].pos, "an old battlefield is unchanged")


# --- Prussia, 1757 ----------------------------------------------------------

func _prussia(s := 5) -> Campaign:
	var c := Campaign.begin_1757(s)
	c.event = {}
	return c


func test_the_map_of_1757_is_whole() -> void:
	var c := _prussia()
	var flags := {}
	for t in Campaign.TOWNS:
		var w: Dictionary = Campaign.TOWNS[t]
		ok(not Campaign.neighbors(t).is_empty(), t + " has a road")
		ok(not History.place(t).text.is_empty(), t + " has a page of history")
		ok(Ground.AT.has(t), t + " has ground")
		ok(Region.ALL.has(w.region), t + " lies in a region")
		ok(FileAccess.file_exists("res://assets/art/trees_%s.png" % Region.ALL[w.region].get("sheets", w.region)), "the countryside is drawn")
	for page in [History.war()] + Campaign.TOWNS.keys().map(History.place):
		for w in page.words:
			ok(w.size() == 2 and w[1].length() > 8, "every quotation has a speaker")
	for a in c.armies:
		for r in a.regiments:
			ok(FileAccess.file_exists("res://assets/art/%s.png" % r.uniform), r.uniform + " is drawn")
		flags[a.state] = true
	ok(flags.size() == 4, "four flags: %s" % [flags.keys()])
	ok(Palette.side(1) == Palette.FRANCE, "Prussia wears the blue")
	Campaign.use("1809")
	ok(Palette.side(1) == Palette.AUSTRIA, "and Austria keeps its gold in 1809")


func test_the_king_rides() -> void:
	var c := _prussia()
	ok(c.armies[c.king].side == 1, "the King is with a Prussian army")
	var to: int = Temper.rides(c)[0]
	ok(Temper.act(c, 1, "ride", str(to)), "he rides over")
	ok(c.king == to and Temper.with_king(c, c.armies[to]), "and arrives")
	ok(Temper.block(c, 1, "ride") != "", "once a week")
	ok(not Temper.rides(c).any(func(i): return c.armies[i].side == 0), "he never rides to the enemy")
	var will: float = c.will[1]
	Temper.after_battle(c, c.armies[0], c.armies[to], true)
	ok(is_equal_approx(c.will[1], will - Temper.KING_LOST), "his defeat costs more")
	var d := Campaign.from_dict(c.to_dict())
	ok(d.king == to and Wars.id == "1757", "a save keeps his place")
	Campaign.use("1809")


func test_inner_lines_are_free() -> void:
	var c := _prussia()
	var a: CampaignArmy = c.armies[c.king]
	for x in c.armies:
		if x != a:
			x.at = ""
	a.at = "dresden"
	var men := a.men()
	c.march(a, "torgau")
	c.march(a, "wittenberg")
	ok(a.at == "wittenberg" and a.men() == men and a.tired == 0, "two marches at home cost nothing")
	a.at = "dresden"
	a.steps = 0
	c.owner.leitmeritz = 1
	c.march(a, "leitmeritz")
	c.march(a, "jungbunzlau")
	ok(a.men() < men and a.tired > 0, "but in Bohemia men fall out")
	Campaign.use("1809")


func test_the_allies_quarrel() -> void:
	var c := _prussia()
	var french: CampaignArmy = c.armies.filter(func(a): return a.state == "fo")[0]
	var austrian: CampaignArmy = c.armies[0]
	c.temper[0] = 2.0
	ok(not Temper.sulks(c, french), "friends march")
	c.temper[0] = 0.0
	ok(Temper.sulks(c, french) and not Temper.sulks(c, austrian), "in a quarrel the French stay in camp, and the Austrians do not")
	Campaign.use("1809")


func test_events_reforms_and_orders_of_1757() -> void:
	var c := _prussia()
	for id in CampaignEvents.book():
		var e: Dictionary = CampaignEvents.book()[id]
		ok(Wars.fits(e), id + " belongs to this war")
		for i in e.choices.size():
			var d := _prussia(i + 2)
			d.event = {"id": id, "army": d.king, "reg": d.armies[d.king].regiments[0].name}
			ok(CampaignEvents.text(d) != "", id + " has words")
			CampaignEvents.answer(d, i)
			ok(d.event.is_empty(), "%s takes answer %d" % [id, i])
	c = _prussia()
	ok(Reforms.of(1).size() == 7 and Reforms.of(0).size() == 4, "each side has its reforms")
	ok(c.start_reform("pr_volleys"), "a decree can be signed")
	ok(Orders.LIST.values().filter(func(o): return o.get("war", "1809") is String and o.get("war", "1809") == "1757").size() == 12, "twelve plans")
	for road in 3:
		ok(c.can_answer(Orders.open_on(c, road)), "road %d is open" % road)
	Campaign.use("1809")


func test_a_battle_of_1757() -> void:
	var c := _prussia()
	var a: CampaignArmy = c.armies[c.king]
	a.at = "leitmeritz"
	c.armies[0].at = "prague"
	ok(c.march(a, "prague") == "battle", "an attack on Prague")
	var b := c.open_battle()
	ok(b.player == 1 and Temper.voice(b, 1) == "pr", "Prussians, and their own word of command")
	for i in range(1, b.units.size()):
		for j in i:
			ok(b.units[i].pos.distance_to(b.units[j].pos) > 25.0, "%s does not stand on %s" % [b.units[i].name, b.units[j].name])
	b.concede(0)
	var report: Dictionary = c.resolve(b)
	ok(report.winner == 1 and c.owner.prague == 0 and Siege.of(c, a) == "prague", "the beaten army is gone, and Prague is besieged")
	Campaign.use("1809")


func test_whole_wars_of_1757() -> void:
	for s in 3:
		var c := Campaign.begin_1757(s + 40)
		var guard := 0
		while c.result() < 0 and guard < 3000:
			guard += 1
			if not c.event.is_empty():
				CampaignEvents.answer(c, 0)
			elif not c.pending.is_empty():
				c.leave_it()
			elif c.foes_move:
				c.next_step()
			else:
				c.end_week()
		ok(c.result() >= 0 and c.ending().length() > 10, "the war ends with a story")
	Campaign.use("1809")


# --- Sieges -----------------------------------------------------------------

## Schwerin's army before Olmütz, with wagons from Neisse.
func _siege(weeks := 0) -> Campaign:
	var c := _prussia()
	for a in c.armies:
		a.at = ""
		a.away = 99
	var a: CampaignArmy = c.armies[c.king]
	a.away = 0
	a.at = "neisse"
	c.march(a, "olmutz")
	for i in weeks:
		Siege.week(c)
		a.steps = 0
	return c


func test_a_fortress_does_not_fall_to_a_march() -> void:
	var c := _siege()
	var a: CampaignArmy = c.armies[c.king]
	ok(a.at == "olmutz" and c.owner.olmutz == 0 and Siege.of(c, a) == "olmutz", "the army lies before the town, and the town keeps its owner")
	ok(c.fed(a) and not c.wagons(1).has("olmutz"), "wagons feed the besiegers from the next town")
	ok(Siege.weeks_left(c, a, "olmutz") >= 3, "a great fortress holds for weeks")
	a.steps = 0
	c.march(a, "neisse")
	ok(c.sieges.is_empty(), "the siege ends when the army leaves")
	var d := _prussia()
	var b: CampaignArmy = d.armies[d.king]
	d.march(b, "leitmeritz")
	ok(d.owner.leitmeritz == 1 and d.sieges.is_empty(), "an open town falls at once")
	Campaign.use("1809")


func test_guns_need_wagons() -> void:
	var c := _siege(3)
	var fast := Siege.walls(c, "olmutz")
	var d := _siege()
	d.cut = {"neisse": 9, "glatz": 9}
	for i in 3:
		Siege.week(d)
	ok(fast < 0.6 and Siege.walls(d, "olmutz") > fast + 0.2, "without wagons the walls stand longer: %.2f, %.2f" % [fast, Siege.walls(d, "olmutz")])
	ok(d.sieges.olmutz.food == Siege.FOOD[3] - 3, "hunger does not need guns")
	Campaign.use("1809")


func test_terms_and_prisoners() -> void:
	var c := _siege(1)
	ok(not Siege.yields(c, "olmutz") and Siege.honors(c, "olmutz") == "", "strong walls take no terms")
	c.walls.olmutz = 0.4
	ok(Siege.yields(c, "olmutz") and not Siege.can_demand(c, "olmutz"), "weak walls take the honors of war, but nobody becomes a prisoner")
	var will: float = c.will[0]
	ok(Siege.honors(c, "olmutz") != "" and c.owner.olmutz == 1 and c.sieges.is_empty(), "the gates open")
	ok(c.will[0] < will and Siege.walls(c, "olmutz") < 1.0, "the loss hurts, and the walls stay broken")
	c._lay_out()
	var no := 0
	for s in 20:
		var d := _siege(1)
		d.rng.seed = s
		d.walls.olmutz = 0.0
		Siege.demand(d, "olmutz")
		if d.owner.olmutz == 0:
			no += 1
			ok(not Siege.can_demand(d, "olmutz"), "a governor answers once a week")
	ok(no > 2 and no < 18, "some governors say no: %d of 20" % no)
	Campaign.use("1809")


func test_a_storm_costs_men() -> void:
	var c := _siege(1)
	var a: CampaignArmy = c.armies[c.king]
	var whole := Siege.chance(c, a, "olmutz")
	var dear := Siege.price(c, "olmutz")
	c.walls.olmutz = 0.0
	ok(Siege.chance(c, a, "olmutz") > whole + 0.2 and Siege.price(c, "olmutz") < dear, "a breach makes a storm easier and cheaper")
	var men := a.men()
	var r := Siege.storm(c, "olmutz")
	ok(r.lost > 0 and a.men() == men - r.lost and a.steps == 2, "the storm costs men and the week")
	ok(r.won == (c.owner.olmutz == 1), "the town falls only if the storm works")
	ok(Siege.storm(c, "olmutz").is_empty(), "no second storm this week")
	for let in [true, false]:
		ok(Siege.sack(c, c.king, let) != "", "the men get the town or they do not")
	Campaign.use("1809")


func test_relief_ends_a_siege() -> void:
	var c := _siege(1)
	var a: CampaignArmy = c.armies[c.king]
	var foe: CampaignArmy = c.armies[0]
	foe.away = 0
	foe.at = "koniggratz"
	foe.steps = 0
	c.foes_move = true
	ok(c.march(foe, "olmutz") == "battle" and c.ground().kind in ["open", "river"], "the relief attacks the siege lines")
	var with := c.pending_odds()
	c.sieges.clear()
	ok(with > c.pending_odds(), "the garrison helps its friends")
	c.sieges["olmutz"] = {"army": c.king, "weeks": 1, "food": 5, "asked": -1}
	var b := c.open_battle()
	b.concede(1)
	c.resolve(b)
	ok(foe.at == "olmutz" and c.owner.olmutz == 0 and c.sieges.is_empty() and a.at != "olmutz", "the town is free")
	Campaign.use("1809")


func test_walls_mend_and_sieges_are_saved() -> void:
	var c := _siege(3)
	var d := Campaign.from_dict(c.to_dict())
	ok(d.sieges == c.sieges and d.walls == c.walls and Siege.of(d, d.armies[d.king]) == "olmutz", "a siege survives a save")
	var old := c.to_dict()
	old.erase("sieges")
	old.erase("walls")
	ok(Campaign.from_dict(old).sieges.is_empty(), "a save from before sieges loads")
	c.sieges.clear()
	var low := Siege.walls(c, "olmutz")
	c.armies[c.king].at = "neisse"
	for i in 9:
		Siege.week(c)
	ok(low < 1.0 and Siege.walls(c, "olmutz") == 1.0, "walls are mended in quiet weeks")
	Campaign.use("1809")


func test_siege_events() -> void:
	for id in EventsSiege.LIST:
		for i in EventsSiege.LIST[id].choices.size():
			var c := _siege(1)
			if EventsSiege.LIST[id].ours:
				c.sieges.clear()
				c.armies[c.king].at = "berlin"
				c.armies[0].at = "breslau"
				c.sieges["breslau"] = {"army": 0, "weeks": 1, "food": 5, "asked": -1}
			ok(EventsSiege.can(c, id) >= 0, id + " can happen")
			c.event = {"id": id, "army": EventsSiege.can(c, id), "reg": ""}
			ok(not "%s" in CampaignEvents.text(c) and EventsSiege.place(c) != "the town", id + " names its town")
			CampaignEvents.answer(c, i)
			ok(c.event.is_empty(), id + " takes its answer")
			if id == "sg_button" and i == 1:
				ok(c.owner.breslau == 0, "the governor saves the garrison and gives up the town")
	Campaign.use("1809")


func test_settings_are_kept() -> void:
	var was := [Settings.music, Settings.sounds, Settings.picture]
	Settings.music = 3
	Settings.turn("music")
	ok(Settings.music == 0, "after high comes off")
	Settings.turn("picture")
	Settings.music = 2
	Settings.read()
	ok(Settings.music == 0 and Settings.picture == (was[2] + 1) % 3, "the choice is read back")
	Settings.music = was[0]
	Settings.sounds = was[1]
	Settings.picture = was[2]
	Settings.write()


func test_every_war_has_its_music() -> void:
	for id in Music.TUNES:
		for t in Music.TUNES[id] + ["field"]:
			var s: AudioStreamMP3 = load("res://assets/music/%s.mp3" % t)
			ok(s != null and s.get_length() > 60.0, "%s has %s" % [id, t])
	ok(Music.TUNES.keys().all(func(w): return Wars.LIST.has(w)) and Music.TUNES.size() == Wars.LIST.size(), "no war is silent")


# --- The helper and the lessons ---------------------------------------------

func test_the_adjutant_sees_horse_and_gives_no_order_itself() -> void:
	var b := Scenarios.start(Scenarios.DANUBE, 3)
	b.ai.clear()
	var h := Adjutant.of(b)
	ok(h.look().act == "plays", "before the first order it asks for a plan")
	var r := b.unit(0)
	var o := b.unit(16)
	o.pos = r.pos + Vector2(0, -260)
	o.facing = PI * 0.5
	b.order_charge(o, r)
	for i in 50:
		b.step()
	var before := var_to_bytes(b.to_dict())
	var t := h.look()
	ok(t.act == "form" and t.sharp and t.who == [0], "horse that rides at a line comes first: %s" % t.get("say", ""))
	ok(var_to_bytes(b.to_dict()) == before, "looking changes nothing in the battle")
	ok(h.carry_out(t) == [r] and r.next_form == F.SQUARE, "the player's yes forms the square")
	ok(h.look().get("key", "") != t.key, "and the advice is gone")


func test_the_adjutant_opens_the_square_again() -> void:
	var b := Scenarios.start(Scenarios.DANUBE, 3)
	b.ai.clear()
	var h := Adjutant.of(b)
	b.unit(1).form = F.SQUARE
	ok(h.tips().any(func(t): return t.key == "open:1"), "with no horse near, a square should open")


func test_the_adjutant_points_at_an_open_flank() -> void:
	var b := Scenarios.start(Scenarios.DANUBE, 3)
	b.ai.clear()
	var h := Adjutant.of(b)
	var horse := b.unit(5)
	var prey := b.unit(9)
	prey.pos = horse.pos + Vector2(0, -160)
	prey.facing = 0.0
	prey.morale = 40.0
	prey.seen = true
	var t: Array = h.tips().filter(func(x): return x.key == "ride:5")
	ok(t.size() == 1 and t[0].target == 9 and "flank" in t[0].why, "it says whom to charge, and why")
	h.carry_out(t[0])
	ok(horse.order == O.CHARGE and horse.order_target == 9, "and the horse goes")


func test_advice_that_nobody_takes_rests() -> void:
	var b := Scenarios.start(Scenarios.DANUBE, 3)
	b.ai.clear()
	var h := Adjutant.of(b)
	b.unit(1).form = F.SQUARE
	b.order_move(b.unit(0), b.unit(0).pos + Vector2(0, -20))
	h.look()
	var first: String = h.tip.key
	b.time += Adjutant.LINGER + 1.0
	h.look()
	ok(h.tip.get("key", "") != first, "after a while it stops saying the same thing")


func test_the_staff_does_not_touch_the_campaign() -> void:
	for lead in 2:
		var c := Campaign.begin("friant" if lead == 0 else "charles", 11, true, lead)
		c.event = {}
		var before := var_to_bytes(c.to_dict())
		var t := Staff.advice(c, c.armies.find(c.mine()[0]), {"orders": true})
		ok(not t.is_empty() and t.say != "" and t.why != "", "it has something to say: %s %s" % [t.say, t.why])
		ok(var_to_bytes(c.to_dict()) == before, "asking changes nothing")


func test_following_the_staff_gets_through_a_war() -> void:
	var c := Campaign.begin("friant", 5, true, 0)
	var seen := {}
	var week := c.week
	var marches := 0
	for i in 3000:
		if c.result() >= 0 or c.week > 8:
			break
		if c.week != week:
			week = c.week
			seen.clear()
		if not c.event.is_empty():
			CampaignEvents.answer(c, 0)
		elif not c.pending.is_empty():
			c.leave_it()
		elif c.foes_move:
			c.next_step()
		else:
			var t := Staff.advice(c, 0, seen)
			match t.what:
				"march":
					ok(c.can_march(c.armies[t.army], t.town) > 0, "the march is possible: " + t.say)
					c.march(c.armies[t.army], t.town)
					marches += 1
				"week":
					c.end_week()
				_:
					seen[t.key] = true
	ok(c.week > 8 or c.result() >= 0, "the advice never runs in a circle (week %d)" % c.week)
	ok(marches > 3, "it moves the armies: %d marches" % marches)


func test_a_lesson_has_no_winner() -> void:
	var b := Tutor.field()
	for i in 50:
		b.step()
	ok(b.winner == -1, "an empty field wins nothing")
	var again := Battle.from_dict(b.to_dict())
	ok(again.drill and again.terrain.keys.is_empty(), "a step can be started again")
	again.step()
	ok(again.winner == -1, "also after that")
