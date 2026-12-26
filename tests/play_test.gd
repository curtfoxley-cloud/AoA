extends SceneTree
## Drives the real game with controller events, as a player would.
## xvfb-run godot -s tests/play_test.gd

var _failed := 0
var m


func _init() -> void:
	_go.call_deferred()


func ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	_failed += 0 if c else 1


func wait(n := 3) -> void:
	for i in n:
		await process_frame


func press(b: int, on := true) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = on
	e.device = 1        # not device 0, as on a Steam Deck
	Input.parse_input_event(e)
	await wait()


func tap(b: int) -> void:
	await press(b)
	await press(b, false)


func axis(a: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	e.device = 1
	Input.parse_input_event(e)
	await wait()


## Groups, drawn lines, queued marches and double taps, all on the pad.
func _finesse() -> void:
	m.paused = true
	m.double_time = 3000   # frames are slow without a graphics card
	await axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	ok(m.hud._buttons["form_1"].visible and "Foot" in m.hud._buttons["form_1"].text, "holding LT shows the groups")
	await tap(JOY_BUTTON_DPAD_UP)
	await axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	ok(m.selected == [0, 1, 2, 3], "LT and D-pad up pick the foot")
	ok(m.battle.unit(0).next_form != Formations.Form.LINE or m.battle.unit(0).form == Formations.Form.LINE, "no formation order leaks")
	# Draw a line: hold A, turn it east with the left stick, widen it with the right stick.
	m.focus = Vector2(700, 1000)
	await wait()
	await press(JOY_BUTTON_A)
	ok(m._placing, "A on open ground starts the line")
	await axis(JOY_AXIS_LEFT_Y, -1.0)
	await axis(JOY_AXIS_LEFT_Y, 0.0)
	var yaw: float = m.yaw
	await axis(JOY_AXIS_RIGHT_X, 1.0)
	await wait(20)
	await axis(JOY_AXIS_RIGHT_X, 0.0)
	ok(m._place_wide > m._natural_width() + 10.0, "the right stick widens the line")
	ok(m.yaw == yaw, "the view does not turn meanwhile")
	var wide: float = m._place_wide
	await press(JOY_BUTTON_A, false)
	var xs := range(4).map(func(i): return m.battle.unit(i).order_pos.x)
	ok(absf(xs.max() - xs.min() + (m.battle.unit(0).footprint().x + m.battle.unit(3).footprint().x) * 0.5 - wide) < 30.0, "the regiments spread over the line: %s for %.0f" % [xs, wide])
	ok(m.battle.unit(0).pace > 0.0, "they march together")
	# LT and X hold the fire.
	await axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await tap(JOY_BUTTON_X)
	ok(range(4).all(func(i): return m.battle.unit(i).hold_fire), "LT and X hold the fire of all four")
	ok(m.battle.unit(0).order == Regiment.Order.MOVE, "and they keep marching")
	await tap(JOY_BUTTON_X)
	await axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	ok(not m.battle.unit(0).hold_fire, "the same press lets them fire again")
	# LT and A add a second march.
	m.focus = Vector2(500, 1000)
	await wait()
	await axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await tap(JOY_BUTTON_A)
	await axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	ok(m.battle.unit(0).legs.size() == 1, "LT and A queue a march")
	# Two quick taps hurry.
	m._last_march = [Vector2.INF, 0]
	m._last_pick = [-1, 0]
	await tap(JOY_BUTTON_A)
	await tap(JOY_BUTTON_A)
	ok(m.battle.unit(0).pace == 0.0 and m.battle.unit(0).legs.is_empty(), "a double tap hurries")
	# Save a group.
	m.selected = [4, 6]
	await axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await press(JOY_BUTTON_DPAD_LEFT)
	await create_timer(0.8).timeout
	await press(JOY_BUTTON_DPAD_LEFT, false)
	await axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	ok(m.battle.groups[3] == [4, 6], "LT and a long press save a group")
	# Two quick taps on a regiment pick its kind.
	m.selected = []
	m.focus = m.battle.unit(7).pos
	m._last_march = [Vector2.INF, 0]
	m._last_pick = [-1, 0]
	await tap(JOY_BUTTON_A)
	await tap(JOY_BUTTON_A)
	ok(m.selected.has(7) and m.selected.has(8), "a double tap picks both batteries")


func finger(p: Vector2, down: bool, index := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = p
	e.pressed = down
	Input.parse_input_event(e)
	await wait(2)


## Moves a finger that is already down.
func slide(from: Vector2, to: Vector2, index := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = to
	e.relative = to - from
	Input.parse_input_event(e)
	await process_frame


## A real tap: the finger trembles on the way.
func wobbly_tap(p: Vector2) -> void:
	await finger(p, true)
	var at := p
	for d in [Vector2(6, 3), Vector2(-5, 6), Vector2(7, -4), Vector2(-6, -5), Vector2(4, 5)]:
		await slide(at, p + d)
		at = p + d
	await finger(at, false)


## Austria on the pad: the choice, a march, a battle seen from the north, and a line drawn there.
func _austria() -> void:
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)
	await restart()
	await tap(JOY_BUTTON_A)
	await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_A)
	await tap(JOY_BUTTON_A)
	ok(m.campaign != null and m.campaign.player == 1 and m.campaign.chief.name == "Archduke Charles", "the pad starts an Austrian campaign")
	await tap(JOY_BUTTON_A)
	var c: Campaign = m.campaign
	ok(m.map.visible and m.map.army().side == 1 and not c.foes_move, "Austria moves first")
	await tap(JOY_BUTTON_BACK)
	await tap(JOY_BUTTON_A)
	ok(m.hud.back_choice == "campaign:orders:au_munich", "the Emperor Francis has an order")
	await tap(JOY_BUTTON_B)
	await tap(JOY_BUTTON_B)
	await axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await tap(JOY_BUTTON_A)
	var will: float = c.will[1]
	await tap(JOY_BUTTON_A)
	ok(c.courts.bavaria.offer and c.will[1] < will, "the pad makes Bavaria an offer")
	m.hud.close_menu()
	var mine := c.army_at("salzburg")
	c.army_at("munich").at = "ulm" if c.army_at("ulm") == null else ""
	c.armies[0].at = "munich"
	m.map._pick(c.armies.find(mine))
	m.map.spot = "munich"
	await tap(JOY_BUTTON_A)
	ok(not c.pending.is_empty() and m.hud.menu_open(), "A attacks Munich")
	await create_timer(0.7).timeout
	await tap(JOY_BUTTON_A)
	ok(not m.map.visible and m.battle.player == 1 and absf(absf(m.yaw) - PI) < 0.01, "the battle is seen from the Austrian side")
	ok(m.hud.cards.size() > 5 and m.hud.cards.all(func(x): return x.r.side == 1), "the cards are Austrian regiments")
	await tap(JOY_BUTTON_RIGHT_SHOULDER)
	ok(m.selection().size() == 1 and m.selection()[0].side == 1, "RB picks one")
	var r: Regiment = m.selection()[0]
	m.focus = r.pos + Vector2(0, 120)
	await wait()
	await tap(JOY_BUTTON_A)
	ok(r.order == Regiment.Order.MOVE and r.order_pos.y > r.pos.y + 60.0, "A marches it south, toward the French")
	var y: float = m.focus.y
	await axis(JOY_AXIS_LEFT_Y, -1.0)
	await wait(6)
	await axis(JOY_AXIS_LEFT_Y, 0.0)
	ok(m.focus.y > y, "stick up looks toward the enemy")
	m.battle.concede(0)
	await wait(4)
	ok(m.map.visible and m.hud.menu_open() and mine.at == "munich" and c.owner.munich == 1, "the victory takes Munich")
	await create_timer(1.5).timeout
	await tap(JOY_BUTTON_A)
	m.hud.close_menu()
	c.laurels.clear()
	await tap(JOY_BUTTON_Y)
	ok(c.foes_move and "French" in m.map.advice(), "then the French move")
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)


## The first week of the Dutch war, on the pad: hire a regiment, borrow, and end the week.
func _republic() -> void:
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)
	m._title()
	m._menu_choice("campaign:new")
	await wait(5)
	await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_A)
	var c: Campaign = m.campaign
	ok(c != null and Wars.id == "1747" and c.player == 1, "the fourth choice is the Dutch Republic")
	await tap(JOY_BUTTON_A)
	ok(m.map.visible and not m.hud.menu_open(), "A leads to the map")
	await axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await wait(5)
	ok(m.hud.menu_open(), "RT opens the purse")
	await tap(JOY_BUTTON_A)
	await wait(5)
	await tap(JOY_BUTTON_A)
	await wait(5)
	ok(not Purse.contract(c, "mansbach").is_empty(), "two presses hire a regiment")
	var gold: int = c.purse.gold
	await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_A)
	await wait(5)
	await tap(JOY_BUTTON_A)
	await wait(5)
	ok(c.purse.gold == gold + 100, "down, and two presses, borrow 100,000")
	await tap(JOY_BUTTON_B)
	ok(not m.hud.menu_open(), "B closes the purse")
	m.map.spot = "kassel"
	await tap(JOY_BUTTON_A)
	await wait(5)
	ok(m.hud.menu_open(), "A on the road to Kassel opens the purse too")
	await tap(JOY_BUTTON_B)
	await tap(JOY_BUTTON_Y)
	await wait(5)
	ok(c.week == 1 or c.foes_move, "Y ends the week")
	m._title()
	ok(Wars.id == "1809", "the title clears the table")
	m._menu_choice("campaign:continue")
	await wait(5)
	ok(Wars.id == "1747" and not m.campaign.purse.hired.is_empty(), "the saved war comes back with its contracts")
	m._title()
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)


## King Frederick, with the pad alone.
func _prussia() -> void:
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)
	m._title()
	m._menu_choice("campaign:new")
	await wait(5)
	await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_A)
	var c: Campaign = m.campaign
	ok(c != null and Wars.id == "1757" and c.player == 1, "the third choice is Prussia")
	await tap(JOY_BUTTON_A)
	c.event = {}
	ok(m.map.visible and not m.hud.menu_open() and m.map.army() == c.armies[c.king], "A leads to the map, with the King's army picked")
	var was: int = c.king
	await axis(JOY_AXIS_RIGHT_Y, -1.0)
	await axis(JOY_AXIS_RIGHT_Y, 0.0)
	await wait(5)
	ok(m.hud.menu_open(), "the right stick up opens Drill")
	await tap(JOY_BUTTON_A)
	await wait(5)
	await tap(JOY_BUTTON_A)
	await wait(5)
	ok(c.king != was and not m.hud.menu_open(), "two presses send the King to another army")
	m._title()
	m._menu_choice("campaign:continue")
	await wait(5)
	ok(Wars.id == "1757" and m.campaign.king == c.king, "the save knows where he is")
	m._title()
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)


## The regent of Hesse-Kassel, with the pad alone.
func _hesse() -> void:
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)
	m._title()
	m._menu_choice("campaign:new")
	await wait(5)
	for i in 4:
		await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_A)
	var c: Campaign = m.campaign
	ok(c != null and c.lead == "hk", "the fifth choice is Hesse-Kassel")
	await tap(JOY_BUTTON_A)
	ok(m.map.visible and m.map.army() == Landgrave.corps(c), "A leads to the map, and the corps is picked")
	await axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await wait(5)
	ok(m.hud.menu_open(), "RT opens the contracts")
	for i in 3:
		await tap(JOY_BUTTON_A)
		await wait(5)
	ok(Landgrave.deal(c, "mansbach").get("buyer", "") == "gb", "three presses rent a regiment to London")
	await tap(JOY_BUTTON_A)
	await wait(5)
	await tap(JOY_BUTTON_B)
	ok(not m.hud.menu_open(), "B closes the contracts")
	var other := c.armies.filter(func(a): return a.side == 1 and not c.leads(a))[0] as CampaignArmy
	m.map.act(other.at)
	ok(m.map.army() == Landgrave.corps(c), "an allied army cannot be picked")
	await tap(JOY_BUTTON_RIGHT_SHOULDER)
	ok(m.map.army() == Landgrave.corps(c), "RB stays with the corps")
	await tap(JOY_BUTTON_Y)
	await wait(5)
	ok(c.week == 1 or c.foes_move, "Y ends the week")
	m._title()
	m._menu_choice("campaign:continue")
	await wait(5)
	ok(m.campaign.lead == "hk" and m.campaign.kassel.deals.size() == 1, "the saved war comes back")
	m._title()
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)


func _frankfurt() -> void:
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)
	m._title()
	m._menu_choice("campaign:new")
	await wait(5)
	for i in 5:
		await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_A)
	var c: Campaign = m.campaign
	ok(c != null and c.lead == "ff", "the sixth choice is Frankfurt")
	await tap(JOY_BUTTON_A)
	ok(m.map.visible and m.map.army() == Banker.corps(c), "A leads to the map, and the corps is picked")
	await axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await wait(5)
	ok(m.hud.menu_open(), "RT opens the bank")
	for i in 3:
		await tap(JOY_BUTTON_A)
		await wait(5)
	ok(c.bank.trains.size() == 1 and c.bank.trains[0].court == "gb", "three presses send silver to London")
	await tap(JOY_BUTTON_A)
	await wait(5)
	await tap(JOY_BUTTON_B)
	ok(not m.hud.menu_open(), "B closes the bank")
	m.map.spot = "aachen"
	await tap(JOY_BUTTON_A)
	await wait(90)
	ok(Banker.corps(c).at == "aachen", "A marches the corps")
	m.map.spot = "maastricht"
	await tap(JOY_BUTTON_A)
	await wait(90)
	ok(Banker.corps(c).at == "maastricht" and c.army_at("maastricht") != Banker.corps(c), "it passes an allied army")
	m._title()
	m._menu_choice("campaign:continue")
	await wait(5)
	ok(m.campaign.lead == "ff" and m.campaign.bank.trains.size() == 1, "the saved war comes back")
	m._title()
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)


## A siege on the pad: LT opens it, the first choice is the safe one, and a storm ends it.
func _siege() -> void:
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)
	m._menu_choice("campaign:dutch")
	m._menu_choice("campaign:map")
	await wait(4)
	var c: Campaign = m.campaign
	c.event = {}
	c.army_at("antwerp").at = "mons"
	var a: CampaignArmy = c.army_at("breda")
	m.map._pick(c.armies.find(a))
	m.map.spot = "antwerp"
	await wait(4)
	ok(m.map._b.go.text.contains("Besiege"), "the button says that a march begins a siege")
	await tap(JOY_BUTTON_A)
	await wait(90)
	ok(Siege.on(c, "antwerp") and c.owner["antwerp"] == 0, "A begins the siege, and the town still holds")
	a.steps = 0
	c.sieges["antwerp"].weeks = 1
	m.map._pick(c.armies.find(a))
	m.map.spot = "antwerp"
	await wait(4)
	await axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await wait(4)
	ok(m.hud.menu_open(), "LT opens the siege")
	await tap(JOY_BUTTON_A)
	ok(not m.hud.menu_open() and Siege.on(c, "antwerp"), "the first choice keeps digging")
	c.walls["antwerp"] = 0.0
	await wait(30)
	ok(m.hud.menu_open(), "a garrison that will talk calls by itself")
	await tap(JOY_BUTTON_B)
	await wait(30)
	ok(not m.hud.menu_open(), "and it calls once a week")
	await axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await wait(4)
	await tap(JOY_BUTTON_A)
	ok(c.owner["antwerp"] == 1 and m.hud.menu_open(), "honors of war open the gates")
	await wait(40)          # a new sheet ignores a press for a moment
	await tap(JOY_BUTTON_A)
	c.laurels = [["breda", "lost"]]
	await wait(30)
	ok(m.hud.menu_open(), "a lost fortress is told")
	await wait(40)
	await tap(JOY_BUTTON_A)
	ok(not m.hud.menu_open(), "and the map comes back")


## Moves the view, as the left stick would, until the mark lies under the reticle.
func aim(at: Vector2) -> void:
	m.focus = at
	await wait(3)


func until(what: Callable, frames := 900) -> bool:
	var hit := false
	RenderingServer.render_loop_enabled = false      # waiting needs no pictures
	for i in frames:
		hit = what.call()
		if hit:
			break
		await process_frame
	RenderingServer.render_loop_enabled = true
	return hit


var shots := OS.get_environment("SHOTS")

func shot(name: String) -> void:
	if shots != "":
		await wait(4)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [shots, name])


## Both lessons from the title to the end, on the pad.
func _lessons() -> void:
	SaveGame.clear()
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)
	Settings.helper = true
	Settings.taught = false
	Settings.told = []
	m.double_time = 1
	m._title()
	await wait(6)
	await shot("title")
	await tap(JOY_BUTTON_A)
	await wait(6)
	await tap(JOY_BUTTON_A)
	await wait(6)
	var t = m.tutor
	ok(t != null and t.part == "battle", "a new player gets to the first lesson with two presses")
	var step := func(n: int, frames := 1500): return await until(func(): return t.over or (t.at >= n and t._rest <= 0.0), frames)
	await axis(JOY_AXIS_LEFT_X, 0.0)
	await shot("l1")
	await axis(JOY_AXIS_LEFT_Y, -1.0)
	await until(func(): return t.at >= 1, 400)
	await axis(JOY_AXIS_LEFT_Y, 0.0)
	ok(await step.call(1), "1 the stick brings the view to the ring")
	await aim(m.battle.unit(0).pos)
	await tap(JOY_BUTTON_A)
	ok(await step.call(2), "2 A picks")
	await aim(Tutor.RING)
	await tap(JOY_BUTTON_A)
	ok(await step.call(3), "3 A sends it")
	await shot("l4")
	await tap(JOY_BUTTON_Y)
	await axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	ok(await step.call(4, 3000), "4 it arrives")
	await axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await tap(JOY_BUTTON_DPAD_UP)
	await axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	ok(await step.call(5), "5 LT and up pick both")
	await aim(Tutor.RING_2)
	await press(JOY_BUTTON_A)
	await axis(JOY_AXIS_LEFT_Y, -1.0)
	await axis(JOY_AXIS_LEFT_Y, 0.0)
	await press(JOY_BUTTON_A, false)
	ok(await until(func(): return t.at >= 6), "6 the line is drawn")
	m.paused = false
	ok(await step.call(6), "the enemy comes")
	ok(m.paused, "and time stops for the player")
	await aim(m.battle.unit(Tutor.FOE).pos)
	await shot("l7")
	await tap(JOY_BUTTON_A)
	await tap(JOY_BUTTON_Y)
	await axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	ok(await until(func(): return t.at >= 7, 4000), "7 the attack draws blood")
	await axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await step.call(7)
	await axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await tap(JOY_BUTTON_X)
	await axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	ok(m.battle.unit(0).hold_fire, "8 they hold their fire")
	await tap(JOY_BUTTON_Y)
	ok(await until(func(): return "Now!" in t.words().say, 6000), "the lesson says when")
	await shot("l8")
	await axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await tap(JOY_BUTTON_X)
	await axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	ok(await until(func(): return t.at >= 8, 4000), "8 the volley hits: %d left" % m.battle.unit(Tutor.FOE).men)
	await step.call(8)
	await shot("l9")
	m.paused = false
	ok(await until(func(): return t.again, 4000), "9 a line that stands is ridden down, and time goes back")
	ok(m.paused and m.battle.unit(0).fighting(), "to the moment before")
	await wait(4)
	var down := {"form_1": JOY_BUTTON_DPAD_UP, "form_2": JOY_BUTTON_DPAD_DOWN, "form_3": JOY_BUTTON_DPAD_RIGHT, "form_4": JOY_BUTTON_DPAD_LEFT}
	await tap(down[t.button()])
	ok(m.battle.unit(0).next_form == Formations.Form.SQUARE and m.battle.unit(1).next_form == Formations.Form.SQUARE, "both form square")
	await tap(JOY_BUTTON_Y)
	ok(await until(func(): return t.at >= 9, 4000), "9 the square holds")
	await step.call(9)
	m.selected = [2]
	await aim(m.battle.unit(Tutor.WEAK).pos)
	await shot("l10")
	await tap(JOY_BUTTON_X)
	await tap(JOY_BUTTON_Y)
	ok(await until(func(): return t.over, 4000), "10 the charge breaks them")
	await wait(80)
	await shot("over")
	ok(m.hud.menu_open(), "the lesson ends with a choice")
	ok(not SaveGame.exists(), "a lesson leaves no save")


## The first lesson again, with one finger.
func _touch_lesson() -> void:
	SaveGame.clear()
	m._menu_choice("lesson:battle")
	m.input_kind = Controls.Kind.TOUCH
	await wait(4)
	var t = m.tutor
	var on := func(at: Vector2) -> Vector2: return m.camera.unproject_position(m.field.at(at))
	var tap_at := func(p: Vector2):
		await finger(p, true)
		await finger(p, false)
	var step := func(n: int): return await until(func(): return t.over or (t.at >= n and t._rest <= 0.0), 3000)
	var from := Vector2(640, 300)
	var held: Vector2 = m.ground_at(from)
	await finger(from, true)
	ok("finger" in t.words().say, "the words fit the device")
	for i in 6:
		await slide(from, from + Vector2(0, 25))
		from.y += 25.0
	ok(m.ground_at(from).distance_to(held) < 25.0, "the ground stays under the finger: %.0f m" % m.ground_at(from).distance_to(held))
	await finger(from, false)
	await aim(Tutor.RING)
	ok(await step.call(1), "1 the view moves")
	await tap_at.call(m.hud.cards[0].get_global_rect().get_center())
	ok(await step.call(2), "2 a card picks")
	await tap_at.call(on.call(Tutor.RING))
	ok(await step.call(3), "3 a tap sends it")
	await tap_at.call(m.hud._buttons["pause"].get_global_rect().get_center())
	ok(await step.call(4), "4 it arrives")
	m._drop()
	await wait(4)
	await tap_at.call(m.hud._buttons["add"].get_global_rect().get_center())
	for i in 2:
		await tap_at.call(m.hud.cards[i].get_global_rect().get_center())
	ok(await step.call(5), "5 Group picks both: %s" % [m.selected])
	ok(not m.add_lock, "and Group is off for the next step")
	await aim(Tutor.RING_2)
	var a: Vector2 = on.call(Tutor.RING_2 + Vector2(-90, 0))
	await finger(a, true)
	ok(await until(func(): return m._placing, 200), "a finger that rests starts the line")
	var b: Vector2 = on.call(Tutor.RING_2 + Vector2(110, 0))
	await slide(a, b)
	await finger(b, false)
	m.paused = false
	ok(await step.call(6), "6 the line is drawn")
	await aim(m.battle.unit(Tutor.FOE).pos)
	await tap_at.call(on.call(m.battle.unit(Tutor.FOE).pos))
	ok(m.battle.unit(0).order == Regiment.Order.ATTACK, "7 a tap attacks")
	await shot("t7")
	m._menu_choice("title")


func _map_lesson() -> void:
	Settings.helper = true
	Settings.told = []
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)
	m._menu_choice("lesson:map")
	await wait(6)
	var t = m.tutor
	ok(m.map.visible and t.part == "map", "the second lesson opens the map")
	await until(func(): return t._rest <= 0.0)
	await shot("m1")
	await tap(JOY_BUTTON_RIGHT_SHOULDER)
	await until(func(): return t.at >= 1 and t._rest <= 0.0)
	ok(t.at == 1, "RB goes to the other army")
	var a: CampaignArmy = m.map.army()
	var free := Campaign.neighbors(a.at).filter(func(n): return m.campaign.can_march(a, n) == 1 and m.campaign.army_at(n) == null)
	m.map.spot = free[0]
	await until(func(): return t.at >= 2 and t._rest <= 0.0)
	ok(t.at == 2, "it points at a town")
	await shot("m3")
	await tap(JOY_BUTTON_A)
	await until(func(): return t.at >= 3 and t._rest <= 0.0)
	ok(t.at == 3, "it marches")
	await tap(JOY_BUTTON_X)
	await wait(30)
	ok(m.hud.menu_open() and m.hud.back_choice == "primer:camp", "the camp explains itself first")
	await shot("primer")
	await tap(JOY_BUTTON_A)
	await wait(30)
	ok("camp" in Settings.told and m.hud.menu_open(), "and then it opens")
	await tap(JOY_BUTTON_B)
	await wait(4)
	ok(await until(func(): return t.at >= 4 and t._rest <= 0.0), "the lesson goes on")
	await tap(JOY_BUTTON_Y)
	await _through_the_week(t, 5)
	ok(t.at == 5, "a week goes by")
	await wait(10)
	ok(m.map._card.visible, "the helper joins in")
	await shot("m6")
	await tap(JOY_BUTTON_Y)
	await _through_the_week(t, 99)
	ok(t.over, "the second lesson ends")
	await wait(70)
	ok(not SaveGame.exists(SaveGame.CAMPAIGN_PATH), "nothing is saved yet")
	m._menu_choice("lesson:keep")
	await wait(6)
	ok(SaveGame.exists(SaveGame.CAMPAIGN_PATH) and m.tutor == null, "the player can keep the war")
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)


## Answers what comes up while the enemy moves.
func _through_the_week(t, goal: int) -> void:
	for i in 60:
		if t.over or (t.at >= goal and t._rest <= 0.0):
			return
		if m.hud.menu_open():
			if m.hud.back_choice.begins_with("primer:"):
				m._menu_choice(m.hud.back_choice)
			elif not m.campaign.pending.is_empty():
				m._menu_choice("campaign:leave_it")
			elif not m.campaign.event.is_empty():
				m._menu_choice("campaign:answer:0")
			else:
				m._menu_choice("campaign:map")
		await wait(40)


## The helper in a real battle and on the map.
func _helper() -> void:
	SaveGame.clear()
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)
	Settings.helper = true
	Settings.told = Primer.PAGES.keys()
	m._menu_choice("field:danube_1809:0")
	m._glance = 1.0
	await wait(60)
	ok(m.tip.get("act", "") == "plays", "at the start it asks for a plan")
	await shot("h1")
	await axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await tap(JOY_BUTTON_RIGHT_STICK)
	await axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await wait(4)
	ok(m.hud.menu_open(), "LT and R3 follow the advice")
	m.hud.close_menu()
	var r: Regiment = m.battle.unit(0)
	var o: Regiment = m.battle.unit(16)
	o.pos = r.pos + Vector2(0, -260)
	o.facing = PI * 0.5
	m.battle.order_charge(o, r)
	m.battle.ai.clear()
	m.paused = false
	ok(await until(func(): return m.tip.get("act", "") == "form", 600), "it sees the horse come")
	m.paused = true
	await wait(3)
	await shot("h2")
	await axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await tap(JOY_BUTTON_RIGHT_STICK)
	await axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	ok(r.next_form == Formations.Form.SQUARE, "one press forms the square")
	Settings.helper = false
	await wait(60)
	ok(m.tip.is_empty() and not m.hud._card.visible, "turned off, it is silent")
	Settings.helper = true
	m._new_campaign("friant")
	m._menu_choice("campaign:map")
	await wait(10)
	m.map._seen["orders"] = true
	m.campaign.event = {}
	await wait(10)
	ok(m.map._card.visible, "the map has a card too")
	await shot("h3")
	var tip: Dictionary = m.map.tip
	for i in 6:
		if m.map.tip.what == "march":
			break
		await axis(JOY_AXIS_RIGHT_Y, 1.0)
		await wait(20)
		await axis(JOY_AXIS_RIGHT_Y, 0.0)
		await wait(6)
	ok(m.map.tip.what == "march", "it wants a march: " + m.map.tip.say)
	tip = m.map.tip
	await axis(JOY_AXIS_RIGHT_Y, 1.0)
	await wait(20)
	ok(m.map.spot == tip.town and m.campaign.armies[tip.army].at != tip.town, "one push shows the march, and holding it does no more")
	await shot("h4")
	await axis(JOY_AXIS_RIGHT_Y, 0.0)
	await axis(JOY_AXIS_RIGHT_Y, 1.0)
	await axis(JOY_AXIS_RIGHT_Y, 0.0)
	await wait(6)
	ok(m.campaign.armies[tip.army].at == tip.town or not m.campaign.pending.is_empty(), "the second gives the order")
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)


## Settings on the pad, from the title and from a battle. And regiments at rest still answer at once.
func _polish() -> void:
	SaveGame.clear()
	m._title()
	await wait(4)
	m._menu_choice("settings")
	await wait(4)
	await tap(JOY_BUTTON_A)
	await wait(4)
	ok(Settings.helper, "the first press turns the helper on")
	await tap(JOY_BUTTON_A)
	await wait(4)
	ok(not Settings.helper, "and off again")
	await tap(JOY_BUTTON_DPAD_DOWN)
	var was := Settings.music
	await tap(JOY_BUTTON_A)
	await wait(4)
	ok(Settings.music == (was + 1) % 4, "A turns the music")
	await tap(JOY_BUTTON_A)
	await wait(4)
	ok(Settings.music == (was + 2) % 4, "the pick stays on the same button")
	Settings.music = was
	Settings.write()
	await tap(JOY_BUTTON_B)
	await wait(4)
	ok(m.hud.menu_open() and m.hud.back_choice == "", "B goes back to the title")
	m._menu_choice("field:danube_1809:0")
	m.hud.close_menu()
	m._glance = 1.0
	m.paused = false
	await wait(30)
	ok(m.music.now == "field", "battle has its own music")
	var r: Regiment = m.battle.unit(0)
	var body = m.troops._bodies[0]
	var first: Vector2 = body.at[0]
	m.battle.order_move(r, r.pos + r.dir() * 200.0)
	await wait(90)
	ok(body.at[0].distance_to(first) > 1.0, "men who stood still march off")
	var gap := 0.0
	for i in body.at.size():
		gap = maxf(gap, absf(body.men.buf[i * Sprites.STRIDE + 7] - m.battle.terrain.height(body.at[i])))
	ok(gap < 0.2, "every man stands on the ground")
	m.paused = true
	m._pause_menu()
	await wait(4)
	m._menu_choice("settings")
	await wait(4)
	await tap(JOY_BUTTON_B)
	await wait(4)
	ok(m.hud.menu_open(), "from a battle, B goes back to the pause menu")
	await tap(JOY_BUTTON_A)
	ok(not m.hud.menu_open(), "and Resume is there")


func _fingers() -> void:
	m.queue_free()
	await wait()
	SaveGame.clear()
	m = load("res://view/main.tscn").instantiate()
	root.add_child(m)
	await wait(5)
	m._menu_choice("field:danube_1809:0")
	m.input_kind = Controls.Kind.TOUCH
	m.zoom = 260.0
	await wait()
	var r: Regiment = m.battle.unit(1)
	m.focus = r.pos + Vector2(0, -60)
	await wait()
	var plate: Vector2 = m.camera.unproject_position(m.field.at(r.pos, 15.0)) + Vector2(0, -23)
	await finger(plate + Vector2(38, 0), true)
	ok(m.hovered == r, "a regiment lights up under the finger, even beside its plate")
	ok(Time.get_ticks_msec() - m.press_time < 1500 and m.press_at.distance_to(plate + Vector2(38, 0)) < 1.0, "the press shows at once")
	await finger(plate + Vector2(38, 0), false)
	ok(m.selected == [1], "it is picked")
	ok(m._acks.size() > 0 and m.hud.cards[1].lift > 0.0, "the pick flashes and the card jumps")
	m._last_pick = [-1, 0]
	await wobbly_tap(plate)
	ok(m.selected.is_empty(), "a later tap lets it go")
	m._last_pick = [-1, 0]
	await wobbly_tap(plate)
	ok(m.selected == [1], "a trembling finger still picks")
	var spot: Vector2 = m.camera.unproject_position(m.field.at(r.pos + Vector2(60, -170)))
	await wobbly_tap(spot)
	ok(r.order == Regiment.Order.MOVE, "a trembling finger still gives a march")
	ok(m.hud._stamps.size() == 1 and m.waiting.has(1), "and the march is answered")
	# Two fingers turn the view. They never give an order.
	m.battle.order_halt(r)
	await finger(Vector2(500, 300), true, 0)
	await finger(Vector2(700, 300), true, 1)
	await finger(Vector2(500, 300), false, 0)
	await finger(Vector2(700, 300), false, 1)
	ok(r.order == Regiment.Order.HOLD, "two fingers give no order")
	# A near miss beside the buttons sends nobody anywhere.
	var bar: Rect2 = m.hud._bar.get_global_rect()
	await finger(Vector2(bar.position.x + 115, bar.position.y - 3), true)
	await finger(Vector2(bar.position.x + 115, bar.position.y - 3), false)
	ok(r.order == Regiment.Order.HOLD, "a near miss beside a button gives no order")
	# A card acts when the finger comes down.
	m._drop()
	var card: Vector2 = m.hud.cards[2].get_global_rect().get_center()
	await finger(card, true)
	ok(m.selected == [2], "a card picks before the finger lifts: %s at %s of %s" % [m.selected, card, root.size])
	await finger(card, false)
	ok(m.selected == [2], "and once only")
	m._drop()
	await finger(spot, true)
	await finger(spot, false)
	ok(m.hud._stamps[0].text.begins_with("Pick a regiment"), "a tap with nobody picked says so")
	# Buttons that switch must switch once, and menus must hear a finger.
	var group: Vector2 = m.hud._buttons["add"].get_global_rect().get_center()
	await finger(group, true)
	await finger(group, false)
	ok(m.add_lock, "Group turns on once")
	var menu: Vector2 = m.hud._buttons["menu"].get_global_rect().get_center()
	await finger(menu, true)
	await finger(menu, false)
	ok(m.hud.menu_open(), "Menu opens under a finger")
	var back: Vector2 = m.hud._menu_box.get_child(-1).get_child(0).get_global_rect().get_center()
	await finger(back, true)
	await finger(back, false)
	ok(not m.hud.menu_open(), "Resume closes it")
	# The plus and minus boxes in camp.
	m._menu_choice("general:friant")
	m.input_kind = Controls.Kind.TOUCH
	m.war.regiments[0].men = 400
	await wait()
	var rows: Array = m.hud._menu_box.find_children("*", "CampRow", true, false)
	var box: Rect2 = rows[0].get_global_rect()
	var plus := Vector2(box.end.x - 20 * m.hud._menu.scale.x, box.get_center().y)
	await finger(plus, true)
	await finger(plus, false)
	ok(m.war.regiments[0].draft == 20, "plus adds twenty recruits: %d" % m.war.regiments[0].draft)
	SaveGame.clear(SaveGame.WAR_PATH)
	SaveGame.clear()


## A war on the pad: choose a general, plan recruits, fight, retreat, return to camp, and resume.
func _war() -> void:
	m.queue_free()
	await wait()
	m = load("res://view/main.tscn").instantiate()
	root.add_child(m)
	await wait(5)
	await tap(JOY_BUTTON_DPAD_RIGHT)
	await tap(JOY_BUTTON_A)
	await tap(JOY_BUTTON_DPAD_RIGHT)
	await tap(JOY_BUTTON_A)
	ok(m.war != null and m.war.general.name == "Friant", "the second general takes command")
	ok(m.hud.menu_open() and SaveGame.exists(SaveGame.WAR_PATH), "the camp opens and is saved")
	m.war.regiments[1].men = 400
	await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_DPAD_RIGHT)
	ok(m.war.regiments[1].draft == 20 and m.war.regiments[0].draft == 0, "down and right plan recruits for the second regiment")
	await tap(JOY_BUTTON_DPAD_LEFT)
	ok(m.war.regiments[1].draft == 0, "left takes them back")
	await tap(JOY_BUTTON_A)
	ok(m.war.regiments[1].draft == 200, "A fills it up")
	for i in 8:
		await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_A)
	ok(not m.hud.menu_open() and m.battle.scenario == "laber_1809", "March starts the battle")
	ok(m.battle.unit(1).name == "48e Ligne" and m.battle.unit(1).men == 600, "the filled regiment is in the line")
	m.battle.unit(0).men = 450
	await tap(JOY_BUTTON_START)
	# The battle in the war can be resumed.
	m.queue_free()
	await wait()
	m = load("res://view/main.tscn").instantiate()
	root.add_child(m)
	await wait(5)
	await tap(JOY_BUTTON_A)
	ok(m.war != null and m.battle.unit(0).men == 450 and not m.hud.menu_open(), "Continue war resumes the battle")
	await tap(JOY_BUTTON_START)
	await tap(JOY_BUTTON_DPAD_RIGHT)
	await tap(JOY_BUTTON_DPAD_RIGHT)
	await tap(JOY_BUTTON_A)
	await tap(JOY_BUTTON_DPAD_RIGHT)
	await tap(JOY_BUTTON_A)
	await create_timer(1.6).timeout
	ok(m.war.defeats == 1 and m.war.stage == 1, "leaving the field loses the battle")
	await tap(JOY_BUTTON_A)
	ok(m.hud.menu_open() and m.battle.scenario == "piave_1809", "back in camp, before the next field")
	ok(m.war.regiments[0].men > 450 and m.war.regiments[0].men < 600, "some of the lost men came back")
	var men: int = m.war.regiments[0].men
	var w := SaveGame.read_war()
	ok(w.regiments[0].men == men and SaveGame.read(SaveGame.WAR_PATH) == null, "the camp is saved without a battle")
	SaveGame.clear(SaveGame.WAR_PATH)


func map_tap(p: Vector2) -> void:
	for on in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = m.map.get_viewport_transform() * p
		e.pressed = on
		Input.parse_input_event(e)
		await wait()


func restart() -> void:
	m.queue_free()
	await wait()
	m = load("res://view/main.tscn").instantiate()
	root.add_child(m)
	await wait(5)


## Lets the Austrians finish their turn. Stops at a battle or an event.
func _austrians() -> void:
	for i in 400:
		m.map._wait = 0.0
		await process_frame
		if not m.campaign.foes_move or not m.campaign.pending.is_empty():
			break
	await create_timer(0.8).timeout


## The campaign map: march, camp, depot, week, event, battle and resume on the pad, then marches with a finger.
func _map() -> void:
	await restart()
	await tap(JOY_BUTTON_A)
	await tap(JOY_BUTTON_A)
	await tap(JOY_BUTTON_A)
	ok(m.campaign != null and m.campaign.player == 0 and m.campaign.armies[0].general.name == "Saint-Hilaire", "A three times starts a French campaign")
	await tap(JOY_BUTTON_A)
	ok(m.map.visible and not m.hud.menu_open(), "the map is open")
	var c: Campaign = m.campaign
	var a: CampaignArmy = c.armies[0]
	c.seen = CampaignEvents.LIST.keys()
	# The courts: RT, the first king, a promise. Then the German divisions and two corps leave the stage.
	await axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	ok(m.hud.menu_open() and m.hud.back_choice == "campaign:map", "RT opens the courts")
	await tap(JOY_BUTTON_A)
	ok(m.hud.back_choice == "campaign:courts:bavaria", "A opens Bavaria")
	await tap(JOY_BUTTON_A)
	ok(c.courts.bavaria.promise == "given" and m.hud.menu_open(), "A promises Salzburg, and the courts show it")
	ok(SaveGame.read_campaign().courts.bavaria.promise == "given", "the promise is saved")
	await tap(JOY_BUTTON_B)
	ok(not m.hud.menu_open(), "B leads back to the map")
	for x in c.armies.slice(5):
		x.at = ""
		x.away = 99
		x.arrives = false
		x.court = ""
	c.courts.clear()
	m.map.spot = a.at
	await tap(JOY_BUTTON_DPAD_RIGHT)
	ok(m.map.spot == "munich", "D-pad right points at Munich: %s" % m.map.spot)
	ok(m.map._b.go.visible and "Munich" in m.map._b.go.text, "the button says what A does")
	await tap(JOY_BUTTON_A)
	ok(a.at == "munich" and m.map._note.ok, "A marches there, and a note says so")
	var saved := SaveGame.read_campaign()
	ok(saved != null and saved.armies[0].at == "munich", "every march is saved")
	m.map.spot = "vienna"
	await tap(JOY_BUTTON_A)
	ok(a.at == "munich" and not m.map._note.ok, "A on a far town says why nothing happened")
	await tap(JOY_BUTTON_RIGHT_SHOULDER)
	ok(m.map.chosen == 1 and m.map.spot == "verona", "RB picks the Army of Italy")
	await axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	ok("verona" in c.depots[0], "LT builds a depot")
	await tap(JOY_BUTTON_X)
	ok(m.hud.menu_open() and m._division() == c.armies[1], "X opens the camp of the picked army")
	c.armies[1].regiments[0].men = 500
	await tap(JOY_BUTTON_DPAD_RIGHT)
	ok(c.armies[1].regiments[0].draft == 20, "right plans recruits")
	await tap(JOY_BUTTON_B)
	ok(not m.hud.menu_open() and m.map.visible, "B leads back to the map")
	await axis(JOY_AXIS_LEFT_X, 1.0)
	await axis(JOY_AXIS_LEFT_X, 0.0)
	ok(m.map.spot == "treviso", "the stick moves the pointer too: %s" % m.map.spot)
	# What France is like: right stick up, then a bulletin.
	var paris: float = c.will[0]
	c.temper[0] = 4.0
	c.will[0] = 60.0
	await axis(JOY_AXIS_RIGHT_Y, -1.0)
	await axis(JOY_AXIS_RIGHT_Y, 0.0)
	ok(m.hud.menu_open() and m.hud.back_choice == "campaign:map", "right stick up opens the page of the nation")
	await tap(JOY_BUTTON_A)
	ok(not m.hud.menu_open() and c.will[0] > 60.0 and c.temper[0] == 2.0, "A prints a bulletin, and the map is back")
	c.will[0] = paris
	# An order from the Emperor: View, the first order, "Promise it sooner".
	await tap(JOY_BUTTON_BACK)
	ok(m.hud.menu_open() and m.hud.back_choice == "campaign:map", "View opens the orders")
	await tap(JOY_BUTTON_DPAD_RIGHT)
	await tap(JOY_BUTTON_A)
	ok(m.hud.back_choice == "campaign:orders:trieste", "A opens the first order in Italy")
	await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_A)
	ok(c.promises.get("trieste", {}).get("how") == 1 and "Promised" in m.map._note.text, "down and A promise it sooner, and the map answers")
	c.promises.clear()
	c.owner.trieste = 0
	c.check_orders()
	c.owner.trieste = 1
	await wait(6)
	ok(m.hud.menu_open() and c.laurels.is_empty(), "a reward shows itself")
	await create_timer(0.6).timeout
	await tap(JOY_BUTTON_B)
	ok(not m.hud.menu_open(), "B closes it")
	# A reform: L3, a card, the decree.
	var before: float = c.will[0]
	await tap(JOY_BUTTON_LEFT_STICK)
	ok(m.hud.menu_open(), "L3 opens the reforms")
	await tap(JOY_BUTTON_DPAD_RIGHT)
	await tap(JOY_BUTTON_A)
	ok(c.decree[0].is_empty() and m.hud.back_choice == "campaign:reforms:columns", "A opens the second reform, and signs nothing yet")
	await tap(JOY_BUTTON_B)
	ok(m.hud.back_choice == "campaign:map", "B goes back to all of them")
	await tap(JOY_BUTTON_A)
	await tap(JOY_BUTTON_A)
	ok(c.decree[0].get("id") == "columns" and c.will[0] == before - 3.0 and not m.hud.menu_open(), "A twice signs the decree")
	ok("Assault columns" in m.map._note.text and SaveGame.read_campaign().decree[0].id == "columns", "the map answers, and it is saved")
	# The Austrian turn, with a battle in it.
	c.armies[2].at = "salzburg"
	c.armies[3].at = "linz"
	a.thin(0.5)
	await tap(JOY_BUTTON_Y)
	ok(c.foes_move, "Y ends the week")
	await _austrians()
	ok(not c.pending.is_empty() and c.defender() == a and m.hud.menu_open(), "a corps attacks the weak army at Munich")
	# Close the game with the battle unanswered, and come back.
	await restart()
	await tap(JOY_BUTTON_A)
	c = m.campaign
	ok(c != null and not c.pending.is_empty() and m.hud.menu_open(), "the question is still there after a restart")
	await create_timer(0.7).timeout
	await tap(JOY_BUTTON_A)
	ok(not m.map.visible and m.battle.units.size() == 19 and not m.get_viewport().disable_3d, "A leads the battle")
	m.battle.unit(0).men -= 50
	await tap(JOY_BUTTON_START)
	var men: int = m.battle.unit(0).men
	await restart()
	await tap(JOY_BUTTON_A)
	ok(m.campaign != null and not m.map.visible and m.battle.unit(0).men == men, "Continue brings the campaign battle back")
	c = m.campaign
	m.battle.concede(1)
	await wait(4)
	ok(m.map.visible and m.hud.menu_open() and c.pending.is_empty(), "the battle ends on the map, with a report")
	ok(c.armies[0].regiments[0].battles == 1 and c.armies[0].at == "munich", "the regiments remember it, and Munich holds")
	await create_timer(1.5).timeout
	await tap(JOY_BUTTON_A)
	await _austrians()
	while not c.pending.is_empty():
		c.leave_it()
		m.hud.close_menu()
		await _austrians()
	m.hud.close_menu()
	ok("columns" in c.decreed[0], "the reform is ready after a week")
	ok(c.week == 1 and not c.foes_move, "the week closes")
	# An event on the pad.
	c.event = {"id": "class_1810", "army": 0}
	m._map_wants("event")
	await create_timer(0.7).timeout
	var will: float = c.will[0]
	await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_A)
	ok(c.event.is_empty() and c.will[0] == maxf(0.0, will - 2.0), "down and A choose the second answer")
	await tap(JOY_BUTTON_A)
	ok(not m.hud.menu_open(), "A returns to the map")
	# Fingers: one tap shows the plan, the next carries it out.
	for x in c.armies.slice(2, 5):
		x.at = ["graz", "raab", "pressburg"][c.armies.find(x) - 2]
	a = c.armies[0]
	a.at = "munich"
	a.steps = 0
	a.tired = 0
	c.owner.landshut = 0
	await map_tap(m.map.place("munich"))
	ok(m.map.chosen == 0, "a tap picks an army")
	await map_tap(m.map.place("landshut") + Vector2(9, -6))
	ok(a.at == "munich" and m.map.spot == "landshut" and "Tap again" in m.map._note.text, "the first tap shows the plan")
	await map_tap(m.map.place("landshut"))
	ok(a.at == "landshut", "the second tap marches")
	ok("Army of Italy" in m.map.advice(), "the note points to the other army: %s" % m.map.advice())
	await map_tap(Vector2(m.map.size.x - 30.0, 200.0))
	ok(m.map._note.text == "Tap a town", "a tap on empty paper gets an answer")
	a.at = "munich"
	a.steps = 0
	await map_tap(m.map.place("munich"))
	await map_tap(m.map._road("munich", "salzburg")[9])
	ok(m.map.spot == "salzburg", "a tap on an arrow means its town")
	c.foes_move = true
	m.map._wait = 99.0
	c.queue = []
	m.map.advice()
	ok("Austrians" in m.map.advice(), "the note says whose turn it is")
	c.foes_move = false
	for x in c.side_armies(0):
		x.steps = 2
	ok("End week" in m.map.advice(), "with no march left, it says to end the week")
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)


func _go() -> void:
	var only := OS.get_cmdline_user_args()
	# The other parts test the game without its helper. The parts "lessons" and "helper" turn it on.
	Settings.helper = false
	Settings.taught = true
	Settings.write()
	if not only.is_empty() and only[0] != "battle":          # one part alone, such as austria
		m = load("res://view/main.tscn").instantiate()
		root.add_child(m)
		await wait(5)
		await call("_" + only[0])
		print("%d failed in %s" % [_failed, only[0]])
		quit(1 if _failed else 0)
		return
	SaveGame.clear()
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)
	SaveGame.clear(SaveGame.WAR_PATH)
	m = load("res://view/main.tscn").instantiate()
	root.add_child(m)
	await wait(5)
	ok(m.hud.menu_open(), "title menu is open")
	await tap(JOY_BUTTON_DPAD_RIGHT)
	await tap(JOY_BUTTON_DPAD_RIGHT)
	await tap(JOY_BUTTON_A)
	ok(m.hud.menu_open(), "New battle offers the battlefields")
	await tap(JOY_BUTTON_A)
	ok(m.hud.menu_open(), "a battlefield opens its page of history")
	await tap(JOY_BUTTON_A)
	ok(not m.hud.menu_open(), "A starts the battle")
	ok(m.paused and m.battle.time == 0.0, "the battle starts paused")
	ok(m.selected.is_empty(), "the menu press does not leak into the battle")
	await tap(JOY_BUTTON_LEFT_STICK)
	ok(m.hud.menu_open() and m.paused, "L3 opens the playbook")
	await tap(JOY_BUTTON_A)
	ok(not m.hud.menu_open() and m.battle.current_play(0) != null, "A calls the suggested play")
	await tap(JOY_BUTTON_LEFT_STICK)
	await tap(JOY_BUTTON_B)
	ok(not m.hud.menu_open(), "B closes the playbook")
	m.battle.end_play(0)
	await tap(JOY_BUTTON_RIGHT_SHOULDER)
	ok(m.selected == [0], "RB picks the first regiment")
	var r: Regiment = m.battle.unit(0)
	ok(m.focus == r.pos, "the view goes to it")
	await tap(JOY_BUTTON_DPAD_DOWN)
	ok(r.next_form == Formations.Form.COLUMN, "D-pad down forms column while paused")
	await axis(JOY_AXIS_LEFT_Y, -1.0)
	await wait(6)
	await axis(JOY_AXIS_LEFT_Y, 0.0)
	ok(m.focus.y < r.pos.y - 40.0, "left stick moves the view")
	var to: Vector2 = m.focus
	await press(JOY_BUTTON_A)
	await axis(JOY_AXIS_LEFT_X, 1.0)
	ok(m.focus == to, "the view holds still while setting the facing")
	await axis(JOY_AXIS_LEFT_X, 0.0)
	await press(JOY_BUTTON_A, false)
	ok(r.order == Regiment.Order.MOVE and r.order_pos.distance_to(to) < 1.0, "A orders the move")
	ok(absf(angle_difference(r.order_facing, 0.0)) < 0.1, "the stick set the facing east")
	ok(m.hud._stamps.size() == 1 and m.hud._stamps[0].ok and m._acks.size() == 1, "the order is answered on the ground")
	ok(m.waiting.has(0), "the screen says that an order waits for time to run")
	var y := r.pos.y
	await tap(JOY_BUTTON_Y)
	ok(not m.paused, "Y resumes")
	await axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	ok(m.speed_now() == 4, "RT runs fast")
	var t0 := Time.get_ticks_msec()
	while m.battle.time < 14.0 and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
	await axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	ok(r.form == Formations.Form.COLUMN and r.pos.y < y - 5.0, "the regiment forms and marches")
	await tap(JOY_BUTTON_Y)
	var t: float = m.battle.time
	await wait(5)
	ok(m.battle.time == t, "Y pauses")
	# Put an enemy under the reticle.
	var foe: Regiment = m.battle.unit(9)
	foe.pos = r.pos + Vector2(0, -200)
	foe.seen = true
	m.focus = foe.pos
	await wait()
	ok(m.hovered == foe, "the reticle finds the enemy")
	await tap(JOY_BUTTON_A)
	ok(r.order == Regiment.Order.ATTACK and r.order_target == 9, "A orders the attack")
	await tap(JOY_BUTTON_X)
	ok(r.order == Regiment.Order.CHARGE, "X orders the charge")
	await axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await tap(JOY_BUTTON_RIGHT_SHOULDER)
	await axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	ok(m.selected.size() == 2, "LT adds a regiment")
	await tap(JOY_BUTTON_B)
	ok(m.selected.is_empty(), "B clears the pick")
	await tap(JOY_BUTTON_BACK)
	ok(m.selected.size() == 9, "View picks all")
	var was: bool = m.paused
	await axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await tap(JOY_BUTTON_Y)
	await axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	ok(m.battle.cries[0] == 1 and m.paused == was, "LT and Y give the nation's command, and do not touch the clock")
	await _finesse()
	await tap(JOY_BUTTON_START)
	ok(m.hud.menu_open() and SaveGame.exists(), "Menu opens and saves")
	await tap(JOY_BUTTON_B)
	ok(not m.hud.menu_open(), "B closes the menu")
	var men: int = r.men
	var pos: Vector2 = r.pos
	m.queue_free()
	await wait()
	m = load("res://view/main.tscn").instantiate()
	root.add_child(m)
	await wait(5)
	await tap(JOY_BUTTON_A)
	ok(m.battle.unit(0).men == men and m.battle.unit(0).pos == pos, "Continue brings the battle back")
	# Shake the whole enemy army.
	for e in m.battle.units:
		if e.side == 1:
			e.morale = 0.0
	m.paused = false
	await wait(20)
	ok(m.battle.winner == 0 and m.hud.menu_open(), "victory shows the result")
	ok(not SaveGame.exists(), "a finished battle leaves no save")
	if not only.is_empty():
		print("%d failed in battle" % _failed)
		quit(1 if _failed else 0)
		return
	await _fingers()
	await _war()
	await _map()
	await _austria()
	await _prussia()
	await _republic()
	await _hesse()
	await _frankfurt()
	await _siege()
	await _polish()
	await _lessons()
	await _touch_lesson()
	await _map_lesson()
	await _helper()
	print("%d failed" % _failed)
	quit(1 if _failed else 0)
