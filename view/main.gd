extends Node3D
## Runs the battle clock, the camera, and the player's orders.

const AUTOSAVE_EVERY := 20.0
const FORTRESS := "Stars are fortresses. A march there begins a siege. Heavy guns come with the wagons and break the walls. Then offer terms, or storm. The enemy may march to its relief."
const HELP := [
	["Do this", "Controller", "Keyboard and mouse"],
	["Move the view", "Left stick", "W A S D"],
	["Turn and zoom", "Right stick", "Q E, wheel"],
	["Pick a regiment", "A, or LB / RB", "Left click, or Z / X"],
	["Pick several", "Hold LT while picking", "Hold Shift"],
	["Pick all of one kind", "Double-tap A on one", "Double-click"],
	["Pick a group", "LT + D-pad", "Shift + 1 2 3 4"],
	["Save a group", "LT + hold D-pad", "Shift + hold 1 2 3 4"],
	["Pick all", "View button", "Tab"],
	["Move", "A on the ground", "Right click"],
	["Hurry", "Double-tap A", "Double right click"],
	["Add a second march", "Hold LT, then A", "Shift + right click"],
	["Draw the line", "Hold A. Left stick turns it,\nright stick widens it", "Hold right click and drag"],
	["Attack", "A on an enemy", "Right click an enemy"],
	["Charge", "X on an enemy", "C on an enemy"],
	["Halt", "X on the ground", "C on the ground"],
	["Hold fire, or fire at will", "Hold LT, then X", "H"],
	["Formations", "D-pad", "1 2 3 4"],
	["Take the helper's advice", "Hold LT, then R3", "J"],
	["Your nation's command", "Hold LT, then Y", "T"],
	[Playbook.MANY, "L3 (press left stick)", "B"],
	["Pause", "Y", "Space"],
	["Fast time", "Hold RT", "Hold G"],
]

var battle: Battle
var field: FieldView
var troops: TroopsView
var marks: MarksView
var hud: Hud
var sound: Sound
var music: Music
var pace: Pace
var camera: Camera3D
var env: Environment
var sun: DirectionalLight3D
var finish: ShaderMaterial

var paused := true
var fast_lock := false
var selected: Array = []
var hovered: Regiment = null
var input_kind := Controls.Kind.PAD
var charge_armed := false

var focus := Vector2(800, 850)
var yaw := 0.0
var zoom := 170.0
var _glance := 1.0            # 0 to 1: the look at the town when a battle opens. Any press ends it.
var _debt := 0.0
var _save_in := AUTOSAVE_EVERY
var _placing := false
var _place_at := Vector2.ZERO
var _place_face := NAN
var _place_wide := 0.0        # width of the line being drawn, in metres. 0 keeps the shape the group has now.
var _line_from := Vector2.ZERO
var _last_pick := [-1, 0]     # [id, milliseconds]
var _last_march := [Vector2.INF, 0]
var add_lock := false
var double_time := 420        # milliseconds between two taps that count as a double tap
var _group_key := -1
var _group_time := 0.0
var _group_old: Array = []    # what was picked before the group button went down
var _press_time := 0.0        # how long one finger has rested on the ground
var _settle := 0.0
var _news_at := Vector2.INF
var press_at := Vector2.INF    # where a finger rests now, or where the last press fell
var press_time := -9999      # when it came down, in milliseconds
var _finger_from := Vector2.ZERO
var _acks: Array = []         # orders that just registered: {pos, face, size, col, at}
var waiting := {}             # ids of regiments ordered while time stands still
var _pad := 0                 # the controller used last
var war: War               # the short war, or null
var campaign: Campaign      # the campaign, or null
var tutor: Tutor            # the lesson that runs, or null. A lesson never touches a save.
var adjutant: Adjutant      # the helper in battle
var tip := {}               # what it says now
var _tip_in := 0.0
var map: CampaignMap
var _grade: CanvasLayer     # the finishing pass over the 3D picture
var _offer := {}            # the invented general on offer
var _pointer := Vector2.ZERO
var _touches := {}
var _drag := 0.0
var _started := false
var _spoken := {}


func _ready() -> void:
	Controls.install()
	Settings.read()
	music = Music.new()
	add_child(music)
	pace = Pace.new()
	add_child(pace)
	pace.apply()
	Engine.max_fps = 60          # a Steam Deck draws no more than it needs
	_scenery()
	hud = Hud.new()
	var layer := CanvasLayer.new()
	add_child(layer)
	map = CampaignMap.new()
	layer.add_child(map)
	layer.add_child(hud)
	hud.setup(self)
	map.setup(self, hud)
	map.wants.connect(_map_wants)
	hud.command.connect(_command)
	hud.card.connect(_card)
	hud.menu_choice.connect(_menu_choice)
	get_tree().auto_accept_quit = false
	if DisplayServer.is_touchscreen_available() and Input.get_connected_joypads().is_empty():
		input_kind = Controls.Kind.TOUCH
		get_window().content_scale_factor = 1.3   # bigger buttons for fingers
	_load_battle(Scenarios.start(Scenarios.DANUBE, int(Time.get_unix_time_from_system())))
	_title()


func _scenery() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_density = 0.9
	env.ambient_light_color = Color.WHITE
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 520.0
	add_child(sun)
	# The finishing pass covers the 3D picture. The interface sits on a higher layer.
	var layer := CanvasLayer.new()
	_grade = layer
	layer.layer = 0
	add_child(layer)
	var sheet := ColorRect.new()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	finish = ShaderMaterial.new()
	finish.shader = load("res://view/finish.gdshader")
	sheet.material = finish
	layer.add_child(sheet)
	camera = Camera3D.new()
	camera.fov = 45.0
	camera.near = 1.0
	camera.far = 3000.0
	add_child(camera)
	field = FieldView.new()
	add_child(field)
	troops = TroopsView.new()
	add_child(troops)
	marks = MarksView.new()
	add_child(marks)
	sound = Sound.new()
	add_child(sound)


## Sets the light of the region the battle is fought in.
func _enter(region: String) -> void:
	Region.enter(region)
	var g := Region.now
	env.background_color = Color(g.sky)
	env.fog_light_color = Color(g.sky)
	env.fog_depth_begin = g.fog.x
	env.fog_depth_end = g.fog.y
	env.ambient_light_energy = g.ambient
	sun.light_color = Color(g.sun)
	sun.light_energy = g.power
	sun.rotation = Vector3(g.from.x, g.from.y, 0)
	for k in ["tint", "color", "dark"]:
		finish.set_shader_parameter(k, g[k])


func _load_battle(b: Battle) -> void:
	_enter(Scenarios.region(b.scenario))
	battle = b
	adjutant = Adjutant.of(b)
	tip = {}
	selected.clear()
	waiting.clear()
	_acks.clear()
	hovered = null
	_spoken.clear()
	_debt = 0.0
	Sprites.forget()
	field.build(b.terrain, b.scenario)
	troops.build(b, field)
	marks.field = field
	hud.new_battle()
	# The view opens just ahead of the player's own line. The Austrians start in the north, so their commander looks south.
	var mine := b.units.filter(func(r): return r.side == b.player)
	var line: float = mine.reduce(func(n, r): return n + r.pos.y, 0.0) / maxi(1, mine.size())
	focus = Vector2(800, line + (-65.0 if b.player == 0 else 65.0))
	yaw = 0.0 if b.player == 0 else PI
	zoom = 170.0
	paused = true
	fast_lock = false
	_glance = 1.0


# --- Menus ------------------------------------------------------------------

func _title() -> void:
	war = null
	tutor = null
	campaign = null
	Campaign.use("1809")      # the short war and the single battles belong to it
	_show_map(false)
	var c := [["campaign:new", "New campaign"], ["war:new", "Short war"], ["new", "Single battle"], ["learn", "Learn to play"], ["settings", "Settings"]]
	if SaveGame.exists():
		c.push_front(["continue", "Continue battle"])
	if SaveGame.exists(SaveGame.WAR_PATH):
		c.push_front(["war:continue", "Continue short war"])
	if SaveGame.exists(SaveGame.CAMPAIGN_PATH):
		c.push_front(["campaign:continue", "Continue campaign"])
	if not OS.has_feature("web"):
		c.append(["quit", "Quit"])
	if not Settings.taught:
		c.push_front(c.pop_at(c.find(["learn", "Learn to play"])))
	hud.open_menu("The Age of Armies", (["Is this your first time? Start with Learn to play. The two lessons are short, and you can leave them at any time."] if not Settings.taught else []) + [
		"In a campaign you lead a state across the map, week by week, and fight the battles. You can lead France or Austria in 1809, Prussia in 1757, or the Dutch Republic, Hesse-Kassel or Frankfurt in 1747. In the short war you lead one French division through five battles.",
		"An army breaks when only 35% of its men are left in the fight. It breaks sooner if the enemy holds more key ground. Hold all of it for five minutes and you win."], c)


## Each press moves one choice along. The menu opens again on the same button.
func _settings(at := "") -> void:
	var rows := [["set:helper", "Helper: " + ("on" if Settings.helper else "off")], ["set:music", "Music: " + Settings.LEVELS[Settings.music]], ["set:sounds", "Guns and signals: " + Settings.LEVELS[Settings.sounds]],
		["set:picture", "Picture: " + Settings.PICTURE[Settings.picture]]]
	var back := "campaign:map" if map.visible else ("pause" if _started and battle.winner < 0 else "title")
	hud.open_menu("Settings", ["The helper gives advice in battle and on the map, and explains each page the first time you open it.", "Automatic draws the field with fewer points if your machine is slow. Letters and buttons stay sharp."], rows + [[back, "Back"]], [], 0.0, true)
	hud.back_choice = back
	hud.focus_choice(at)


func _choose_field() -> void:
	var lines := []
	var c := []
	for id in Scenarios.LIST:
		var f: Dictionary = Scenarios.LIST[id]
		lines.append("%s. %s. %s" % [f.name, f.when, f.text])
		c.append(["history:" + id, f.name])
	c.append(["title", "Back"])
	hud.open_menu("Choose a battlefield", lines, c)


func _pause_menu() -> void:
	paused = true
	if tutor:
		_lesson_menu()
		return
	_autosave()
	hud.open_menu("Battle paused", ["Your battle is saved."] if _started else [],
		[["resume", "Resume"], ["help", "Controls"], ["war:leave", "Leave the field"] if war or campaign else ["new", "New battle"], ["settings", "Settings"]] + ([["title", "Title"]] if war or campaign else []) + ([] if OS.has_feature("web") else [["quit", "Save and quit"]]))


func _menu_choice(what: String) -> void:
	if what.begins_with("play:"):
		_call_play(what.trim_prefix("play:"))
		return
	if what.begins_with("lesson:"):
		_lesson_choice(what.trim_prefix("lesson:"))
		return
	if what.begins_with("primer:"):
		Settings.told.append(what.trim_prefix("primer:"))
		Settings.write()
		hud.close_menu()
		_map_wants(what.trim_prefix("primer:"))
		return
	if what.begins_with("campaign:"):
		_campaign_choice(what.split(":"))
		return
	if what.begins_with("war:") or what.begins_with("general:") or what.begins_with("regiment:") or what.begins_with("colonel:"):
		_war_choice(what)
		return
	if what.begins_with("history:"):
		var id := what.trim_prefix("history:")
		hud.open_history(History.FIELDS[id].title, History.field(id), ["field:%s:0" % id, "Lead the French"], ["field:%s:1" % id, "Lead the Austrians"])
		return
	if what.begins_with("field:"):
		war = null
		tutor = null
		SaveGame.clear()
		var f := what.split(":")
		_load_battle(Scenarios.start(f[1], int(Time.get_unix_time_from_system()), false, int(f[2])))
		_begin()
		return
	match what:
		"new":
			_choose_field()
		"continue":
			war = null
			var b := SaveGame.read()
			_load_battle(b if b else Scenarios.start(Scenarios.DANUBE))
			_begin()
		"pause":
			_pause_menu()
		"settings":
			_settings()
		"learn":
			_learn_menu()
		"set:helper", "set:music", "set:sounds", "set:picture":
			Settings.turn(what.trim_prefix("set:"))
			pace.apply()
			sound.play("pick")
			_settings(what)
		"resume":
			_begin()
		"help":
			hud.open_menu("Controls", ["On a touch screen: tap a regiment, then tap the ground or an enemy. Drag to move the view. Pinch to zoom.", "Your men fire by themselves at enemies in range. Hold fire makes them wait. A volley saved for close range hits harder. An order to attack ends the wait.", "To draw a line, hold a finger on the ground, then drag. Tap twice to hurry. Tap a regiment twice to pick every one of its kind.", "Group turns on a mode. In it, taps add regiments, the ground takes a second march, and the top buttons pick foot, guns, horse or light foot."] if input_kind == Controls.Kind.TOUCH else [],
				[["resume" if _started else "learn", "Back"]], [] if input_kind == Controls.Kind.TOUCH else HELP)
		"title":
			_autosave()
			_started = false
			_title()
		"quit":
			_autosave()
			get_tree().quit()


## Opens the playbook. With two or more regiments picked, a play uses only those.
func _open_plays() -> void:
	if battle.winner >= 0:
		return
	paused = true
	_started = true
	charge_armed = false
	var c := battle.current_play(battle.player)
	var who := "The whole army takes part. An order of yours takes a regiment out of the %s." % Playbook.ONE
	if selection().size() >= 2:
		who = "The %d regiments you picked take part. An order of yours takes one out of the %s." % [selection().size(), Playbook.ONE]
	hud.open_plays(Playbook.of(battle.player), battle.suggest_play(battle.player), c.play if c else "", who)


func _call_play(id: String) -> void:
	if id == "":
		battle.end_play(battle.player)
		hud.say("The %s is over. Your regiments wait for orders." % Playbook.ONE, Palette.FRANCE)
	else:
		var sel := selection()
		battle.call_play(battle.player, id, sel.map(func(r): return r.id) if sel.size() >= 2 else [])
		hud.say("Orders sent: %s." % Playbook.read(id).name, Palette.FRANCE)
		selected.clear()
	sound.play("order")
	hud.close_menu()


func _begin() -> void:
	_started = true
	hud.close_menu()
	if tutor and tutor.part == "battle":
		return
	_schooled()
	if battle.time == 0.0:
		hud.say("Time is stopped. Give your orders, then resume.", Palette.FRANCE)
		var town := Ground.town_of(battle.scenario)
		if town != "":
			_glance = 0.0
			var there := "%s lies behind %s line." % [Campaign.TOWNS.get(town, {"name": "The town"}).name, "your" if Ground.read(battle.scenario).holder == battle.player else "the enemy"]
			hud.say(("%s. %s" % [Landmarks.LIST[town].name, there]) if Landmarks.has(town) else there, Palette.INK)


# --- Lessons and the helper -------------------------------------------------

func _learn_menu() -> void:
	hud.open_menu("Learn to play", ["The first lesson is a small battle. It takes about five minutes. The second shows the map of a campaign, and takes about three.",
		"The helper stays with you after that. It gives advice in battle and on the map, and you can turn it off in Settings."],
		[["lesson:battle", "Learn to fight"], ["lesson:map", "Learn the map"], ["help", "Controls"], ["title", "Back"]])
	hud.back_choice = "title"


func _lesson_menu() -> void:
	hud.open_menu("Lesson paused", [], [["lesson:resume", "Go on"], ["lesson:skip", "Skip this step"], ["title", "Leave the lesson"]])
	hud.back_choice = "lesson:resume"


func _lesson_choice(what: String) -> void:
	match what:
		"battle":
			_schooled()
			war = null
			campaign = null
			_show_map(false)
			tutor = null
			_load_battle(Tutor.field())
			tutor = Tutor.start(self, "battle")
			_begin()
		"map":
			_schooled()
			war = null
			Campaign.use("1809")
			tutor = Tutor.start(self, "map")
			campaign = Campaign.begin("friant", 1809, true, 0)
			map.chosen = 0
			_to_map()
		"resume":
			hud.close_menu()
		"skip":
			hud.close_menu()
			tutor.skip()
		"keep":
			if SaveGame.exists(SaveGame.CAMPAIGN_PATH):
				hud.open_menu("Play on from here?", ["You have a saved campaign. It will be lost."], [["title", "Keep the old one"], ["lesson:keep_yes", "Play on"]])
			else:
				_lesson_choice("keep_yes")
		"keep_yes":
			tutor = null
			hud.close_menu()
			_save_campaign()


## The last step is done.
func lesson_over(part: String) -> void:
	sound.play("order")
	paused = true
	if part == "battle":
		hud.open_menu("You can lead a battle", ["You can pick, march, draw a line, attack, save a volley, form square and charge.",
			"In a big battle, begin with %s. One press gives the whole army a plan. Hills, woods and villages help the men who hold them." % Playbook.MANY,
			"An army breaks when about a third of its men are left in the fight. Pull tired regiments back before they run."],
			[["lesson:map", "Learn the map"], ["new", "Fight a battle"], ["title", "Title"]], [], 0.8)
	else:
		hud.open_menu("You know the map", ["Break Austria's will to fight before the truce at the end of July. Vienna counts most.",
			"The papers in the upper left corner can wait. Each one explains itself when you first open it."],
			[["lesson:keep", "Play on from here"], ["title", "Title"]], [], 0.8)


func saw(what: String) -> void:
	if tutor:
		tutor.saw(what)


## The player has found a way into the game, so the title no longer points at the lessons.
func _schooled() -> void:
	if not Settings.taught:
		Settings.taught = true
		Settings.write()


## Puts another state of the same battle on the field.
func swap_battle(b: Battle) -> void:
	battle = b
	adjutant = Adjutant.of(b)
	hovered = null
	waiting.clear()
	_acks.clear()
	troops.build(b, field)
	hud.new_battle()
	paused = true


## Asks the helper what it sees, twice a second.
func _listen(dt: float) -> void:
	_tip_in -= dt
	if _tip_in > 0.0:
		return
	_tip_in = 0.5
	var was: String = tip.get("key", "")
	tip = adjutant.look() if Settings.helper and tutor == null and _started and battle.winner < 0 else {}
	if not tip.is_empty() and tip.key != was and tip.sharp:
		sound.play("alarm")


func _take_tip() -> void:
	if tip.is_empty():
		if Settings.helper and tutor == null:
			hud.say("The helper has no advice now.", Palette.INK_SOFT)
			sound.play("drop")
		return
	var t := tip
	tip = {}
	_tip_in = 0.6
	match t.act:
		"plays":
			adjutant.resting[t.key] = battle.time + 60.0
			_open_plays()
		"call":
			selected.clear()
			_call_play(t.play)
		"cry":
			_command("cry")
		_:
			var who := adjutant.carry_out(t)
			var at: Vector2 = battle.unit(t.target).pos if t.target >= 0 else (t.to if t.to != Vector2.INF else battle.unit(t.who[0]).pos)
			var text: String = {"form": Formations.FORM[maxi(0, t.form)].name.to_lower(), "move": "march here", "attack": "attack", "charge": "charge"}[t.act]
			_flash(at, 0.0, Vector2(60, 40), Palette.FRANCE)
			_answer(who, text, at, Palette.BAD if t.act == "charge" else Palette.FRANCE)


## Gold marks for the lesson, and for the advice on the card.
func _draw_help(half: float) -> void:
	var gold := Style.GOLD
	var beat := 1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.005)
	if tutor and tutor.part == "battle":
		var m: Variant = tutor.mark()
		if m is Vector2:
			marks.ring(m, 24.0 * beat, half * 1.6, gold)
		elif m is int and battle.unit(m).on_field():
			var r := battle.unit(m)
			marks.box(r.pos, r.facing, r.footprint() + Vector2(14, 14) * beat, half * 1.6, gold)
	elif not tip.is_empty() and not hud.menu_open():
		for id in tip.who:
			var r := battle.unit(id)
			marks.box(r.pos, r.facing, r.footprint() + Vector2(14, 14) * beat, half, gold)
			var to: Vector2 = battle.unit(tip.target).pos if tip.target >= 0 else tip.to
			if to != Vector2.INF:
				marks.arrow(r.pos, to, half, Color(gold, 0.8))


# --- The war ----------------------------------------------------------------

func _war_choice(what: String) -> void:
	var part := what.split(":")
	match part[0]:
		"general":
			if _offer.get("campaign", false):
				_new_campaign(part[1])
				return
			war = War.begin(part[1], int(Time.get_unix_time_from_system()))
			if part[1] == "new_man":
				war.general = _offer
			_camp()
			return
		"regiment":
			var i := int(part[1])
			var r: Dictionary = _division().regiments[i]
			if not r.choices.is_empty():
				var lines := []
				var c := []
				for k in r.choices.size():
					var t: Dictionary = Leaders.TRAITS[r.choices[k].trait]
					lines.append("%s. %s. %s" % [r.choices[k].name, t.name, t.text])
					c.append(["colonel:%d:%d" % [i, k], r.choices[k].name])
				hud.open_menu("A new colonel for the %s" % r.name, lines, c + [["war:camp:%d" % i, "Later"]])
				return
			# A fills the regiment up, or takes its recruits back.
			if _division().give(i, r.full) == 0:
				_division().give(i, -r.draft)
			_camp(i)
			return
		"colonel":
			_division().appoint(int(part[1]), int(part[2]))
			_camp(int(part[1]))
			return
	match part[1]:
		"new":
			if SaveGame.exists(SaveGame.WAR_PATH) and part.size() < 3:
				hud.open_menu("Start a new war?", ["Your old war will be lost."], [["title", "Keep it"], ["war:new:yes", "Start anew"]])
				return
			_choose_general(false)
		"continue":
			war = SaveGame.read_war()
			var b := SaveGame.read(SaveGame.WAR_PATH)
			if war == null:
				_title()
			elif b:
				_load_battle(b)
				_begin()
			else:
				_camp()
		"camp":
			_camp(int(part[2]) if part.size() > 2 else 0)
		"share":
			_division().share_out()
			_save_camp()
		"rest":
			war.rest()
			_camp(-1)
		"march":
			_load_battle(war.march())
			_begin()
			_autosave()
		"leave":
			hud.open_menu("Leave the field?", ["You lose this battle. The men you still have march away with you."], [["resume", "Fight on"], ["war:yield", "Leave the field"]])
		"yield":
			_started = true
			battle.concede(battle.player)
			hud.close_menu()
		"menu":
			_save_camp()
			hud.open_menu("The war is saved", [], [["war:camp", "Back to camp"], ["title", "Title"]] + ([] if OS.has_feature("web") else [["quit", "Quit"]]))
		"story":
			hud.open_menu("The war of 1809", war.story, [["title", "Title"]])


func _choose_general(for_campaign: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_offer = Leaders.general("new_man", rng)
	_offer.campaign = for_campaign
	var lines := []
	var c := []
	for id in Leaders.GENERALS:
		var g: Dictionary = Leaders.GENERALS[id] if id != "new_man" else _offer
		lines.append("%s. %s %s." % [g.name, g.text, ". ".join(g.traits.map(func(t): return t[0]))])
		c.append(["general:" + id, g.name])
	if for_campaign:
		lines.push_front("He leads one of your two armies. Broussier takes the Army of Italy, unless you choose him. Then he serves beside Saint-Hilaire.")
	hud.open_menu("Choose your general", lines, c + [["title", "Back"]])


func _choose_side() -> void:
	hud.open_menu("Whom will you lead?", [], [
		["campaign:side:0", "France, 1809", "Two armies, three German allies and little time. Break Austria's will before the truce, or hold Vienna when it comes."],
		["campaign:side:1", "Austria, 1809", "Five corps, the first move and an empire to defend. The German kings may be won over."],
		["campaign:prussia", "Prussia, 1757", "King Frederick and four fine armies, with enemies on three sides. March fast, strike first, and never fight them all at once."],
		["campaign:dutch", "The Dutch Republic, 1747", "Four allied armies, too few men, and a purse. Hire regiments from Hesse-Kassel. Borrow in Frankfurt. Keep Maastricht until winter."],
		["campaign:hesse", "Hesse-Kassel, 1747", "One small, fine corps and an empty chest. Rent your regiments to London, The Hague, Vienna or, in secret, Versailles. Come home rich, with men to spare."],
		["campaign:frankfurt", "Frankfurt, 1747", "A free city, a full chest and hardly a soldier. Lend to both sides, guard your silver on the road, and see to it that nobody wins too much."],
		["title", "Back", ""]], [], 0.0, true)
	hud.back_choice = "title"


func _choose_chief() -> void:
	var lines := ["He commands all five corps. His traits touch every regiment."]
	var c := []
	for id in Leaders.CHIEFS:
		var g: Dictionary = Leaders.CHIEFS[id]
		lines.append("%s%s%s" % [g.name + ". " if g.name != "" else "", g.text, " " + " ".join(g.traits.map(func(t): return "%s: %s" % [t[0], t[1].left(1).to_lower() + t[1].substr(1)]))])
		c.append(["campaign:chief:" + id, g.name if g.name != "" else "An invented general"])
	hud.open_menu("Choose your commander", lines, c + [["campaign:new:yes", "Back"]])
	hud.back_choice = "campaign:new:yes"


## Whose camp is open: the division of the short war, or an army of the campaign.
func _division() -> Division:
	return map.army() if campaign else war


func _camp(focus_on := 0) -> void:
	if campaign:
		_save_campaign()
		hud.open_camp(map.army(), focus_on)
		return
	_started = false
	paused = true
	# The next battlefield lies behind the camp.
	if battle.scenario != war.field() or battle.time > 0.0:
		_load_battle(war.muster())
	_save_camp()
	hud.open_camp(war, focus_on)


func _save_camp() -> void:
	if campaign:
		_save_campaign()
		return
	if not SaveGame.write(null, SaveGame.WAR_PATH, war):
		hud.say("The war could not be saved.", Palette.BAD)


func _finish_war_battle() -> void:
	var table := [["Regiment", "Men", "Lost", "Came back", "Casualties caused", "News"]]
	for r in war.finish(battle):
		table.append([r.name, r.men, r.lost, r.back, r.kills, r.news])
	var over := war.result()
	if over >= 0:
		SaveGame.clear(SaveGame.WAR_PATH)
	else:
		_save_camp()
	var title := "Victory" if battle.winner == battle.player else "Defeat"
	var lines := [_why(), "French losses: %d. Austrian losses: %d. The war stands at %d to %d." % [battle.losses(0), battle.losses(1), war.wins, war.defeats]]
	if over >= 0:
		title = "The war is won" if over == 0 else "The war is lost"
	hud.open_menu(title, lines, [["war:story", "The story of the war"]] if over >= 0 else [["war:camp", "To camp"]], table, 1.2)


# --- The campaign -----------------------------------------------------------

## The map hides the field, and the 3D picture rests meanwhile.
func _show_map(on: bool) -> void:
	hud.on_map = on
	map.visible = on
	_grade.visible = not on
	get_viewport().disable_3d = on
	if on:
		_started = false
		paused = true


func _save_campaign(with: Battle = null) -> void:
	if tutor:
		return
	if not SaveGame.write(with, SaveGame.CAMPAIGN_PATH, null, campaign):
		hud.say("The campaign could not be saved.", Palette.BAD)


func _new_campaign(general_id: String, side := 0) -> void:
	campaign = Campaign.begin(general_id, int(Time.get_unix_time_from_system()), true, side)
	if general_id == "new_man":
		_offer.erase("campaign")
		campaign.armies[0].general = _offer
	_save_campaign()
	map.chosen = 0 if side == 0 else 2
	_to_map()
	var lines := _austrian_plan() if side == 1 else ["It is 10 April 1809. Austria has gone to war while the Emperor's best troops are in Spain. You lead two French armies. Bavaria, Württemberg and Saxony each lend you a division. Five Austrian corps stand against you.",
		"Break Austria's will to fight before the truce at the end of July. Battles won and towns taken wear it down. Vienna counts most.",
		"If the truce comes first, you win only if you hold Vienna, or if Austria's will is below %d." % Campaign.TRUCE,
		"Wagons bring food and recruits along the blue roads. They reach four roads from a depot. Build new depots as you advance."]
	if input_kind == Controls.Kind.TOUCH:
		lines.append("Tap a town to see what a march there would mean. Tap it again to march.")
	hud.open_menu("The campaign of 1809", lines, [["campaign:map", "To the map"], ["campaign:history", "What led to this war"]])


func _austrian_plan() -> Array:
	return ["It is 10 April 1809. Napoleon's best troops are in Spain, and Austria strikes first. %s commands five corps. Two French armies and three German divisions stand against you." % campaign.chief.name,
		"Break France's will to fight before the truce at the end of July. Battles won and towns taken wear it down.",
		"If the truce comes first, you win if you still hold Vienna and Austria's will is %d or more." % Campaign.TRUCE,
		"Bavaria, Württemberg and Saxony march with Napoleon, for now. Open Courts to work on them.",
		"Wagons bring food and recruits along the bright roads. They reach four roads from a depot. Build new depots as you advance."]


func _new_dutch_war() -> void:
	campaign = Campaign.begin_1747(int(Time.get_unix_time_from_system()))
	_save_campaign()
	map.chosen = campaign.armies.find_custom(func(a): return a.side == 1)
	_to_map()
	var lines := ["It is 17 April 1747. France has taken the Austrian Netherlands, and now its armies stand at the Dutch border. You speak for the Republic, and its allies follow your plan: the British, the Austrians and your own two corps.",
		"The French have more men. You have a purse. Rent regiments from Hesse-Kassel, and borrow in Frankfurt when the money runs out. Open the Purse in your first week.",
		"Hold on until winter quarters in September. You win if Maastricht is still yours and the will of the Republic is %d or more. You also win if France loses its will to fight." % Campaign.TRUCE,
		"Wagons bring food and recruits along the bright roads. They reach four roads from a depot."]
	if input_kind == Controls.Kind.TOUCH:
		lines.append("Tap a town to see what a march there would mean. Tap it again to march.")
	hud.open_menu(Wars.now.title, lines, [["campaign:map", "To the map"], ["campaign:purse", "Open the Purse"], ["campaign:history", "What led to this war"]])


func _new_prussian_war() -> void:
	campaign = Campaign.begin_1757(int(Time.get_unix_time_from_system()))
	_save_campaign()
	map.chosen = campaign.king
	_to_map()
	var lines := ["It is 18 April 1757. Austria, France, Russia and the German Empire have agreed to cut Prussia into pieces. You are King Frederick. You hold Saxony, and you do not mean to wait.",
		"The Austrians stand in Bohemia. The French and the Army of the Empire are still on the road, and they come in the summer. Strike at Prague before then, or beat each enemy as he arrives.",
		"You stand in the middle. Between your own towns an army can march twice in a week and lose nobody. The crown on the map shows where the King rides.",
		"Hold on until winter quarters at the end of October. You win if Dresden is still yours and the will of Prussia is %d or more. You also win if the coalition loses its will to fight." % Campaign.TRUCE]
	if input_kind == Controls.Kind.TOUCH:
		lines.append("Tap a town to see what a march there would mean. Tap it again to march.")
	hud.open_menu(Wars.now.title, lines, [["campaign:map", "To the map"], ["campaign:nation", "What Prussia is like"], ["campaign:history", "What led to this war"]])


func _prussian_rules() -> void:
	hud.open_menu("How the map works", [
		"Each week an army can march one road. It can force a second march. Between your own towns the second march is free. Elsewhere %d men in 100 fall out and the rest are tired." % roundi(campaign.stragglers(1) * 100.0),
		"There is no attack button. To attack, march into an enemy army. To hold a town, leave an army there.",
		"Signs on the map show heights, mountain valleys and river crossings. The army that holds the town gets that ground in the battle. An Austrian army that is left alone digs in.",
		"Wagons use only your own towns, up to four roads from a depot. Without wagons an army gets no recruits, loses men each week and fights with low morale.",
		FORTRESS,
		"The army with the crown has the King. It fights better. A victory under his eyes is worth more, and a defeat costs more. Open Drill to send him to another army.",
		"Drill is the edge of your army. Battles use it up, and quiet weeks bring it back.",
		"The four courts of the coalition agree more when they win. When they quarrel, the French and the Army of the Empire stay in camp.",
		"You win if Dresden is yours when the armies go into winter quarters, and your will is %d or more. If the enemy holds Dresden, your will falls every week." % Campaign.TRUCE],
		[["campaign:map", "Back to the map"]])
	hud.back_choice = "campaign:map"


func _to_map() -> void:
	_schooled()
	hud.close_menu()
	_show_map(true)
	map.open(campaign)
	if campaign.result() >= 0:
		_map_wants("over")
	elif not campaign.pending.is_empty():
		_map_wants("fight")
	elif not campaign.event.is_empty():
		_map_wants("event")


func _map_wants(what: String) -> void:
	if tutor and what == "menu":
		_lesson_menu()
		return
	saw(what)
	if Settings.helper and not what in Settings.told:
		var page := Primer.page(what, campaign)
		if not page.is_empty():
			hud.open_menu(page[0], page.slice(1), [["primer:" + what, "Go on"]], [], 0.3)
			hud.back_choice = "primer:" + what
			return
	match what:
		"save":
			_save_campaign()
		"camp":
			_camp()
		"siege":
			_siege_sheet(map.army().at)
		"reforms":
			hud.open_reforms(campaign)
		"orders":
			hud.open_orders(campaign)
		"courts":
			hud.open_courts(campaign)
		"nation":
			hud.open_nation(campaign)
		"purse":
			if campaign.lead == "ff":
				hud.open_bank(campaign)
			elif campaign.kassel.is_empty():
				hud.open_purse(campaign)
			else:
				hud.open_contracts(campaign)
		"history":
			_campaign_choice(["campaign", "history", map.spot] as PackedStringArray)
		"laurels":
			_laurels()
		"menu":
			_save_campaign()
			hud.open_menu("The campaign is saved", [], [["campaign:map", "Back to the map"], ["settings", "Settings"], ["campaign:rules", "How the map works"], ["campaign:story", "Battles so far"], ["title", "Title"]] + ([] if OS.has_feature("web") else [["quit", "Quit"]]))
			hud.back_choice = "campaign:map"
		"fight":
			_battle_menu()
		"event":
			var e: Dictionary = CampaignEvents.book()[campaign.event.id]
			var c := []
			for i in e.choices.size():
				c.append(["campaign:answer:%d" % i, e.choices[i][0], e.choices[i][1]])
			hud.open_menu(e.title, [CampaignEvents.text(campaign)], c, [], 0.4, true)
		"over":
			if not tutor:
				SaveGame.clear(SaveGame.CAMPAIGN_PATH)
			hud.open_menu(("The war is won" if campaign.won() else "The war is lost") if campaign.lead == "" else ("A %s war for %s" % ["good" if campaign.won() else "bad", campaign.home().trim_prefix("Hesse-")]), [campaign.ending(), campaign.date() + ". %s's will to fight stands at %d, and that of %s at %d." % [Campaign.LAND[0], ceili(campaign.will[0]), Campaign.LAND[1].replace("The ", "the "), ceili(campaign.will[1])]],
				[["campaign:end", "The story of the war"], ["title", "Title"]], [], 1.0)


## The country the player leads on the map.
func _land() -> String:
	return campaign.home()


## One order in full, with the three answers.
func _order_sheet(id: String) -> void:
	var o: Dictionary = Orders.LIST[id]
	var s := OrderCard.state(campaign, id)
	var p := Orders.progress(campaign, id)
	var lines := ["\"%s\"" % o.text, "The order: %s%s" % [o.ask, " You have %d of %d." % p if p[1] > 1 and s != "done" else ""], "%s: %s" % [o.reward.name, o.reward.text]]
	var c := []
	if campaign.can_answer(id):
		var late := id in campaign.broken
		if late:
			lines.append("You broke your word once. The reward still waits.")
		for how in 2:
			var due := campaign.week + campaign.order_weeks(id, how)
			c.append(["campaign:answer_order:%s:%d" % [id, how], ["Obey", "Promise it sooner"][how],
				"By %s. Kept, %s gains %d will. Broken, it loses %d." % [campaign.date(due).trim_suffix(" %d" % Wars.now.year), _land(), Orders.KEPT[how], Orders.BROKEN[how]]])
		c.append(["campaign:answer_order:%s:2" % id, "Refuse", "%s loses %d will. No reward, but the next order opens." % [_land(), Orders.REFUSE]])
	elif s == "promised":
		lines.append("You promised it by %s." % campaign.date(campaign.promises[id].due))
	elif s == "sealed":
		lines.append("Sealed. Answer the order above it first.")
	else:
		lines.append("Carried out." if s == "done" else "You refused this order.")
	c.append(["campaign:orders:" + id, "Back", "Promise nothing. The deed still earns the reward." if campaign.can_answer(id) else ""])
	hud.open_menu(o.name, lines, c, [], 0.0, true)
	hud.back_choice = "campaign:orders:" + id


## The name of the enemy in the battle that waits: "the Austrians", or the name of a German division.
## The name of a side in the battle on screen. Raiders and the men of Frankfurt fight for themselves.
## The kind is "land", "of" or "men".
func side_name(side: int, kind := "land") -> String:
	if campaign and campaign.lead == "ff" and Banker.raided(campaign):
		return ({"land": "Raiders", "of": "Raider", "men": "raiders"} if side == 0 else {"land": "Frankfurt", "of": "City", "men": "city's men"})[kind]
	return {"land": Campaign.LAND, "of": Campaign.OF, "men": Campaign.MEN}[kind][side]


static func foe_name(c: Campaign) -> String:
	if Banker.raided(c):
		return "the raiders"
	var foe: CampaignArmy = c.defender() if c.defender().side != c.player else c.attacker()
	return "the " + Campaign.MEN[foe.side] if foe.court == "" else foe.named()


## What the player can say to one court.
func _court_sheet(id: String) -> void:
	var l: Dictionary = Courts.LIST[id]
	var s: Dictionary = campaign.courts[id]
	var lines := ["%s By treaty it owes the Emperor %s men." % [l.text, Courts.thousands(l.owed)], l.wants if campaign.player == 0 else Courts.WANTS[id]]
	var c := []
	var no := []
	for what in Courts.words(campaign, id):
		var words: Array = {
			"promise": ["Give it Ulm" if id == "wurttemberg" else "Promise it %s" % l.ask,
				"Trust rises. Bavaria loses its own town and will not forget." if id == "wurttemberg" else "Trust rises now, and more when %s falls. If it has not fallen by %s, trust collapses." % [l.ask, campaign.date(campaign.week + l.weeks).trim_suffix(" %d" % Wars.now.year)]],
			"letter": ["Ask the Emperor to write", "France loses %d will. Trust rises for some weeks." % Courts.LETTER_WILL],
			"threat": ["Threaten it", "Trust rises for %d weeks, out of fear. After that it stays lower for good." % Courts.THREAT_WEEKS],
			"offer": [Courts.OFFERS[id][0], Courts.OFFERS[id][1]],
			"silver": ["Send British silver", "Austria loses %d will. Trust in France falls for some weeks, then recovers." % Courts.SILVER_WILL],
			"appeal": ["Speak to its people", "Trust in France falls sharply for %d weeks. It works only once. A little of it lasts for good." % Courts.THREAT_WEEKS],
			"back": ["Offer peace", "France loses %d will. The division comes back to you." % Courts.RETURN_WILL]}[what]
		var block := Courts.block(campaign, id, what)
		if block == "":
			c.append(["campaign:tell:%s:%s" % [id, what], words[0], words[1]])
		else:
			no.append("%s: %s." % [words[0], block.left(1).to_lower() + block.substr(1)])
	if campaign.player == 1:
		lines.append("It has signed with you. Its division is yours to lead." if s.left else "Trust in France is %d, and heading for %d. Below %d, the king will start to talk to you." % [roundi(s.trust), roundi(Courts.heading(campaign, id)), roundi(Courts.LEAVE)])
	elif not s.left:
		for i in 3:
			if i != s.levy:
				c.append(["campaign:levy:%s:%d" % [id, i], "%s levy" % Courts.LEVY[i][0], Courts.LEVY[i][3]])
		lines.append("Levy now: %s. It brings %d recruits a week." % [Courts.LEVY[s.levy][0].to_lower(), Courts.recruits(campaign, id)])
	if not no.is_empty():
		lines.append(" ".join(no))
	c.append(["campaign:courts:" + id, "Back", ""])
	hud.open_menu(l.name, lines, c, [], 0.0, true)
	hud.back_choice = "campaign:courts:" + id


## The desk of the paymaster. Every answer leads back to the purse, which shows the new sums.
func _purse_choice(part: PackedStringArray) -> void:
	var c := campaign
	var id := part[2] if part.size() > 2 else ""
	var done := true
	match part[1]:
		"purse":
			hud.open_purse(c, id)
			return
		"bills":
			var table := [["Bill", "Thousands of guilders"]]
			for b in Purse.bills(c):
				table.append(b)
			table.append(["All bills this week", Purse.due(c)])
			table.append(["The provinces and towns send", Purse.income(c)])
			hud.open_menu("The bills", ["Towns pay you while you hold them. Rotterdam pays most.", "A regiment that is not paid loses heart. After two weeks without pay it goes home. A missed payment to Frankfurt costs trust, and the debt grows."], [["campaign:purse", "Back"]], table)
			hud.back_choice = "campaign:purse"
			return
		"hire":
			_hire_sheet(id)
			return
		"join":
			done = Purse.hire(c, id, c.armies[int(part[3])])
			id = "hire:" + id
		"renew":
			done = Purse.renew(c, id)
			id = "hire:" + id
		"loans":
			_loan_sheet()
			return
		"borrow":
			done = Purse.borrow(c, int(id))
			id = "loans"
		"settle":
			done = Purse.settle(c)
			id = "loans"
		"tax":
			done = Purse.tax(c)
			id = "tax"
		"recruit":
			done = map.army() != null and Purse.recruit(c, map.army())
			id = "recruit"
		"turn":
			Purse.turn_round(c)
			id = "turn"
	sound.play("order" if done else "drop")
	_save_campaign()
	if c.result() >= 0:
		_map_wants("over")
		return
	hud.open_purse(c, id)


## One of the three things a state can do about itself.
func _act_choice(id: String, town: String) -> void:
	var a: Dictionary = Temper.of(campaign, campaign.player).acts[id]
	var why := Temper.block(campaign, campaign.player, id)
	if id == "sluices" and town == "" and why == "":
		var list := []
		for t in Temper.wet(campaign):
			var there := campaign.army_at(t)
			list.append(["campaign:act:sluices:" + t, "Flood the land at %s" % Campaign.TOWNS[t].name,
				"It pays %d,000 guilders a week now, and nothing after this.%s" % [Campaign.TOWNS[t].get("tax", 0), " %s stands there." % there.who() if there else ""]])
		list.append(["campaign:nation:sluices", "Back", ""])
		hud.open_menu("Open the sluices", ["No French army can march into the town until the water falls. Your own can. Each town can be flooded once."], list, [], 0.0, true)
		hud.back_choice = "campaign:nation:sluices"
		return
	if id == "ride" and town == "" and why == "":
		var list := []
		for i in Temper.rides(campaign):
			var there: CampaignArmy = campaign.armies[i]
			list.append(["campaign:act:ride:%d" % i, there.title, "At %s, with %s men." % [Campaign.TOWNS[there.at].name, Courts.thousands(there.men())]])
		list.append(["campaign:nation:ride", "Back", ""])
		hud.open_menu("Where does the King ride?", ["The King is with %s now." % campaign.armies[campaign.king].who().replace("The ", "the ")], list, [], 0.0, true)
		hud.back_choice = "campaign:nation:ride"
		return
	if not Temper.act(campaign, campaign.player, id, town):
		sound.play("drop")
		hud.open_nation(campaign, id)
		return
	sound.play("order")
	_save_campaign()
	if campaign.result() >= 0:
		_map_wants("over")
		return
	hud.close_menu()
	map._color()
	if id == "ride":
		map.spot = campaign.armies[campaign.king].at
		map.answer_paper("The King is with %s" % campaign.armies[campaign.king].who().replace("The ", "the "))
	elif town != "":
		map.spot = town
		map._say("The water rises at %s" % Campaign.TOWNS[town].name, town, true)
	else:
		map.answer_paper("Done: %s" % a.name.left(1).to_lower() + a.name.substr(1))


func _hire_sheet(id: String) -> void:
	var c := campaign
	var k: Dictionary = Purse.CORPS[id]
	var deal := Purse.contract(c, id)
	var lines := [k.text]
	var list := []
	if not deal.is_empty():
		var r := Purse.regiment(c, deal)
		if r.is_empty():
			lines.append("It is on the road, and joins %s when the week ends." % c.armies[deal.army].named())
		else:
			lines.append("%d men with %s. The contract runs for %d more week%s." % [r.men, c.armies[deal.army].named(), deal.left, "" if deal.left == 1 else "s"])
		if Purse.can_renew(c, id):
			list.append(["campaign:renew:" + id, "Renew the contract", "Costs %d,000 now, and adds %d weeks." % [Purse.renew_price(id), Purse.TERM]])
		elif deal.left <= 3:
			lines.append("You need %d,000 guilders to renew." % Purse.renew_price(id))
		else:
			lines.append("You can renew when 3 weeks are left.")
	else:
		lines.append("The regent asks %d,000 guilders now and %d,000 each week, for %d weeks. He wants 50 guilders for each man who dies. He sends one new man for every two." % [Purse.levy(c, id), k.pay, Purse.TERM])
		if c.purse.arrears > 0:
			lines.append("The price holds %d,000 guilders that you still owe him." % c.purse.arrears)
		if c.purse.gold < Purse.levy(c, id):
			lines.append("You have only %d,000." % c.purse.gold)
		else:
			for a in Purse.hosts(c):
				list.append(["campaign:join:%s:%d" % [id, c.armies.find(a)], "Send it to %s" % a.named(), "At %s, with %d men. It arrives when the week ends." % [Campaign.TOWNS[a.at].name, a.men()]])
			if list.is_empty():
				lines.append("Every army already has %d hired regiments." % Purse.HOSTED)
	list.append(["campaign:purse:hire:" + id, "Back", ""])
	hud.open_menu("%s, from Hesse-Kassel" % k.name, lines, list, [], 0.0, true)
	hud.back_choice = "campaign:purse"


func _loan_sheet() -> void:
	var c := campaign
	var lines := ["The bankers read the news before they lend. They trust you at %d of 100. Paying on time raises it, and a missed payment costs 15." % roundi(c.purse.credit)]
	var list := []
	for sum in Purse.SUMS:
		var no := Purse.loan_block(c, sum)
		if no == "":
			var back := ceili(sum * (1.0 + Purse.interest(c) / 100.0))
			list.append(["campaign:borrow:%d" % sum, "Borrow %d,000 guilders" % sum, "You pay back %d,000 in %d weeks, about %d,000 a week." % [back, Purse.LOAN_WEEKS, ceili(back / float(Purse.LOAN_WEEKS))]])
		else:
			lines.append("%d,000 guilders: %s." % [sum, no.left(1).to_lower() + no.substr(1)])
	if not c.purse.loans.is_empty():
		var owed: int = c.purse.loans[0].owed
		if c.purse.gold >= owed:
			list.append(["campaign:settle", "Pay a loan back now", "Costs %d,000. Their trust rises by 8." % owed])
		else:
			lines.append("Your oldest loan stands at %d,000 guilders." % owed)
	list.append(["campaign:purse:loans", "Back", ""])
	hud.open_menu("The bankers of Frankfurt", lines, list, [], 0.0, true)
	hud.back_choice = "campaign:purse"


## News that waits for the player: a reward, a broken promise, or a letter from the camp.
func _laurels() -> void:
	var l: Array = campaign.laurels.pop_front()
	_save_campaign()
	if l[1] == "lost":
		hud.open_menu("%s has fallen" % Campaign.TOWNS[l[0]].name, ["The governor held as long as he could. This morning the enemy marched in, and the keys were handed over on a cushion.", "The walls are broken. If you come back soon, they will not hold for long."], [["campaign:map", "To the map"]], [], 0.4)
		sound.play("alarm")
	elif l[1] == "letter":
		var r: Dictionary = Reforms.LIST[l[0]]
		hud.open_menu("A letter from the camp", [r.letter, "%s: drilled. %s" % [r.name, r.gain]], [["campaign:map", "To the map"]], [], 0.4)
		sound.play("tap")
	else:
		var o: Dictionary = Orders.LIST[l[0]]
		var next := Orders.open_on(campaign, o.road)
		if l[1] == "broken":
			hud.open_menu("A promise broken", ["You promised %s: %s The day has passed. Nobody has written back." % [Orders.DESK[Wars.id].by, o.ask], "The order still stands, and so does the reward."], [["campaign:map", "To the map"]], [], 0.4)
			sound.play("alarm")
		else:
			var word: String = {"kept": "You kept your word. %s gains %d will." % [_land(), Orders.KEPT[0]], "early": "You kept a bold promise. %s gains %d will." % [_land(), Orders.KEPT[1]], "done": "You did it without a promise."}[l[1]]
			hud.open_menu(o.reward.name, ["%s: carried out. %s" % [o.name, word], o.reward.text],
				([["campaign:order:" + next, "Open the next order"]] if next != "" and campaign.laurels.is_empty() else []) + [["campaign:map", "To the map"]], [], 0.4)
			sound.play("order")
	hud.back_choice = "campaign:map"


## One reform in full, before the decree.
func _reform_sheet(id: String) -> void:
	var r: Dictionary = Reforms.LIST[id]
	var block := campaign.reform_block(id)
	var lines := [r.text, "Gain: " + r.gain, "Price: " + r.cost]
	if id in campaign.decreed[campaign.seat()]:
		lines.append(ReformCard.drilled(campaign, id) + ".")
	elif block == "":
		lines.append("The decree costs %s." % ReformCard.price(campaign, id).replace(",", " and takes") + (" After that, each army must drill it." if Reforms.needs_drill(id) else " After that it works at once."))
	else:
		lines.append(block + ".")
	if id in campaign.letters:
		lines.append(r.letter)
	if r.has("not"):
		lines.append("You can have this or %s, not both." % Reforms.LIST[r.not].name)
	hud.open_menu(r.name, lines, ([["campaign:decree:" + id, "Sign the decree"]] if block == "" else []) + [["campaign:reforms:" + id, "Back"]])
	hud.back_choice = "campaign:reforms:" + id


## The siege of one town: how it stands, and what can be done this week.
func _siege_sheet(t: String, word := "") -> void:
	var a := Siege.army(campaign, t)
	var s: Dictionary = campaign.sieges[t]
	var name: String = Campaign.TOWNS[t].name
	var walls := Siege.walls(campaign, t)
	var guns := Siege.has_guns(campaign, t)
	var lines := []
	if word != "":
		lines.append(word)
	lines.append("%s. The walls stand at %d of 100, and there is bread for %d week%s. %s" % [Siege.NAMES[Siege.level(t)], roundi(walls * 100.0), s.food, "" if s.food == 1 else "s",
		"Your heavy guns are in place." if guns else "No wagons reach you, so you have no heavy guns."])
	var c := []
	var left := Siege.weeks_left(campaign, a, t)
	if Siege.yields(campaign, t):
		c.append(["campaign:siege:honors:" + t, "Grant the honors of war", "The town is yours now. A quarter of the garrison joins the nearest enemy army."])
	if Siege.can_demand(campaign, t):
		c.append(["campaign:siege:demand:" + t, "Demand that they become prisoners", "%d in 100 say yes. It costs the enemy %d more will. If they refuse, the siege goes on." % [roundi(Siege.CAPTIVE * 100.0), 2 * Siege.level(t)]])
	if Siege.can_storm(campaign, t):
		var p := Siege.price(campaign, t)
		c.append(["campaign:siege:storm:" + t, "Storm the walls", "%d in 100. It costs about %d men, and the army's week." % [roundi(Siege.chance(campaign, a, t) * 100.0), roundi(a.men() * p / 10.0) * 10]])
	# A storm is never the first thing under the thumb.
	c.insert(1 if Siege.yields(campaign, t) else 0, ["campaign:map", "Keep digging" if guns else "Let them starve", "Nothing changes. They have not agreed to anything yet." if left == 0 else "They should take terms in about %d week%s, if the army stays." % [left, "" if left == 1 else "s"]])
	hud.open_menu("The siege of %s" % name, lines, c, [], 0.3, true)
	hud.back_choice = "campaign:map"


func _siege_choice(what: String, t: String) -> void:
	if what in ["let", "spare"]:
		var said := Siege.sack(campaign, int(t), what == "let")
		_after_siege("The town after the storm", said)
		return
	if not Siege.on(campaign, t):
		_to_map()
		return
	var name: String = Campaign.TOWNS[t].name
	match what:
		"honors":
			_after_siege("%s has fallen" % name, Siege.honors(campaign, t))
		"demand":
			var said := Siege.demand(campaign, t)
			if campaign.owner[t] == campaign.player:
				_after_siege("%s has fallen" % name, said)
			else:
				sound.play("drop")
				_save_campaign()
				_siege_sheet(t, said)
		"storm":
			var r := Siege.storm(campaign, t)
			if r.is_empty():
				_to_map()
			elif r.won:
				sound.play("order")
				_save_campaign()
				map._color()
				hud.open_menu("%s is stormed" % name, ["Your men are over the walls. The storm cost %d of them. Now they stand in the streets, and they want what soldiers want after a storm." % r.lost],
					[["campaign:siege:spare:%d" % r.army, "Hold them back", "%s gains 3 will. The men learn nothing good from it." % _land()],
					["campaign:siege:let:%d" % r.army, "Give them the town", "140 recruits come for the plunder. The enemy is furious and gains 5 will."]], [], 0.6, true)
			else:
				_after_siege("The storm has failed", "The ladders were too short and the ditch was too deep. %d men did not come back. %s loses 3 will." % [r.lost, _land()], "alarm")


func _after_siege(title: String, said: String, noise := "order") -> void:
	sound.play(noise)
	_save_campaign()
	map._color()
	if campaign.result() >= 0:
		_map_wants("over")
		return
	hud.open_menu(title, [said], [["campaign:map", "To the map"]], [], 0.4)
	hud.back_choice = "campaign:map"


func _battle_menu() -> void:
	var att := campaign.attacker()
	var def := campaign.defender()
	var ours := att if att.side == campaign.player else def
	var table := [["", "Men", "Experience", "Condition"]]
	for a: CampaignArmy in [att, def]:
		var state := "Hungry" if a.hungry > 0 else ("Tired" if a.tired > 0 else "Fresh")
		table.append([a.title, a.men(), CampRow.grade(CampaignMap._grade(a)), state])
	var chance := campaign.pending_odds()
	var c := [["campaign:fight", "Lead the battle"], ["campaign:leave_it", "Leave it to %s" % ours.general.name]]
	if not campaign.leads(ours):
		pass                          # an ally decides where it fights. The player only takes the field with it.
	elif ours == att:
		c.append(["campaign:call_off", "Call it off"])
	elif Banker.raided(campaign):
		c.append(["campaign:fall_back", "Leave them the wagons"])
	elif campaign.can_fall_back():
		var to: String = Campaign.TOWNS[campaign.ways_out(def, campaign.pending.from)[0]].name
		c.append(["campaign:fall_back", "Fall back to %s" % to])
	var lines := ["%s %s at %s." % [att.who(), "attacks %s" % foe_name(campaign) if ours == att else (("attack you" if att.title.ends_with("raiders") else "attacks you") if campaign.leads(ours) else "attacks %s" % ours.named()), campaign.battle_place()],
		("Your general expects %s." if campaign.leads(ours) else "Your men fight beside the allies. Their general expects %s.") % CampaignMap.chance(chance if ours == att else 1.0 - chance)]
	if Banker.raided(campaign):
		var t := Banker.train(campaign, campaign.bank.prey)
		lines.append("The wagons hold %d,000 gulden for %s. If you lose, or leave them, the silver is gone." % [t.sum, Banker.COURTS[t.court].name])
	var g := campaign.ground()
	lines.append("The ground: %s. %s" % [CampaignMap.capital(g.place), Ground.meaning(g.kind, ours == def)])
	if Siege.of(campaign, def) == campaign.pending.at:
		lines.append("The siege: this battle decides it. The garrison will fall on %s back." % ("your" if ours == def else "the enemy's"))
	lines.append("History: " + History.place(campaign.pending.at).short)
	c.append(["campaign:history:" + campaign.pending.at, "What happened here"])
	if ours == def and campaign.leads(ours) and not campaign.can_fall_back():
		lines.append("There is no road to fall back on. If you lose, half your men will be taken.")
	hud.open_menu("Battle at %s" % campaign.battle_place(), lines, c, table, 0.5)


func _campaign_choice(part: PackedStringArray) -> void:
	match part[1]:
		"new":
			if SaveGame.exists(SaveGame.CAMPAIGN_PATH) and part.size() < 3:
				hud.open_menu("Start a new campaign?", ["Your old campaign will be lost."], [["title", "Keep it"], ["campaign:new:yes", "Start anew"]])
				return
			_choose_side()
		"side":
			if part[2] == "0":
				_choose_general(true)
			else:
				_choose_chief()
		"prussia":
			_new_prussian_war()
		"dutch":
			_new_dutch_war()
		"hesse":
			_new_hessian_war()
		"frankfurt":
			_new_banker_war()
		"purse" when campaign.lead == "ff":
			hud.open_bank(campaign, part[2] if part.size() > 2 else "")
		"court_desk", "sum", "lend", "debt", "call_in", "balance", "bank_gift", "bank_hire":
			_bank_choice(part)
		"purse" when not campaign.kassel.is_empty():
			hud.open_contracts(campaign, part[2] if part.size() > 2 else "")
		"rent", "deal", "sign", "recall", "ledger", "buyers", "kassel_levy", "kassel_relief":
			_contract_choice(part)
		"purse", "loans", "tax", "recruit", "turn", "hire", "join", "renew", "borrow", "settle", "bills":
			_purse_choice(part)
		"chief":
			_new_campaign(part[2], 1)
		"continue":
			campaign = SaveGame.read_campaign()
			var b := SaveGame.read(SaveGame.CAMPAIGN_PATH)
			if campaign == null:
				_title()
			elif b:
				_load_battle(b)
				_begin()
			else:
				_to_map()
		"over":
			_map_wants("over")
		"map":
			hud.close_menu()
			_save_campaign()
		"reforms":
			hud.open_reforms(campaign, part[2] if part.size() > 2 else "")
		"reform":
			_reform_sheet(part[2])
		"decree":
			var id := part[2]
			if campaign.start_reform(id):
				sound.play("order")
				_save_campaign()
				hud.close_menu()
				map.answer_paper("Decree signed: %s" % Reforms.LIST[id].name)
			else:
				hud.open_reforms(campaign, id)
		"nation":
			hud.open_nation(campaign, part[2] if part.size() > 2 else "")
		"act":
			_act_choice(part[2], part[3] if part.size() > 3 else "")
		"courts":
			hud.open_courts(campaign, part[2] if part.size() > 2 else "")
		"court":
			_court_sheet(part[2])
		"tell", "levy":
			var done: bool = Courts.act(campaign, part[2], part[3]) if part[1] == "tell" else Courts.set_levy(campaign, part[2], int(part[3]))
			sound.play("order" if done else "drop")
			_save_campaign()
			hud.open_courts(campaign, part[2])
		"orders":
			hud.open_orders(campaign, part[2] if part.size() > 2 else "")
		"order":
			_order_sheet(part[2])
		"answer_order":
			var id := part[2]
			var how := int(part[3])
			if campaign.answer_order(id, how):
				sound.play("order")
				_save_campaign()
				hud.close_menu()
				map.answer_paper("Refused: %s" % Orders.LIST[id].name if how == 2 else "Promised by %s: %s" % [campaign.date(campaign.promises[id].due).trim_suffix(" %d" % Wars.now.year), Orders.LIST[id].name])
		"nations":
			hud.open_menu("How each nation fights", Nations.present().map(func(n): return "%s. %s" % n) + Campaign.NATIONS.map(func(n): return "%s. %s" % [n.name, n.text]),
				[["campaign:reforms", "Back"]])
			hud.back_choice = "campaign:reforms"
		"history":
			# The campaign itself, a town, or the place of the battle that waits.
			var t := part[2] if part.size() > 2 else ""
			var back := ["campaign:fight_menu", "Back"] if not campaign.pending.is_empty() else ["campaign:map", "To the map" if t == "" else "Back to the map"]
			var page: Dictionary = {"": History.war(), "hk": History1747.KASSEL, "ff": History1747.FRANKFURT}[campaign.lead] if t == "" else History.place(t)
			hud.open_history(page.title if t == "" else Campaign.TOWNS[t].name.trim_prefix("To "), page, back, [], t)
		"siege":
			_siege_choice(part[2], part[3])
		"fight_menu":
			_battle_menu()
		"rules":
			if campaign.lead == "ff":
				_banker_rules()
				return
			if campaign.lead != "":
				_hessian_rules()
				return
			if Wars.id == "1757":
				_prussian_rules()
				return
			if Wars.id == "1747":
				_dutch_rules()
				return
			var french: bool = campaign.player == 0
			hud.open_menu("How the map works", [
				"Each week an army can march one road. It can force a second march, but 4 men in 100 fall out and the rest are tired.",
				"There is no attack button. To attack, march into an enemy army. To hold a town, leave an army there. Taking a hostile town uses up the week.",
				"Ground matters. Signs on the map show heights, mountain valleys and river crossings. The army that holds the town gets that ground in the battle. Before you march, compare: is it better to attack, or to stay and let them come?",
				"Wagons use only your own towns, up to four roads from a depot. Without wagons an army gets no recruits, loses men each week and fights with low morale.",
				"An army that stays put can build a depot, if wagons already reach the town. This takes the week.",
				FORTRESS,
				"A beaten army falls back along an open road. If every road is closed, it loses half its men.",
				"Reforms change how your regiments fight. A decree costs will and takes weeks. Then each army must stay a week in a town with supplies to drill it.",
				"The Emperor %s sends orders. Each one earns a lasting reward and opens the next. Promise a date if you dare, or refuse and pay." % ["Napoleon", "Francis"][campaign.player],
				"Bavaria, Württemberg and Saxony lend you a division each. Open Courts to see what each king thinks and wants. A king who loses trust holds his men back, and may sign with Austria." if french else "Bavaria, Württemberg and Saxony each lend Napoleon a division. Open Courts to see what each king thinks. A king who loses trust holds his men back. In time he may sign with you.",
				"Win by breaking Austria's will to fight. Hold Vienna, and it falls every week." if french else "Win by breaking France's will to fight, or by holding Vienna until the truce. If the French hold Vienna, your will falls every week."],
				[["campaign:map", "Back to the map"]])
			hud.back_choice = "campaign:map"
		"story":
			hud.open_menu("Battles so far", campaign.story.slice(-10) if not campaign.story.is_empty() else ["No battle has been fought yet."], [["campaign:map", "Back to the map"]])
			hud.back_choice = "campaign:map"
		"end":
			hud.open_menu(Wars.now.title, campaign.story.slice(-12), [["title", "Title"]])
		"fight":
			var b := campaign.open_battle()
			_show_map(false)
			_load_battle(b)
			_begin()
			_autosave()
		"leave_it":
			_report(campaign.leave_it())
		"call_off":
			campaign.call_off()
			hud.close_menu()
			map._walk.clear()
			_save_campaign()
		"fall_back":
			var a := campaign.defender()
			var silver := Banker.raided(campaign)
			var to := campaign.fall_back()
			hud.close_menu()
			map.tell("The raiders have the silver. Nobody was hurt." if silver else "%s fell back to %s without a battle." % [a.who(), Campaign.TOWNS[to].name], to)
			_save_campaign()
			if campaign.result() >= 0:
				_map_wants("over")
		"answer":
			var a: CampaignArmy = campaign.armies[campaign.event.army]
			var title: String = CampaignEvents.book()[campaign.event.id].title
			var said := CampaignEvents.answer(campaign, int(part[2]))
			hud.close_menu()
			map.tell(said, a.at)
			_save_campaign()
			if campaign.result() >= 0:
				_map_wants("over")
			elif said != "":
				hud.open_menu(title, [said], [["campaign:map", "To the map"]])
				hud.back_choice = "campaign:map"


func _new_hessian_war() -> void:
	campaign = Campaign.begin_kassel(int(Time.get_unix_time_from_system()))
	_save_campaign()
	map.chosen = campaign.armies.find(Landgrave.corps(campaign))
	_to_map()
	var lines := ["It is 17 April 1747. William of Hesse rules Kassel for his brother, who is king of Sweden and prefers it there. You are William. You have hills, rye and ten of the best regiments in Germany. You have almost no money.",
		"Europe is at war and short of men. Rent your regiments out. London pays on the day. The Hague pays more. Vienna writes notes. Versailles pays best, and nobody may know.",
		"You lead what stays at home as one corps, beside the allies. They march by themselves. You are judged in September: %d,000 thalers in the chest, and %d men in 100 still under arms." % [Landgrave.GOAL, roundi(Landgrave.WHOLE * 100.0)],
		"Every dead man costs patience at home. If the patience runs out, so do you."]
	hud.open_menu("Hesse-Kassel, 1747", lines, [["campaign:map", "To the map"], ["campaign:purse", "Open the contracts"], ["campaign:history", "What led to this"]])


func _hessian_rules() -> void:
	hud.open_menu("How the map works", [
		"You lead one corps. It can march one road a week, and force a second march. The allied armies march by themselves.",
		"To attack, march into a French army. To hold a town, stay in it. A victory brings %d,000 thalers from London, and a captured town pays you to be left in peace." % Landgrave.PRIZE,
		"Open Contracts to rent a regiment out. It leaves your corps for %d weeks. The buyer pays at once, then each week, and %d thalers for each dead man." % [Landgrave.TERM, roundi(Landgrave.BLOOD * 1000)],
		"Prices rise when a buyer's army is weak or losing. You can ask a third more. Then the envoy may leave the room for two weeks.",
		"London pays you %d,000 thalers a week while your own corps has %d regiments or more." % [Landgrave.SUBSIDY, Landgrave.FULL_CORPS],
		"Vienna's notes are worth their sum if France does not win. Otherwise they are paper.",
		"Regiments in French pay never fight your own. Each week the secret may come out.",
		"You may take the field with any allied army that has a rented regiment.",
		"Patience at home falls with every dead man and every extra levy. It comes back slowly. At 0 you have lost."],
		[["campaign:map", "Back to the map"]])
	hud.back_choice = "campaign:map"


func _contract_choice(part: PackedStringArray) -> void:
	var c := campaign
	var id := part[2] if part.size() > 2 else ""
	match part[1]:
		"rent":
			_rent_sheet(id)
			return
		"deal":
			_deal_sheet(id, part[3])
			return
		"ledger":
			var table := [["This week", "Thousands of thalers"]]
			for b in Landgrave.bills(c):
				table.append(b)
			table.append(["Together", Landgrave.weekly(c)])
			hud.open_menu("The ledger", ["The dead are paid for one by one, %d thalers each. Notes from Vienna: %s." % [roundi(Landgrave.BLOOD * 1000), "%d,000 so far" % c.kassel.notes if c.kassel.notes > 0 else "none yet"]], [["campaign:purse", "Back"]], table)
			hud.back_choice = "campaign:purse"
			return
		"buyers":
			var lines := []
			for b in Landgrave.BUYERS:
				lines.append("%s. %s It trusts you: %d of 100." % [Landgrave.BUYERS[b].name, Landgrave.BUYERS[b].text, roundi(c.kassel.trust[b])])
			hud.open_menu("The four buyers", lines, [["campaign:purse", "Back"]])
			hud.back_choice = "campaign:purse"
			return
		"sign":
			var buyer := part[3]
			var name: String = Landgrave.CORPS[id].name
			var chest: int = c.kassel.gold
			var how := Landgrave.rent(c, id, buyer, part[4] == "more")
			sound.play("order" if how == "signed" else "drop")
			_save_campaign()
			if how == "refused":
				hud.open_menu("The envoy has left the room", ["He took his hat and his pen. %s talks to you again in two weeks." % Landgrave.BUYERS[buyer].name], [["campaign:rent:" + id, "Ask another buyer"], ["campaign:purse:" + id, "Back"]])
				hud.back_choice = "campaign:purse:" + id
			elif how == "signed":
				var h := Landgrave.deal(c, id)
				hud.open_menu("Signed", ["The drums of %s are on the road. %s" % [name, "%d,000 thalers are in the chest, and %d,000 follow each week." % [c.kassel.gold - chest, h.pay] if h.note == 0 else "Vienna's note says %d,000 thalers. It is beautifully written." % h.note]], [["campaign:purse:" + id, "To the contracts"], ["campaign:map", "To the map"]])
				hud.back_choice = "campaign:purse:" + id
			else:
				_rent_sheet(id)
			return
		"recall":
			sound.play("order" if Landgrave.recall(c, id) else "drop")
		"kassel_levy":
			sound.play("order" if Landgrave.levy(c) else "drop")
			id = "kassel_levy"
		"kassel_relief":
			sound.play("order" if Landgrave.relieve(c) else "drop")
			id = "kassel_relief"
	_save_campaign()
	hud.open_contracts(c, id)


## One regiment, and what each buyer would pay for it today.
func _rent_sheet(id: String) -> void:
	var c := campaign
	var k: Dictionary = Landgrave.CORPS[id]
	var h := Landgrave.deal(c, id)
	var lines := [k.text]
	var list := []
	if not h.is_empty():
		var b: Dictionary = Landgrave.BUYERS[h.buyer]
		lines.append("It serves %s for %d more week%s, %s." % [b.name, h.left, "" if h.left == 1 else "s", "with %s" % c.armies[h.army].named() if h.here else "and is still on the road"])
		if h.late > 0:
			lines.append("%s owes you %d,000 thalers." % [b.name, h.owed])
		var price := Landgrave.recall_price(c, id)
		if c.kassel.gold >= price and Landgrave.corps(c).at != "":
			list.append(["campaign:recall:" + id, "Call it home now", "It costs nothing, because the pay is late." if price == 0 else "It costs %d,000 thalers, and %s trusts you much less." % [price, b.name]])
		else:
			lines.append("To call it home you need %d,000 thalers." % price)
	else:
		var why := Landgrave.block(c, id)
		if why != "":
			lines.append(why + ".")
		else:
			lines.append("A contract runs for %d weeks. The buyer also pays for the dead." % Landgrave.TERM)
			for b in Landgrave.BUYERS:
				var no := Landgrave.buyer_block(c, b)
				if no != "":
					lines.append("%s: %s." % [Landgrave.BUYERS[b].name, no.left(1).to_lower() + no.substr(1)])
					continue
				var o := Landgrave.offer(c, id, b)
				list.append(["campaign:deal:%s:%s" % [id, b], "%s: %s" % [Landgrave.BUYERS[b].name, "%d,000 now and %d,000 a week" % [o.levy, o.pay] if o.note == 0 else "a note for %d,000" % o.note], Landgrave.BUYERS[b].text])
	list.append(["campaign:purse:" + id, "Back", ""])
	hud.open_menu(k.name, lines, list, [], 0.0, true)
	hud.back_choice = "campaign:purse:" + id


func _deal_sheet(id: String, buyer: String) -> void:
	var c := campaign
	if Landgrave.block(c, id) != "" or Landgrave.buyer_block(c, buyer) != "":
		_rent_sheet(id)
		return
	var b: Dictionary = Landgrave.BUYERS[buyer]
	var o := Landgrave.offer(c, id, buyer)
	var host := Landgrave.host(c, buyer)
	var says := func(m: float) -> String: return "%d,000 thalers now and %d,000 a week" % [roundi(o.levy * m), roundi(o.pay * m)] if o.note == 0 else "A note for %d,000 thalers" % roundi(o.note * m)
	var lines := [b.text, "%s would join %s at %s, with %d men." % [Landgrave.CORPS[id].name, host.named(), Campaign.TOWNS[host.at].name, host.men()]]
	if Landgrave.corps(c).regiments.size() == Landgrave.FULL_CORPS:
		lines.append("Your corps falls under %d regiments, so London stops its subsidy of %d,000 a week." % [Landgrave.FULL_CORPS, Landgrave.SUBSIDY])
	hud.open_menu("%s for %s" % [Landgrave.CORPS[id].name, b.name], lines, [
		["campaign:sign:%s:%s:plain" % [id, buyer], "Sign", says.call(1.0) + "."],
		["campaign:sign:%s:%s:more" % [id, buyer], "Ask a third more", "%s. He agrees %d times in 100. If not, he leaves the room for two weeks." % [says.call(Landgrave.MORE), roundi(Landgrave.nerve(c, id, buyer) * 100.0)]],
		["campaign:rent:" + id, "Back", ""]], [], 0.0, true)
	hud.back_choice = "campaign:rent:" + id


func _new_banker_war() -> void:
	campaign = Campaign.begin_frankfurt(int(Time.get_unix_time_from_system()))
	_save_campaign()
	map.chosen = campaign.armies.find(Banker.corps(campaign))
	_to_map()
	hud.open_menu("Frankfurt, 1747", [
		"It is 17 April 1747. You keep the chest of a free city. France and the allies fight for the Low Countries, and all of them are short of money. You are not.",
		"Lend to London, The Hague, Vienna and Versailles. Your silver fills their ranks. So you decide, a little, who wins.",
		"Do not let anyone win. A side that is far ahead does not need to respect a small city. A side that is beaten does not pay its debts.",
		"The silver travels by wagon, and raiders want it. You lead the city's corps. Ride with the wagons and fight for them.",
		"In September you are judged: %d,000 gulden in silver and good debts, and at least %d liberty." % [Banker.GOAL, Banker.FREE]],
		[["campaign:map", "To the map"], ["campaign:purse", "Open the bank"], ["campaign:history", "Frankfurt in 1747"]])


func _banker_rules() -> void:
	hud.open_menu("How the map works", [
		"You lead the city's corps. It can march one road a week, and force a second march. Both sides let it pass. It never attacks.",
		"Open the Bank to lend. The silver leaves Frankfurt by wagon and moves one road a week. The loan starts when it arrives, and comes back in %d weekly parts." % Banker.TERM,
		"Silver that arrives gives the borrower recruits and will to fight. The war follows your money.",
		"Raiders hunt the wagons. A train without your corps is lost if they find it. An escort is easier to see, so raiders find it more often. But then there is a battle, and you can win it.",
		"A corps that has not marched rides along with the biggest train in its town.",
		"Silver in herring barrels costs %d,000 more. Raiders find it much less often." % Banker.BARRELS,
		"You can call a loan in. You get %d parts in 100 back at once, and the borrower loses will. Use it to stop a side that is winning." % roundi(Banker.CALLED * 100.0),
		"Liberty falls when one side is far ahead, and when you lend to one side only. At 0 an army marches in.",
		"A side that has lost the war pays back almost nothing."],
		[["campaign:map", "Back to the map"]])
	hud.back_choice = "campaign:map"


func _bank_choice(part: PackedStringArray) -> void:
	var c := campaign
	var id := part[2] if part.size() > 2 else ""
	match part[1]:
		"court_desk":
			_lend_sheet(id)
			return
		"sum":
			_sum_sheet(id, int(part[3]))
			return
		"debt":
			_debt_sheet(int(id))
			return
		"balance":
			var table := [["This week", "Thousands of gulden"]]
			for b in Banker.bills(c):
				table.append(b)
			table.append(["Together", Banker.weekly(c)])
			var lines := ["Liberty stands at %d. This is what moves it each week:" % ceili(c.will[2])]
			for w in Banker.winds(c):
				lines.append("%s: %s%s." % [w[0], "+" if w[1] > 0.0 else "", str(snappedf(w[1], 0.1))])
			hud.open_menu("The books", lines, [["campaign:purse:balance", "Back"]], table)
			hud.back_choice = "campaign:purse:balance"
			return
		"lend":
			var sum := int(part[3])
			var how := Banker.lend(c, id, sum, part[4])
			sound.play("order" if how == "signed" else "drop")
			_save_campaign()
			var name: String = Banker.COURTS[id].name
			if how == "refused":
				hud.open_menu("The envoy has left the room", ["He says that %s has never been so insulted this week. He comes back in two weeks." % name], [["campaign:purse:" + id, "Back to the bank"]])
			elif how == "signed":
				var t: Dictionary = c.bank.trains[-1]
				var a := Banker.corps(c)
				hud.open_menu("Signed", ["%d,000 gulden are on the wagons for %s. %s owes you %d,000 for them." % [sum, Campaign.TOWNS[t.to].name, name, t.owed],
					"Your corps stands beside them. If it stays, it rides with the biggest train." if a.at == "frankfurt" else "Your corps is at %s, so nobody guards them." % Campaign.TOWNS[a.at].name], [["campaign:purse:" + id, "Back to the bank"], ["campaign:map", "To the map"]])
			else:
				_lend_sheet(id)
				return
			hud.back_choice = "campaign:purse:" + id
			return
		"call_in":
			sound.play("order" if Banker.call_in(c, int(id)) else "drop")
			id = ""
			if c.result() >= 0:
				_save_campaign()
				_map_wants("over")
				return
		"bank_gift":
			sound.play("order" if Banker.give(c) else "drop")
			id = "bank_gift"
		"bank_hire":
			sound.play("order" if Banker.hire(c) else "drop")
			id = "bank_hire"
	_save_campaign()
	map._color()
	hud.open_bank(c, id)


## One court: how it pays, and how much it may have.
func _lend_sheet(id: String) -> void:
	var c := campaign
	var b: Dictionary = Banker.COURTS[id]
	var lines := [b.text, "Its will to fight stands at %d. %s It trusts you: %d of 100." % [ceili(c.will[b.side]), _payer(id), roundi(c.bank.trust[id])]]
	var list := []
	var why := Banker.block(c, id)
	if why != "":
		lines.append(why + ".")
	else:
		var r := Banker.rate(c, id)
		lines.append("The interest is %d in 100. The wagons go to %s, %d roads away." % [r, Campaign.TOWNS[Banker.target(c, id)].name, Campaign.distance("frankfurt", Banker.target(c, id))])
		for sum in Banker.SUMS:
			var no := Banker.block(c, id, sum)
			if no == "":
				list.append(["campaign:sum:%s:%d" % [id, sum], "Lend %d,000" % sum, "You get %d,000 back. %s gains about %s will and %d recruits." % [roundi(sum * (1.0 + r / 100.0)), "France" if b.side == 0 else "The alliance", str(snappedf(sum * Banker.WILL, 0.1)).trim_suffix(".0"), int(sum * Banker.MEN)]])
	list.append(["campaign:purse:" + id, "Back", ""])
	hud.open_menu(b.name, lines, list, [], 0.0, true)
	hud.back_choice = "campaign:purse:" + id


## How well a court pays today, in words.
func _payer(id: String) -> String:
	var x := Banker.late(campaign, id)
	return "It pays on the day." if x < 0.03 else ("It is sometimes late." if x < 0.18 else ("It is often late." if x < 0.45 else ("It hardly pays." if x < 1.0 else "It pays nothing now.")))


func _sum_sheet(id: String, sum: int) -> void:
	var c := campaign
	if Banker.block(c, id, sum) != "":
		_lend_sheet(id)
		return
	var b: Dictionary = Banker.COURTS[id]
	var r := Banker.rate(c, id)
	var owed := func(m: float) -> int: return roundi(sum * (1.0 + r * m / 100.0))
	var list := [["campaign:lend:%s:%d:plain" % [id, sum], "Send it by wagon", "%s will owe you %d,000." % [b.name, owed.call(1.0)]]]
	if c.bank.gold >= sum + Banker.BARRELS:
		list.append(["campaign:lend:%s:%d:barrels" % [id, sum], "Hide it in herring barrels", "It costs %d,000 more. Raiders find it much less often." % Banker.BARRELS])
	list.append(["campaign:lend:%s:%d:more" % [id, sum], "Ask for higher interest", "%s would owe you %d,000. The envoy agrees %d times in 100. If not, he leaves for two weeks." % [b.name, owed.call(Banker.MORE), roundi(Banker.nerve(c, id) * 100.0)]])
	list.append(["campaign:court_desk:" + id, "Back", ""])
	hud.open_menu("%d,000 gulden for %s" % [sum, b.name], ["An unguarded train is lost if raiders find it. Your corps can ride with one train at a time."], list, [], 0.0, true)
	hud.back_choice = "campaign:court_desk:" + id


func _debt_sheet(i: int) -> void:
	var c := campaign
	if i >= c.bank.loans.size():
		hud.open_bank(c)
		return
	var l: Dictionary = c.bank.loans[i]
	var b: Dictionary = Banker.COURTS[l.court]
	var lines := ["%s owes you %d,000 gulden for a loan of %d,000. It pays %d,000 a week for %d more week%s. %s" % [b.name, l.owed, l.sum, Banker.part(l), l.left, "" if l.left == 1 else "s", _payer(l.court)]]
	if l.late > 0:
		lines.append("It has been late %d time%s." % [l.late, "" if l.late == 1 else "s"])
	var list := []
	if Banker.can_call(c, l):
		list.append(["campaign:call_in:%d" % i, "Call the loan in", "You get %d,000 now. %s loses %s will and some of its recruits, and %s trusts you much less." % [Banker.called(l), "France" if b.side == 0 else "The alliance", str(Banker.shock(l)).trim_suffix(".0"), b.name]])
	else:
		lines.append("It has no money to call in.")
	list.append(["campaign:purse:loan%d" % i, "Back", ""])
	hud.open_menu("The loan to %s" % b.name, lines, list, [], 0.0, true)
	hud.back_choice = "campaign:purse:loan%d" % i


func _dutch_rules() -> void:
	hud.open_menu("How the map works", [
		"Each week an army can march one road. It can force a second march, but %d men in 100 fall out and the rest are tired." % roundi(campaign.stragglers(1) * 100.0),
		"There is no attack button. To attack, march into an enemy army. To hold a town, leave an army there.",
		"Signs on the map show heights and river crossings. The army that holds the town gets that ground in the battle.",
		"Wagons use only your own towns, up to four roads from a depot. Without wagons an army gets no recruits, loses men each week and fights with low morale.",
		FORTRESS,
		"The Purse buys men and time. Hired regiments join an army for %d weeks. Pay them, or they go home. Loans come back in parts, week by week." % Purse.TERM,
		"Every town you lose sends its taxes to the French. Rotterdam and Middelburg pay most.",
		"Reforms change how your regiments fight. A decree costs will and takes weeks. Then each army must stay a week in a town with supplies to drill it.",
		"You win if Maastricht is yours when the armies go into winter quarters, and your will is %d or more. If the French hold Maastricht, your will falls every week." % Campaign.TRUCE],
		[["campaign:map", "Back to the map"]])
	hud.back_choice = "campaign:map"


## The report of a battle on the map, fought or left to a general.
func _report(r: Dictionary) -> void:
	_show_map(true)
	map.open(campaign)
	_save_campaign()
	var table := [["Regiment", "Men", "Lost", "Came back", "Casualties caused", "News"]]
	for x in r.rows:
		if not x.is_empty():
			table.append([x.name, x.men, x.lost, x.back, x.kills, x.news])
	var after: String = "%s fell back to %s." % [r.loser, Campaign.TOWNS[r.retreat].name] if r.retreat != "" else "%s has broken up." % r.loser
	if r.has("after"):
		after = r.after
	hud.open_menu("Victory" if r.winner == campaign.player else "Defeat", ["%s. %s losses: %d. %s losses: %d. %s" % [Campaign.TOWNS[r.at].name, "Raider" if r.has("after") else Campaign.OF[0], r.lost[0], "City" if r.has("after") else Campaign.OF[1], r.lost[1], after]],
		[["campaign:over" if campaign.result() >= 0 else "campaign:map", "To the map"]], table, 1.2)


func _why() -> String:
	if battle.hold_left() == 0.0:
		return "The " + side_name(battle.winner, "men") + " held all the key ground for five minutes."
	if battle.winner != battle.player and battle.strength(battle.player) >= battle.break_point(battle.player):
		return "You left the field in good order."
	return "The %s army has broken." % side_name(1 - battle.winner, "of")


func _finish() -> void:
	if campaign:
		_report(campaign.resolve(battle))
		return
	if war:
		_started = false
		paused = true
		_finish_war_battle()
		return
	SaveGame.clear()
	_started = false
	paused = true
	var table := [["Regiment", "Men left", "Lost", "Casualties caused", "Condition"]]
	for r in battle.units:
		if r.side == battle.player:
			table.append([r.name, r.men, r.max_men - r.men, r.kills, Palette.morale_word(r)])
	hud.open_menu("Victory" if battle.winner == battle.player else "Defeat", [
		_why(),
		"%s losses: %d. %s losses: %d. Time: %d minutes." % [side_name(0, "of"), battle.losses(0), side_name(1, "of"), battle.losses(1), ceili(battle.time / 60.0)]],
		[["field:%s:%d" % [battle.scenario, battle.player], "Fight again"], ["new", "Other battlefields"]] + ([] if OS.has_feature("web") else [["quit", "Quit"]]), table, 1.2)


func _autosave() -> void:
	_save_in = AUTOSAVE_EVERY
	if tutor:
		return
	if campaign:
		if _started and battle.winner < 0:
			_save_campaign(battle)
		return
	if _started and battle.winner < 0 and not SaveGame.write(battle, SaveGame.WAR_PATH if war else SaveGame.PATH, war):
		hud.say("The battle could not be saved.", Palette.BAD)


func _notification(what: int) -> void:
	if battle == null:
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_autosave()
		get_tree().quit()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_autosave()
		if _started:
			paused = true


# --- Frame ------------------------------------------------------------------

func speed_now() -> int:
	return 4 if fast_lock or Input.is_action_pressed("fast") else 1


func _process(dt: float) -> void:
	if not map.visible:
		pace.watch(dt)
	dt = minf(dt, 0.1)
	music.play("field" if _started and not map.visible and battle.winner < 0 else Music.of(campaign))
	if tutor and not hud.menu_open() and map.visible == (tutor.part == "map"):
		tutor.update(dt)
	if map.visible:
		map.update(dt)
		hud.refresh()
		return
	if not hud.menu_open():
		_steer(dt)
		_hold_keys(dt)
	var ran := 0.0
	if not paused and battle.winner < 0:
		ran = dt * speed_now()
		_debt += ran
		while _debt >= Battle.TICK:
			_debt -= Battle.TICK
			troops.remember()
			battle.step()
			_hear()
			if battle.winner >= 0:
				break
		_save_in -= dt
		if _save_in <= 0.0:
			_autosave()
	_glance = minf(1.0, _glance + dt / 4.2)
	_place_camera()
	troops.update(ran, clampf(_debt / Battle.TICK, 0.0, 1.0))
	_look()
	_listen(dt)
	_draw_marks()
	hud.refresh()
	if battle.winner >= 0 and _started:
		_finish()


func _steer(dt: float) -> void:
	var stick := Input.get_vector("left", "right", "up", "down")
	if _placing and input_kind == Controls.Kind.PAD:
		# The left stick turns the line. The right stick makes it wider or narrower.
		if stick.length() > 0.4:
			_place_face = stick.angle() + yaw
		var wider := Input.get_axis("turn_left", "turn_right")
		if absf(wider) > 0.2 and selection().size() > 1:
			if is_nan(_place_face):
				_place_face = _way_to(_place_at)
			if _place_wide <= 0.0:
				_place_wide = _natural_width()
			_place_wide = clampf(_place_wide * exp(wider * 1.3 * dt), 60.0, 900.0)
		return
	_settle = 0.35 if stick.length() > 0.05 else _settle - dt
	if input_kind == Controls.Kind.PAD and hovered and hovered.fighting():
		# The aim slows over a regiment, and settles on it when the stick is let go.
		stick *= 0.55
		if stick == Vector2.ZERO and _settle > 0.0:
			focus = focus.lerp(hovered.nearest_point(focus), minf(1.0, 7.0 * dt))
	focus = battle.terrain.clamp_inside(focus + stick.rotated(yaw) * zoom * 1.15 * dt, 0.0)
	yaw = wrapf(yaw + Input.get_axis("turn_left", "turn_right") * 1.7 * dt, -PI, PI)
	zoom = clampf(zoom * exp(Input.get_axis("zoom_in", "zoom_out") * 1.6 * dt), 45.0, 700.0)


func _place_camera() -> void:
	var pitch := lerpf(0.52, 0.82, clampf((zoom - 45.0) / 560.0, 0.0, 1.0))
	var at := field.at(focus)
	var back := Vector3(sin(-yaw), 0, cos(-yaw)) * cos(pitch) + Vector3.UP * sin(pitch)
	var eye := at + back * zoom
	var facing := yaw
	if _glance < 1.0:
		# A battle opens with a look at the town. Then the view moves back to the player's line.
		var g := smoothstep(0.42, 1.0, _glance)
		var town := Ground.town_at(battle.scenario, battle.terrain.size)
		var out := (battle.terrain.size * 0.5 - town).normalized().rotated(0.12 + 0.10 * _glance)
		var mark := Vector3(town.x, battle.terrain._raw_height(town) + 34.0, town.y)
		var from := mark + Vector3(out.x, 0.46, out.y) * 330.0
		eye = from.lerp(eye, g)
		at = mark.lerp(at, g)
		var way := at - eye
		facing = atan2(way.x, -way.z)
	camera.position = eye
	camera.look_at(at)
	Sprites.face_camera(facing)


func reticle_point() -> Vector2:
	return camera.unproject_position(field.at(focus))


func aim_point() -> Vector2:
	return focus if input_kind == Controls.Kind.PAD else ground_at(_pointer)


## Where a screen point meets the ground.
func ground_at(screen: Vector2) -> Vector2:
	var o := camera.project_ray_origin(screen)
	var d := camera.project_ray_normal(screen)
	if d.y > -0.01:
		return focus
	var t := (o.y - 30.0) / -d.y
	for i in 80:
		var p := o + d * t
		var h := p.y - battle.terrain.height(Vector2(p.x, p.z))
		if h < 0.4:
			break
		t += maxf(0.4, h * 0.7)
	var hit := o + d * t
	return battle.terrain.clamp_inside(Vector2(hit.x, hit.z), 0.0)


func _look() -> void:
	hovered = null
	if hud.menu_open():
		return
	if input_kind == Controls.Kind.TOUCH:
		# The regiment under a finger lights up before the finger lifts.
		if _touches.size() == 1 and _drag < SLOP and not _placing:
			var p: Vector2 = _touches.values()[0]
			hovered = _unit_near(ground_at(p), p)
		return
	hovered = _unit_near(aim_point(), reticle_point() if input_kind == Controls.Kind.PAD else _pointer)


func _unit_near(p: Vector2, screen: Vector2) -> Regiment:
	var best: Regiment = null
	var d := 14.0 + zoom * 0.05
	# A finger is wider than a pointer, so the plates above the regiments reach farther for it.
	var reach := 24.0 if input_kind == Controls.Kind.TOUCH else 4.0
	for r in battle.units:
		if not troops.seen(r):
			continue
		var gap := r.nearest_point(p).distance_to(p) - minf(r.footprint().x, r.footprint().y) * 0.5
		var w := field.at(r.pos, 15.0)
		if not camera.is_position_behind(w):
			var plate := Rect2(camera.unproject_position(w) - Vector2(26, 40), Vector2(52, 34))
			if plate.grow(reach).has_point(screen):
				# Among plates that overlap, the closest one wins.
				gap = -1000.0 + plate.get_center().distance_to(screen)
		if gap < d:
			d = gap
			best = r
	return best


func hovered_enemy() -> Regiment:
	return hovered if hovered and hovered.side != battle.player else null


func selection() -> Array:
	return selected.map(func(id): return battle.unit(id)).filter(func(r): return r.fighting())


func form_choices() -> Array:
	var sel := selection()
	if sel.is_empty():
		return []
	var out: Array = sel[0].forms().duplicate()
	for r in sel:
		out = out.filter(func(f): return f in r.forms())
	return out


func act_hint() -> String:
	if _placing:
		return "Release to march.  L stick turns" + (",  R stick widens" if selection().size() > 1 else "")
	if hovered and hovered.side == battle.player:
		return "Add " + hovered.name if adding() else "Pick " + hovered.name
	if selection().is_empty():
		return ""
	if hovered:
		return "Attack " + hovered.name
	return "Then march here" if adding() else "Move here.  Hold to draw the line"


# --- Orders -----------------------------------------------------------------

## True while LT or Shift is held. On a touch screen, the Group button turns it on and off.
func adding() -> bool:
	return Input.is_action_pressed("add") or (add_lock and input_kind == Controls.Kind.TOUCH)


func _pick(id: int, add: bool) -> void:
	var now := Time.get_ticks_msec()
	if _last_pick[0] == id and now - _last_pick[1] < double_time:
		# Twice in a row picks every regiment of that kind.
		_last_pick = [-1, 0]
		var kind := battle.unit(id)
		for r in battle.units:
			if r.side == battle.player and r.fighting() and r.arm == kind.arm and not r.id in selected:
				selected.append(r.id)
		if not id in selected:
			selected.append(id)
		_picked()
		return
	_last_pick = [id, now]
	if not add and selected == [id] and input_kind == Controls.Kind.TOUCH:
		_drop()           # a later tap on the same regiment lets it go
		return
	if add:
		if id in selected:
			selected.erase(id)
		else:
			selected.append(id)
	else:
		selected = [id]
	charge_armed = false
	_picked()


## Shows that a pick registered: the regiments flash, their cards jump, and it clicks.
func _picked() -> void:
	for r in selection():
		_flash(r.pos, r.facing, r.footprint(), Color.WHITE)
	hud.jump(selected)
	sound.play("pick")
	if input_kind == Controls.Kind.PAD:
		Input.start_joy_vibration(_pad, 0.25, 0.0, 0.05)
	elif input_kind == Controls.Kind.TOUCH:
		Input.vibrate_handheld(12)


func _drop() -> void:
	if not selected.is_empty():
		sound.play("drop")
	selected.clear()
	charge_armed = false


## A press that needs a picked regiment, when none is picked.
func _need_pick(at: Vector2) -> void:
	hud.stamp("Pick a regiment first", at, Palette.INK_SOFT, false)
	sound.play("drop")


func _attack(t: Regiment, charge: bool) -> void:
	var refused := ""
	var who := []
	for r: Regiment in selection():
		battle.release(r)
		var ok := battle.order_charge(r, t) if charge else battle.order_attack(r, t)
		if ok:
			who.append(r)
		else:
			refused = r.name
	charge_armed = false
	if charge and not who.is_empty():
		saw("charge")
	_flash(t.pos, t.facing, t.footprint(), Color("ff5a45") if charge else Color("ffb13d"))
	_answer(who, "%s %s" % ["charge" if charge else "attack", t.name], t.pos, Palette.BAD if charge else Palette.WARN)
	if refused != "" and not who.is_empty():
		hud.say(refused + " cannot carry out that order now.", Palette.WARN)


## Shows that an order registered: a flash on the ground, a note at the spot, a knock in the hand and a sound.
## Every order goes through here, whichever device gave it.
func _answer(who: Array, text: String, at: Vector2, col := Palette.FRANCE) -> void:
	if who.is_empty():
		hud.stamp("No order. These men cannot obey now.", at, Palette.BAD, false)
		sound.play("alarm")
		return
	var name: String = who[0].name if who.size() == 1 else "%d regiments" % who.size()
	hud.stamp("%s: %s" % [name, text], at, col, true)
	sound.play("order")
	if paused:
		for r in who:
			waiting[r.id] = true
	if input_kind == Controls.Kind.PAD:
		Input.start_joy_vibration(_pad, 0.3, 0.5, 0.12)
	elif input_kind == Controls.Kind.TOUCH:
		Input.vibrate_handheld(30)


func _flash(pos: Vector2, face: float, size: Vector2, col: Color) -> void:
	_acks.append({"pos": pos, "face": face, "size": size, "col": col, "at": Time.get_ticks_msec()})


## Each regiment's place and facing for a group move.
func _plan_move(to: Vector2, face: float) -> Array:
	var sel := selection()
	if sel.is_empty():
		return []
	var c := Vector2.ZERO
	for r in sel:
		c += r.pos
	c /= sel.size()
	var out := []
	if is_nan(face):
		for r: Regiment in sel:
			var p: Vector2 = to + (r.pos - c)
			# March forward to face the way you go. Step back and keep facing the enemy.
			var way := (to - c).angle()
			var f := way if to.distance_to(c) > 60.0 and absf(angle_difference(way, r.facing)) < 1.4 else r.facing
			out.append([r, p, f])
		return out
	return line_up(sel, to, face, _place_wide)


## Places for a line of regiments with a chosen facing and width. A width of 0 takes the room it needs.
## Too narrow a line folds into two or three. Then foot and guns stand in front, and horse behind.
static func line_up(sel: Array, to: Vector2, face: float, wide: float) -> Array:
	var side := Vector2.from_angle(face + PI * 0.5)
	var need := 0.0
	for r in sel:
		need += r.footprint().x + 16.0
	var rows := clampi(ceili((need - 16.0) / wide), 1, 3) if wide > 0.0 else 1
	var list := sel.duplicate()
	if rows > 1:
		list.sort_custom(func(a, b): return a.is_cavalry() < b.is_cavalry() if a.is_cavalry() != b.is_cavalry() else a.id < b.id)
	var out := []
	var at := 0
	var back := 0.0
	for k in rows:
		var n := ceili((list.size() - at) / float(rows - k))
		var row := list.slice(at, at + n)
		at += n
		if row.is_empty():
			break
		row.sort_custom(func(a, b): return a.pos.dot(side) < b.pos.dot(side))
		var used := 0.0
		var deep := 0.0
		for r in row:
			used += r.footprint().x
			deep = maxf(deep, r.footprint().y)
		var gap := 16.0
		if wide > 0.0 and row.size() > 1:
			gap = maxf((wide - used) / (row.size() - 1), 16.0)
		var x := -(used + gap * (row.size() - 1)) * 0.5
		if k > 0:
			back += deep * 0.5
		for r in row:
			var w: float = r.footprint().x
			out.append([r, to + side * (x + w * 0.5) - Vector2.from_angle(face) * back, face])
			x += w + gap
		back += deep * 0.5 + 40.0
	return out


func _natural_width() -> float:
	var w := -16.0
	for r in selection():
		w += r.footprint().x + 16.0
	return w


## The direction from the picked regiments to a place.
func _way_to(to: Vector2) -> float:
	var c := Vector2.ZERO
	var sel := selection()
	for r in sel:
		c += r.pos
	c /= maxf(1.0, sel.size())
	return (to - c).angle() if to.distance_to(c) > 20.0 else -PI * 0.5 + yaw


## The mouse or a finger draws the line from one end to the other. Left to right faces away from the viewer.
func _draw_line_to(p: Vector2) -> void:
	if p.distance_to(_line_from) > 22.0:
		_place_at = (p + _line_from) * 0.5
		_place_face = (p - _line_from).angle() - PI * 0.5
		_place_wide = maxf(60.0, p.distance_to(_line_from))
	else:
		_place_at = _line_from
		_place_face = NAN
		_place_wide = 0.0


func _start_placing(at: Vector2) -> void:
	_placing = true
	_place_at = at
	_line_from = at
	_place_face = NAN
	_place_wide = 0.0


func _march(to: Vector2, face: float) -> void:
	var plan := _plan_move(to, face)
	if plan.is_empty():
		return
	for m in plan:
		battle.release(m[0])
	var now := Time.get_ticks_msec()
	var hurry: bool = is_nan(face) and now - _last_march[1] < double_time and to.distance_to(_last_march[0]) < 12.0 + zoom * 0.04
	_last_march = [to, now]
	plan = plan.filter(func(m): return battle.can_order(m[0]))
	var next := adding() and not hurry
	battle.march_group(plan, not hurry, next)
	for m in plan:
		var end: Vector2 = m[0].legs[-1][0] if not m[0].legs.is_empty() else m[0].order_pos
		_flash(end, m[2] if not is_nan(m[2]) else (end - m[0].pos).angle(), m[0].footprint(), Color("dfe9ff"))
	if not is_nan(face):
		saw("line")
	_answer(plan.map(func(m): return m[0]), "hurry here" if hurry else ("then march here" if next else "march here"), to)


# --- Groups -----------------------------------------------------------------

func group_name(i: int) -> String:
	var g := battle.group(i)
	if g.is_empty():
		return "Empty"
	for k in [["Foot", [Formations.Arm.LINE_INFANTRY]], ["Guns", [Formations.Arm.ARTILLERY]], ["Horse", [Formations.Arm.HEAVY_CAVALRY, Formations.Arm.LIGHT_CAVALRY]], ["Light foot", [Formations.Arm.LIGHT_INFANTRY]]]:
		if g.all(func(r): return r.arm in k[1]):
			return k[0]
	return "Group of %d" % g.size()


## A short press picks the group. A long press saves the picked regiments as the group.
func _hold_keys(dt: float) -> void:
	if _group_key >= 0:
		_group_time += dt
		if not Input.is_action_pressed("form_%d" % (_group_key + 1)):
			_group_key = -1
		elif _group_time >= 0.55 and _group_time - dt < 0.55 and not _group_old.is_empty():
			# The press picked the group at once. Holding on means "save", so the old pick returns.
			selected = _group_old.duplicate()
			battle.groups[_group_key] = selected.duplicate()
			_picked()
			hud.say("Group saved: %s." % group_name(_group_key), Palette.GOOD)
			sound.play("order")
	# A finger that rests on the ground starts to draw a line.
	if _touches.size() == 1 and _drag < SLOP and not _placing and hovered == null and not selection().is_empty():
		_press_time += dt
		if _press_time > 0.35:
			_start_placing(ground_at(_touches.values()[0]))
			Input.vibrate_handheld(25)
	elif not _placing:
		_press_time = 0.0


func _recall(i: int) -> void:
	var ids := battle.group(i).map(func(r): return r.id)
	if ids.is_empty():
		hud.say("That group is empty.", Palette.WARN)
		sound.play("drop")
		return
	if selected == ids:
		var c := Vector2.ZERO
		for id in ids:
			c += battle.unit(id).pos
		focus = c / ids.size()          # a second press goes there
	selected = ids
	charge_armed = false
	_picked()


func _command(what: String) -> void:
	match what:
		"pause":
			paused = not paused
			_started = true
		"menu":
			_pause_menu()
		"plays":
			_open_plays()
		"speed":
			fast_lock = not fast_lock
		"add":
			add_lock = not add_lock
			if add_lock:
				hud.say("Tap regiments to add them. Tap Group again to stop.", Palette.FRANCE)
		"clear":
			_drop()
		"halt":
			var who := selection().filter(battle.can_order)
			for r in who:
				battle.release(r)
				battle.order_halt(r)
			if not selection().is_empty():
				_answer(who, "halt", selection()[0].pos)
		"advise":
			_take_tip()
		"cry":
			var who := battle.order_cry(battle.player)
			if who.is_empty():
				sound.play("drop")
				hud.say("They need a moment before the next command." if battle.cries[battle.player] > 0 else "They have given all they have.", Palette.WARN)
			else:
				# It answers at once, also while time is stopped.
				var word: Dictionary = Temper.CRIES[Temper.voice(battle, battle.player)]
				sound.play("order")
				hud.say("%s %d regiments hear it. %s" % [word.name, who.size(), word.text], Palette.FRANCE)
				for r in who:
					_flash(r.pos, r.facing, Vector2(70, 34), Palette.FRANCE)
		"fire":
			var quiet := not all_quiet()
			var who := shooters().filter(func(r): return battle.order_hold_fire(r, quiet))
			for r in who:
				battle.release(r)
			if not selection().is_empty():
				_answer(who, "hold your fire" if quiet else "fire at will", selection()[0].pos, Palette.WARN if quiet else Palette.FRANCE)
		"charge":
			if input_kind == Controls.Kind.TOUCH:
				charge_armed = not charge_armed
				if charge_armed:
					hud.say("Now tap the enemy to charge.", Palette.BAD)
			elif hovered_enemy():
				_attack(hovered, true)
		_:
			var i := int(what.trim_prefix("form_")) - 1
			if adding():
				_recall(i)
				return
			var f := form_choices()
			if i < f.size():
				var who := []
				for r in selection():
					battle.release(r)
					if battle.order_formation(r, f[i]):
						who.append(r)
				if not selection().is_empty():
					_answer(who, Formations.FORM[f[i]].name.to_lower(), selection()[0].pos)


## The picked regiments that carry muskets or guns.
func shooters() -> Array:
	return selection().filter(func(r): return not r.is_cavalry())


func all_quiet() -> bool:
	return not shooters().is_empty() and shooters().all(func(r): return r.hold_fire)


func _card(id: int) -> void:
	var again := selected == [id]
	_pick(id, adding())
	var r := battle.unit(id)
	var w := field.at(r.pos, 5.0)
	var in_view := not camera.is_position_behind(w) and get_viewport().get_visible_rect().grow_individual(-40, -120, -40, -210).has_point(camera.unproject_position(w))
	if (again and not selected.is_empty()) or input_kind == Controls.Kind.PAD or not in_view:
		focus = r.pos         # show the regiment that was picked


func _cycle(step: int) -> void:
	var mine := battle.units.filter(func(r): return r.side == battle.player and r.fighting()).map(func(r): return r.id)
	if mine.is_empty():
		return
	var i: int = mine.find(selected[-1]) if not selected.is_empty() else (-1 if step > 0 else 0)
	var id: int = mine[posmod(i + step, mine.size())]
	if adding():
		if not id in selected:
			selected.append(id)
	else:
		selected = [id]
	focus = battle.unit(id).pos
	_picked()


# --- Input ------------------------------------------------------------------

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4):
		_pad = e.device
		input_kind = Controls.Kind.PAD
	elif e is InputEventScreenTouch or e is InputEventScreenDrag:
		input_kind = Controls.Kind.TOUCH
	elif e.device != InputEvent.DEVICE_ID_EMULATION and (e is InputEventKey or e is InputEventMouseButton or (e is InputEventMouseMotion and e.relative.length() > 3.0)):
		input_kind = Controls.Kind.KEYS


func _unhandled_input(e: InputEvent) -> void:
	if hud.menu_open():
		if (e.is_action_pressed("back") or e.is_action_pressed("menu")) and _started and hud.back_choice == "":
			hud.close_menu()
		elif hud.back_choice != "" and (e.is_action_pressed("back") or e.is_action_pressed("menu")):
			sound.play("drop")
			_menu_choice(hud.back_choice)
		return
	if map.visible:
		map.hear(e)
		return
	if _glance < 1.0 and e.is_pressed():
		# The press skips the look at the town, and then does its own work.
		_glance = 1.0
		_place_camera()
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		_touch(e)
		return
	if e is InputEventMouse and e.device != InputEvent.DEVICE_ID_EMULATION:
		_mouse(e)
		return
	if e.is_echo():
		return
	if e.is_action_pressed("act"):
		if hovered and hovered.side == battle.player:
			_pick(hovered.id, adding())
		elif hovered and not selection().is_empty():
			_attack(hovered, false)
		elif not selection().is_empty():
			_start_placing(aim_point())
		else:
			_need_pick(aim_point())
	elif e.is_action_released("act") and _placing:
		_placing = false
		_march(_place_at, _place_face)
	elif e.is_action_pressed("back"):
		if _placing:
			_placing = false
			sound.play("drop")
		else:
			_drop()
	elif e.is_action_pressed("cry") or (e.is_action_pressed("pause") and e is InputEventJoypadButton and adding()):
		_command("cry")
	elif e.is_action_pressed("hold_fire") or (e.is_action_pressed("charge") and e is InputEventJoypadButton and adding()):
		_command("fire")
	elif e.is_action_pressed("charge"):
		_command("charge" if hovered_enemy() else "halt")
	elif e.is_action_pressed("pause") or e.is_action_pressed("menu"):
		_command("pause" if e.is_action_pressed("pause") else "menu")
	elif e.is_action_pressed("plays"):
		_open_plays()
	elif e.is_action_pressed("prev_unit"):
		_cycle(-1)
	elif e.is_action_pressed("next_unit"):
		_cycle(1)
	elif e.is_action_pressed("select_all"):
		selected = battle.units.filter(func(r): return r.side == battle.player and r.fighting()).map(func(r): return r.id)
		_picked()
	elif e.is_action_pressed("advise") or (e.is_action_pressed("find") and e is InputEventJoypadButton and adding()):
		_command("advise")
	elif e.is_action_pressed("find"):
		# To the picked regiment, or to the last piece of news.
		if not selection().is_empty():
			focus = selection()[0].pos
		elif _news_at != Vector2.INF:
			focus = _news_at
	else:
		for i in 4:
			if e.is_action_pressed("form_%d" % (i + 1)):
				if adding():
					_group_key = i
					_group_time = 0.0
					_group_old = selected.duplicate()
					_recall(i)
					return
				_command("form_%d" % (i + 1))


func _mouse(e: InputEventMouse) -> void:
	_pointer = e.position
	if e is InputEventMouseMotion:
		if e.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			_pan(e.position, e.relative)
		elif _placing:
			_draw_line_to(ground_at(e.position))
		return
	if not e is InputEventMouseButton:
		return
	_look()
	match e.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			zoom = maxf(45.0, zoom * 0.9)
		MOUSE_BUTTON_WHEEL_DOWN:
			zoom = minf(700.0, zoom * 1.1)
		MOUSE_BUTTON_LEFT:
			if e.pressed:
				if hovered and hovered.side == battle.player:
					_pick(hovered.id, e.shift_pressed)
				elif not e.shift_pressed:
					_drop()
		MOUSE_BUTTON_RIGHT:
			if e.pressed and not selection().is_empty():
				if hovered_enemy():
					_attack(hovered, false)
				else:
					_start_placing(ground_at(e.position))
			elif not e.pressed and _placing:
				_placing = false
				_march(_place_at, _place_face)


## The ground follows the finger: the place under it stays under it.
func _pan(at: Vector2, by: Vector2) -> void:
	var step := ground_at(at - by) - ground_at(at)
	focus = battle.terrain.clamp_inside(focus + step.limit_length(zoom * 0.6), 0.0)


func _touch(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			if hud.covers(e.position):
				return
			if _touches.is_empty():
				_drag = 0.0
				_press_time = 0.0
				_finger_from = e.position
				press_at = e.position
				press_time = Time.get_ticks_msec()
			else:
				_drag = 9999.0       # two fingers never make a tap
			_touches[e.index] = e.position
		else:
			if not _touches.erase(e.index):
				return              # it came down on a button or a menu
			if _placing:
				_placing = false
				# A long press that never moved is still an order to march there.
				if _drag < SLOP:
					_place_face = NAN
				_march(_place_at, _place_face)
				return
			if _drag < SLOP and _touches.is_empty():
				_tap(e.position)
		return
	if not _touches.has(e.index):
		return
	# A finger always trembles. Only its distance from where it came down makes a drag.
	_drag = maxf(_drag, e.position.distance_to(_finger_from))
	if _placing:
		_touches[e.index] = e.position
		_draw_line_to(ground_at(e.position))
		return
	if _touches.size() >= 2:
		var other := Vector2.ZERO
		for k in _touches:
			if k != e.index:
				other = _touches[k]
		var was: Vector2 = _touches[e.index] - other
		var now: Vector2 = e.position - other
		if was.length() > 20.0 and now.length() > 20.0:
			zoom = clampf(zoom * was.length() / now.length(), 45.0, 700.0)
			yaw = wrapf(yaw - was.angle_to(now), -PI, PI)
	elif _drag >= SLOP:
		_pan(e.position, e.relative)
	_touches[e.index] = e.position


func _tap(p: Vector2) -> void:
	_pointer = p
	var to := ground_at(p)
	var r := _unit_near(to, p)
	if r and r.side == battle.player:
		_pick(r.id, adding())
	elif r and not selection().is_empty():
		_attack(r, charge_armed)
	elif not selection().is_empty():
		_march(to, NAN)
	else:
		_need_pick(to)


# --- Marks and news ---------------------------------------------------------

func _draw_marks() -> void:
	marks.begin()
	var half := 0.5 + zoom * 0.0022
	for i in battle.held.size():
		marks.ring(battle.terrain.keys[i].pos, Battle.KEY_REACH, half * 0.6, Palette.side(battle.held[i]) if battle.held[i] >= 0 else Color("5b4a3a"))
	if not paused:
		waiting.clear()
	# While time stands still, every order given shows on the ground, for picked regiments or not.
	if paused:
		for r: Regiment in battle.units:
			if r.side == battle.player and r.fighting() and not r.id in selected:
				_draw_order(r, half * 0.75, 0.6)
	for r: Regiment in selection():
		marks.box(r.pos, r.facing, r.footprint(), half, Color("ffffff"))
		if r.is_infantry() and r.form != Formations.Form.SQUARE:
			marks.arc(r.pos, r.facing, 1.0 if r.form == Formations.Form.SKIRMISH else 0.6, Formations.ARM[r.arm].range, Color(1, 1, 1, 0.55))
		elif r.is_artillery() and r.form == Formations.Form.DEPLOYED:
			marks.arc(r.pos, r.facing, 0.30, Formations.CANISTER_RANGE, Color(1, 1, 1, 0.55))
		_draw_order(r, half, 1.0)
	# A new order flashes: a wide frame closes on the place, then fades.
	var now := Time.get_ticks_msec()
	_acks = _acks.filter(func(a): return now - a.at < ACK_TIME)
	for a in _acks:
		var t: float = (now - a.at) / float(ACK_TIME)
		var close := maxf(0.0, 1.0 - t * 3.0)
		marks.box(a.pos, a.face, a.size + Vector2(70, 70) * close, half * (2.4 - t), Color(a.col, minf(1.0, 2.5 * (1.0 - t))))
	_draw_help(half)
	if _placing:
		for m in _plan_move(_place_at, _place_face):
			marks.box(m[1], m[2], m[0].footprint(), half, Color("ffe9a8"))
	marks.finish()


const SLOP := 30.0            # how far a finger may stray and still tap, in screen units (about 3 mm on a phone)
const ACK_TIME := 1300        # milliseconds that a new order flashes


## Where a regiment goes or whom it attacks.
func _draw_order(r: Regiment, half: float, strong: float) -> void:
	var blue := Color(Color("bcd2ff"), strong)
	match r.order:
		Regiment.Order.MOVE:
			var from := r.pos
			var legs := [[r.order_pos, r.order_facing]] + r.legs
			for leg in legs:
				marks.arrow(from, leg[0], half, blue)
				if leg == legs[-1]:
					marks.box(leg[0], leg[1] if not is_nan(leg[1]) else (leg[0] - from).angle(), r.footprint(), half * 0.7, blue)
				from = leg[0]
		Regiment.Order.ATTACK, Regiment.Order.CHARGE:
			var t := battle.unit(r.order_target)
			if t and troops.seen(t):
				marks.arrow(r.pos, t.pos, half, Color(Color("ffb13d") if r.order == Regiment.Order.ATTACK else Color("ff5a45"), strong))


func _hear() -> void:
	for e in battle.events:
		var r: Regiment = battle.unit(e.get("id", -1))
		var far := focus.distance_to(r.pos) if r else 0.0
		var ours := r != null and r.side == battle.player
		if ours and e.type in ["waver", "rout", "destroyed", "swim"]:
			_news_at = r.pos
		match e.type:
			"cry":
				if e.side != battle.player:
					hud.say("The %s shout: %s" % [side_name(e.side, "men"), Temper.CRIES[Temper.voice(battle, e.side)].name], Palette.BAD)
					sound.play("alarm")
			"volley":
				troops.volley(e)
				sound.play("cannon" if r.is_artillery() else "volley", far)
			"impact":
				sound.play("clash", far)
			"colonel":
				hud.say("Colonel %s of the %s is %s." % [r.colonel, r.name, "killed" if e.killed else "wounded"], Palette.BAD)
			"key":
				var mine: bool = e.side == battle.player
				_news_at = battle.terrain.keys[e.key].pos
				hud.say("%s %s." % ["We take" if mine else "The %s take" % side_name(1 - battle.player, "men"), battle.terrain.keys[e.key].name], Palette.GOOD if mine else Palette.BAD)
			"swim":
				hud.say("%s tries to swim the river. Men drown." % r.name, Palette.BAD if ours else Palette.GOOD)
			"repulsed":
				hud.say("%s is thrown back by a square." % r.name, Palette.side(r.side))
			"waver":
				if ours:
					hud.say(r.name + " is wavering.", Palette.WARN)
			"rout":
				hud.say(r.name + (" is routing!" if ours else " breaks and runs."), Palette.BAD if ours else Palette.GOOD)
				if ours:
					sound.play("alarm")
			"rally":
				if ours:
					hud.say(r.name + " has rallied.", Palette.GOOD)
			"destroyed":
				hud.say(r.name + " is destroyed.", Palette.BAD if ours else Palette.GOOD)
	battle.events.clear()
	_warn_of_horse()


## Tell the player when enemy cavalry bears down on infantry that is not in square.
func _warn_of_horse() -> void:
	if battle.ticks % 10 != 0:
		return
	for h in battle.units:
		if h.side == battle.player or not h.seen or h.order != Regiment.Order.CHARGE or not h.is_cavalry():
			continue
		var t := battle.unit(h.order_target)
		if t and t.is_infantry() and t.fighting() and not t.shuts_out_horse() and h.gap_to(t) < 330.0 and battle.time - _spoken.get(t.id, -99.0) > 25.0:
			_spoken[t.id] = battle.time
			hud.say("Cavalry is charging %s. Form square!" % t.name, Palette.BAD)
			sound.play("alarm")
