class_name CampaignMap
extends Control
## The campaign map on the screen. It draws the campaign and turns presses into marches.
##
## Pad first. The stick or the D-pad moves a pointer from town to town, so no press needs aim. A picks an army, and then
## a town to march to. Before the press, the panel says what the march would mean. LB and RB change armies. Y ends the week.
## Mouse: hover shows the plan, a click does it. Touch: the first tap shows the plan, the second does it.

signal wants(what: String)     # "fight", "camp", "reforms", "orders", "laurels", "menu", "event", "over", "save"

# The frame of each map, and its name in assets/art, stand in Wars.LIST. tools/art/map.py reads them there too.
const SHEET := Vector2(1760, 800)
const VIEW := Vector2(1280, 800)
const STEP_PAUSE := 0.75        # seconds that one Austrian march is shown

var _sheets := {}                # uniform -> the figures of the armies
var main: Node3D
var hud: Hud
var c: Campaign
var chosen := 0                # index of the picked army, or -1
var spot := ""                 # town under the pointer
var _paper: TextureRect
var _plate: TextureRect
var _art := ""                 # the map that lies on the desk
var _marks: Texture2D          # the landmarks, and where each one stands on this screen
var _marks_at := {}
var _marks_for := []
var _flags: Texture2D
var _press: SubViewport        # colors the map when a town changes hands
var _wash: ShaderMaterial
var _lines := {}               # where the player's wagons reach
var _bar: HBoxContainer
var _card: TipCard             # the helper's advice
var _lesson: TipCard
var tip := {}
var _seen := {}                # advice the player has dealt with this week
var _seen_week := -1
var _asked := 0                # the state of the campaign when the helper last looked
var _desk: VBoxContainer
var _b := {}
var _walk := {}                # army index -> [from, to, 0..1]
var _wait := 0.0
var _repeat := 0.0
var _note := {}                # {text, town, ok, born}
var _ring := {}                # {town, born, col}
var _clock := 0.0
var _tip_at := -9999           # when the advice last flashed


func setup(m: Node3D, h: Hud) -> void:
	main = m
	hud = h
	theme = h.theme
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var desk := ColorRect.new()          # seen beside the paper on a very wide screen
	desk.color = Color("8d7d5c")
	desk.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	desk.mouse_filter = MOUSE_FILTER_IGNORE
	desk.show_behind_parent = true
	add_child(desk)
	_press = SubViewport.new()
	_press.disable_3d = true
	_press.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_press)
	var plate := TextureRect.new()
	_press.add_child(plate)
	_plate = plate
	_paper = TextureRect.new()
	_paper.texture = _press.get_texture()
	_paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_paper.mouse_filter = MOUSE_FILTER_IGNORE
	_paper.show_behind_parent = true
	var mat := ShaderMaterial.new()
	mat.shader = load("res://view/campaign_map.gdshader")
	mat.set_shader_parameter("wash", [Vector3(0.62, 0.74, 0.96), Vector3(1.0, 0.80, 0.46), Vector3(0.86, 0.85, 0.80)])
	_wash = mat
	plate.material = mat
	add_child(_paper)
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 8)
	_bar.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	_bar.grow_horizontal = GROW_DIRECTION_BOTH
	_bar.grow_vertical = GROW_DIRECTION_BEGIN
	_bar.offset_bottom = -10
	add_child(_bar)
	# The papers lie in the upper left corner, away from the marching orders.
	_desk = VBoxContainer.new()
	_desk.add_theme_constant_override("separation", 6)
	_desk.position = Vector2(12, 10)
	add_child(_desk)
	for id in ["go", "siege", "camp", "depot", "week", "menu", "orders", "reforms", "nation", "courts", "purse", "history"]:
		var b := Button.new()
		b.focus_mode = FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 50)
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		b.pressed.connect(func(): press(id))
		h._live(b)
		(_desk if id in ["orders", "reforms", "nation", "courts", "purse", "history"] else _bar).add_child(b)
		_b[id] = b
	_card = TipCard.new()
	_card.pressed.connect(take_tip)
	add_child(_card)
	_lesson = TipCard.new()
	add_child(_lesson)
	hide()


func open(campaign: Campaign) -> void:
	c = campaign
	_lay(Wars.now.map.art)
	_walk.clear()
	_note = {}
	_seen.clear()
	_asked = 0
	_wait = 0.0
	if chosen < 0 or chosen >= c.armies.size() or not c.leads(c.armies[chosen]) or c.armies[chosen].at == "" or c.armies[chosen].steps > 1:
		_next_army()
	if chosen >= 0 and c.armies[chosen].at != "":
		spot = c.armies[chosen].at
	_color()
	show()


## Puts the map of this war on the desk.
func _lay(art: String) -> void:
	if art == _art:
		return
	_art = art
	spot = Wars.now.first
	_plate.texture = load(Style.art(art + "_map"))
	_press.size = _plate.texture.get_size()
	_wash.set_shader_parameter("land", load(Style.art(art + "_land")))
	var tints := [Vector3(0.62, 0.74, 0.96), Vector3(1.0, 0.80, 0.46), Vector3(0.86, 0.85, 0.80)]
	if Wars.now.get("swap", false):
		tints = [tints[1], tints[0], tints[2]]
	_wash.set_shader_parameter("wash", tints)


func _color() -> void:
	var o := PackedFloat32Array()
	for t in Campaign.TOWNS:
		o.append(c.owner[t])
	while o.size() < 32:
		o.append(-1.0)
	_wash.set_shader_parameter("owner", o)
	_press.render_target_update_mode = SubViewport.UPDATE_ONCE
	_lines = c.wagons(c.player) if c.lead != "ff" else {}


# --- Places -----------------------------------------------------------------

func _k() -> float:
	return minf(size.x / VIEW.x, size.y / VIEW.y)


func place(t: String) -> Vector2:
	var m: Dictionary = Wars.now.map
	var d: Vector2 = Campaign.TOWNS[t].at - m.mid
	return size * 0.5 + Vector2(d.x * m.squeeze, -d.y) * m.scale * _k()


func _near(p: Vector2, reach := 60.0) -> String:
	var best := ""
	var least := reach
	for t in Campaign.TOWNS:
		var q := place(t)
		# The figures stand above their town, so a press on them counts too.
		var d := minf(p.distance_to(q), p.distance_to(q - Vector2(0, 34)) if _met(t) else 999.0)
		if d < least:
			least = d
			best = t
	# A press on an arrow means the town it points to.
	var a := army()
	if a and a.at != "" and not busy():
		for t in Campaign.neighbors(a.at):
			var d := p.distance_to(_road(a.at, t)[9])
			if d < minf(least, 34.0) and c.can_march(a, t) > 0:
				least = d
				best = t
	return best


func army() -> CampaignArmy:
	return c.armies[chosen] if chosen >= 0 else null


## The army at a town, as the picked army sees it. The corps of Frankfurt passes everyone, so it sees only itself.
func _met(t: String) -> CampaignArmy:
	if c.lead != "ff":
		return c.army_at(t)
	var a := Banker.corps(c)
	return a if a.at == t and t != "" else null


## A town that opens the money sheet when it is pressed.
func _till(t: String) -> bool:
	if c.lead == "ff":
		return t == "frankfurt" and (army() == null or army().at == t or c.can_march(army(), t) == 0)
	return c.owner[t] == Wars.NEUTRAL


func busy() -> bool:
	return c == null or c.foes_move or not c.pending.is_empty() or not c.event.is_empty() or hud.menu_open()


# --- Orders -----------------------------------------------------------------

## The A button, a click, or a second tap.
func act(t: String) -> void:
	if hud.menu_open():
		return
	if busy():
		_answer("Wait. The %s are moving" % _others(), place(spot))
		return
	if t == "":
		_answer("Pick a town", get_local_mouse_position())
		return
	spot = t
	if _till(t):
		# The road leads out of the war, to money or to men.
		press("purse")
		return
	var there := _met(t)
	if there and there.side == c.player:
		if there == army() and Siege.of(c, there) != "" and c.leads(there):
			press("siege")         # a second press on the besiegers opens the siege
		elif c.leads(there):
			_pick(c.armies.find(there))
		else:
			_say("%s belongs to an ally. It marches by itself" % there.title, t, false)
		return
	if army() == null:
		_say("Pick an army first", t, false)
		return
	var a := army()
	var how := c.can_march(a, t)
	if how == 0:
		_say(_why_not(a, t), t, false)
		return
	var from := a.at
	var was: int = c.owner[t]
	var did := c.march(a, t)
	main.saw("march")
	_walk[chosen] = [from, t, 0.0]
	main.sound.play("order")
	if did == "battle":
		wants.emit("save")
		wants.emit("fight")
		return
	_say(("The siege of %s begins" if Siege.on(c, t) else "Forced march to %s" if how == 2 else "%s taken" if was != c.player and c.lead != "ff" else "March to %s") % Campaign.TOWNS[t].name, t, true)
	_after()


func _after() -> void:
	_color()
	wants.emit("save")
	if c.result() >= 0:
		wants.emit("over")


func _why_not(a: CampaignArmy, t: String) -> String:
	if t in Campaign.neighbors(a.at) and Courts.refuses(c, a, t) != "":
		return Courts.refuses(c, a, t)
	if a.steps > 1:
		return "This army is done for the week"
	if not t in Campaign.neighbors(a.at):
		return "Too far. An army marches one road at a time"
	if a.side == 0 and c.flooded.has(t):
		return "The land is under water for %d more week%s" % [c.flooded[t], "" if c.flooded[t] == 1 else "s"]
	if a.steps == 1 and a.side == 1 and Temper.has(c, "austria") == 1 and Temper.level(c, 1) <= 0.0:
		return "The wagons block the road. No second march this week"
	if a.tired > 0 and a.steps == 1:
		return "The men are too tired for a second march"
	return "Another army of yours is there"


func _pick(i: int) -> void:
	if i != chosen:
		main.saw("army")
	chosen = i
	spot = c.armies[i].at
	main.sound.play("pick")
	_ring = {"town": spot, "born": Time.get_ticks_msec(), "col": Palette.FRANCE}


## The next army that can still do something, or simply the next one.
func _next_army(step := 1) -> void:
	var mine := range(c.armies.size()).filter(func(i): return c.leads(c.armies[i]) and c.armies[i].at != "")
	if mine.is_empty():
		chosen = -1
		return
	chosen = mine[posmod(mine.find(chosen) + step, mine.size())]


func press(id: String) -> void:
	if busy():
		return
	_seen["siege:" + army().at if id == "siege" and army() else id] = true
	match id:
		"go":
			act(spot)
		"camp":
			if army() and army().at != "":
				wants.emit("camp")
			else:
				_say("Pick an army first", spot, false)
		"siege":
			if army() and Siege.of(c, army()) != "":
				wants.emit("siege")
			else:
				_say("This army besieges no town", spot, false)
		"depot":
			var a := army()
			if a and c.build(a):
				_say("Depot built. Wagons now start here too", a.at, true)
				main.sound.play("order")
				wants.emit("save")
			else:
				_say(_why_no_depot(a), a.at if a and a.at != "" else spot, false)
		"reforms", "history", "courts", "purse", "nation":
			wants.emit(id)
		"orders":
			if Orders.any(c):
				wants.emit(id)
		"week":
			c.end_week()
			_wait = 0.25
			main.sound.play("order")
		"menu":
			wants.emit("menu")


func _why_no_depot(a: CampaignArmy) -> String:
	if a == null or a.at == "":
		return "Pick an army first"
	if a.at in c.depots[c.player]:
		return "%s already has a depot" % Campaign.TOWNS[a.at].name
	return "A depot takes a whole week. This army has marched" if a.steps > 0 else "Wagons cannot reach this town"


func _say(text: String, t: String, ok: bool) -> void:
	_note = {"text": text, "town": t, "ok": ok, "born": Time.get_ticks_msec()}
	_ring = {"town": t, "born": Time.get_ticks_msec(), "col": Palette.FRANCE if ok else Palette.BAD}
	if not ok:
		main.sound.play("drop")


## Who moves while the player waits.
func _others() -> String:
	return Campaign.MEN[1 - c.player] if c.lead == "" else "armies"


## Every press gets an answer, even one that lands on empty paper.
func _answer(text: String, at: Vector2) -> void:
	_note = {"text": text, "town": "", "pos": at, "ok": false, "born": Time.get_ticks_msec()}
	_tip_at = Time.get_ticks_msec()
	main.sound.play("drop")


## The answer to a signed paper, a decree or a promise.
func answer_paper(text: String) -> void:
	_say(text, army().at if army() and army().at != "" else Wars.now.first, true)


## The word that came of an event, or of a battle left to a general.
func tell(text: String, t := "") -> void:
	if text != "":
		c.news.append({"text": text, "at": t})
	_color()


# --- Input ------------------------------------------------------------------

func hear(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			main.press_at = e.position
			main.press_time = Time.get_ticks_msec()
			_hurry()
			var t := _near(e.position, 80.0)
			if hud.menu_open():
				return
			if busy():
				_answer("Wait. The %s are moving" % _others(), e.position)
				return
			if t == "":
				_answer("Tap a town" if army() else "Tap one of your armies", e.position)
				return
			# The first tap shows the plan. A second tap on the same town carries it out.
			var there := _met(t)
			if t == spot or (there and there.side == c.player) or army() == null or (c.can_march(army(), t) == 0 and not _till(t)):
				act(t)
			else:
				spot = t
				main.sound.play("tap")
				_say("Tap again to %s" % (("open the bank" if c.lead == "ff" else "open the Purse" if c.kassel.is_empty() else "open the contracts") if _till(t) else ("attack" if there else "besiege it" if _walled(t) else "march")), t, true)
				_ring.col = Palette.WARN
		return
	if e is InputEventMouseMotion:
		var t := _near(e.position)
		if t != "":
			spot = t
		return
	if e is InputEventMouseButton:
		if e.pressed and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			_hurry()
			act(_near(e.position))
		return
	if e.is_echo():
		return
	if e.is_action_pressed("act"):
		_hurry()
		act(spot)
	elif e.is_action_pressed("back"):
		if army() and army().at != "" and spot != army().at:
			spot = army().at
			main.sound.play("drop")
	elif e.is_action_pressed("prev_unit") or e.is_action_pressed("next_unit"):
		var was := chosen
		_next_army(-1 if e.is_action_pressed("prev_unit") else 1)
		if was != chosen:
			main.saw("army")
		if chosen >= 0:
			_pick(chosen)
	elif e.is_action_pressed("charge"):
		press("camp")
	elif e.is_action_pressed("add"):
		press("siege" if army() and Siege.of(c, army()) != "" else "depot")
	elif e.is_action_pressed("plays"):
		press("reforms")
	elif e.is_action_pressed("select_all"):
		press("orders" if Orders.any(c) else "purse")
	elif e.is_action_pressed("zoom_in"):
		if not c.temper.is_empty() and c.lead == "":
			press("nation")
	elif e.is_action_pressed("advise"):
		take_tip()
	elif e.is_action_pressed("find"):
		press("history")
	elif e.is_action_pressed("fast"):
		press("purse" if c.courts.is_empty() else "courts")
	elif e.is_action_pressed("pause"):
		press("week")
	elif e.is_action_pressed("menu"):
		press("menu")
	else:
		for d in [["form_1", Vector2.UP], ["form_2", Vector2.DOWN], ["form_3", Vector2.RIGHT], ["form_4", Vector2.LEFT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN], ["ui_right", Vector2.RIGHT], ["ui_left", Vector2.LEFT]]:
			if e.is_action_pressed(d[0]) and not e is InputEventJoypadMotion:
				hop(d[1])
				return


## Any press during the Austrian turn shows the next march at once.
func _hurry() -> void:
	if c.foes_move:
		_wait = 0.0


## Moves the pointer to the best town in that direction.
func hop(way: Vector2) -> void:
	var from := place(spot)
	var best := ""
	var least := INF
	for t in Campaign.TOWNS:
		var d := place(t) - from
		if t == spot or d.normalized().dot(way) < 0.5:
			continue
		# A road from here makes a town a likelier goal.
		var w := d.length() * (1.0 + 2.2 * (1.0 - d.normalized().dot(way))) * (0.7 if t in Campaign.neighbors(spot) else 1.0)
		if w < least:
			least = w
			best = t
	if best != "":
		spot = best
		main.sound.play("tap")


func update(dt: float) -> void:
	_clock += dt
	for i in _walk.keys():
		_walk[i][2] += dt * 2.6
		if _walk[i][2] >= 1.0:
			_walk.erase(i)
	if not hud.menu_open():
		# One push of the stick is one press, however long it lasts.
		if main.input_kind == Controls.Kind.PAD and Input.is_action_just_pressed("zoom_out"):
			take_tip()
		var stick := Input.get_vector("left", "right", "up", "down")
		_repeat -= dt
		if stick.length() < 0.5:
			_repeat = 0.0
		elif _repeat <= 0.0:
			hop(stick.normalized())
			_repeat = 0.26
		# News waits until nothing else asks for an answer.
		if not c.laurels.is_empty() and not busy() and _walk.is_empty() and c.result() < 0:
			wants.emit("laurels")
			return
		# A garrison that wants to talk does not wait for the player to look.
		if not busy() and _walk.is_empty() and c.result() < 0:
			for t in c.sieges:
				var a := Siege.army(c, t)
				if c.leads(a) and a.steps == 0 and Siege.yields(c, t) and c.sieges[t].get("told", -1) != c.week:
					c.sieges[t]["told"] = c.week
					_pick(c.armies.find(a))
					wants.emit("siege")
					return
		if c.foes_move and c.pending.is_empty():
			_wait -= dt
			if _wait <= 0.0:
				_foe_step()
	_buttons()
	_advise()
	queue_redraw()


func _foe_step() -> void:
	var s := c.next_step()
	_color()
	if s.is_empty():
		_ring = {}
		_next_army(0) if chosen >= 0 and c.armies[chosen].at != "" else _next_army()
		wants.emit("save")
		if c.result() >= 0:
			wants.emit("over")
		elif not c.event.is_empty():
			wants.emit("event")
		else:
			_say("A new week. Your move", c.armies[chosen].at if chosen >= 0 else spot, true)
			if chosen >= 0:
				spot = c.armies[chosen].at
		return
	_walk[s.army] = [s.from, s.to, 0.0]
	_ring = {"town": s.to, "born": Time.get_ticks_msec(), "col": Palette.side(c.armies[s.army].side)}
	main.sound.play("tap")
	_wait = STEP_PAUSE
	if s.did == "battle":
		main.sound.play("alarm")
		wants.emit("save")
		wants.emit("fight")
	elif c.result() >= 0:
		wants.emit("over")


func _buttons() -> void:
	_bar.visible = not hud.menu_open()
	var a := army()
	# On a phone the bar sits in the empty corner, where a thumb rests and no town lies.
	var corner: bool = main.input_kind == Controls.Kind.TOUCH and size.x > size.y * 1.8
	var wants_anchor := 1.0 if corner else 0.5
	if _bar.anchor_left != wants_anchor:
		_bar.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT if corner else PRESET_CENTER_BOTTOM)
		_bar.grow_horizontal = GROW_DIRECTION_BEGIN if corner else GROW_DIRECTION_BOTH
		_bar.grow_vertical = GROW_DIRECTION_BEGIN
		_bar.offset_bottom = -10
		_bar.offset_right = -12 if corner else 0
	var free := not busy()
	var how := c.can_march(a, spot) if a and free else 0
	_b.go.visible = how > 0
	if how > 0:
		var foe := _met(spot)
		_b.go.text = hud._label("act", ("Attack at %s" if foe else "Besiege %s" if _walled(spot) else "March to %s") % Campaign.TOWNS[spot].name)
	_b.go.modulate = Color(1.4, 1.25, 0.8)
	_b.camp.visible = free and a != null and a.at != ""
	_b.camp.text = hud._label("charge", "Camp")
	_b.siege.visible = free and a != null and Siege.of(c, a) != ""
	_b.siege.text = hud._label("add", "Siege")
	_b.siege.modulate = Color(1.4, 1.25, 0.8) if _b.siege.visible and Siege.yields(c, a.at) else Color(1.2, 1.13, 0.9)
	_b.depot.visible = free and a != null and c.can_build(a)
	_b.depot.text = hud._label("add", "Build depot")
	_b.reforms.visible = free
	_b.reforms.text = hud._label("plays", "Reforms")
	# The ministry waits for a decision, and there is will to spare.
	var idle: bool = free and c.decree[c.seat()].is_empty() and c.will[c.seat()] > 40.0 and Reforms.of(c.seat(), c.lead).any(func(id): return c.reform_block(id) == "")
	_b.reforms.modulate = Color(1.2, 1.13, 0.9) if idle else Color.WHITE
	_b.nation.visible = free and not c.temper.is_empty() and c.lead == ""
	if _b.nation.visible:
		var n := Temper.of(c, c.player)
		_b.nation.text = hud._label("zoom_in", ("Regents %d" % -roundi(Temper.level(c, 1)) if Temper.level(c, 1) < 0.0 else "Orange %d" % roundi(Temper.level(c, 1))) if Temper.id_of(c.player) == "republic" else "%s %s" % [n.gauge, str(snappedf(Temper.level(c, c.player), 0.5)).trim_suffix(".0")])
		_b.nation.modulate = Color(1.2, 1.13, 0.9) if n.acts.keys().any(func(id): return Temper.block(c, c.player, id) == "") else Color.WHITE
	_b.courts.visible = free and not c.courts.is_empty()
	_b.courts.text = hud._label("fast", "Courts")
	# A court that wavers, or talks to Vienna, asks for a look.
	var restless: bool = free and c.courts.keys().any(func(id): return Courts.stance(c, id) in [1, 2])
	_b.courts.modulate = Color(1.25, 1.0, 0.85) if restless else Color.WHITE
	_b.purse.visible = free and not (c.purse.is_empty() and c.kassel.is_empty() and c.bank.is_empty())
	if _b.purse.visible and c.lead == "ff":
		_b.purse.text = hud._label("fast", "Bank %d" % c.bank.gold)
		_b.purse.modulate = Color(1.2, 1.13, 0.9) if Banker.COURTS.keys().any(func(id): return Banker.block(c, id) == "") else Color.WHITE
	elif _b.purse.visible and not c.kassel.is_empty():
		_b.purse.text = hud._label("fast", "Contracts %d" % c.kassel.gold)
		var open_: bool = c.kassel.deals.size() < 4 and Landgrave.CORPS.keys().any(func(id): return Landgrave.block(c, id) == "")
		_b.purse.modulate = Color(1.3, 0.95, 0.8) if c.kassel.gold + Landgrave.weekly(c) < 0 else (Color(1.2, 1.13, 0.9) if open_ else Color.WHITE)
	elif _b.purse.visible:
		_b.purse.text = hud._label("fast", "Purse %d" % c.purse.gold)
		# The money does not reach, or the bankers and the landgrave have something to offer.
		_b.purse.modulate = Color(1.3, 0.95, 0.8) if c.purse.gold + Purse.income(c) < Purse.due(c) else (Color(1.2, 1.13, 0.9) if Purse.CORPS.keys().any(func(id): return Purse.block(c, id) == "") else Color.WHITE)
	_b.history.visible = free
	_b.history.text = hud._label("find", "History")
	_b.orders.visible = free and Orders.any(c)
	_b.orders.text = hud._label("select_all", "Orders")
	var asked: bool = _b.orders.visible and range(3).any(func(k): return Orders.open_on(c, k) != "" and c.can_answer(Orders.open_on(c, k)) and not Orders.open_on(c, k) in c.broken)
	_b.orders.modulate = Color(1.2, 1.13, 0.9) if asked else Color.WHITE
	_desk.reset_size()               # it does not shrink by itself when a button hides
	_desk.position.y = 10.0 if size.x > size.y else (76.0 if c.lead == "" else 112.0)
	_b.week.visible = true
	_b.week.text = hud._label("pause", "End week") if free else "The %s are moving" % _others()
	# When no army has a march left, the week waits for this button.
	var done := free and c.mine().all(func(x): return x.at == "" or x.steps > 0 or Siege.of(c, x) != "")
	_b.week.modulate = Color.WHITE.lerp(Color(1.4, 1.3, 0.95), 0.5 + 0.5 * sin(_clock * 6.0)) if done else Color.WHITE
	_b.menu.text = hud._label("menu", "Menu")


# --- Drawing ----------------------------------------------------------------

func _draw() -> void:
	if c == null:
		return
	var k := _k()
	_paper.size = SHEET * k
	_paper.position = (size - _paper.size) * 0.5
	_roads(k)
	_crossings(k)
	for t in c.flooded:
		_water(place(t), k)
	for t in c.sieges:
		_trenches(t, k)
	for t in Campaign.TOWNS:
		_landmark(t, k)
	for t in Campaign.TOWNS:
		_town(t, k)
	_ring_mark(k)
	_plan(k)
	_trains(k)
	var order := range(c.armies.size())
	order.sort_custom(func(x, y): return _stand(x).y < _stand(y).y)
	for i in order:
		if c.armies[i].at != "" or _walk.has(i) or c.pending.get("att", -1) == i:
			_figures(i, k)
	_pointer(k)
	_top()
	_panel()
	_news()
	_draw_note()
	if main.input_kind == Controls.Kind.TOUCH:
		var age: float = (Time.get_ticks_msec() - main.press_time) / 350.0
		if age < 1.0:
			draw_arc(main.press_at, 22.0 + 26.0 * age, 0, TAU, 40, Color(1, 1, 1, 0.9 * (1.0 - age)), 5.0, true)


## A road bends a little, always in the same way.
func _road(a: String, b: String) -> PackedVector2Array:
	if a > b:
		var back := _road(b, a)
		back.reverse()
		return back
	var p := place(a)
	var q := place(b)
	var side := (q - p).orthogonal() * (float((a + b).hash() % 100) / 100.0 - 0.5) * 0.16
	var out := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		out.append(p.lerp(q, t) + side * sin(t * PI) + (q - p).orthogonal() * 0.02 * sin(t * TAU * 2.0))
	return out


func _roads(k: float) -> void:
	var lines := _lines
	for r in Campaign.ROADS:
		var p := _road(r[0], r[1])
		var fed: bool = (lines.has(r[0]) and lines[r[0]][1] == r[1]) or (lines.has(r[1]) and lines[r[1]][1] == r[0])
		draw_polyline(p, Color("3a2c1c"), 5.5 * k if fed else 3.4 * k, true)
		draw_polyline(p, Color("7f9bd0") if fed else Color("cdbb8e"), 2.6 * k if fed else 1.4 * k, true)


## A bridge sign where a road crosses a river just before a town. The army in the town fights behind that river.
func _crossings(k: float) -> void:
	for t in Campaign.TOWNS:
		for n in Campaign.neighbors(t):
			if Ground.at(t, n).kind == "river":
				var p := _road(t, n)
				var gone := 0.0
				var off: float = _size_of(t, k) + 11.0 * maxf(k, 0.9)
				for i in 12:
					var step := p[i].distance_to(p[i + 1])
					if gone + step >= off:
						_sign("river", p[i].lerp(p[i + 1], (off - gone) / step), 7.5 * maxf(k, 0.95), (p[i + 1] - p[i]).angle())
						break
					gone += step


func _size_of(t: String, k: float) -> float:
	return (5.0 + Campaign.TOWNS[t].worth * 0.28) * maxf(0.85, k)


## A small engraved sign for a kind of ground. s: half its width.
func _sign(kind: String, p: Vector2, s: float, turn := 0.0) -> void:
	var ink := Palette.INK
	match kind:
		"river":
			# Water on both sides of a plank bridge.
			draw_set_transform(p, turn)
			for x in [-0.42, 0.0, 0.42]:
				draw_line(Vector2(x * s, -s * 1.25), Vector2(x * s, s * 1.25), Color("2f5876") if x != 0.0 else Color("8fb0bd"), s * 0.42, true)
			draw_rect(Rect2(-s * 0.85, -s * 0.36, s * 1.7, s * 0.72), Color("c9a66b"))
			for y in [-0.36, 0.36]:
				draw_line(Vector2(-s * 0.95, y * s), Vector2(s * 0.95, y * s), ink, 1.6, true)
			draw_set_transform(Vector2.ZERO)
		"hill", "pass":
			var tops: Array = [[0.0, 1.0, 1.0]] if kind == "hill" else [[-0.45, 0.75, 1.15], [0.45, 0.7, 1.5]]     # x, half width, height
			for m in tops:
				var line := PackedVector2Array()
				for i in 9:
					var u := i / 4.0 - 1.0
					var h: float = (1.0 - u * u) if kind == "hill" else (1.0 - absf(u))
					line.append(p + Vector2((m[0] + u * m[1]) * s, (0.5 - h * m[2]) * s))
				draw_colored_polygon(line, Color("d8c79c") if kind == "hill" else Color("e6dcc0"))
				draw_polyline(line, ink, 1.7, true)
				# Hachures on the side away from the light
				for i in range(5, 8):
					draw_line(line[i], line[i] + Vector2(-0.02 * s, (0.5 * s + p.y - line[i].y) * 0.75), ink, 1.3, true)


## The town's great building stands beside it, wherever it covers least.
func _landmark(t: String, k: float) -> void:
	if not Landmarks.has(t):
		return
	if _marks == null:
		_marks = load(Style.art("landmarks"))
	if _marks_for != [size, Wars.id]:
		_set_landmarks(k)
	var r: Rect2 = _marks_at[t]
	var lit := t == spot
	draw_set_transform(Vector2(r.get_center().x, r.end.y - r.size.y * 0.06), 0, Vector2(1, 0.22))
	draw_circle(Vector2.ZERO, r.size.x * 0.44, Color(0.12, 0.09, 0.05, 0.26))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect_region(_marks, r, Landmarks.cell(t, _marks.get_size()), Color(1.05, 1.0, 0.90) if lit else Color(0.93, 0.87, 0.76))


func _set_landmarks(k: float) -> void:
	_marks_for = [size, Wars.id]
	_marks_at.clear()
	k = maxf(0.85, k)
	var roads := PackedVector2Array()
	for r in Campaign.ROADS:
		roads.append_array(_road(r[0], r[1]))
	var full: Array[Rect2] = []
	var camps: Array[Rect2] = []          # where an army would stand
	for t in Campaign.TOWNS:
		var big := _size_of(t, k)
		full.append(Rect2(place(t) - Vector2.ONE * (big + 3.0), Vector2.ONE * (big + 3.0) * 2.0))
		full.append(_name_box(t, k))
		camps.append(Rect2(place(t) + Vector2(-27, -64) * k, Vector2(60, 66) * k))
	for t in Campaign.TOWNS:
		if not Landmarks.has(t):
			continue
		var side := (58.0 if Campaign.TOWNS[t].worth > 9 else 48.0) * k
		var gap := _size_of(t, k) + side * 0.5
		var best := INF
		for way in [Vector2(1, -0.45), Vector2(-1, -0.45), Vector2(0.75, -0.95), Vector2(-0.75, -0.95), Vector2(0, -1.05), Vector2(1.1, 0.1), Vector2(-1.1, 0.1), Vector2(1.45, -0.3), Vector2(-1.45, -0.3), Vector2(1.7, 0.2), Vector2(-1.7, 0.2), Vector2(1.3, 0.7), Vector2(-1.3, 0.7)]:
			var r := Rect2(place(t) + way * gap - Vector2.ONE * side * 0.5, Vector2.ONE * side)
			var cost: float = way.length() * 9.0
			for o in full:
				cost += r.intersection(o).get_area() / (side * side) * 90.0
			for o in camps:
				cost += r.intersection(o).get_area() / (side * side) * 34.0
			for p in roads:
				cost += 1.6 if r.grow(-side * 0.12).has_point(p) else 0.0
			if not Rect2(Vector2(8, 60), size - Vector2(16, 190)).encloses(r):
				cost += 60.0
			if cost < best:
				best = cost
				_marks_at[t] = r
		full.append(_marks_at[t])


func _name_size(t: String) -> int:
	var worth: int = Campaign.TOWNS[t].worth
	return 23 if worth > 20 else (19 if worth >= 6 else 17)


## Where the name of a town is written.
func _name_box(t: String, k: float) -> Rect2:
	var p := place(t)
	var big := _size_of(t, k)
	var px := _name_size(t)
	var wide := hud.title_font.get_string_size(Campaign.TOWNS[t].name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := p + Vector2(-wide * 0.5, big + 5.0 + px * 0.8)
	match Campaign.TOWNS[t].get("label", ""):          # another name needs the room below
		"up":
			at.y = p.y - big - 12.0
		"left":
			at = p + Vector2(-wide - big - 12.0, px * 0.75)
	return Rect2(at - Vector2(0, px * 0.8), Vector2(wide, px))


func _town(t: String, k: float) -> void:
	var w: Dictionary = Campaign.TOWNS[t]
	var p := place(t)
	var big := _size_of(t, k)
	var col := Palette.side(c.owner[t])
	if Siege.level(t) > 0:
		_bastions(p, (big + 4.0) * (1.5 if t in c.depots[c.owner[t]] else 1.3), Siege.level(t), Siege.walls(c, t))
	if t in c.depots[c.owner[t]]:
		# A depot is a walled square.
		var r := Rect2(p - Vector2.ONE * (big + 4.0), Vector2.ONE * (big + 4.0) * 2.0)
		draw_rect(r, Palette.PAPER)
		draw_rect(r, Palette.INK, false, 2.0)
	draw_circle(p, big + 1.5, Palette.INK)
	draw_circle(p, big, col)
	draw_circle(p, big * 0.35, Color("e9dfc0"))
	if c.owner[t] == Wars.NEUTRAL:
		col = Palette.NEUTRAL
	var px := _name_size(t)
	var box := _name_box(t, k)
	var at := Vector2(box.position.x, box.end.y - px * 0.2)
	if c.army_at(t) and w.get("label", "") == "":
		at.y += 13.0 * k
	draw_string_outline(hud.title_font, at, w.name, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, Color("d8c79c", 0.85))
	draw_string(hud.title_font, at, w.name, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.INK)
	if c.owner[t] == Wars.NEUTRAL:
		return
	# The ground around the town stands before its name.
	_sign(Ground.at(t).kind, at + Vector2(-px * 0.62, -px * 0.32), px * 0.46)


## The star of a fortress. A stronger one has more points. Broken walls lose their color.
func _bastions(p: Vector2, r: float, level: int, walls: float) -> void:
	var n := 3 + level
	var line := PackedVector2Array()
	for i in n:
		var a := TAU * i / n - PI * 0.5
		# Each bastion is an arrowhead on a narrow neck.
		for s in [[-0.30, 0.98], [-0.17, 1.02], [-0.22, 1.24], [0.0, 1.62], [0.22, 1.24], [0.17, 1.02], [0.30, 0.98]]:
			line.append(p + Vector2.from_angle(a + s[0] * TAU / n * 1.25) * r * s[1])
	draw_colored_polygon(line, Color("b98f5e").lerp(Color("6d5a49"), 1.0 - walls))
	line.append(line[0])
	draw_polyline(line, Palette.INK, 2.0, true)


## A siege: zigzag trenches that come closer as the walls fall, two guns, and the state of the walls.
func _trenches(t: String, k: float) -> void:
	k = maxf(0.85, k)
	var p := place(t)
	var s: Dictionary = c.sieges[t]
	var far := _size_of(t, k) + (34.0 - 4.0 * mini(3, s.weeks)) * k
	for ring in 1 + mini(2, s.weeks):
		var line := PackedVector2Array()
		for i in 15:
			var a := lerpf(PI * 0.12, PI * 1.12, i / 14.0)
			line.append(p + Vector2.from_angle(a) * (far + ring * 9.0 * k + (3.5 if i % 2 else -3.5) * k))
		draw_polyline(line, Color("d8c79c"), 5.0 * k, true)
		draw_polyline(line, Color("4a3826"), 2.6 * k, true)
	if Siege.has_guns(c, t):
		for a in [PI * 0.38, PI * 0.9]:
			var q: Vector2 = p + Vector2.from_angle(a) * (far + 8.0 * k)
			var way := (p - q).normalized()
			draw_line(q - way * 5.0 * k, q + way * 12.0 * k, Palette.INK, 6.0 * k, true)
			draw_circle(q, 5.5 * k, Palette.INK)
			draw_circle(q, 3.2 * k, Color("a07a4c"))
			var puff := fposmod(_clock * 0.45 + a, 1.0)
			draw_circle(q + way * (15.0 + 16.0 * puff) * k, (3.0 + 8.0 * puff) * k, Color(0.90, 0.87, 0.80, 0.65 * (1.0 - puff)))


## A hostile fortress with no field army in it. A march there starts a siege.
func _walled(t: String) -> bool:
	return Siege.level(t) > 0 and c.owner[t] != c.player and c.lead == "" and c.owner[t] != Wars.NEUTRAL


func _stand(i: int) -> Vector2:
	if _walk.has(i):
		var w: Array = _walk[i]
		var p := _road(w[0], w[1])
		var at: float = clampf(w[2], 0.0, 1.0) * (p.size() - 1)
		# A battle stops the attacker halfway.
		if c.armies[i].at != w[1]:
			at = minf(at, (p.size() - 1) * 0.55)
		var n := mini(int(at), p.size() - 2)
		return p[n].lerp(p[n + 1], at - n)
	if not c.pending.is_empty() and c.pending.att == i:
		return _road(c.pending.from, c.pending.at)[7]
	if c.armies[i].at == "":
		return Vector2(-999, -999)
	if Siege.of(c, c.armies[i]) != "":
		return place(c.armies[i].at) + Vector2(-50, 22) * _k()       # besiegers camp outside the walls
	# The city's corps camps beside the town, so an army there stays in sight.
	return place(c.armies[i].at) + (Vector2(46, 26) * _k() if c.armies[i].state == "ff" and c.army_at(c.armies[i].at) else Vector2.ZERO)


## Three soldiers and a flag stand for an army. The bar shows its strength.
func _figures(i: int, k: float) -> void:
	var a: CampaignArmy = c.armies[i]
	var p := _stand(i) - Vector2(0, 7)
	k = maxf(0.85, k)
	var spent: bool = c.leads(a) and a.steps > 1 and not c.foes_move
	var tone := Color(0.72, 0.70, 0.66) if spent else Color(1.3, 1.27, 1.2)
	var coat: String = a.regiments[0].uniform
	if not _sheets.has(coat):
		_sheets[coat] = load(Style.art(coat))      # kept, because a drawing does not hold on to its picture
	var sheet: Texture2D = _sheets[coat]
	var cell := Vector2(sheet.get_width() / 16.0, sheet.get_height() / 8.0)
	var h := 76.0 * k
	draw_set_transform(p + Vector2(0, 2), 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 25.0 * k, Color(0.12, 0.09, 0.05, 0.38))
	draw_set_transform(Vector2.ZERO)
	var foot := p + Vector2(15, -3) * k
	draw_line(foot, foot - Vector2(0, 56) * k, Palette.INK, 2.5 * k)
	var wave := sin(_clock * 2.2 + i) * 2.0
	var f := foot - Vector2(0, 56) * k
	var cloth := PackedVector2Array([f, f + Vector2(15, wave) * k, f + Vector2(29, 0) * k, f + Vector2(29, 18) * k, f + Vector2(15, 18 + wave) * k, f + Vector2(0, 18) * k])
	if a.state != "":
		# The flags of 1747 come from the sheet that the battlefield uses.
		if _flags == null:
			_flags = load(Style.art("flags"))
		var fc := Vector2(_flags.get_width() / 4.0, _flags.get_height() / float(Nations.COATS.size()))
		draw_texture_rect_region(_flags, Rect2(foot - Vector2(6, 60) * k, Vector2(32, 48) * k), Rect2(Vector2(fc.x * (int(_clock * 5.0 + i) % 4), fc.y * Nations.COATS.find(coat.left(2))), fc), tone)
		cloth.clear()
	elif a.court != "":
		_court_flag(a.court, f, wave, k, tone)
	elif a.side == 0:
		draw_colored_polygon(cloth, Color("e4dcc4") * tone)
		draw_colored_polygon(PackedVector2Array([f, f + Vector2(11, 0) * k, f + Vector2(0, 9) * k]), Palette.FRANCE)
		draw_colored_polygon(PackedVector2Array([f + Vector2(29, 18) * k, f + Vector2(18, 18) * k, f + Vector2(29, 9) * k]), Palette.FRANCE)
		draw_colored_polygon(PackedVector2Array([f + Vector2(18, 0) * k, f + Vector2(29, 0) * k, f + Vector2(29, 9) * k]), Palette.BAD)
		draw_colored_polygon(PackedVector2Array([f + Vector2(0, 9) * k, f + Vector2(11, 18) * k, f + Vector2(0, 18) * k]), Palette.BAD)
	else:
		draw_colored_polygon(cloth, Color("c79a34") * tone)
		draw_circle(f + Vector2(14, 9) * k, 4.5 * k, Palette.INK)
	if not cloth.is_empty():
		cloth.append(f)
		draw_polyline(cloth, Palette.INK, 1.5, true)
	# The rows of a sheet are eight directions, and the columns are frames. See Sprites.
	var row := 3 if a.side == 0 else 5
	var frame := Sprites.FOOT_STAND
	if _walk.has(i):
		frame = Sprites.FOOT_MARCH + int(_clock * 9.0) % 6
		row = 2 if place(_walk[i][1]).x > place(_walk[i][0]).x else 6
	for n in 3:
		var at := p + Vector2(-19 + 12 * n, [-3, 1, -1][n]) * k
		var w := h * cell.x / cell.y
		draw_texture_rect_region(sheet, Rect2(at - Vector2(w * 0.5, h * 0.825), Vector2(w, h)), Rect2(Vector2(cell.x * frame, cell.y * row), cell), tone)
	var bar := Rect2(p + Vector2(-26, 5) * k, Vector2(52, 6) * k)
	draw_rect(bar, Palette.INK)
	draw_rect(Rect2(bar.position + Vector2.ONE, Vector2((bar.size.x - 2.0) * minf(1.0, a.strength()), bar.size.y - 2.0)), Palette.side(a.side).lightened(0.15))
	if i == c.king:
		_crown(foot - Vector2(0, 62) * k, k)
	if a.hungry > 0 and c.leads(a):
		_badge(p + Vector2(-32, -40) * k, "!", Palette.BAD)


## A crown over the flag marks the army King Frederick rides with.
func _crown(p: Vector2, k: float) -> void:
	var s := PackedVector2Array([Vector2(-10, 0), Vector2(-12, -11), Vector2(-5, -5), Vector2(0, -14), Vector2(5, -5), Vector2(12, -11), Vector2(10, 0)])
	for i in s.size():
		s[i] = p + s[i] * k
	draw_colored_polygon(s, Color("e2b33c"))
	s.append(s[0])
	draw_polyline(s, Palette.INK, 1.8 * k, true)


## The small flag of a German division, over the same cloth as the others.
func _court_flag(court: String, f: Vector2, wave: float, k: float, tone: Color) -> void:
	var bands: Array = {"bavaria": ["e4e2da", "6f93c4"], "wurttemberg": ["2f3036", "a83a32"], "saxony": ["e4e2da", "4c8a4e"]}[court]
	for i in 6:
		var x0 := i * 29.0 / 6.0
		var x1 := (i + 1) * 29.0 / 6.0
		var y0 := wave * sin(x0 / 29.0 * PI)
		var y1 := wave * sin(x1 / 29.0 * PI)
		for j in 2:
			var col := Color(bands[(i + j) % 2] if court == "bavaria" else bands[j])
			draw_colored_polygon(PackedVector2Array([f + Vector2(x0, y0 + j * 9) * k, f + Vector2(x1, y1 + j * 9) * k, f + Vector2(x1, y1 + j * 9 + 9) * k, f + Vector2(x0, y0 + j * 9 + 9) * k]), col * tone)


## Silver on the road: a covered wagon beside the town where each train rests tonight.
func _trains(k: float) -> void:
	if c.bank.is_empty():
		return
	k = maxf(0.85, k)
	var n := {}
	for t in c.bank.trains:
		var i: int = n.get(t.at, 0)
		n[t.at] = i + 1
		if t.at != t.to:
			var on := _road(t.at, Banker.next_town(t.at, t.to))
			for j in range(3, 10, 2):
				draw_line(on[j], on[j + 1], Color("b0862c"), 5.0 * k, true)
		var p := place(t.at) + Vector2(-44 - 34 * (i % 2), 14 + 26 * (i / 2)) * k
		draw_set_transform(p, 0, Vector2.ONE * k)
		var top := PackedVector2Array([Vector2(-17, -4), Vector2(-15, -17), Vector2(-6, -21), Vector2(6, -21), Vector2(15, -17), Vector2(17, -4)])
		draw_colored_polygon(top, Color("8d7a55") if t.hidden else Color("e6dcc0"))
		top.append(top[0])
		draw_polyline(top, Palette.INK, 1.8, true)
		for x in [-7, 0, 7]:
			draw_line(Vector2(x, -5), Vector2(x * 0.9, -20), Color(Palette.INK, 0.6), 1.2, true)
		draw_rect(Rect2(-18, -5, 36, 6), Color("7a5534"))
		draw_rect(Rect2(-18, -5, 36, 6), Palette.INK, false, 1.5)
		for x in [-10, 10]:
			draw_circle(Vector2(x, 3), 6.0, Palette.INK)
			draw_circle(Vector2(x, 3), 3.8, Color("a07a4c"))
		draw_set_transform(Vector2.ZERO)
		var s := str(t.sum)
		draw_string_outline(hud.font, p + Vector2(-20, 24) * k, s, HORIZONTAL_ALIGNMENT_CENTER, 40 * k, 17, 6, Color("d8c79c", 0.9))
		draw_string(hud.font, p + Vector2(-20, 24) * k, s, HORIZONTAL_ALIGNMENT_CENTER, 40 * k, 17, Palette.INK)


## Flooded land around a town: a lake with engraved ripples.
func _water(p: Vector2, k: float) -> void:
	var edge := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		edge.append(p + Vector2(cos(a) * 52.0, sin(a) * 37.0) * k * (1.0 + 0.10 * sin(a * 3.0 + p.x) + 0.07 * sin(a * 5.0)))
	draw_colored_polygon(edge, Color("5f7f8c", 0.88))
	edge.append(edge[0])
	draw_polyline(edge, Color(Palette.INK, 0.8), 1.8, true)
	for n in 6:
		var y := (-25.0 + n * 10.0) * k
		var w := sqrt(maxf(0.0, 1.0 - pow(y / (39.0 * k), 2.0))) * 42.0 * k
		var line := PackedVector2Array()
		for i in 13:
			line.append(p + Vector2(lerpf(-w, w, i / 12.0), y + sin(i * 1.3 + _clock * 1.6 + n) * 1.8 * k))
		draw_polyline(line, Color(0.92, 0.94, 0.90, 0.55), 1.4, true)


func _badge(p: Vector2, s: String, col: Color) -> void:
	draw_circle(p, 12, Palette.INK)
	draw_circle(p, 10.5, col)
	draw_string(hud.font, p + Vector2(-9, 7), s, HORIZONTAL_ALIGNMENT_CENTER, 18, 19, Color.WHITE)


func _ring_mark(k: float) -> void:
	if _ring.is_empty():
		return
	var age: float = (Time.get_ticks_msec() - _ring.born) / 700.0
	if age < 1.0:
		draw_arc(place(_ring.town), (18.0 + 40.0 * age) * k, 0, TAU, 48, Color(_ring.col, 1.0 - age), 6.0 * (1.0 - age) + 1.0, true)


## Arrows to every town the picked army can reach. The one under the pointer is bold.
func _plan(k: float) -> void:
	var a := army()
	if a == null or busy():
		return
	for t in Campaign.neighbors(a.at):
		var how := c.can_march(a, t)
		if how == 0:
			continue
		var p := _road(a.at, t)
		var foe := _met(t)
		var col := Palette.BAD if foe else Palette.FRANCE
		var here: bool = t == spot
		var tip := p[9]
		var way := (p[9] - p[8]).normalized()
		if foe:
			# What the attack runs into.
			var g: String = Ground.at(t, a.at).kind
			var q := p[5]
			if g != "open":
				draw_circle(q, 14.0 * maxf(k, 0.95), Palette.BAD)
				draw_circle(q, 12.0 * maxf(k, 0.95), Palette.PAPER)
				_sign(g, q, 7.0 * maxf(k, 0.95))
		if here:
			draw_polyline(p.slice(2, 10), Color(1, 1, 1, 0.8), 11.0 * k, true)
			draw_polyline(p.slice(2, 10), col, 7.0 * k, true)
		var s := (19.0 if here else 13.0 + 2.5 * sin(_clock * 4.0)) * maxf(k, 0.95)
		var head := PackedVector2Array([tip + way * s, tip - way * s * 0.4 + way.orthogonal() * s * 0.75, tip - way * s * 0.4 - way.orthogonal() * s * 0.75])
		draw_colored_polygon(head, col)
		head.append(head[0])
		draw_polyline(head, Color(1, 1, 1, 0.85), 1.6, true)


func _pointer(k: float) -> void:
	if busy() and not c.foes_move:
		return
	var a := army()
	if a and a.at != "" and not c.foes_move:
		draw_arc(place(a.at), 27.0 * k, 0, TAU, 48, Color(1, 1, 1, 0.9), 5.0, true)
		draw_arc(place(a.at), 27.0 * k, 0, TAU, 48, Palette.FRANCE, 2.5, true)
	if c.foes_move:
		return
	var r := (20.0 + 2.0 * sin(_clock * 5.0)) * k
	for n in 4:
		var at := PI / 4 + n * PI / 2
		draw_arc(place(spot), r, at - 0.42, at + 0.42, 10, Color.WHITE, 6.0, true)
		draw_arc(place(spot), r, at - 0.36, at + 0.36, 10, Palette.INK, 3.0, true)


func _box(r: Rect2) -> void:
	draw_rect(r, Color(Palette.PAPER, 0.95))
	draw_rect(r, Palette.INK, false, 2.0)
	draw_rect(r.grow(-4), Color(Palette.INK, 0.5), false, 1.0)


func _put(p: Vector2, s: String, px: int, col := Palette.INK, f: Font = null, w := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(f if f else hud.font, p, s, al, w, px, col)


## Date and the will to fight of both sides.
func _top() -> void:
	var w := 760.0
	var x := (size.x - w) * 0.5
	_box(Rect2(x, 4, w, 64))
	if c.lead == "ff":
		_box(Rect2(x, 70, w, 34))
		var worth := Banker.wealth(c)
		_put(Vector2(x + 18, 93), "Worth %d of %d" % [worth, Banker.GOAL], 18, Palette.GOOD.darkened(0.4) if worth >= Banker.GOAL else Palette.INK)
		var gap := Banker.ahead(c)
		var calm: bool = absf(gap) <= Banker.AHEAD
		_put(Vector2(x + 240, 93), "In balance" if calm else "%s far ahead" % ("France is" if gap > 0.0 else "The allies are"), 18, Palette.GOOD.darkened(0.4) if calm else Palette.BAD, null, 280, HORIZONTAL_ALIGNMENT_CENTER)
		var free := ceili(c.will[2])
		_put(Vector2(x + w - 248, 93), "Liberty %d, keep %d" % [free, Banker.FREE], 18, Palette.BAD if free < Banker.FREE + 8 else Palette.INK)
	if not c.kassel.is_empty():
		# What the regent is judged by: the chest, the men and the patience of the people at home.
		_box(Rect2(x, 70, w, 34))
		var rich := Landgrave.wealth(c)
		_put(Vector2(x + 18, 93), "Chest %d of %d" % [rich, Landgrave.GOAL], 18, Palette.GOOD.darkened(0.4) if rich >= Landgrave.GOAL else Palette.INK)
		var men := roundi(Landgrave.whole(c) * 100.0)
		_put(Vector2(x + 260, 93), "Men %d of 100, keep %d" % [men, roundi(Landgrave.WHOLE * 100.0)], 18, Palette.BAD if men < 70 else Palette.INK, null, 240, HORIZONTAL_ALIGNMENT_CENTER)
		var calm := ceili(c.will[c.seat()])
		_put(Vector2(x + w - 248, 93), "Patience at home %d" % calm, 18, Palette.BAD if calm < 35 else Palette.INK)
	_put(Vector2(x + 260, 36), c.date(), 26, Palette.INK, hud.title_font, 240, HORIZONTAL_ALIGNMENT_CENTER)
	var left := Campaign.WEEKS - c.week
	_put(Vector2(x + 260, 60), "%d week%s to %s" % [left, "" if left == 1 else "s", Wars.now.end], 17, Palette.INK_SOFT, null, 240, HORIZONTAL_ALIGNMENT_CENTER)
	for side in 2:
		var bx := x + 18 + side * (w - 18 * 2 - 230)
		_put(Vector2(bx, 32), "%s will to fight  %d" % ["The allies'" if c.lead == "ff" and side == 1 else Campaign.LAND[side] + "'s", ceili(c.will[side])], 18)
		draw_rect(Rect2(bx, 42, 230, 14), Color(Palette.INK, 0.25))
		draw_rect(Rect2(bx, 42, 230 * c.will[side] / 100.0, 14), Palette.side(side))
		draw_rect(Rect2(bx, 42, 230, 14), Palette.INK, false, 1.5)


## What the pointer rests on, and what a press would do.
func _panel() -> void:
	var lines := []          # [text, size, color]
	var t: Dictionary = Campaign.TOWNS[spot]
	var a := army()
	var there := c.army_at(spot)
	var fed := _lines
	lines.append([t.name.trim_prefix("To ") if c.lead == "ff" else t.name, 27, Palette.INK])
	if c.lead == "ff":
		_silver_road(lines, a, there)
		return
	if c.owner[spot] == Wars.NEUTRAL:
		_far(lines, t)
		return
	lines.append(["%s. Worth %d%s." % [Campaign.OF[c.owner[spot]], t.worth, ", with a depot" if spot in c.depots[c.owner[spot]] else ""], 18, Palette.INK_SOFT])
	if Siege.level(spot) > 0:
		_fort(lines)
	if there:
		lines.append([there.title, 21, Palette.side(there.side).darkened(0.25)])
		if there.side == c.player:
			lines.append(["General %s" % there.general.name, 18, Palette.INK_SOFT])
		lines.append(["%d men, %s" % [there.men(), CampRow.grade(_grade(there)).to_lower()], 18, Palette.INK])
		if there.court != "":
			var mood := Courts.stance(c, there.court)
			lines.append([["Loyal to France", "Uneasy. It stays on friendly ground.", "Holding back. It will not march.", "Gone over to Austria"][mood], 18, CourtCard.color(mood)])
		if there.side == c.player:
			lines.append(["Supplied" if c.fed(there) else "No supplies. Men will fall out.", 18, Palette.GOOD if c.fed(there) else Palette.BAD])
			if there.tired > 0:
				lines.append(["Tired from a forced march", 18, Palette.WARN])
			if c.leads(there) and not there.vacancies().is_empty():
				lines.append(["A regiment needs a colonel", 18, Palette.WARN])
			var sold: Array = there.regiments.filter(func(r): return r.has("kassel")) if not c.leads(there) else []
			if not sold.is_empty():
				lines.append(["Rented from you: " + ", ".join(sold.map(func(r): return r.name)), 17, Palette.FRANCE])
			var drill := c.to_drill(there) if c.leads(there) else []
			if not drill.is_empty():
				var name: String = Reforms.LIST[drill[0]].name
				lines.append([("Drills this week: %s" if there.steps == 0 and c.fed(there) else "Has not drilled: %s") % name, 18, Palette.FRANCE])
			if there.lives > 0 and not c.fed(there):
				lines.append(["Lives off the land, week %d of %d" % [there.lives, Temper.LIVES], 18, Palette.WARN])
			if there.steps > 1:
				lines.append(["Done for this week", 18, Palette.INK_SOFT])
		elif there.hungry > 0:
			lines.append(["Short of food", 18, Palette.GOOD])
	if there and there.dug > 0:
		lines.append(["Dug in: %d%% stronger if attacked" % roundi(there.dug * Temper.DUG_WORTH * 100.0), 18, Palette.INK])
	if c.flooded.has(spot):
		lines.append(["Flooded for %d more week%s" % [c.flooded[spot], "" if c.flooded[spot] == 1 else "s"], 18, Palette.FRANCE])
	if there and there.side != c.player and not there.reforms.is_empty():
		lines.append(["Reforms: " + ", ".join(there.reforms.map(func(id): return Reforms.LIST[id].name)), 17, Palette.INK_SOFT])
	if a and a.at != "" and spot != a.at and not busy():
		var how := c.can_march(a, spot)
		if how > 0:
			lines.append(["", 6, Palette.INK])
			if there:
				var g := c.ground_for(there, spot, a.at)
				lines.append(["Attack: " + chance(c.odds(a, there, spot, a.at)), 20, Palette.BAD])
				if g.kind == "open":
					lines.append(["The siege lines. They favor no one." if Siege.of(c, there) != "" else "Open fields. They favor no one.", 18, Palette.INK_SOFT])
				else:
					lines.append(["They hold %s." % g.place, 18, Palette.INK])
					lines.append([{"hill": "You must climb.", "river": "You must cross a bridge or ford.", "pass": "You must fight up a valley."}[g.kind], 18, Palette.BAD])
				var mine := c.ground_for(a, a.at, spot)
				lines.append(["If you stay and they come: " + chance(1.0 - c.odds(there, a, a.at, spot)), 18, Palette.FRANCE])
				if mine.kind != "open":
					lines.append(["You would hold %s." % mine.place, 18, Palette.INK_SOFT])
				if c.ways_out(there, a.at).is_empty():
					lines.append(["They have no way out", 18, Palette.GOOD])
			else:
				lines.append(["March here" if c.owner[spot] == c.player else "Begin a siege" if _walled(spot) else "Take this town", 20, Palette.FRANCE])
				if _walled(spot):
					var n := Siege.weeks_left(c, a, spot)
					lines.append(["About %d week%s until it takes terms" % [n, "" if n == 1 else "s"], 18, Palette.INK])
				_threats(lines, a, spot)
			var ok: bool = fed.has(spot) or (c.owner[spot] != c.player and fed.has(a.at) and fed[a.at][0] < c.reach(c.player))
			lines.append([("Wagons can bring the heavy guns" if _walled(spot) else "Wagons can follow") if ok else ("No wagons, so no heavy guns" if _walled(spot) else "No wagons can reach it"), 18, Palette.GOOD if ok else Palette.BAD])
			if how == 2:
				if Temper.inner(c, a, spot):
					lines.append(["Second march on inner lines: no losses", 18, Palette.GOOD])
				else:
					lines.append(["Forced march: %d men in 100 fall out" % roundi(c.stragglers(c.player) * 100.0), 18, Palette.WARN])
	if a and a.at == spot and there == a:
		_threats(lines, a, spot)
	elif a == null or c.can_march(a, spot) == 0:
		lines.append(["Ground: %s" % Ground.KINDS[Ground.at(spot).kind].name.to_lower(), 18, Palette.INK_SOFT])
	_sheet(lines)


## What the walls are worth, and how a siege of them stands.
func _fort(lines: Array) -> void:
	var w := roundi(Siege.walls(c, spot) * 100.0)
	lines.append([Siege.NAMES[Siege.level(spot)] + ("" if w == 100 else ". Walls %d of 100" % w), 18, Palette.INK if w > 45 else Palette.WARN])
	if not Siege.on(c, spot):
		return
	var a := Siege.army(c, spot)
	var s: Dictionary = c.sieges[spot]
	lines.append(["Besieged by %s, week %d" % ["you" if c.leads(a) else a.named(), s.weeks + 1], 18, Palette.side(a.side).darkened(0.2)])
	lines.append(["Bread for %d week%s" % [s.food, "" if s.food == 1 else "s"], 18, Palette.INK])
	lines.append(["Heavy guns are in place" if Siege.has_guns(c, spot) else "No heavy guns: no wagons", 18, Palette.INK_SOFT])
	if a.side != c.player:
		lines.append(["Beat the besiegers to free it", 18, Palette.FRANCE])


## The panel for the banker: who stands here, what travels here, and what the raiders may do.
func _silver_road(lines: Array, a: CampaignArmy, there: CampaignArmy) -> void:
	if c.owner[spot] == Wars.NEUTRAL:
		lines.append(["Your free city" if spot == "frankfurt" else "Neutral", 18, Palette.INK_SOFT])
	else:
		lines.append(["%s hands." % Campaign.OF[c.owner[spot]], 18, Palette.INK_SOFT])
	for b in Banker.COURTS:
		if Banker.target(c, b) == spot:
			lines.append(["Silver for %s goes here" % Banker.COURTS[b].name, 18, Palette.INK])
	if there:
		lines.append([there.title, 20, Palette.side(there.side).darkened(0.25)])
		lines.append(["%d men%s" % [there.men(), ", short of food" if there.hungry > 0 else ""], 18, Palette.INK])
	if a and a.at == spot:
		lines.append([a.title, 21, Palette.FRANCE])
		lines.append(["%d men, %s" % [a.men(), CampRow.grade(_grade(a)).to_lower()], 18, Palette.INK])
		if a.tired > 0:
			lines.append(["Tired from a forced march", 18, Palette.WARN])
		if a.steps > 1:
			lines.append(["Done for this week", 18, Palette.INK_SOFT])
	for t in c.bank.trains:
		if t.at == spot:
			lines.append(["%d,000 for %s%s" % [t.sum, Banker.COURTS[t.court].name, ", in barrels" if t.hidden else ""], 18, Color("7a5a12")])
			lines.append(["Raiders find it %d times in 100" % roundi(Banker.chance(c, t) * 100.0), 17, Palette.BAD])
	if a and a.at != "" and spot != a.at and c.can_march(a, spot) > 0:
		lines.append(["March here", 20, Palette.FRANCE])
		if c.can_march(a, spot) == 2:
			lines.append(["Forced march: %d men in 100 fall out" % roundi(c.stragglers(c.player) * 100.0), 18, Palette.WARN])
	lines.append(["Ground: %s" % Ground.KINDS[Ground.at(spot).kind].name.to_lower(), 18, Palette.INK_SOFT])
	_sheet(lines)


## A road that leads out of the war.
func _far(lines: Array, t: Dictionary) -> void:
	var line := ""
	for word in t.far.split(" "):
		if hud.font.get_string_size(line + word, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x > 276.0:
			lines.append([line.strip_edges(), 18, Palette.INK])
			line = ""
		line += word + " "
	lines.append([line.strip_edges(), 18, Palette.INK])
	lines.append(["Neutral. No army may enter.", 18, Palette.INK_SOFT])
	_sheet(lines)


func _sheet(lines: Array) -> void:
	var h := 20.0
	for l in lines:
		h += l[1] * 1.28
	var r := Rect2(12, size.y * 0.36, 306, h)
	if _tall():
		r.position.y = size.y * 0.5 + 420.0 * _k()
		r.position.y = minf(r.position.y, size.y - 84 - h)
	else:
		# The note stands under the panel, so both must fit. The buttons in the upper corner stay free.
		r.position.y = maxf(_desk.position.y + _desk.size.y + 8.0, minf(r.position.y, _floor() - _tip_height() - 8.0 - h))
	_box(r)
	var y := r.position.y + 8.0
	for l in lines:
		y += l[1] * 1.28
		_put(Vector2(r.position.x + 16, y - l[1] * 0.22), l[0], l[1], l[2], hud.title_font if l[1] > 20 else null, r.size.x - 24)
	_tip(r.end.y + 8.0)


## What the ground at a town would do for this army, and how it would stand against each enemy one road away.
func _threats(lines: Array, a: CampaignArmy, t: String) -> void:
	var g := Ground.at(t)
	lines.append(["Ground: %s" % (g.place if g.kind != "open" else "open fields"), 18, Palette.INK])
	var any := false
	for n in Campaign.neighbors(t):
		var e := c.army_at(n)
		if e == null or e.side == c.player:
			continue
		any = true
		var hold := c.ground_for(a, t, n)
		var from: String = Campaign.TOWNS[n].name
		lines.append([("Attacked from %s: %s" if from.length() < 10 else "From %s: %s") % [from, chance(1.0 - c.odds(e, a, t, n))], 18, Palette.FRANCE])
		if hold.kind != "open" and hold.place != g.place:
			lines.append(["You would hold %s." % hold.place, 18, Palette.INK_SOFT])
	if not any:
		lines.append([Ground.KINDS[g.kind].note, 17, Palette.INK_SOFT])


static func capital(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


## A phone held upright. The notes go under the map.
func _tall() -> bool:
	return size.y > size.x


## What to do now, in one or two short lines. It is always on the screen.
func advice() -> String:
	if c.foes_move:
		return "The %s are moving. Wait for your turn." % _others()
	var kind: int = main.input_kind
	var touch := kind == Controls.Kind.TOUCH
	var mouse := kind == Controls.Kind.KEYS
	var a := army()
	if c.lead == "ff" and a and c.bank.trains.is_empty() and spot == a.at and a.steps == 0:
		return "No silver is on the road. " + ("Tap Bank to lend." if touch else ("Open the Bank to lend." if mouse else "Press RT to open the bank."))
	if c.lead == "ff" and a and a.steps == 0 and spot == a.at and c.bank.trains.any(func(t): return t.at == a.at):
		return "The corps rides with the wagons here if it stays. Now " + ("press End week." if touch else "press %s to end the week." % Controls.prompt("pause", kind))
	var free := c.mine().filter(func(x): return x.at != "" and x.steps == 0 and (Courts.stance(c, x.court) < 2 or x.side == 1) if x.court != "" else x.at != "" and x.steps == 0)
	free = free.filter(func(x): return Siege.of(c, x) == "")
	if a and spot == a.at and a.steps == 0 and Siege.of(c, a) != "":
		var open := "Tap Siege" if touch else ("Click Siege" if mouse else "Press LT")
		return ("%s wants to talk. %s." if Siege.yields(c, spot) else "The siege of %s goes on if the army stays. %s for storm and terms.") % [Campaign.TOWNS[spot].name, open]
	var end := "press End week." if touch else "press %s to end the week." % Controls.prompt("pause", kind)
	if free.is_empty() and (a == null or c.can_march(a, spot) == 0):
		return "Your armies have marched. Now " + end
	if a == null or a.at == "" or a.steps > 1 or (a.steps == 1 and c.can_march(a, spot) == 0):
		var next: CampaignArmy = free[0]
		var where: String = Campaign.TOWNS[next.at].name
		return "%s at %s can still march. %s" % [next.who(), where, "Tap it." if touch else ("Click it." if mouse else "Press RB to pick it.")]
	var t: String = Campaign.TOWNS[spot].name
	if _till(spot) and c.lead == "ff":
		return "%s to open the bank." % ("Tap it again" if touch else ("Click it" if mouse else "Press A"))
	if c.owner[spot] == Wars.NEUTRAL and c.lead != "ff":
		return ("%s to open the Purse: hired regiments and loans." if c.kassel.is_empty() else "%s to open the contracts.") % ("Tap it again" if touch else ("Click it" if mouse else "Press A"))
	if c.can_march(a, spot) > 0:
		var verb := "attack" if _met(spot) else ("besiege it" if _walled(spot) else "march")
		return ("Tap %s again to %s." if touch else ("Click %s to %s." if mouse else "Press A at %s to %s.")) % [t, verb]
	if spot != a.at and Courts.refuses(c, a, spot) != "":
		return Courts.refuses(c, a, spot) + ". Open Courts to win it back."
	if spot != a.at:
		return "%s is too far. Pick a town with an arrow." % t
	if c.lead == "ff":
		return "The corps is ready. Pick a town with an arrow, or bring it home for the next train."
	return "%s is ready. %s A red arrow attacks. An army that stays holds its town." % [a.who(), "Tap a town with an arrow." if touch else ("Click a town with an arrow." if mouse else "Move the stick to a town with an arrow.")]


## How far down the left side is free. On a phone the bar sits in the other corner.
func _floor() -> float:
	return size.y - (12.0 if _bar.anchor_left == 1.0 else 84.0)


func _tip_height() -> float:
	return hud.font.get_multiline_string_size(advice(), HORIZONTAL_ALIGNMENT_LEFT, 306.0 - 32, 21).y + 20.0


func _tip(top: float) -> void:
	if hud.menu_open() or (_lesson.visible and not _card.visible):
		return                    # the lesson speaks alone
	var s := advice()
	var w := 306.0
	var r := Rect2(12, top, w, _tip_height())
	if _tall():
		r.position = Vector2(size.x - w - 12, size.y * 0.5 + 420.0 * _k())
		r.position.y = minf(r.position.y, size.y - 84 - r.size.y)
	var flash := maxf(0.0, 1.0 - (Time.get_ticks_msec() - _tip_at) / 900.0)
	draw_rect(r, Palette.FRANCE.lerp(Palette.WARN, flash))
	draw_rect(r, Color.WHITE, false, 2.0)
	draw_multiline_string(hud.font, r.position + Vector2(16, 28), s, HORIZONTAL_ALIGNMENT_LEFT, w - 32, 21, -1, Color.WHITE)


static func _grade(a: CampaignArmy) -> float:
	var n := 0.0
	for r in a.regiments:
		n += r.xp * r.men
	return n / maxf(1.0, a.men())


static func chance(p: float) -> String:
	return "strong odds" if p > 0.82 else ("good odds" if p > 0.62 else ("even odds" if p > 0.42 else ("poor odds" if p > 0.22 else "a slaughter")))


## Where the news lies. It has no height when there is none.
func _news_box() -> Rect2:
	var w := 320.0
	var tall := 0.0
	for n in c.news.slice(-4):
		tall += hud.font.get_multiline_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, w - 28, 17).y + 5.0
	if tall > 0.0:
		tall += 14.0
	return Rect2(size.x - w - 12, 84.0 if _tall() else size.y - 84 - tall, w, tall)


## The helper's card and the lesson stand over the news, or under it on a phone held upright.
func _advise() -> void:
	if c.week != _seen_week:
		_seen_week = c.week
		_seen.clear()
	var t: Tutor = main.tutor
	_lesson.visible = t != null and t.part == "map" and not t.over and not hud.menu_open()
	var on: bool = Settings.helper and not busy() and (t == null or t.at == t.steps.size() - 1)
	if on:
		var state := hash([c.week, chosen, _seen, c.owner, c.decree, c.promises, c.armies.map(func(a): return [a.at, a.steps])])
		if state != _asked:
			_asked = state
			tip = Staff.advice(c, chosen, _seen)
	_card.visible = on and not tip.is_empty()
	var box := _news_box()
	var y := box.end.y + 8.0 if _tall() else box.position.y - 8.0
	if _card.visible:
		var there: bool = tip.what == "march" and chosen == tip.army and spot == tip.town
		var what: String = {"march": "go there" if there else "show me", "stay": "next", "week": "end the week", "depot": "build it"}.get(tip.what, "open it")
		var h := _card.put("Advice", tip.say, tip.why, hud.follow("advise_map", what), Color("4d5a2f"))
		_card.position = Vector2(size.x - TipCard.WIDE - 12, y if _tall() else y - h)
		y += (h + 8.0) * (1.0 if _tall() else -1.0)
	if _lesson.visible:
		var w := t.words()
		var h := _lesson.put(w.head, w.say, w.why, "", Palette.FRANCE)
		_lesson.position = Vector2(size.x - TipCard.WIDE - 12, y if _tall() else y - h)


## Follows the advice. For a march, the first press only shows it, and the second gives the order.
func take_tip() -> void:
	if busy() or not _card.visible or tip.is_empty():
		return
	match tip.what:
		"march":
			if chosen == tip.army and spot == tip.town:
				act(tip.town)
				return
			_pick(tip.army)
			spot = tip.town
			_ring = {"town": spot, "born": Time.get_ticks_msec(), "col": Palette.WARN}
		"stay":
			_seen[tip.key] = true
			main.sound.play("pick")
		_:
			if tip.army >= 0:
				_pick(tip.army)
			_seen[tip.key] = true
			press(tip.what)


func _news() -> void:
	var list := c.news.slice(-4)
	if list.is_empty():
		return
	var w := 320.0
	var r := _news_box()
	_box(r)
	var y := r.position.y + 8.0
	for n in list:
		draw_multiline_string(hud.font, Vector2(r.position.x + 14, y + 15), n.text, HORIZONTAL_ALIGNMENT_LEFT, w - 28, 17, -1, Palette.INK)
		y += hud.font.get_multiline_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, w - 28, 17).y + 5.0


func _draw_note() -> void:
	if _note.is_empty():
		return
	var age: float = (Time.get_ticks_msec() - _note.born) / 2400.0
	if age > 1.0 or hud.menu_open():
		return
	var w := hud.font.get_string_size(_note.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 32.0
	var p: Vector2 = (place(_note.town) if _note.town != "" else _note.pos) - Vector2(w * 0.5, 112.0 + 8.0 * minf(1.0, age * 8.0))
	p.x = clampf(p.x, 8.0, size.x - w - 8.0)
	p.y = maxf(p.y, 80.0)
	var fade := minf(1.0, (1.0 - age) * 4.0)
	draw_rect(Rect2(p, Vector2(w, 36)), Color(Palette.FRANCE if _note.ok else Palette.BAD, fade))
	draw_rect(Rect2(p, Vector2(w, 36)), Color(1, 1, 1, fade), false, 2.0)
	_put(p + Vector2(16, 26), _note.text, 22, Color(1, 1, 1, fade))
