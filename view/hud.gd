class_name Hud
extends Control
## Battle interface. It draws state and raises signals. It gives no orders itself.

signal command(what: String)
signal card(id: int)
signal menu_choice(what: String)

var on_map := false            # the campaign map covers the field
var _choices: Container        # the buttons of the open menu
var back_choice := ""          # what the back button chooses in the open menu

var main: Node3D
var font: Font
var title_font: Font
var cards: Array[UnitCard] = []
var _bar: HBoxContainer
var _cmds: HBoxContainer
var _buttons := {}
var _menu: PanelContainer
var _card: TipCard             # the lesson, or the helper's advice
var _menu_box: VBoxContainer
var _feed: Array = []          # {text, col, until}
var _news := 0.0
var _stamps: Array = []        # notes on the ground: {text, at, col, ok, born}


func setup(m: Node3D) -> void:
	main = m
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	font = load("res://assets/fonts/AlegreyaSans-Bold.ttf")
	title_font = load("res://assets/fonts/Alegreya.ttf")
	theme = _theme()
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 6)
	_bar.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	_bar.grow_horizontal = GROW_DIRECTION_BOTH
	_bar.grow_vertical = GROW_DIRECTION_BEGIN
	_bar.offset_bottom = -8
	add_child(_bar)
	_cmds = HBoxContainer.new()
	_cmds.add_theme_constant_override("separation", 6)
	_cmds.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	_cmds.grow_horizontal = GROW_DIRECTION_BOTH
	_cmds.grow_vertical = GROW_DIRECTION_BEGIN
	_cmds.offset_bottom = -108
	add_child(_cmds)
	for c in ["form_1", "form_2", "form_3", "form_4", "charge", "halt", "fire", "clear", "add", "cry", "plays", "pause", "speed", "menu"]:
		var b := Button.new()
		b.focus_mode = FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 44)
		b.pressed.connect(func(): command.emit(c))
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS     # it acts when the finger comes down
		_live(b)
		_cmds.add_child(b)
		_buttons[c] = b
	_card = TipCard.new()
	_card.position = Vector2(10, 204)
	_card.pressed.connect(func(): command.emit("advise"))
	add_child(_card)
	_menu = PanelContainer.new()
	_menu.set_anchors_and_offsets_preset(PRESET_CENTER)
	_menu.grow_horizontal = GROW_DIRECTION_BOTH
	_menu.grow_vertical = GROW_DIRECTION_BOTH
	_menu.hide()
	add_child(_menu)
	_menu_box = VBoxContainer.new()
	_menu_box.add_theme_constant_override("separation", 8)
	_menu.add_child(_menu_box)


func _theme() -> Theme:
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = 20
	var flat := func(bg: Color, edge: Color, w: int, pad: int) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = bg
		s.border_color = edge
		s.set_border_width_all(w)
		s.set_corner_radius_all(3)
		s.content_margin_left = pad
		s.content_margin_right = pad
		s.content_margin_top = pad * 0.5
		s.content_margin_bottom = pad * 0.5
		return s
	t.set_stylebox("normal", "Button", flat.call(Palette.PAPER_DARK, Palette.INK_SOFT, 1, 12))
	t.set_stylebox("hover", "Button", flat.call(Palette.PAPER, Palette.INK_SOFT, 1, 12))
	t.set_stylebox("pressed", "Button", flat.call(Color("94855f"), Palette.INK, 2, 12))
	t.set_stylebox("disabled", "Button", flat.call(Palette.PAPER, Palette.INK, 3, 12))
	t.set_stylebox("focus", "Button", flat.call(Color(0, 0, 0, 0), Palette.FRANCE, 4, 12))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(k, "Button", Palette.INK)
	t.set_color("font_disabled_color", "Button", Palette.INK)
	t.set_stylebox("panel", "PanelContainer", flat.call(Palette.PAPER, Palette.INK, 2, 34))
	t.set_color("font_color", "Label", Palette.INK)
	return t


func new_battle() -> void:
	for c in cards:
		c.queue_free()
	cards.clear()
	_feed.clear()
	_stamps.clear()
	for r: Regiment in main.battle.units:
		if r.side == main.battle.player:
			var c := UnitCard.new(r)
			c.pressed.connect(func(): card.emit(r.id))
			c.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
			_live(c)
			_bar.add_child(c)
			cards.append(c)


## A note at a place on the field. It says that an order registered, or that it did not.
func stamp(text: String, at: Vector2, col: Color, ok: bool) -> void:
	_stamps = [{"text": text, "at": at, "col": col, "ok": ok, "born": Time.get_ticks_msec()}]


## A ring under the finger, from the first moment of a touch.
func _draw_press() -> void:
	var age: float = (Time.get_ticks_msec() - main.press_time) / 350.0
	if main.input_kind == Controls.Kind.TOUCH and age < 1.0:
		draw_arc(main.press_at, 22.0 + 26.0 * age, 0, TAU, 40, Color(1, 1, 1, 0.9 * (1.0 - age)), 5.0, true)


func _draw_stamps() -> void:
	var now := Time.get_ticks_msec()
	_stamps = _stamps.filter(func(s): return now - s.born < 2200)
	for s in _stamps:
		var top: Vector3 = main.field.at(s.at, 2.0)
		var p: Vector2 = main.camera.unproject_position(top) if not main.camera.is_position_behind(top) else size * 0.5
		var age: float = (now - s.born) / 2200.0
		var w := font.get_string_size(s.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 52.0
		# It stays on the screen, clear of the bars and of the finger.
		p.x = clampf(p.x - w * 0.5, 8.0, size.x - w - 8.0)
		p.y = clampf(p.y - 74.0 - 10.0 * minf(1.0, age * 6.0), 128.0, size.y - 200.0)
		var fade := minf(1.0, (1.0 - age) * 4.0)
		draw_rect(Rect2(p, Vector2(w, 36)), Color(s.col, fade))
		draw_rect(Rect2(p, Vector2(w, 36)), Color(1, 1, 1, fade), false, 2.0)
		var c := p + Vector2(20, 18)
		if s.ok:
			draw_polyline(PackedVector2Array([c + Vector2(-8, 0), c + Vector2(-2, 7), c + Vector2(9, -7)]), Color(1, 1, 1, fade), 4.0)
		else:
			draw_line(c - Vector2(7, 7), c + Vector2(7, 7), Color(1, 1, 1, fade), 4.0)
			draw_line(c + Vector2(-7, 7), c + Vector2(7, -7), Color(1, 1, 1, fade), 4.0)
		_text(p + Vector2(38, 26), s.text, 22, Color(1, 1, 1, fade))


## Makes a button answer the moment it goes down: a click, and a flash that fades.
func _live(b: Button) -> void:
	b.button_down.connect(func():
		main.sound.play("tap")
		b.self_modulate = Color(1.5, 1.4, 1.1)
		b.create_tween().tween_property(b, "self_modulate", Color.WHITE, 0.25))


## The cards of newly picked regiments jump.
func jump(ids: Array) -> void:
	for c in cards:
		if c.r.id in ids:
			c.lift = 1.0


## True where the bars at the bottom lie. A press that misses a button by a little must not send men there.
func covers(p: Vector2) -> bool:
	if _card.visible and _card.get_global_rect().has_point(p):
		return true
	return _bar.get_global_rect().grow(8.0).has_point(p) or _cmds.get_global_rect().grow(8.0).has_point(p)


func say(text: String, col := Palette.INK) -> void:
	_feed.append({"text": text, "col": col, "until": Time.get_ticks_msec() + 7000})
	if _feed.size() > 4:
		_feed.pop_front()


# --- Menus ------------------------------------------------------------------

func menu_open() -> bool:
	return _menu.visible


func close_menu() -> void:
	_menu.hide()


## lines: Array of strings. choices: Array of [key, label].
func open_menu(title: String, lines: Array, choices: Array, table: Array = [], wait := 0.0, tall := false) -> void:
	back_choice = ""
	_menu_box.add_theme_constant_override("separation", 8)
	for c in _menu_box.get_children():
		_menu_box.remove_child(c)
		c.queue_free()
	var h := Label.new()
	h.text = title
	h.add_theme_font_override("font", title_font)
	h.add_theme_font_size_override("font_size", 44)
	_menu_box.add_child(h)
	for l in lines:
		var t := Label.new()
		t.text = l
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = 640
		_menu_box.add_child(t)
	if not table.is_empty():
		var g := GridContainer.new()
		g.columns = table[0].size()
		g.add_theme_constant_override("h_separation", 26)
		for row in table:
			for cell in row:
				var t := Label.new()
				t.text = str(cell)
				t.add_theme_font_size_override("font_size", 18)
				g.add_child(t)
		_menu_box.add_child(g)
	var row: Container = VBoxContainer.new() if tall else HBoxContainer.new()
	if choices.size() > 6 and not tall:
		row = GridContainer.new()          # too many for one line on a small screen
		(row as GridContainer).columns = ceili(choices.size() / 2.0)
		row.add_theme_constant_override("h_separation", 10)
		row.add_theme_constant_override("v_separation", 10)
	row.add_theme_constant_override("separation", 10)
	_menu_box.add_child(row)
	_choices = row
	for c in choices:
		var b := Button.new()
		b.text = c[1]
		b.set_meta("choice", c[0])
		b.custom_minimum_size = Vector2(130, 50)
		b.size_flags_horizontal = SIZE_EXPAND_FILL if row is GridContainer else SIZE_FILL
		b.pressed.connect(func(): menu_choice.emit(c[0]))
		_live(b)
		row.add_child(b)
		if tall and c.size() > 2:
			# A choice with its price below it.
			b.custom_minimum_size = Vector2(700, 68)
			for part in [[c[1], 23, Palette.INK, 6], [c[2], 18, Palette.INK_SOFT, 36]]:
				var t := Label.new()
				t.text = part[0]
				t.position = Vector2(18, part[3])
				t.add_theme_font_size_override("font_size", part[1])
				t.add_theme_color_override("font_color", part[2])
				t.mouse_filter = MOUSE_FILTER_IGNORE
				if part[1] == 18 and font.get_string_size(part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x > 664.0:
					t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					t.custom_minimum_size.x = 664.0
					b.custom_minimum_size.y = 92
				b.add_child(t)
			b.text = ""
	_menu.show()
	_centre_menu.call_deferred()
	# A result can appear while a button is being pressed. The wait stops an accidental choice.
	if wait > 0.0:
		await get_tree().create_timer(wait).timeout
	if is_instance_valid(row) and row.is_inside_tree() and row.get_child_count() > 0:
		(row.get_child(0) as Button).grab_focus.call_deferred()


## Put the pick on one button of the open menu.
func focus_choice(what: String) -> void:
	for b in _choices.get_children():
		if b.get_meta("choice") == what:
			b.grab_focus.call_deferred()


## A page of history. It can be left with one press.
func open_history(title: String, page: Dictionary, back: Array, other := [], town := "") -> void:
	open_menu(title, page.text, [back] if other.is_empty() else [back, other, ["new", "Back"]], [], 0.0)
	back_choice = back[0] if other.is_empty() else "new"
	var at := page.text.size() as int + 1
	for w in page.words:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 0)
		for part in [["\u201c%s\u201d" % w[0], title_font, 24, Palette.INK], [w[1], font, 17, Palette.INK_SOFT]]:
			var t := Label.new()
			t.text = part[0]
			t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			t.custom_minimum_size.x = 640
			t.add_theme_font_override("font", part[1])
			t.add_theme_font_size_override("font_size", part[2])
			t.add_theme_color_override("font_color", part[3])
			box.add_child(t)
		_menu_box.add_child(box)
		_menu_box.move_child(box, at)
		at += 1
	if Landmarks.has(town):
		_menu_box.add_child(_landmark_row(town))
		_menu_box.move_child(_menu_box.get_child(-1), 1)


## The picture of a landmark, with its name and its story beside it.
func _landmark_row(town: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	var sheet: Texture2D = load(Style.art("landmarks"))
	var cut := AtlasTexture.new()
	cut.atlas = sheet
	cut.region = Landmarks.cell(town, sheet.get_size())
	var pic := TextureRect.new()
	pic.texture = cut
	pic.custom_minimum_size = Vector2(150, 150)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.modulate = Color(0.95, 0.90, 0.80)
	row.add_child(pic)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	for part in [[Landmarks.LIST[town].name, title_font, 25, Palette.INK], [Landmarks.LIST[town].note, font, 19, Palette.INK_SOFT]]:
		var t := Label.new()
		t.text = part[0]
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = 472
		t.add_theme_font_override("font", part[1])
		t.add_theme_font_size_override("font_size", part[2])
		t.add_theme_color_override("font_color", part[3])
		box.add_child(t)
	row.add_child(box)
	return row


## The playbook. Cards stand in rows of four, and the suggested play has the focus.
func open_plays(ids: Array, suggested: String, current: String, who: String) -> void:
	open_menu(Playbook.MANY, [who], [["resume", "Back"]] + ([["play:", "End the " + Playbook.ONE]] if current != "" else []))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var first: PlayCard = null
	for id in ids:
		var c := PlayCard.new(id, "In use" if id == current else ("Suggested" if id == suggested else ""), title_font, main.battle.player)
		c.pressed.connect(func(): menu_choice.emit("play:" + id))
		_live(c)
		grid.add_child(c)
		if first == null or id == suggested:
			first = c
	_menu_box.add_child(grid)
	_menu_box.move_child(grid, 2)
	first.grab_focus.call_deferred()


## The Emperor's orders: three roads side by side, each read from the top down.
func open_orders(c: Campaign, focus_on := "") -> void:
	open_menu(Orders.DESK[Wars.id].title, ["Do the deed and the reward is yours, early or late. Promise a date, and you stake your will to fight on it. Your will: %d." % ceili(c.will[c.player])], [["campaign:map", "Back to the map"]])
	_menu_box.add_theme_constant_override("separation", 6)
	(_menu_box.get_child(1) as Label).custom_minimum_size.x = 1160
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for road in 3:
		var t := Label.new()
		t.text = Orders.ROADS[Wars.id][c.player][road]
		t.add_theme_font_override("font", title_font)
		t.add_theme_font_size_override("font_size", 24)
		grid.add_child(t)
	var first: OrderCard = null
	for row in 4:
		for road in 3:
			var id: String = Orders.on(road, c.player)[row]
			var card := OrderCard.new(id, c, title_font)
			card.pressed.connect(func(): menu_choice.emit("campaign:order:" + id))
			_live(card)
			grid.add_child(card)
			if id == focus_on or (first == null and OrderCard.state(c, id) in ["open", "promised"]):
				first = card
	_menu_box.add_child(grid)
	_menu_box.move_child(grid, 2)
	back_choice = "campaign:map"
	if first == null:
		first = grid.get_child(3)
	first.grab_focus.call_deferred()


## The three German courts side by side. A press on one opens what can be said to it.
func open_courts(c: Campaign, focus_on := "") -> void:
	open_menu("The Confederation of the Rhine", ["The Emperor protects these kings, and they lend him their armies. They stay while it pays. The mark under each bar shows where trust is heading." if c.player == 0 else "These kings march with Napoleon while it pays. The bar shows their trust in France. Bring it down, and they hold their men back. Then they talk to you."],
		[["campaign:map", "Back to the map"], ["campaign:nations", "How each nation fights"]])
	(_menu_box.get_child(1) as Label).custom_minimum_size.x = 1160
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var first: CourtCard = null
	for id in Courts.LIST:
		var card := CourtCard.new(id, c, title_font)
		card.pressed.connect(func(): menu_choice.emit("campaign:court:" + id))
		_live(card)
		row.add_child(card)
		if first == null or id == focus_on:
			first = card
	_menu_box.add_child(row)
	_menu_box.move_child(row, 2)
	back_choice = "campaign:map"
	first.grab_focus.call_deferred()


## The purse: what Hesse-Kassel rents, what Frankfurt lends, and what else money can do.
func open_purse(c: Campaign, focus_on := "") -> void:
	var p: Dictionary = c.purse
	var bills := Purse.bills(c)
	var owed := Purse.due(c)
	var earns := Purse.income(c)
	var left: int = p.gold + earns - owed
	var lines := ["You have %d,000 guilders. This week brings %d,000, and %s falls due. Each dead Hessian costs 50 guilders more." % [p.gold, earns, "%d,000" % owed if owed > 0 else "nothing"]]
	if left < 0:
		lines.append("The money does not reach. %s will wait for its pay." % ("Frankfurt" if p.first == "hesse" else "Hesse-Kassel"))
	open_menu("The purse of the Republic", lines, [["campaign:map", "Back to the map"], ["campaign:bills", "The bills"], ["campaign:nations", "How each nation fights"]])
	_menu_box.add_theme_constant_override("separation", 6)
	for i in lines.size():
		(_menu_box.get_child(1 + i) as Label).custom_minimum_size.x = 1160
	if left < 0:
		(_menu_box.get_child(2) as Label).add_theme_color_override("font_color", Palette.BAD.darkened(0.1))
	var at := lines.size() + 1
	var first: Button = null
	var good := Palette.GOOD.darkened(0.4)
	for part in ["Regiments for hire, from Hesse-Kassel. The numbers are thousands of guilders.", "Money, from Frankfurt and at home"]:
		var h := Label.new()
		h.text = part
		h.add_theme_font_override("font", title_font)
		h.add_theme_font_size_override("font_size", 25)
		_menu_box.add_child(h)
		_menu_box.move_child(h, at)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var cards := {}
		if part.begins_with("Regiments"):
			for id in Purse.CORPS:
				var k: Dictionary = Purse.CORPS[id]
				var deal := Purse.contract(c, id)
				var why := Purse.block(c, id)
				var foot := ["%d now, %d a week" % [Purse.levy(c, id), k.pay], Palette.INK]
				if not deal.is_empty():
					foot = ["Not paid. It may leave.", Palette.BAD.darkened(0.1)] if deal.late > 0 else ["On the road to you" if not deal.here else "%d week%s left" % [deal.left, "" if deal.left == 1 else "s"], Palette.WARN.darkened(0.2) if deal.left <= 3 else Palette.FRANCE]
				elif why != "":
					foot = ["%s (%d)" % [why, Purse.levy(c, id)], Palette.INK_SOFT]
				var men: int = Purse.regiment(c, deal).get("men", 0) if not deal.is_empty() else p.home.get(id, {}).get("men", 0)
				var about := [CampRow.grade(k.xp) + (", %d men" % men if men > 0 else ""), good]
				var text := [k.text, Palette.INK_SOFT]
				if not deal.is_empty():
					text = ["Serves with %s." % c.armies[deal.army].named(), Palette.INK]
				cards["hire:" + id] = PurseCard.new(k.name, [about, text], foot, title_font, 228, 196, k.arm, not deal.is_empty())
		else:
			var no := Purse.loan_block(c, Purse.SUMS[0])
			var debt := Purse.debt(c)
			cards["loans"] = PurseCard.new("The bankers of Frankfurt", [["They trust you: %d of 100. Interest is %d in 100." % [roundi(p.credit), Purse.interest(c)], Palette.INK], ["You owe %d." % debt if debt > 0 else "You owe nothing.", Palette.INK_SOFT]],
				[no if no != "" else "They lend up to %d" % Purse.limit(c), Palette.INK_SOFT if no != "" else good], title_font, 287, 166)
			var rest: int = Purse.TAX_REST - (c.week - p.taxed)
			cards["tax"] = PurseCard.new("War tax", [["Brings %d at once." % Purse.TAX, good], ["The Republic loses %d will." % Purse.TAX_WILL, Palette.BAD.darkened(0.2)]],
				["Sign it" if Purse.can_tax(c) else ("Again in %d week%s" % [rest, "" if rest == 1 else "s"] if rest > 0 else "The people have nothing left"), Palette.INK if Purse.can_tax(c) else Palette.INK_SOFT], title_font, 287, 166)
			var a: CampaignArmy = main.map.army()
			var name := a.named() if a and a.at != "" else "no army"
			cards["recruit"] = PurseCard.new("Recruiting parties", [["%d men for %s." % [Purse.RECRUITS[1], name], good], ["New men lower its experience.", Palette.INK_SOFT]],
				["Costs %d" % Purse.RECRUITS[0] if p.gold >= Purse.RECRUITS[0] else "Not enough money (%d)" % Purse.RECRUITS[0], Palette.INK if p.gold >= Purse.RECRUITS[0] else Palette.INK_SOFT], title_font, 287, 166)
			var h_first: bool = p.first == "hesse"
			cards["turn"] = PurseCard.new("Who is paid first?", [["Hesse-Kassel" if h_first else "Frankfurt", Palette.FRANCE], ["If money runs short, %s waits." % ("Frankfurt" if h_first else "Hesse-Kassel"), Palette.INK]], ["Change it", Palette.INK], title_font, 287, 166)
		for id in cards:
			var b: PurseCard = cards[id]
			b.pressed.connect(func(): menu_choice.emit("campaign:" + id))
			_live(b)
			row.add_child(b)
			if first == null or id == focus_on:
				first = b
		_menu_box.add_child(row)
		_menu_box.move_child(row, at + 1)
		at += 2
	back_choice = "campaign:map"
	first.grab_focus.call_deferred()


## The regent's desk: ten regiments to rent out, and what can be done at home.
func open_contracts(c: Campaign, focus_on := "") -> void:
	var k: Dictionary = c.kassel
	var week := Landgrave.weekly(c)
	var lines := ["You have %d,000 thalers%s. This week %s %d,000. You want %d,000 by September, and %d men in 100 still under arms." % [k.gold, " and notes for %d,000" % k.notes if k.notes > 0 else "", "brings" if week >= 0 else "costs", absi(week), Landgrave.GOAL, roundi(Landgrave.WHOLE * 100.0)]]
	open_menu("The regiments of Hesse-Kassel", lines, [["campaign:map", "Back to the map"], ["campaign:ledger", "The ledger"], ["campaign:buyers", "The four buyers"]])
	_menu_box.add_theme_constant_override("separation", 7)
	(_menu_box.get_child(1) as Label).custom_minimum_size.x = 1160
	var first: Button = null
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var good := Palette.GOOD.darkened(0.4)
	for id in Landgrave.CORPS:
		var d: Dictionary = Landgrave.CORPS[id]
		var h := Landgrave.deal(c, id)
		var r := Landgrave.regiment(c, h) if not h.is_empty() else Landgrave._in_corps(c, id)
		var about := [["%s, %d of %d men" % [CampRow.grade(r.xp), r.men, r.full], good if r.men > r.full * 0.6 else Palette.BAD.darkened(0.1)]]
		var foot := ["", Palette.INK]
		if h.is_empty():
			about.append(["With your corps.", Palette.INK_SOFT])
			var why := Landgrave.block(c, id)
			var best := 0
			for b in Landgrave.BUYERS:
				if Landgrave.buyer_block(c, b) == "" and not Landgrave.BUYERS[b].has("note"):
					best = maxi(best, Landgrave.offer(c, id, b).levy)
			foot = [why, Palette.INK_SOFT] if why != "" else ["Up to %d now" % best, Palette.INK]
		else:
			var b: Dictionary = Landgrave.BUYERS[h.buyer]
			about.append(["Serves %s, %s." % [b.name, "on the road" if not h.here else c.armies[h.army].named()], Palette.INK])
			foot = ["Not paid. Call it home.", Palette.BAD.darkened(0.1)] if h.late > 0 else ["%s, %d week%s left" % ["%d a week" % h.pay if h.note == 0 else "Note %d" % h.note, h.left, "" if h.left == 1 else "s"], Palette.FRANCE]
		var card := PurseCard.new(d.name, about, foot, title_font, 228, 146, d.arm, not h.is_empty())
		card.pressed.connect(func(): menu_choice.emit("campaign:rent:" + id))
		_live(card)
		grid.add_child(card)
		if first == null or id == focus_on:
			first = card
	_menu_box.add_child(grid)
	_menu_box.move_child(grid, 2)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var rest: int = Landgrave.REST - (c.week - k.levied)
	var calm: int = Landgrave.REST - (c.week - k.relieved)
	for x in [
		["kassel_levy", "Call up more men", "%d men for your corps. It costs %d,000 thalers and %d patience." % [Landgrave.LEVY[2], Landgrave.LEVY[0], Landgrave.LEVY[1]], Landgrave.can_levy(c), rest],
		["kassel_relief", "Forgive a tax", "It costs %d,000 thalers. The people give you %d patience." % [Landgrave.RELIEF[0], Landgrave.RELIEF[1]], Landgrave.can_relieve(c), calm]]:
		var foot := ["Do it now", Palette.FRANCE] if x[3] else ["Again in %d week%s" % [x[4], "" if x[4] == 1 else "s"] if x[4] > 0 else "Not now", Palette.INK_SOFT]
		var card := PurseCard.new(x[1], [[x[2], Palette.INK]], foot, title_font, 582, 104)
		card.pressed.connect(func(): menu_choice.emit("campaign:" + x[0]))
		_live(card)
		row.add_child(card)
		if x[0] == focus_on:
			first = card
	_menu_box.add_child(row)
	_menu_box.move_child(row, 3)
	back_choice = "campaign:map"
	first.grab_focus.call_deferred()


## The bank in Frankfurt: four courts that borrow, the silver on the road, and what the city can do for itself.
func open_bank(c: Campaign, focus_on := "") -> void:
	var week := Banker.weekly(c)
	var lines := ["The chest holds %d,000 gulden. This week should bring %d,000. With good debts the city is worth %d,000, and you want %d,000 by September." % [c.bank.gold, week, Banker.wealth(c), Banker.GOAL]]
	open_menu("The bank of Frankfurt", lines, [["campaign:map", "Back to the map"], ["campaign:balance", "The books"]])
	_menu_box.add_theme_constant_override("separation", 7)
	(_menu_box.get_child(1) as Label).custom_minimum_size.x = 1160
	var good := Palette.GOOD.darkened(0.4)
	var first: Button = null
	var at := 2
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for id in Banker.COURTS:
		var b: Dictionary = Banker.COURTS[id]
		var why := Banker.block(c, id)
		var w: float = c.will[b.side]
		var about := [["%s. Will to fight %d" % ["Fights for France" if b.side == 0 else "One of the allies", ceili(w)], good if w > 45.0 else Palette.BAD.darkened(0.1)],
			["Trusts you %d. Owes you %s." % [roundi(c.bank.trust[id]), "%d,000" % Banker.owed(c, id) if Banker.owed(c, id) > 0 else "nothing"], Palette.INK]]
		var card := PurseCard.new(b.name, about, [why if why != "" else "Lend at %d in 100" % Banker.rate(c, id), Palette.INK_SOFT if why != "" else Palette.FRANCE], title_font, 287, 138)
		card.pressed.connect(func(): menu_choice.emit("campaign:court_desk:" + id))
		_live(card)
		row.add_child(card)
		if first == null or id == focus_on:
			first = card
	_menu_box.add_child(row)
	_menu_box.move_child(row, at)
	at += 1
	# Loans that run, then silver that still travels.
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for i in c.bank.loans.size():
		var l: Dictionary = c.bank.loans[i]
		var card := PurseCard.new(Banker.COURTS[l.court].name, [["Owes %d,000" % l.owed + (". Late %d time%s." % [l.late, "" if l.late == 1 else "s"] if l.late > 0 else "."), Palette.INK if l.late == 0 else Palette.BAD.darkened(0.1)]],
			["%d a week, %d left" % [Banker.part(l), l.left], Palette.FRANCE], title_font, 228, 96, -1, true)
		card.pressed.connect(func(): menu_choice.emit("campaign:debt:%d" % i))
		_live(card)
		grid.add_child(card)
		if focus_on == "loan%d" % i:
			first = card
	for t in c.bank.trains:
		var a := Banker.corps(c)
		var card := PurseCard.new("Wagons to %s" % Banker.COURTS[t.court].name, [["%d,000 at %s." % [t.sum, Campaign.TOWNS[t.at].name], Palette.INK]],
			["Your corps is there" if a.at == t.at else ("Hidden in barrels" if t.hidden else "Nobody guards it"), good if a.at == t.at or t.hidden else Palette.BAD.darkened(0.1)], title_font, 228, 96)
		card.focus_mode = FOCUS_NONE
		card.mouse_filter = MOUSE_FILTER_IGNORE
		grid.add_child(card)
	if grid.get_child_count() > 0:
		_menu_box.add_child(grid)
		_menu_box.move_child(grid, at)
		at += 1
	else:
		grid.free()
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 8)
	for x in [
		["bank_gift", "Gifts for the generals", "It costs %d,000 gulden. The city gains %d liberty." % [Banker.GIFT[0], Banker.GIFT[1]], Banker.can_give(c), Banker.REST - (c.week - c.bank.gave)],
		["bank_hire", "Hire more men", "%d recruits for your corps. It costs %d,000 gulden." % [Banker.COMPANY[1], Banker.COMPANY[0]], Banker.can_hire(c), Banker.REST - (c.week - c.bank.hired)]]:
		var foot := ["Do it now", Palette.FRANCE] if x[3] else ["Again in %d week%s" % [x[4], "" if x[4] == 1 else "s"] if x[4] > 0 else "Not now", Palette.INK_SOFT]
		var card := PurseCard.new(x[1], [[x[2], Palette.INK]], foot, title_font, 582, 92)
		card.pressed.connect(func(): menu_choice.emit("campaign:" + x[0]))
		_live(card)
		acts.add_child(card)
		if x[0] == focus_on:
			first = card
	_menu_box.add_child(acts)
	_menu_box.move_child(acts, at)
	back_choice = "campaign:map"
	first.grab_focus.call_deferred()


## The character of a state: its gauge, what it can and cannot do, and three things to do about it.
func open_nation(c: Campaign, focus_on := "", town := "") -> void:
	var side := c.player
	var n := Temper.of(c, side)
	var foe := Temper.of(c, 1 - side)
	open_menu(n.name, [n.line, "%s Now: %s" % [n.moves, Temper.word(c, side)]] + (["%s: %s." % [foe.name + ", " + foe.gauge.to_lower(), "%.1f. %s" % [Temper.level(c, 1 - side), Temper.word(c, 1 - side).trim_suffix(".")]]] if not foe.is_empty() else []),
		[["campaign:map", "Back to the map"], ["campaign:nations", "How each nation fights"], ["campaign:history", "What led to this war"]])
	_menu_box.add_theme_constant_override("separation", 8)
	for i in range(1, _menu_box.get_child_count()):
		if _menu_box.get_child(i) is Label:
			(_menu_box.get_child(i) as Label).custom_minimum_size.x = 1160
	var gauge := TemperGauge.new(c, side, title_font)
	_menu_box.add_child(gauge)
	_menu_box.move_child(gauge, 1)
	var at := 4 if foe.is_empty() else 5
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for t in n.traits:
		var card := PurseCard.new(t[0], [[t[1], Palette.INK]], ["Strength" if t[2] else "Limit", Palette.GOOD.darkened(0.4) if t[2] else Palette.BAD.darkened(0.2)], title_font, 228, 176)
		card.focus_mode = FOCUS_NONE
		card.mouse_filter = MOUSE_FILTER_IGNORE
		row.add_child(card)
	_menu_box.add_child(row)
	_menu_box.move_child(row, at)
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 8)
	var first: Button = null
	for id in n.acts:
		var a: Dictionary = n.acts[id]
		var why := Temper.block(c, side, id)
		var price := "Costs %s %s" % [str(a.cost).trim_suffix(".0"), n.gauge.to_lower()] if a.has("cost") else "Do it now"
		var card := PurseCard.new(a.name, [[a.text, Palette.INK]], [why if why != "" else price, Palette.INK_SOFT if why != "" else Palette.FRANCE], title_font, 385, 132, -1, why == "")
		card.pressed.connect(func(): menu_choice.emit("campaign:act:" + id))
		_live(card)
		acts.add_child(card)
		if first == null or id == focus_on:
			first = card
	_menu_box.add_child(acts)
	_menu_box.move_child(acts, at + 1)
	back_choice = "campaign:map"
	first.grab_focus.call_deferred()


## The ministry: every reform on one sheet, in three rows of three.
func open_reforms(c: Campaign, focus_on := "") -> void:
	var lines := [("Your will to fight: %d. One decree runs at a time." if c.lead == "" else {"hk": "Patience at home: %d. One decree runs at a time.", "ff": "The liberty of the city: %d. One decree runs at a time."}.get(c.lead, "")) % ceili(c.will[c.seat()])]
	if c.shaken[c.seat()] > 0:
		lines[0] += " After the defeat nobody defends the old ways, so a decree costs half the will."
	else:
		lines[0] += " An army drills a reform when it spends a week in a town without a march."
	var theirs: Array = c.decreed[1 - c.player].map(func(id): return Reforms.LIST[id].name)
	if not c.decree[1 - c.player].is_empty():
		theirs.append(Reforms.LIST[c.decree[1 - c.player].id].name + " (under way)")
	open_menu("Reforms", lines, [["campaign:map", "Back to the map"], ["campaign:nations", "How each nation fights"]])
	_menu_box.add_theme_constant_override("separation", 6)
	(_menu_box.get_child(1) as Label).custom_minimum_size.x = 1160
	var foe := Label.new()
	foe.visible = c.lead != "ff"
	foe.text = "%s's reforms: %s." % [Campaign.LAND[1 - c.player], ", ".join(theirs) if not theirs.is_empty() else "none yet"]
	_menu_box.add_child(foe)
	_menu_box.move_child(foe, 2)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var first: ReformCard = null
	for id in Reforms.of(c.seat(), c.lead):
		var card := ReformCard.new(id, c, title_font)
		card.pressed.connect(func(): menu_choice.emit("campaign:reform:" + id))
		_live(card)
		grid.add_child(card)
		if first == null or id == focus_on:
			first = card
	_menu_box.add_child(grid)
	_menu_box.move_child(grid, 3)
	back_choice = "campaign:map"
	first.grab_focus.call_deferred()


## The camp between two battles.
## The camp of a division. On the campaign map it is an army's camp, and the choices lead back to the map.
func open_camp(war: Division, focus_on := 0) -> void:
	var short := war as War
	var g: Dictionary = war.general
	var kinds: Array = g.traits.map(func(t): return "%s: %s" % [t[0], t[1].to_lower().trim_suffix(".")])
	open_menu("Camp, %s" % short.when() if short else "Camp of %s" % (war as CampaignArmy).named(), ["General %s. %s." % [g.name, ". ".join(kinds)]],
		[["campaign:map", "Back to the map"], ["war:share", "Share out recruits"]] if short == null else [["war:march", "March to %s" % Scenarios.LIST[short.field()].name.replace("The ", "the ")], ["war:share", "Share out recruits"], ["war:rest", "Rest two weeks"], ["war:menu", "Menu"]])
	_menu_box.add_theme_constant_override("separation", 6)
	var info := Label.new()
	_menu_box.add_child(info)
	_menu_box.move_child(info, 2)
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 12)
	_menu_box.add_child(both)
	_menu_box.move_child(both, 3)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	both.add_child(list)
	var page := CampPage.new(war, title_font, font)
	both.add_child(page)
	var rows: Array[CampRow] = []
	var line: HBoxContainer = _menu_box.get_child(4)
	var fresh := func() -> void:
		info.text = "Recruits left: %d. Those already planned join when the army marches, or when the week ends." % war.recruits if short == null else "%s   Victories %d, defeats %d. Three victories win the war.   Recruits left: %d" % [War.STAGES[short.stage][2], short.wins, short.defeats, war.recruits]
		for r in rows:
			r.queue_redraw()
		page.queue_redraw()
		if short:
			(line.get_child(2) as Button).disabled = short.rested
	for i in war.regiments.size():
		var r := CampRow.new(war, i, title_font, font, main.input_kind == Controls.Kind.TOUCH)
		r.shift.connect(func(d):
			main.sound.play("tap" if war.give(i, d * CampRow.STEP) != 0 else "drop")
			fresh.call())
		r.focus_entered.connect(func():
			page.i = i
			page.queue_redraw())
		r.pressed.connect(func(): menu_choice.emit("regiment:%d" % i))
		_live(r)
		list.add_child(r)
		rows.append(r)
	# Down from the last regiment always reaches March.
	rows[-1].focus_neighbor_bottom = line.get_child(0).get_path()
	if main.input_kind != Controls.Kind.TOUCH:
		var hint := Label.new()
		hint.text = "   ← →  recruits    %s  fill up" % Controls.prompt("act", main.input_kind)
		line.add_child(hint)
	(line.get_child(1) as Button).pressed.connect(fresh)
	if short:
		(line.get_child(2) as Button).pressed.connect(fresh)
	else:
		back_choice = "campaign:map"
	fresh.call()
	(func():
		if is_instance_valid(line) and line.is_inside_tree():
			if focus_on < 0:
				(line.get_child(-1 - focus_on) as Button).grab_focus()
			else:
				rows[focus_on].grab_focus()).call_deferred()


func _centre_menu() -> void:
	_menu.reset_size()
	# A tall menu shrinks to fit a small screen.
	var k := minf(1.0, minf((size.x - 12.0) / _menu.size.x, (size.y - 12.0) / _menu.size.y))
	_menu.scale = Vector2(k, k)
	_menu.position = ((size - _menu.size * k) * 0.5).round()


# --- Every frame ------------------------------------------------------------

func refresh() -> void:
	var busy: bool = menu_open() or on_map
	_bar.visible = not busy
	_cmds.visible = not busy
	for c in cards:
		c.chosen = c.r.id in main.selected
		c.modulate = Color(1.35, 1.2, 0.75) if not main.tip.is_empty() and c.r.id in main.tip.who else Color.WHITE
		c.queue_redraw()
	if not busy:
		_refresh_buttons()
	_refresh_card(busy)
	queue_redraw()


## The card on the left: a lesson, or one piece of advice and the press that follows it.
func _refresh_card(busy: bool) -> void:
	var t: Tutor = main.tutor
	_card.visible = not busy and ((t != null and t.part == "battle" and not t.over) or (t == null and not main.tip.is_empty()))
	if not _card.visible:
		return
	if t:
		var w := t.words()
		_card.put(w.head, w.say, w.why, "", Palette.FRANCE)
		var b: Button = _buttons.get(t.button())
		if b:
			b.modulate = Color.WHITE.lerp(Color(1.5, 1.35, 0.8), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006))
	else:
		_card.put("Now!" if main.tip.sharp else "Advice", main.tip.say, main.tip.why, follow("advise"), Palette.BAD if main.tip.sharp else Color("4d5a2f"))


func follow(action: String, what := "do it") -> String:
	return "Tap here to %s" % what if main.input_kind == Controls.Kind.TOUCH else "%s  %s" % [Controls.prompt(action, main.input_kind), what.left(1).to_upper() + what.substr(1)]


func _label(action: String, text: String) -> String:
	var p := Controls.prompt(action, main.input_kind) if Controls.PROMPT.has(action) else ""
	return text if p == "" else p + "  " + text


func _refresh_buttons() -> void:
	var sel: Array = main.selection()
	var forms: Array = main.form_choices()
	for k in ["form_1", "form_2", "form_3", "form_4", "charge", "speed", "add"]:
		_buttons[k].modulate = Color.WHITE      # a lesson lights one of them up
	for i in 4:
		var b: Button = _buttons["form_%d" % (i + 1)]
		b.visible = i < forms.size()
		if b.visible:
			b.text = _label("form_%d" % (i + 1), Formations.FORM[forms[i]].name)
			var used := not sel.is_empty() and sel.all(func(r): return (r.next_form if r.changing() else r.form) == forms[i])
			b.disabled = used
	# With LT held, the D-pad picks groups.
	_buttons.add.visible = main.input_kind == Controls.Kind.TOUCH
	_buttons.clear.visible = main.input_kind == Controls.Kind.TOUCH and not sel.is_empty()
	_buttons.clear.text = "Clear"
	_buttons.add.toggle_mode = true
	_buttons.add.text = "Group"
	_buttons.add.button_pressed = main.add_lock
	if main.adding() and not main._placing:
		for i in 4:
			var b: Button = _buttons["form_%d" % (i + 1)]
			b.visible = true
			b.disabled = false
			b.text = _label("form_%d" % (i + 1), main.group_name(i))
	var foe: Regiment = main.hovered_enemy()
	var can := sel.any(func(r): return not r.is_artillery())
	_buttons.charge.visible = can and (main.input_kind == Controls.Kind.TOUCH or foe != null)
	_buttons.charge.text = _label("charge", "Charge")
	_buttons.charge.button_pressed = main.charge_armed
	_buttons.charge.toggle_mode = main.input_kind == Controls.Kind.TOUCH
	_buttons.halt.visible = not sel.is_empty() and (main.input_kind == Controls.Kind.TOUCH or foe == null)
	_buttons.halt.text = _label("charge", "Halt")
	# With LT held, X means Hold fire, so Halt steps aside.
	var shooters: Array = main.shooters()
	_buttons.fire.visible = not shooters.is_empty()
	_buttons.fire.text = _label("hold_fire", "Fire at will" if main.all_quiet() else "Hold fire")
	_buttons.fire.modulate = Color(1.35, 1.2, 0.8) if main.all_quiet() else Color.WHITE
	var b: Battle = main.battle
	_buttons.cry.visible = b.cries[b.player] > 0
	_buttons.cry.disabled = not b.can_cry(b.player)
	_buttons.cry.text = _label("cry", Temper.CRIES[Temper.voice(b, b.player)].name)
	_buttons.plays.text = _label("plays", Playbook.MANY)
	_buttons.pause.text = _label("pause", "Resume" if main.paused else "Pause")
	# Orders given while time stands still wait for this button, so it pulses.
	var wait_n: int = main.waiting.size() if main.paused else 0
	_buttons.pause.modulate = Color.WHITE.lerp(Color(1.45, 1.35, 0.95), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)) if wait_n > 0 else Color.WHITE
	_buttons.speed.text = _label("fast", "Fast" if main.fast_lock else "Speed")
	_buttons.menu.text = _label("menu", "Menu")


func _draw() -> void:
	if main == null or main.battle == null:
		return
	if menu_open():
		draw_rect(Rect2(Vector2.ZERO, size), Color(Palette.INK, 0.35))
		return
	if on_map:
		return
	_draw_marks()
	_draw_top()
	_draw_feed()
	_draw_detail()
	_draw_stamps()
	_draw_press()
	if main.input_kind != Controls.Kind.TOUCH:
		_draw_reticle()


func _text(p: Vector2, s: String, px: int, col: Color, w := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT, f: Font = null) -> void:
	draw_string(f if f else font, p, s, al, w, px, col)


func _draw_marks() -> void:
	var cam: Camera3D = main.camera
	for i in main.battle.held.size():
		var key: Dictionary = main.battle.terrain.keys[i]
		var top: Vector3 = main.field.at(key.pos, 24.0)
		if cam.is_position_behind(top):
			continue
		var p := cam.unproject_position(top).round()
		if not Rect2(-60, 130, size.x + 120, size.y).has_point(p):
			continue
		_flag(p, main.battle.held[i], 1.7)
		var label: String = key.name.capitalize() if key.name.length() < 4 else key.name.trim_prefix("the ").capitalize()
		var lw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		draw_rect(Rect2(p.x - lw * 0.5 - 5, p.y + 2, lw + 10, 21), Color(Palette.PAPER, 0.85))
		_text(Vector2(p.x - lw * 0.5, p.y + 18), label, 17, Palette.INK)
	for r: Regiment in main.battle.units:
		if not main.troops.seen(r):
			continue
		var w: Vector3 = main.field.at(r.pos, 15.0)
		if cam.is_position_behind(w):
			continue
		var p := cam.unproject_position(w).round()
		if not Rect2(-40, 40, size.x + 80, size.y).has_point(p):
			continue
		var box := Rect2(p - Vector2(26, 40), Vector2(52, 34))
		var hot: bool = r.id in main.selected or r == main.hovered
		var ink := Color.WHITE if Palette.side(r.side) == Palette.FRANCE else Palette.INK
		var bg := Palette.side(r.side)
		if r.state == Regiment.State.ROUTING:
			bg = Color("e9e6dd")
			ink = Palette.BAD
		draw_rect(box.grow(4.0 if hot else 2.0), Color.WHITE if hot else Color(Palette.INK, 0.85))
		draw_rect(box, bg)
		UnitCard.icon_for(self, r.arm, Rect2(box.position + Vector2(12, 5), Vector2(28, 17)), ink)
		draw_rect(Rect2(box.position + Vector2(3, 26), Vector2(46, 6)), Palette.INK)
		draw_rect(Rect2(box.position + Vector2(3, 26), Vector2(46 * clampf(r.morale / 100.0, 0, 1), 6)), Palette.morale(r.morale).lightened(0.15))
		draw_line(p - Vector2(0, 4), p + Vector2(0, 8), Color(Palette.INK, 0.7), 2.0)
		if hot or r.state != Regiment.State.STEADY:
			var tag := r.name if r.state == Regiment.State.STEADY else Palette.morale_word(r)
			var tw := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			draw_rect(Rect2(p.x - tw * 0.5 - 6, p.y - 68, tw + 12, 23), Color(Palette.PAPER, 0.94))
			_text(Vector2(p.x - tw * 0.5, p.y - 51), tag, 18, Palette.INK)


func _draw_top() -> void:
	var b: Battle = main.battle
	var w := 330.0
	for s in 0 if b.drill else 2:
		var x := 10.0 if s == 0 else size.x - w - 10.0
		draw_rect(Rect2(x, 8, w, 48), Color(Palette.PAPER, 0.94))
		_text(Vector2(x + 10, 29), main.side_name(s), 20, Palette.INK)
		var st := b.strength(s)
		_text(Vector2(x + 10, 29), "%d%% in the fight" % roundi(st * 100), 18, Palette.INK_SOFT, w - 20, HORIZONTAL_ALIGNMENT_RIGHT)
		draw_rect(Rect2(x + 10, 38, w - 20, 9), Color(Palette.INK, 0.25))
		draw_rect(Rect2(x + 10, 38, (w - 20) * st, 9), Palette.side(s))
		# The notch is the breaking point.
		draw_rect(Rect2(x + 9 + (w - 20) * b.break_point(s), 35, 3, 15), Palette.INK)
	var mid := size.x * 0.5
	var label := "Paused" if main.paused else ("%d×" % main.speed_now())
	draw_rect(Rect2(mid - 95, 8, 190, 48), Color(Color("b8975c") if main.paused else Palette.PAPER, 0.94))
	_text(Vector2(mid - 95, 40), "%d:%02d   %s" % [int(b.time) / 60, int(b.time) % 60, label], 24, Palette.INK, 190, HORIZONTAL_ALIGNMENT_CENTER)


	_draw_keys(mid)
	var c: AICommander = b.current_play(b.player)
	if c:
		var text := "%s. %s" % [Playbook.read(c.play).name, c.status()]
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 24
		draw_rect(Rect2(mid - tw * 0.5, 90, tw, 28), Color(Palette.PAPER, 0.94))
		draw_rect(Rect2(mid - tw * 0.5, 90, tw, 3), Palette.FRANCE)
		_text(Vector2(mid - tw * 0.5 + 12, 111), text, 19, Palette.INK)
	if main.paused and not main.waiting.is_empty():
		var n: int = main.waiting.size()
		var how := "Tap Resume" if main.input_kind == Controls.Kind.TOUCH else "Press " + Controls.prompt("pause", main.input_kind)
		var line := "%d regiment%s ready. %s to carry out the orders." % [n, "" if n == 1 else "s", how]
		var lw := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 24
		var ly := 122.0 if c else 92.0
		draw_rect(Rect2(mid - lw * 0.5, ly, lw, 30), Color(Palette.FRANCE, 0.95))
		_text(Vector2(mid - lw * 0.5 + 12, ly + 22), line, 20, Color.WHITE)


## One flag for each piece of key ground, and the clock when one army holds all of it.
func _draw_keys(mid: float) -> void:
	var b: Battle = main.battle
	var n := b.held.size()
	if n == 0:
		return
	var left := b.hold_left()
	var w := n * 34.0 + 10.0
	if left >= 0.0:
		var who: String = main.side_name(b.held[0])
		var text := "%s wins in %d:%02d" % [who, ceili(left) / 60, ceili(left) % 60]
		w += font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 14.0
		draw_rect(Rect2(mid - w * 0.5, 58, w, 28), Color(Palette.PAPER, 0.94))
		_text(Vector2(mid - w * 0.5 + n * 34.0 + 10.0, 79), text, 19, Palette.GOOD if b.held[0] == b.player else Palette.BAD)
	else:
		draw_rect(Rect2(mid - w * 0.5, 58, w, 28), Color(Palette.PAPER, 0.94))
	for i in n:
		_flag(Vector2(mid - w * 0.5 + 13.0 + i * 34.0, 83), b.held[i], 1.0)


func _flag(foot: Vector2, side: int, k: float) -> void:
	var col := Palette.side(side) if side >= 0 else Color("e9e6dd")
	draw_line(foot, foot - Vector2(0, 21) * k, Palette.INK, 2.0 * k)
	var r := Rect2(foot - Vector2(-1, 21) * k, Vector2(17, 12) * k)
	draw_rect(r, col)
	draw_rect(r, Palette.INK, false, 1.5)


func _draw_feed() -> void:
	var now := Time.get_ticks_msec()
	_feed = _feed.filter(func(e): return e.until > now)
	var y := 66.0
	for e in _feed:
		var tw := font.get_string_size(e.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		draw_rect(Rect2(10, y, tw + 26, 28), Color(Palette.PAPER, 0.92))
		draw_rect(Rect2(10, y, 5, 28), e.col)
		_text(Vector2(23, y + 20), e.text, 20, Palette.INK)
		y += 32.0


func _draw_detail() -> void:
	var r: Regiment = main.hovered
	if r == null or r.id in main.selected and main.selected.size() == 1:
		r = main.battle.unit(main.selected[0]) if main.selected.size() == 1 else r
	if r == null or not main.troops.seen(r):
		return
	var w := 330.0
	var x := size.x - w - 10.0
	var tall := 168.0 if r.colonel != "" else 142.0
	draw_rect(Rect2(x, 66, w, tall), Color(Palette.PAPER, 0.94))
	draw_rect(Rect2(x, 66, 5, tall), Palette.side(r.side))
	if r.colonel != "":
		var who := "Col. %s. %s" % [r.colonel, ["%s." % r.character, "Wounded.", "Killed."][r.fate]]
		var px := 18
		while px > 13 and font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w - 26:
			px -= 1
		_text(Vector2(x + 16, 219), who, px, Palette.INK_SOFT if r.fate == 0 else Palette.BAD, w - 24)
	_text(Vector2(x + 16, 92), r.name, 24, Palette.INK, w - 24, HORIZONTAL_ALIGNMENT_LEFT, title_font)
	var xp := CampRow.grade(r.experience)
	var tired := "Fresh" if r.fatigue < 0.25 else ("Winded" if r.fatigue < 0.6 else "Exhausted")
	var order: String = ["Holding", "Moving", "Attacking", "Charging"][r.order]
	if not r.melee_with.is_empty():
		order = "In melee"
	elif r.changing():
		order = "Forming: %d s" % ceili(r.form_left)
	elif r.recoil > 0.0:
		order = "Falling back"
	elif r.hold_fire and r.order == Regiment.Order.HOLD:
		order = "Holding fire"
	var form := r.form_name()
	_text(Vector2(x + 16, 115), "%s, %s" % [Formations.ARM[r.arm].name, xp.to_lower()], 18, Palette.INK_SOFT)
	_text(Vector2(x + 16, 141), "%d of %d men" % [r.men, r.max_men], 20, Palette.INK)
	_text(Vector2(x + 180, 141), Palette.morale_word(r), 20, Palette.morale(r.morale).darkened(0.2))
	_text(Vector2(x + 16, 167), form, 20, Palette.INK)
	_text(Vector2(x + 180, 167), tired, 20, Palette.INK)
	_text(Vector2(x + 16, 193), main.battle.terrain.kind_at(r.pos), 20, Palette.INK)
	if r.side == main.battle.player:
		_text(Vector2(x + 180, 193), order, 20, Palette.INK)


func _draw_reticle() -> void:
	if main.input_kind != Controls.Kind.PAD:
		return
	var c: Vector2 = main.reticle_point()
	var col := Color.WHITE
	if main.hovered:
		col = Color("ffd98a") if main.hovered.side != main.battle.player else Color("a9c4ff")
	for k in [[Palette.INK, 6.0], [col, 3.0]]:
		draw_arc(c, 17, 0, TAU, 32, k[0], k[1], true)
		draw_circle(c, k[1] * 0.8, k[0])
	var tip: String = main.act_hint()
	if tip != "":
		tip = _label("act", tip)
		var tw := font.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		draw_rect(Rect2(c.x + 28, c.y + 10, tw + 14, 27), Color(Palette.INK, 0.82))
		_text(Vector2(c.x + 35, c.y + 30), tip, 20, Color.WHITE)
