class_name Tutor
extends RefCounted
## The lessons. Each step asks for one thing, and goes on only when the player has really done it in the running game.
## A step is {head, say, why, begin, done, spoiled, mark, button}. All but "say" and "done" may be missing.
##   say      a Callable that gives the words, which may change while the step runs
##   begin    what comes onto the field when the step opens
##   spoiled  true when it went wrong. Then the step starts again from the moment it opened.
##   mark     a place to ring in gold: Vector2, or the id of a regiment
##   button   the button on the screen to light up, for a finger

const PAUSE := 0.9            # seconds between two steps

enum { FIRST, SECOND, HUSSARS, FOE, HORSE, WEAK }

var main: Node3D
var part := ""                # "battle" or "map"
var at := 0
var over := false
var steps: Array = []
var did := {}                 # what the player did in this step. main.gd reports it through saw().
var again := false            # the step was spoiled once
var _snap := {}
var _rest := 0.0
var _week := 0


static func start(m: Node3D, which: String) -> Tutor:
	var t := Tutor.new()
	t.main = m
	t.part = which
	t.steps = t._battle_steps() if which == "battle" else t._map_steps()
	return t


# --- Running ----------------------------------------------------------------

func saw(what: String) -> void:
	did[what] = true


func update(dt: float) -> void:
	if over:
		return
	if _rest > 0.0:
		_rest -= dt
		if _rest <= 0.0:
			_open()
		return
	var s: Dictionary = steps[at]
	if s.has("spoiled") and s.spoiled.call():
		again = true
		did.clear()
		main.swap_battle(Battle.from_dict(_snap))
		main.sound.play("alarm")
		return
	if s.done.call():
		skip()


## On to the next step, whether or not this one was done.
func skip() -> void:
	if at == steps.size() - 1:
		over = true
		main.lesson_over(part)
		return
	at += 1
	did.clear()
	again = false
	main.sound.play("order")
	_rest = PAUSE


func _open() -> void:
	if steps[at].has("begin"):
		steps[at].begin.call()
	if part == "battle":
		_snap = battle().to_dict()


func words() -> Dictionary:
	var s: Dictionary = steps[at]
	if _rest > 0.0 and at > 0:
		return {"head": "Good", "say": s.get("before", "That is right."), "why": ""}
	return {"head": "%d of %d. %s" % [at + 1, steps.size(), s.head], "say": ("That went wrong, so time goes back. " if again else "") + s.say.call(), "why": s.get("why", "")}


func mark() -> Variant:
	if over or _rest > 0.0 or not steps[at].has("mark"):
		return null
	var m: Variant = steps[at].mark
	return m.call() if m is Callable else m


func button() -> String:
	return "" if over or _rest > 0.0 or not steps[at].has("button") else steps[at].button.call()


## The words for the device in hand.
func _by(pad: String, keys: String, touch: String) -> String:
	return [pad, keys, touch][main.input_kind]


func _resume() -> String:
	return _by("Press Y to let time run.", "Press Space to let time run.", "Tap Resume to let time run.")


# --- The battle -------------------------------------------------------------

const RING := Vector2(770, 850)
const RING_2 := Vector2(770, 800)

func battle() -> Battle:
	return main.battle


func unit(id: int) -> Regiment:
	return battle().unit(id)


## A small field with three regiments of yours. The enemies wait outside until their step.
static func field() -> Battle:
	var A := Formations.Arm
	var F := Formations.Form
	var list: Array[Regiment] = [
		Scenarios._make(0, "57e Ligne", A.LINE_INFANTRY, "fr_line", 0.85, Vector2(700, 960), F.LINE),
		Scenarios._make(0, "24e Ligne", A.LINE_INFANTRY, "fr_line", 0.80, Vector2(850, 960), F.LINE),
		Scenarios._make(0, "7e Hussards", A.LIGHT_CAVALRY, "fr_hussar", 0.80, Vector2(1010, 980), F.LINE),
		Scenarios._make(1, "IR 15 Zach", A.LINE_INFANTRY, "au_line", 0.30, Vector2(770, 640), F.LINE),
		Scenarios._make(1, "CR 3 O'Reilly", A.LIGHT_CAVALRY, "au_light_horse", 0.40, Vector2(770, 500), F.LINE),
		Scenarios._make(1, "IR 57 J. Colloredo", A.LINE_INFANTRY, "au_line", 0.20, Vector2(900, 640), F.LINE),
	]
	var b := Battle.new()
	b.scenario = Scenarios.DANUBE
	b.drill = true
	b.setup(plain(), list, 7)
	for id in [FOE, HORSE, WEAK]:
		b.unit(id).state = Regiment.State.GONE
	return b


## The Danube field without its flags. Nobody has to hold anything here.
static func plain() -> BattleTerrain:
	var t := Scenarios.terrain(Scenarios.DANUBE)
	t.keys = []
	return t


## Brings an enemy onto the field.
func _enter(id: int, pos: Vector2, face: float) -> Regiment:
	var r := unit(id)
	r.state = Regiment.State.STEADY
	r.pos = pos
	r.facing = face
	r.seen = true
	main.troops.build(battle(), main.field)
	main.paused = true
	main.focus = (pos + _ours()) * 0.5
	main.zoom = maxf(main.zoom, 230.0)
	main.sound.play("alarm")
	return r


func _ours() -> Vector2:
	return (unit(FIRST).pos + unit(SECOND).pos) * 0.5


func _picked(ids: Array) -> bool:
	return ids.all(func(id): return id in main.selected)


func _both() -> String:
	return _by("Hold LT and press ↑ on the D-pad to pick both.", "Hold Shift and press 1 to pick both.", "Tap Group, then tap both regiments.")


func _time_or(text: String) -> String:
	return _resume() if main.paused else text


func _battle_steps() -> Array:
	return [
		{"head": "Look around", "mark": RING, "why": "These are two battalions of French foot and one regiment of hussars.",
			"say": func(): return _by("Move the left stick until the ring in the middle of the screen lies on the gold ring.", "Press W to move the view forward to the gold ring.", "Drag one finger down the field, to bring the gold ring to the middle."),
			"done": func(): return main.focus.distance_to(RING) < 45.0},
		{"head": "Pick a regiment", "mark": FIRST, "why": "Its card at the bottom shows how many men it has. The bar is its morale.",
			"say": func(): return _by("Move onto the 57e Ligne and press A. LB and RB also pick, one after the other.", "Click the 57e Ligne on the field, or its card.", "Tap the 57e Ligne on the field, or its card."),
			"done": func(): return FIRST in main.selected},
		{"head": "Give an order", "mark": RING, "why": "The arrow on the ground shows where the regiment will go.",
			"say": func(): return ("Pick the 57e Ligne first. " if not _picked([FIRST]) else "") + _by("Move to the gold ring and press A.", "Right-click the gold ring.", "Tap the gold ring."),
			"done": func(): return unit(FIRST).order == Regiment.Order.MOVE and unit(FIRST).order_pos.distance_to(RING) < 60.0},
		{"head": "Let time run", "why": "You can stop time whenever you like, and give orders in peace.",
			"begin": func(): did["from"] = unit(FIRST).pos, "button": func(): return "pause" if main.paused else "speed",
			"say": func(): return "Time stands still, so nobody marches yet. " + _resume() if main.paused else "There they go. " + _by("Hold RT to make time run faster.", "Hold G to make time run faster.", "Tap Speed to make time run faster."),
			"done": func(): return unit(FIRST).pos.distance_to(did.get("from", unit(FIRST).pos)) > 25.0 and (unit(FIRST).order != Regiment.Order.MOVE or unit(FIRST).pos.distance_to(RING) < 60.0)},
		{"head": "Pick two at once", "why": "In a big battle, groups save you a lot of work.",
			"button": func(): return "add" if not main.add_lock else "",
			"say": _both,
			"done": func(): return _picked([FIRST, SECOND])},
		{"head": "Draw a line", "mark": RING_2, "why": "A straight line facing the enemy brings the most muskets to bear.",
			"begin": func(): main.add_lock = false,
			"say": func(): return _both() if not _picked([FIRST, SECOND]) else _by("On the gold ring, hold A. Push the left stick up to face the enemy. The right stick widens the line. Let go of A.", "On the left of the gold ring, hold the right button. Drag to the right, then let go.", "Hold a finger on the ground left of the gold ring. When the line shows, drag to the right and let go."),
			"done": func(): return did.has("line") and unit(FIRST).order == Regiment.Order.MOVE and unit(SECOND).order == Regiment.Order.MOVE},
		{"head": "Attack", "mark": FOE, "before": "Look out. An Austrian battalion comes up.", "why": "Your men march into range and fire by themselves. They load and fire again until you say stop.",
			"begin": func():
				_enter(FOE, _ours() + Vector2(20, -230), PI * 0.5),
			"say": func():
				if not (unit(FIRST).order == Regiment.Order.ATTACK or unit(SECOND).order == Regiment.Order.ATTACK):
					return ("First pick your battalions. " if main.selection().is_empty() else "") + _by("Point at the Austrians and press A.", "Right-click the Austrians.", "Tap the Austrians.")
				return _time_or("Good. Watch them fire."),
			"done": func(): return unit(FOE).men < unit(FOE).max_men - 15 or not unit(FOE).fighting()},
		{"head": "Hold your fire", "before": "Now they come at you.", "button": func(): return "fire",
			"why": "A volley that waits hits harder. It counts most when the enemy is close.",
			"begin": func():
				var r := unit(FOE)
				r.state = Regiment.State.STEADY
				r.men = maxi(r.men, 480)
				r.morale = maxf(r.morale, 85.0)
				for id in [FIRST, SECOND]:
					battle().order_halt(unit(id))
				if r.pos.distance_to(_ours()) < 170.0 or r.pos.distance_to(_ours()) > 320.0:
					r.pos = _ours() + Vector2(0, -210)
				_enter(FOE, r.pos, (_ours() - r.pos).angle())
				battle().order_attack(r, unit(FIRST), 42.0),
			"say": _hold_words,
			"spoiled": func(): return not unit(FIRST).fighting() or not unit(SECOND).fighting(),
			"done": func(): return did.has("quiet") and did.has("free") and unit(FOE).men < 470},
		{"head": "Form square", "before": "They have had enough. But what is that dust?", "mark": HORSE, "button": _square_button,
			"why": "Horse rides down a line. It cannot break a steady square. The square needs a moment to form.",
			"begin": func():
				if unit(FOE).fighting():
					unit(FOE).state = Regiment.State.GONE
				for id in [FIRST, SECOND]:
					var r := unit(id)
					r.morale = maxf(r.morale, 85.0)
					r.hold_fire = false
					battle().order_halt(r)
					battle().order_formation(r, Formations.Form.LINE)
				var o := _enter(HORSE, battle().terrain.dry(_ours() + Vector2(-30, -330)), PI * 0.5)
				o.morale = 95.0
				battle().order_charge(o, unit(FIRST)),
			"say": _square_words,
			"spoiled": func(): return unit(HORSE).recoil <= 0.0 and unit(HORSE).fighting() and (not unit(HORSE).melee_with.is_empty() or not unit(FIRST).fighting() or not unit(SECOND).fighting()),
			"done": func(): return unit(HORSE).recoil > 0.0 or not unit(HORSE).fighting()},
		{"head": "Charge", "before": "The square held.", "mark": WEAK, "button": func(): return "charge" if HUSSARS in main.selected else "",
			"why": "Horse wins when the enemy is shaken, in disorder, or shows you its side.",
			"begin": func():
				for id in [HORSE, FOE]:
					unit(id).state = Regiment.State.GONE
				var h := unit(HUSSARS)
				battle().order_halt(h)
				h.morale = 95.0
				h.fatigue = 0.0
				var r := _enter(WEAK, h.pos + Vector2(0, -200), PI)
				r.morale = 40.0
				r.men = 330
				r.cohesion = 0.6,
			"say": func():
				if unit(HUSSARS).order == Regiment.Order.CHARGE:
					return _time_or("There they go.")
				if not _picked([HUSSARS]):
					return "A shaken battalion shows its side. " + _by("Pick the 7e Hussards.", "Pick the 7e Hussards.", "Tap the 7e Hussards, or their card.")
				return _by("Point at the Austrians and press X.", "Point at the Austrians and press C.", "Tap Charge. Then tap the Austrians."),
			"spoiled": func(): return not unit(HUSSARS).fighting(),
			"done": func(): return not unit(WEAK).fighting() or (did.has("charge") and unit(WEAK).men < 290)},
	]


func _square_button() -> String:
	var i: int = main.form_choices().find(Formations.Form.SQUARE)
	return "form_%d" % (i + 1) if i >= 0 else ""


func _hold_words() -> String:
	var ids := [FIRST, SECOND]
	if ids.any(func(id): return unit(id).hold_fire):
		saw("quiet")
	elif did.has("quiet"):
		saw("free")
	if did.has("free"):
		return _time_or("There goes the volley.")
	var near := unit(FIRST).gap_to(unit(FOE))
	if did.has("quiet"):
		return "Now! " + _by("Hold LT and press X again to fire.", "Press H again to fire.", "Tap Fire at will.") if near < 75.0 else _time_or("Wait for it. Let them come close.")
	return ("Pick both battalions. " if main.selection().is_empty() else "") + _by("Hold LT and press X.", "Press H.", "Tap Hold fire.") + " Your men load, and wait for your word."


func _square_words() -> String:
	var ready := func(id): return unit(id).form == Formations.Form.SQUARE or unit(id).next_form == Formations.Form.SQUARE
	if ready.call(FIRST) and ready.call(SECOND):
		return _time_or("Stand fast. The horse cannot break you.")
	var i := _square_button()
	return ("Pick both battalions. " if not _picked([FIRST]) or not _picked([SECOND]) else "") + "Enemy horse! " + _by("Press %s on the D-pad" % Controls.PROMPT.get(i, ["↓", "3"])[0], "Press %s" % Controls.PROMPT.get(i, ["↓", "3"])[1], "Tap Square") + " for a square."


# --- The map ----------------------------------------------------------------

func c() -> Campaign:
	return main.campaign


func _map_steps() -> Array:
	return [
		{"head": "Your armies", "why": "The blue lands are French. The yellow lands are Austrian. A turn is one week.",
			"begin": func(): pass,
			"say": func(): return "You lead two armies. " + _by("Press RB to go from one to the other.", "Click your other army, near Verona.", "Tap your other army, near Verona."),
			"done": func(): return did.has("army")},
		{"head": "Look before you march", "why": "The panel on the left says what a march there would mean: the odds, the ground and the supplies.",
			"say": func(): return _by("Move the left stick to a town with an arrow.", "Point at a town with an arrow.", "Tap a town with an arrow."),
			"done": func(): return main.map.army() != null and main.map.spot != main.map.army().at and c().can_march(main.map.army(), main.map.spot) > 0 or did.has("march")},
		{"head": "March", "why": "To attack, march into an enemy army. An army that stays holds its town.",
			"say": func(): return _by("Press A to march there.", "Click the town to march there.", "Tap the town again to march there."),
			"done": func(): return did.has("march") and c().pending.is_empty()},
		{"head": "Supplies", "button": func(): return "", "why": "An army without wagons gets no recruits, and loses men every week.",
			"say": func(): return "Blue roads are the roads of your wagons. They reach four roads from a depot. " + _by("Press X to open the camp of this army.", "Press C, or click Camp.", "Tap Camp."),
			"done": func(): return did.has("camp") and not main.hud.menu_open()},
		{"head": "End the week", "begin": func(): _week = c().week, "why": "Then the enemy moves. After that, the wagons bring food and recruits.",
			"say": func():
				if c().foes_move:
					return "The Austrians are moving. Watch where they go."
				return "March your other army too, or let it rest. Then " + _by("press Y to end the week.", "press Space to end the week.", "tap End week."),
			"done": func(): return c().week > _week and not c().foes_move and c().pending.is_empty() and c().event.is_empty() and not main.hud.menu_open()},
		{"head": "Win the war", "why": "The bars at the top show the will to fight. Battles won and towns taken wear it down. At 0 a country gives up.",
			"begin": func(): _week = c().week,
			"say": func(): return "Lead one more week by yourself. The card on the right gives advice. " + _by("Push the right stick down to follow it.", "Press J to follow it.", "Tap it to follow it."),
			"done": func(): return c().week > _week and not c().foes_move and c().pending.is_empty() and c().event.is_empty() and not main.hud.menu_open()},
	]
