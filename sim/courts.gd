class_name Courts
extends RefCounted
## The Confederation of the Rhine: three German courts that march with France as long as it pays them to.
##
## Trust runs from 0 to 100. reasons() adds up what a court has cause to think, and each week trust moves part of the way
## there. So nothing is a fixed bonus: a lost battle, a kept promise or a heavy levy shows in the sum at once.
## stance() says what the court's division will do. A court that stays below LEAVE for two weeks signs with Vienna.
##
## If the player leads Austria, the aim turns round: make a court doubt Napoleon until it signs with Vienna. OFFERS says
## what Austria can offer, and paris() lets the computer care for the courts on the French side.
##
## Campaign holds the state in "courts": court -> {trust, levy, promise, memory, fear, wrote, talks, left}. See begin().
## docs/confederation.md says what is on record and what is our guess.

const LIST := {
	"bavaria": {"name": "Bavaria", "king": "King Maximilian Joseph", "base": 62, "trust": 70, "owed": 30000, "levy": 130,
		"title": "Bavarian division", "general": "wrede", "at": "munich", "seat": "munich",
		"towns": ["munich", "augsburg", "ingolstadt", "regensburg", "landshut", "passau", "innsbruck"],
		"prize": "salzburg", "weeks": 7, "ask": "Salzburg", "wants": "Bavaria wants Salzburg from Austria. Its own land is the battlefield.",
		"text": "Napoleon made Bavaria a kingdom in 1806. Austria has marched into it twice in four years."},
	"wurttemberg": {"name": "Württemberg", "king": "King Frederick", "base": 56, "trust": 62, "owed": 12000, "levy": 90,
		"title": "Württemberg division", "general": "neubronn", "at": "ulm", "seat": "", "towns": ["ulm"],
		"prize": "ulm", "weeks": 0, "ask": "Ulm", "wants": "Württemberg wants Ulm. Ulm belongs to Bavaria.",
		"text": "King Frederick rules without a parliament and wants land. He counts what each war brings him."},
	"saxony": {"name": "Saxony", "king": "King Frederick Augustus", "base": 66, "trust": 72, "owed": 20000, "levy": 100,
		"title": "Saxon division", "general": "zezschwitz", "at": "regensburg", "seat": "", "towns": [], "late": 3,
		"prize": "budweis", "weeks": 8, "ask": "Budweis", "wants": "Saxony wants Budweis taken. Austrians in Bohemia threaten Dresden.",
		"text": "Saxony fought beside Prussia in 1806 and lost. It changed sides, and its elector became a king."},
}
## What Austria can offer: [button, what it does, what the court thinks of it, points, town, the thought if Austria holds
## that town, points then]. The last three let a promise turn into a deed, or into a broken word.
const OFFERS := {
	"bavaria": ["Promise it the Tyrol", "Trust in France falls. Austria loses 3 will. If you hold Innsbruck, the promise is worth nothing.",
		"Austria promises it the Tyrol", -16, "innsbruck", "Austria promised the Tyrol and took it", 10],
	"wurttemberg": ["Offer it Ulm", "Trust in France falls. It falls much more once you hold Ulm. Austria loses 3 will.",
		"Austria offers it Ulm", -8, "ulm", "Austria holds Ulm for it", -26],
	"saxony": ["Promise to spare Dresden", "Trust in France falls. Austria loses 3 will.",
		"Austria spares Dresden", -14, "", "", 0],
}
const WANTS := {
	"bavaria": "Bavaria fears for its crown and the Tyrol. Austrian armies on its soil make it doubt France.",
	"wurttemberg": "Württemberg wants land, and above all Ulm. It does not much care who gives it.",
	"saxony": "Saxony owes its crown to Napoleon. It fears for Dresden, which lies open to Bohemia.",
}
const OFFER_WILL := 3
const SILVER := -14           # British silver on the right table
const SILVER_WILL := 4
const APPEAL := -20           # an appeal to the people, over the head of the king
const APPEAL_GRUDGE := 10     # and what the king thinks of that afterwards, for good

## The levy: [name, share of the recruits, trust, text]
const LEVY := [
	["Light", 0.5, 8, "Half the recruits. Trust rises by 8."],
	["By treaty", 1.0, 0, "The recruits the treaty asks for."],
	["Heavy", 1.6, -14, "Six recruits for every four. Trust falls by 14."],
]
## From the best to the worst: [least trust, name, what the division does]
const STANCE := [
	[45, "Loyal", "Its division marches where you send it."],
	[28, "Uneasy", "Its division will not leave friendly ground, and half its recruits stay home."],
	[0, "Holding back", "Its division stays where it stands. No recruits come."],
]
const LEAVE := 15.0           # below this the court talks to Vienna
const TALKS := 2              # weeks of talks before it signs
const DRIFT := 0.22           # share of the way that trust moves each week
const FADE := 0.75            # what is left of a memory after a week
const PROMISED := 10          # hope
const KEPT := 18
const BROKEN := -26
const RIVAL := -14            # Bavaria, once its own Ulm has been promised away
const LETTER := 14            # a letter from the Emperor
const LETTER_WILL := 4
const LETTER_REST := 3        # weeks until the next letter means anything
const THREAT := 20
const THREAT_WEEKS := 3
const GRUDGE := -12           # for good
const RETURN_WILL := 6        # what it costs to take a court back
const RETURN_LEAD := 15       # how far France must be ahead before a court comes back


static func begin(c: Campaign) -> void:
	for id in LIST:
		var l: Dictionary = LIST[id]
		c.courts[id] = {"trust": float(l.trust), "levy": 1, "promise": "", "due": 0, "memory": 0.0, "fear": 0, "grudge": false, "wrote": -9, "offer": false, "paid": -9, "stir": 0, "stirred": false, "talks": 0, "left": false}
		var a := CampaignArmy.new()
		a.rng.seed = c.rng.randi()
		a.raise_ally(id)
		c._place(a, 0, l.title, l.at)
		a.nation = {}
		if l.has("late"):
			a.at = ""
			a.away = l.late
			a.arrives = true


## Fields that a save from before the Austrian campaign does not have.
static func _of(s: Dictionary, key: String, other: Variant) -> Variant:
	return s.get(key, other)


static func division(c: Campaign, id: String) -> CampaignArmy:
	for a in c.armies:
		if a.court == id:
			return a
	return null


## Why trust is moving: [[text, points], ...]. The sum is where trust is heading.
static func reasons(c: Campaign, id: String) -> Array:
	var s: Dictionary = c.courts[id]
	var l: Dictionary = LIST[id]
	var who: String = ["You", "Napoleon"][c.player]
	var his: String = ["your", "his"][c.player]
	var out := [["The treaty of 1806" if id != "saxony" else "The crown it owes to France", l.base]]
	var war := roundi(clampf((c.will[0] - c.will[1]) * 0.45, -42.0, 24.0))
	if war != 0:
		out.append(["France is winning" if war > 0 else "France is losing", war])
	if LEVY[s.levy][2] != 0:
		out.append(["%s levy" % LEVY[s.levy][0], LEVY[s.levy][2]])
	match s.promise:
		"given":
			out.append(["%s is promised" % l.ask, PROMISED])
		"kept":
			out.append(["%s gave it %s" % [who, l.ask], KEPT])
		"broken":
			out.append(["%s broke %s word on %s" % [who, his, l.ask], BROKEN])
	if id == "bavaria" and c.courts.wurttemberg.promise == "kept":
		out.append(["%s gave Ulm to Württemberg" % who, RIVAL])
	var lost: int = l.towns.filter(func(t): return c.owner[t] == 1).size()
	if lost > 0:
		out.append(["Austrians hold %d of its towns" % lost if lost > 1 else "Austrians hold one of its towns", maxi(-36, -8 * lost)])
	if roundi(s.memory) != 0:
		out.append(["Recent weeks went well" if s.memory > 0 else "Recent weeks went badly", roundi(s.memory)])
	if _of(s, "offer", false):
		var o: Array = OFFERS[id]
		var held: bool = o[4] != "" and c.owner[o[4]] == 1
		out.append([o[5] if held else o[2], o[6] if held else o[3]])
	if _of(s, "stir", 0) > 0:
		out.append(["Its people listen to Austria", APPEAL])
	elif _of(s, "stirred", false):
		out.append(["Austria stirred up its people", APPEAL_GRUDGE])
	if s.fear > 0:
		out.append(["It fears the Emperor", THREAT])
	if s.grudge:
		out.append(["It was threatened", GRUDGE])
	return out


static func heading(c: Campaign, id: String) -> float:
	return clampf(float(reasons(c, id).reduce(func(n, r): return n + r[1], 0)), 0.0, 100.0)


## 0 loyal, 1 uneasy, 2 holding back, 3 gone over to Austria.
static func stance(c: Campaign, id: String) -> int:
	if c.courts[id].left:
		return 3
	for i in STANCE.size():
		if c.courts[id].trust >= STANCE[i][0]:
			return i
	return 2


## Why this division will not march there, or "" if it will.
static func refuses(c: Campaign, a: CampaignArmy, to: String) -> String:
	if a.court == "" or a.side == 1:
		return ""
	var name: String = LIST[a.court].name
	match stance(c, a.court):
		1:
			var foe := c.army_at(to)
			if c.owner[to] != 0 or (foe and foe.side == 1):
				return "%s is uneasy. Its men stay on friendly ground" % name
		2:
			return "%s holds its men back" % name
	return ""


## Recruits for the division this week.
static func recruits(c: Campaign, id: String) -> int:
	var s: Dictionary = c.courts[id]
	return roundi(LIST[id].levy * (1.0 if s.left else LEVY[s.levy][1] * [1.0, 0.5, 0.0][stance(c, id)]))


static func remember(c: Campaign, id: String, points: float) -> void:
	if c.courts.has(id) and not c.courts[id].left:
		c.courts[id].memory = clampf(c.courts[id].memory + points, -40.0, 30.0)
		c.courts[id].trust = clampf(c.courts[id].trust + points * 0.5, 0.0, 100.0)


static func thousands(n: int) -> String:
	return "%d,%03d" % [n / 1000, n % 1000]


# --- What the player can do -------------------------------------------------

static func set_levy(c: Campaign, id: String, level: int) -> bool:
	if c.courts[id].left or c.result() >= 0:
		return false
	c.courts[id].levy = level
	return true


## What each side can say to a court. France: promise, letter, threat, back. Austria: offer, silver, appeal.
static func words(c: Campaign, id: String) -> Array:
	if c.player == 1:
		return [] if c.courts[id].left else ["offer", "silver", "appeal"]
	return ["back"] if c.courts[id].left else ["promise", "letter", "threat"]


## Why this cannot be done now, or "" if it can.
static func block(c: Campaign, id: String, what: String) -> String:
	var s: Dictionary = c.courts[id]
	if c.result() >= 0:
		return "The war is over"
	if what in ["offer", "silver", "appeal"]:
		if s.left:
			return "It fights for Austria"
		match what:
			"offer":
				if _of(s, "offer", false):
					return "Done"
				if OFFERS[id][6] > 0 and c.owner[OFFERS[id][4]] == 1:
					return "You hold %s yourself" % Campaign.TOWNS[OFFERS[id][4]].name
			"silver":
				if c.week - _of(s, "paid", -9) < LETTER_REST:
					return "It is still counting the last chest"
			"appeal":
				if _of(s, "stirred", false):
					return "It works only once"
		return "" if c.will[1] > {"offer": OFFER_WILL, "silver": SILVER_WILL, "appeal": 0}[what] + 5 else "Too little will"
	if what == "back":
		if not s.left:
			return "It has not left"
		if c.will[0] < c.will[1] + RETURN_LEAD and not (LIST[id].seat != "" and c.owner[LIST[id].seat] == 0 and c.army_at(LIST[id].seat) != null and c.army_at(LIST[id].seat).side == 0):
			return "France must first be well ahead" + (", or hold %s with an army" % Campaign.TOWNS[LIST[id].seat].name if LIST[id].seat != "" else "")
		return "" if c.will[0] > RETURN_WILL + 5 else "Too little will"
	if s.left:
		return "It has signed with Austria"
	match what:
		"promise":
			if s.promise != "":
				return {"given": "Promised by %s" % c.date(s.due), "kept": "Done", "broken": "It no longer believes you"}[s.promise]
			if id == "wurttemberg" and c.owner.ulm != 0:
				return "Ulm is not yours to give"
		"letter":
			if c.week - s.wrote < LETTER_REST:
				return "He wrote not long ago"
			if c.will[0] <= LETTER_WILL + 5:
				return "Too little will"
		"threat":
			if s.grudge:
				return "It works only once"
	return ""


static func act(c: Campaign, id: String, what: String) -> bool:
	if block(c, id, what) != "":
		return false
	var s: Dictionary = c.courts[id]
	match what:
		"offer":
			c.shift_will(1, -OFFER_WILL)
			s.offer = true
			s.trust = maxf(0.0, s.trust - 5.0)
		"silver":
			c.shift_will(1, -SILVER_WILL)
			s.paid = c.week
			remember(c, id, SILVER)
		"appeal":
			s.stir = THREAT_WEEKS
			s.stirred = true
			s.trust = maxf(0.0, s.trust - 8.0)
		"promise":
			if LIST[id].weeks == 0:
				s.promise = "kept"         # Ulm is in French hands and can change masters today
				remember(c, "bavaria", -10.0)
			else:
				s.promise = "given"
				s.due = c.week + LIST[id].weeks
				_check(c, id)
			s.trust = minf(100.0, s.trust + 8.0)
		"letter":
			c.shift_will(0, -LETTER_WILL)
			s.wrote = c.week
			remember(c, id, LETTER)
		"threat":
			s.fear = THREAT_WEEKS
			s.grudge = true
			s.trust = minf(100.0, s.trust + 12.0)
		"back":
			c.shift_will(0, -RETURN_WILL)
			s.merge({"left": false, "trust": 42.0, "talks": 0, "memory": 12.0, "fear": 0, "levy": 1}, true)
			_turn(c, id, 0)
			c._tell("%s comes back to the Confederation." % LIST[id].name, division(c, id).at)
	return true


## The computer cares for the courts when nobody leads France. It acts when a court's trust is heading down.
static func paris(c: Campaign) -> void:
	for id in c.courts:
		if c.courts[id].left:
			act(c, id, "back")
			continue
		if heading(c, id) >= 45.0:
			continue
		if id != "wurttemberg" and c.courts[id].promise == "" and c.owner[LIST[id].prize] == 0:
			act(c, id, "promise")
		set_levy(c, id, 0)
		if c.courts[id].trust < 32.0 and not act(c, id, "letter"):
			act(c, id, "threat")


# --- The week ---------------------------------------------------------------

static func week(c: Campaign) -> void:
	for id in c.courts:
		var s: Dictionary = c.courts[id]
		if s.left:
			continue
		_check(c, id)
		var was := stance(c, id)
		s.trust = clampf(s.trust + (heading(c, id) - s.trust) * DRIFT, 0.0, 100.0)
		s.memory *= FADE
		s.fear = maxi(0, s.fear - 1)
		s.stir = maxi(0, _of(s, "stir", 0) - 1)
		var now := stance(c, id)
		if now != was:
			c._tell("%s is now %s." % [LIST[id].name, STANCE[now][1].to_lower() + ("" if c.player == 0 else ["", " with Napoleon", " its men from Napoleon"][now])], "")
		if s.trust < LEAVE:
			s.talks += 1
			if s.talks > TALKS and _may_turn(c, id):
				_leave(c, id)
			elif s.talks == 1:
				c._tell(("%s is talking to Vienna. Win it back within two weeks." if c.player == 0 else "%s is talking to Vienna. It may sign in two weeks.") % LIST[id].name, "")
		else:
			s.talks = 0


## A promise is kept when the prize is in French hands, and broken when its day has passed.
static func _check(c: Campaign, id: String) -> void:
	var s: Dictionary = c.courts[id]
	if s.promise != "given":
		return
	if c.owner[LIST[id].prize] == 0:
		s.promise = "kept"
		s.trust = minf(100.0, s.trust + 8.0)
		c._tell(("You kept your word." if c.player == 0 else "Napoleon kept his word.") + (" %s gets %s." % [LIST[id].name, LIST[id].ask] if id != "saxony" else " Dresden is safe."), LIST[id].prize)
	elif c.week >= s.due:
		s.promise = "broken"
		s.trust = maxf(0.0, s.trust - 12.0)
		c._tell("%s promised %s %s. The day has passed." % [["You", "Napoleon"][c.player], LIST[id].name, LIST[id].ask], "")


static func _may_turn(c: Campaign, id: String) -> bool:
	return c.pending.is_empty() and division(c, id) != null


## The court signs with Vienna, as Bavaria did in October 1813. Its division changes sides where it stands.
static func _leave(c: Campaign, id: String) -> void:
	var s: Dictionary = c.courts[id]
	s.left = true
	s.fear = 0
	_turn(c, id, 1)
	c.shift_will(0, -8.0)
	c.shift_will(1, 6.0)
	for other in c.courts:
		remember(c, other, -8.0)
	c._tell("%s has signed with Austria." % LIST[id].name, division(c, id).at)
	c.coming.push_front([c.week, ["signed", "au_signed"][c.player], c.armies.find(division(c, id))])


## The division and its town change sides. So does the capital, if no enemy army stands in it.
static func _turn(c: Campaign, id: String, side: int) -> void:
	var a := division(c, id)
	a.side = side
	a.hungry = 0
	a.steps = 2
	if a.at != "":
		c.take(a.at, side)
	var seat: String = LIST[id].seat
	if seat != "" and (c.army_at(seat) == null or c.army_at(seat).side == side):
		c.take(seat, side)


## The last word on the three courts, for the end of the campaign.
static func fate(c: Campaign) -> String:
	if c.courts.is_empty():
		return ""
	var gone: Array = c.courts.keys().filter(func(id): return c.courts[id].left).map(func(id): return LIST[id].name)
	if not gone.is_empty():
		return " %s left the Confederation and fought for Austria." % " and ".join(gone)
	var paid: Array = c.courts.keys().filter(func(id): return c.courts[id].promise == "kept").map(func(id): return LIST[id].name)
	if c.player == 1:
		return " The German kings stayed with Napoleon."
	if not paid.is_empty():
		return " The Confederation held, and you kept your word to %s." % " and ".join(paid)
	return " The Confederation held to the end."


## A battle in which the court's own division fought.
static func after_battle(c: Campaign, a: CampaignArmy, won: bool) -> void:
	if a.court != "" and a.side == 0:
		remember(c, a.court, 8.0 if won else -12.0)
