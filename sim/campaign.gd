class_name Campaign
extends RefCounted
## The campaign map of 1809. It holds towns, roads, armies, supply, will to fight, and the weeks.
##
## "player" is the side a person leads: 0 France, 1 Austria. The player moves first, and each march happens at once.
## end_week() then starts the turn of the other side, the foe. next_step() moves one of its armies at a time, so the view can show each march. When all have moved, the week closes.
## A march into an enemy army stops everything. "pending" holds that battle until resolve() or fall_back() settles it.
## Campaign reads battles. Battle does not know about the campaign.

## at: longitude and latitude. side: owner in April 1809. worth: how much the town matters to its owner's will to fight.
## depot: supply starts here. region: the look of a battlefield here. Its ground is in ground.gd.
const TOWNS := {
	"ulm": {"name": "Ulm", "at": Vector2(9.99, 48.40), "side": 0, "worth": 10, "depot": true, "region": "bavaria"},
	"augsburg": {"name": "Augsburg", "at": Vector2(10.90, 48.37), "side": 0, "worth": 8, "region": "bavaria"},
	"ingolstadt": {"name": "Ingolstadt", "at": Vector2(11.43, 48.77), "side": 0, "worth": 3, "region": "bavaria"},
	"regensburg": {"name": "Regensburg", "at": Vector2(12.10, 49.02), "side": 0, "worth": 4, "region": "bavaria"},
	"landshut": {"name": "Landshut", "at": Vector2(12.15, 48.54), "side": 0, "worth": 3, "region": "bavaria"},
	"munich": {"name": "Munich", "at": Vector2(11.58, 48.14), "side": 0, "worth": 10, "region": "bavaria"},
	"passau": {"name": "Passau", "at": Vector2(13.46, 48.57), "side": 0, "worth": 4, "region": "bavaria"},
	"innsbruck": {"name": "Innsbruck", "at": Vector2(11.40, 47.27), "side": 0, "worth": 6, "region": "bavaria"},
	"trent": {"name": "Trent", "at": Vector2(11.12, 46.07), "side": 0, "worth": 3, "region": "veneto"},
	"milan": {"name": "Milan", "at": Vector2(9.19, 45.46), "side": 0, "worth": 14, "depot": true, "region": "veneto"},
	"verona": {"name": "Verona", "at": Vector2(10.99, 45.44), "side": 0, "worth": 6, "region": "veneto"},
	"treviso": {"name": "Treviso", "at": Vector2(12.24, 45.67), "side": 0, "worth": 4, "region": "veneto"},
	"udine": {"name": "Udine", "at": Vector2(13.23, 46.06), "side": 0, "worth": 3, "region": "veneto"},
	"trieste": {"name": "Trieste", "at": Vector2(13.77, 45.65), "side": 1, "worth": 6, "region": "veneto"},
	"laibach": {"name": "Laibach", "at": Vector2(14.51, 46.05), "side": 1, "worth": 4, "region": "veneto"},
	"villach": {"name": "Villach", "at": Vector2(13.85, 46.61), "side": 1, "worth": 3, "region": "bavaria"},
	"graz": {"name": "Graz", "at": Vector2(15.44, 47.07), "side": 1, "worth": 6, "depot": true, "region": "danube"},
	"salzburg": {"name": "Salzburg", "at": Vector2(13.05, 47.80), "side": 1, "worth": 5, "region": "bavaria"},
	"linz": {"name": "Linz", "at": Vector2(14.29, 48.30), "side": 1, "worth": 6, "region": "danube"},
	"budweis": {"name": "Budweis", "at": Vector2(14.47, 48.97), "side": 1, "worth": 3, "region": "danube"},
	"krems": {"name": "Krems", "at": Vector2(15.60, 48.41), "side": 1, "worth": 3, "region": "danube"},
	"vienna": {"name": "Vienna", "at": Vector2(16.37, 48.21), "side": 1, "worth": 26, "depot": true, "region": "danube"},
	"brunn": {"name": "Brünn", "at": Vector2(16.61, 49.20), "side": 1, "worth": 5, "depot": true, "region": "danube"},
	"pressburg": {"name": "Pressburg", "at": Vector2(17.11, 48.15), "side": 1, "worth": 7, "region": "danube"},
	"raab": {"name": "Raab", "at": Vector2(17.64, 47.68), "side": 1, "worth": 4, "region": "danube"},
}
const ROADS := [
	["ulm", "augsburg"], ["ulm", "ingolstadt"], ["augsburg", "ingolstadt"], ["augsburg", "munich"], ["augsburg", "innsbruck"],
	["ingolstadt", "regensburg"], ["ingolstadt", "landshut"], ["munich", "landshut"], ["landshut", "regensburg"], ["landshut", "passau"],
	["regensburg", "passau"], ["regensburg", "budweis"], ["munich", "salzburg"], ["munich", "innsbruck"], ["innsbruck", "salzburg"],
	["innsbruck", "trent"], ["innsbruck", "villach"], ["passau", "linz"], ["salzburg", "linz"], ["salzburg", "villach"],
	["linz", "krems"], ["linz", "budweis"], ["budweis", "brunn"], ["budweis", "krems"], ["krems", "vienna"], ["krems", "brunn"],
	["vienna", "brunn"], ["vienna", "pressburg"], ["pressburg", "raab"], ["vienna", "raab"], ["vienna", "graz"], ["raab", "graz"],
	["graz", "villach"], ["graz", "laibach"], ["villach", "laibach"], ["villach", "udine"], ["laibach", "trieste"], ["laibach", "udine"],
	["trieste", "udine"], ["udine", "treviso"], ["treviso", "verona"], ["treviso", "trent"], ["trent", "verona"], ["verona", "milan"],
]
const LAND := ["France", "Austria"]
const OF := ["French", "Austrian"]          # as in "a French town"
const MEN := ["French", "Austrians"]        # as in "the Austrians"
## National leaders. Each has a boon and a burden for every army of the state. They never take the field here.
const NATIONS := [
	{"name": "Napoleon", "boons": {"march": 1.03}, "draft": 0.90,
		"text": "French regiments march a little faster. The war in Spain takes one recruit in ten."},
	{"name": "Emperor Francis", "boons": {"march": 0.97}, "draft": 1.10,
		"text": "The militia sends more recruits. Long wagon trains slow Austrian regiments a little."},
]
const WEEKS := 16             # the war must be decided by the end of July
const REACH := 4              # roads that wagons can cover from a depot
const DRAFT := 3.4            # recruits a week for each point of worth held
const STRAGGLERS := 0.04      # men lost on a forced march
const TOWN_WILL := 0.7       # will lost for each point of worth when a town falls
const STEEP := 6.0            # how fast an edge in strength turns into a sure win. Set from tools/campaign_odds.gd.
const SKILL := [1.10, 1.0]     # Men for men, the French win more test battles. tools/campaign_odds.gd measured about 1.3.
                               # The lower number keeps the war even, and the odds on the map a little cautious for France.
const ARRIVES := {"will": 10.0, "recruits": 900}     # what Napoleon brings in the second week, if the player leads Austria
const STEADY := [0.45, 0.75]    # share of a loss of will that counts, if the player leads Austria. Paris is far from this war.
const TRUCE := 40.0           # Austria gives in at the truce if its will is below this
const BATTLE_WILL := 8.0
const SMALL_CORPS := 0.62      # the two corps from Bohemia, which face the German divisions
const AUSTRIAN_MEN := 0.90    # size of an Austrian regiment at full strength on the map, against a single battle

var player := 0               # the side a person leads
var chief := {}               # who commands all Austrian corps, if the player leads Austria. See Leaders.CHIEFS.
var week := 0
var will := [100.0, 100.0]
var owner := {}               # town -> side
var depots := [[], []]
var cut := {}                 # town -> weeks in which no wagons pass
var armies: Array = []        # CampaignArmy
var pending := {}             # {att, def, at, from}
var queue: Array = []         # armies of the foe that still have to move
var foes_move := false
var event := {}               # the event waiting for an answer: {id, army}
var seen := []                # events that have happened
var later: Array = []         # [week, effects, army]
var coming: Array = []        # [week, event, army] that will follow for certain
var story: Array = []
var deeds: Array = []         # orders carried out. See Orders.
var refused: Array = []       # orders refused
var promises := {}            # order -> {due, how}
var broken: Array = []        # orders whose promise was broken. They can still be done.
var letters: Array = []       # reforms whose letter has come
var laurels: Array = []       # news the player has not seen yet: [order, "kept", "early", "done" or "broken"], or [reform, "letter"]
var decree := [{}, {}]        # the reform each capital is working on: {id, left}
var decreed := [[], []]       # reforms ready for the armies
var shaken := [0, 0]          # weeks in which a lost battle still opens ears
var news: Array = []          # what happened this week, for the view
var courts := {}              # the German courts. See Courts. Empty in a campaign without them.
var rng := RandomNumberGenerator.new()


## rhine: the German courts send their divisions, and Austria brings two more corps against them.
## leader: a general from Leaders.GENERALS for France, or one from Leaders.CHIEFS for Austria.
static func begin(leader: String, campaign_seed: int, rhine := true, side := 0) -> Campaign:
	var c := Campaign.new()
	c.rng.seed = campaign_seed
	c.player = side
	var general_id := leader if side == 0 else "saint_hilaire"
	if side == 1:
		c.chief = Leaders.chief(leader, c.rng)
	for t in TOWNS:
		c.owner[t] = TOWNS[t].side
		if TOWNS[t].get("depot", false):
			c.depots[TOWNS[t].side].append(t)
	# Broussier served in Italy. The others served in Germany.
	var south := "broussier"
	var north := general_id
	if general_id == "broussier":
		north = "saint_hilaire"
	c._french(north, "Army of Germany", "augsburg")
	c._french(south, "Army of Italy", "verona")
	c._austrian("hohenzollern", "laber_1809", "linz")
	c._austrian("hiller", "danube_1809", "salzburg")
	c._austrian("frimont", "piave_1809", "villach")
	if rhine:
		Courts.begin(c)
		c._austrian("kolowrat", "laber_1809", "budweis", SMALL_CORPS)
		c._austrian("bellegarde", "danube_1809", "brunn", SMALL_CORPS)
	return c


func _french(general_id: String, title: String, at: String) -> void:
	var a := CampaignArmy.new()
	a.rng.seed = rng.randi()
	a.raise_french(general_id)
	_place(a, 0, title, at)


func _austrian(general_id: String, field: String, at: String, size := AUSTRIAN_MEN) -> void:
	var a := CampaignArmy.new()
	a.rng.seed = rng.randi()
	a.raise_austrian(general_id, field, size, player == 1)
	_place(a, 1, a.general.name + "'s corps", at)


func _place(a: CampaignArmy, side: int, title: String, at: String) -> void:
	a.side = side
	a.title = title
	a.at = at
	a.home = at
	a.nation = NATIONS[side].boons
	if side == 1:
		for t in chief.get("traits", []):
			a.nation = Leaders.join(a.nation, t[2])
	a.share_out()
	armies.append(a)


# --- The map ----------------------------------------------------------------

static var _roads := {}        # town -> towns one road away
static var _far := {}          # town -> {town: roads}


static func neighbors(t: String) -> Array:
	if not _roads.has(t):
		_roads[t] = _find_neighbors(t)
	return _roads[t]


static func _find_neighbors(t: String) -> Array:
	var out := []
	for r in ROADS:
		if r[0] == t:
			out.append(r[1])
		elif r[1] == t:
			out.append(r[0])
	return out


## Roads between two towns, whoever holds them.
static func distance(a: String, b: String) -> int:
	if not _far.has(a):
		_far[a] = _measure(a)
	return _far[a].get(b, 99)


static func _measure(a: String) -> Dictionary:
	var far := {a: 0}
	var open := [a]
	while not open.is_empty():
		var t: String = open.pop_front()
		for n in neighbors(t):
			if not far.has(n):
				far[n] = far[t] + 1
				open.append(n)
	return far


func army_at(t: String) -> CampaignArmy:
	for a in armies:
		if a.at == t:
			return a
	return null


func side_armies(side: int) -> Array:
	return armies.filter(func(a): return a.side == side)


## The armies the state itself raises. Reforms, recruits and the Emperor's orders reach only these.
func own_armies(side: int) -> Array:
	return armies.filter(func(a): return a.side == side and a.court == "")


func date(of_week := -1) -> String:
	var d := 10 + (of_week if of_week >= 0 else week) * 7
	for m in [["April", 30], ["May", 31], ["June", 30], ["July", 31]]:
		if d <= m[1]:
			return "%d %s 1809" % [d, m[0]]
		d -= m[1]
	return "%d August 1809" % d


func month() -> String:
	return date().get_slice(" ", 1) + " 1809"


# --- Supply -----------------------------------------------------------------

## Every town that wagons of one side can reach: town -> [roads from the depot, the town before it].
## Wagons use only towns the side holds. An enemy army, or a rising, stops them.
func wagons(side: int) -> Dictionary:
	var out := {}
	var open := []
	for d in depots[side]:
		if owner[d] == side and _open_to(d, side):
			out[d] = [0, ""]
			open.append(d)
	while not open.is_empty():
		var t: String = open.pop_front()
		if out[t][0] >= reach(side):
			continue
		for n in neighbors(t):
			if not out.has(n) and owner[n] == side and _open_to(n, side):
				out[n] = [out[t][0] + 1, t]
				open.append(n)
	return out


## Roads that wagons can cover from a depot.
func reach(side: int) -> int:
	return REACH + int(Reforms.state(decreed[side], "reach"))


func _open_to(t: String, side: int) -> bool:
	var a := army_at(t)
	return not cut.has(t) and (a == null or a.side == side)


func fed(a: CampaignArmy) -> bool:
	return a.at == "" or a.foraged > 0 or wagons(a.side).has(a.at)


## A depot takes a week to build. An army has to stay in the town, and wagons must already reach it.
func can_build(a: CampaignArmy) -> bool:
	return _may_act(a) and a.steps == 0 and not a.at in depots[a.side] and wagons(a.side).has(a.at)


func build(a: CampaignArmy) -> bool:
	if not can_build(a):
		return false
	depots[a.side].append(a.at)
	a.steps = 2
	_tell("%s built a depot at %s." % [a.title, TOWNS[a.at].name], a.at)
	return true


# --- Marches ----------------------------------------------------------------

func _may_act(a: CampaignArmy) -> bool:
	return a.at != "" and pending.is_empty() and event.is_empty() and result() < 0 and foes_move == (a.side != player)


## 0 no, 1 a normal march, 2 a forced march.
func can_march(a: CampaignArmy, to: String) -> int:
	if not _may_act(a) or not to in neighbors(a.at) or a.steps > 1 or (a.steps == 1 and a.tired > 0):
		return 0
	if a.court != "" and Courts.refuses(self, a, to) != "":
		return 0
	var there := army_at(to)
	return 0 if there and there.side == a.side else a.steps + 1


## What the orders carried out give to a whole state. Only the player gets orders.
func _deed(side: int, key: String) -> float:
	return Orders.state(deeds, key) if side == player else 0.0


## Share of the men lost on a forced march.
func stragglers(side: int) -> float:
	return STRAGGLERS * (1.0 - _deed(side, "straggle"))


## Marches one road. Returns "" if it cannot, "moved", or "battle" if an enemy army stands there.
func march(a: CampaignArmy, to: String) -> String:
	var how := can_march(a, to)
	if how == 0:
		return ""
	a.settle()
	if how == 2:
		a.tired = 2
		a.thin(stragglers(a.side))
	a.steps += 1
	var foe := army_at(to)
	if foe:
		pending = {"att": armies.find(a), "def": armies.find(foe), "at": to, "from": a.at}
		return "battle"
	_enter(a, to)
	check_orders()
	return "moved"


func _enter(a: CampaignArmy, to: String) -> void:
	a.at = to
	if owner[to] != a.side:
		a.steps = 2               # it takes the rest of the week to secure a hostile town
		take(to, a.side)
		_tell("%s took %s." % [a.title, TOWNS[to].name], to)


## A town changes hands. Its loss hurts more than its capture helps.
func take(t: String, side: int) -> void:
	if owner[t] == side:
		return
	owner[t] = side
	cut.erase(t)
	depots[1 - side].erase(t)
	if TOWNS[t].get("depot", false) and TOWNS[t].side == side:
		depots[side].append(t)
	_shake(1 - side, -TOWNS[t].worth * TOWN_WILL)
	shift_will(side, TOWNS[t].worth * TOWN_WILL * 0.5)


## A blow of the war itself: a lost battle or a lost town. Prices and events use shift_will().
func _shake(side: int, by: float) -> void:
	shift_will(side, by * (STEADY[side] if player == 1 else 1.0))


func shift_will(side: int, by: float) -> void:
	will[side] = clampf(will[side] + by, 0.0, 100.0)


# --- Battles ----------------------------------------------------------------

func battle_place() -> String:
	return TOWNS[pending.at].name


func attacker() -> CampaignArmy:
	return armies[pending.att]


func defender() -> CampaignArmy:
	return armies[pending.def]


## Sets up the battle in "pending". The regiments bring their hunger and their tired legs.
## The ground of the battle that waits. The defender holds it.
func ground() -> Dictionary:
	return Ground.at(pending.at, pending.from)


func battlefield() -> String:
	return Ground.id_of(ground().kind, TOWNS[pending.at].region, defender().side, pending.at + pending.from)


func open_battle() -> Battle:
	var field := battlefield()
	var list := Scenarios.armies(field)
	var out: Array[Regiment] = []
	for side in 2:
		var a := attacker() if attacker().side == side else defender()
		a.settle()
		for u in a.take_places(list, side):
			u.morale = maxf(55.0, u.morale - a.gloom())
			u.fatigue = 30.0 if a.tired > 0 else 0.0
			out.append(u)
	return Scenarios.start_with(field, out, rng.randi(), false, player)


## Chance that the attacker wins, judged from the men, their experience and the ground the defender holds.
## at and from: where the attack goes, and the town it comes from. Without them the fields are open.
func odds(att: CampaignArmy, def: CampaignArmy, at := "", from := "") -> float:
	var p := pow(att.power() * SKILL[att.side], STEEP)
	var hold := Ground.worth(Ground.at(at, from).kind if at != "" else "open")
	return p / maxf(1.0, p + pow(def.power() * SKILL[def.side] * hold, STEEP))


## The same for the battle that waits.
func pending_odds() -> float:
	return odds(attacker(), defender(), pending.at, pending.from)


## The generals settle it without the player. Returns the winning side and the losses of both.
func leave_it() -> Dictionary:
	attacker().settle()
	defender().settle()
	var att_wins := rng.randf() < pending_odds()
	var lost := [0, 0]
	var rows := []
	for a: CampaignArmy in [attacker(), defender()]:
		var won := (a == attacker()) == att_wins
		var share := (0.17 if won else 0.33) * rng.randf_range(0.8, 1.25)
		var r := a.rough_battle(share, won, "%s, %s" % [battle_place(), month()])
		lost[a.side] = r.reduce(func(n, x): return n + x.lost, 0)
		if a.side == player:
			rows = r
	var winner := attacker().side if att_wins else defender().side
	return _settle_battle(winner, lost, rows)


## Reads a battle the player fought.
func resolve(b: Battle) -> Dictionary:
	var rows := []
	for a: CampaignArmy in [attacker(), defender()]:
		var r := a.read_back(b, a.side, "%s, %s" % [battle_place(), month()])
		if a.side == player:
			rows = r
	return _settle_battle(b.winner, [b.losses(0), b.losses(1)], rows)


func _settle_battle(winner: int, lost: Array, rows: Array) -> Dictionary:
	var at: String = pending.at
	var from: String = pending.from
	var win := attacker() if attacker().side == winner else defender()
	var lose := defender() if win == attacker() else attacker()
	var stood := defender()
	pending = {}
	_shake(1 - winner, -BATTLE_WILL - minf(8.0, lost[1 - winner] * 0.006))
	shift_will(winner, 3.0 + _deed(winner, "glory"))
	shaken[1 - winner] = 3
	win.fight = {"week": week, "won": true, "holding": owner.vienna == 0, "stood": win == stood}
	lose.fight = {"week": week, "won": false}
	win.wins += 1
	Courts.after_battle(self, win, true)
	Courts.after_battle(self, lose, false)
	win.steps = 2
	lose.steps = 2
	var where := ""
	if lose.at == at:
		where = _retreat(lose, from)
		_enter(win, at)
	elif army_at(lose.at) == lose:
		where = lose.at            # a beaten attacker never left its town
	for a in [win, lose]:
		if a.at != "" and a.strength() < 0.25:
			_break_up(a)
			if a == lose:
				where = ""
		a.share_out()
	var text := "%s, %s. %s beat %s. We lost %d men, the %s %d." % [TOWNS[at].name, date(), win.title, lose.title, lost[player], MEN[1 - player], lost[1 - player]]
	story.append(text)
	_tell("%s won at %s." % [win.title, TOWNS[at].name], at)
	check_orders()
	return {"winner": winner, "lost": lost, "rows": rows, "retreat": where, "loser": lose.title, "at": at}


## Towns a beaten or careful army can fall back to. The enemy came from "from", so that road is closed.
func ways_out(a: CampaignArmy, from: String) -> Array:
	var fed_towns := wagons(a.side)
	var out := neighbors(a.at).filter(func(t): return t != from and owner[t] == a.side and army_at(t) == null)
	out.sort_custom(func(x, y): return fed_towns.get(x, [9])[0] < fed_towns.get(y, [9])[0])
	return out


func _retreat(a: CampaignArmy, from: String) -> String:
	var ways := ways_out(a, from)
	if ways.is_empty():
		# No road is open. Half the men are taken, and the rest slip away in small parties.
		a.thin(0.5)
		_break_up(a)
		return ""
	a.at = ways[0]
	return ways[0]


## The army leaves the map and gathers again at a depot.
func _break_up(a: CampaignArmy) -> void:
	a.at = ""
	a.away = 2
	_shake(a.side, -6.0)
	_tell("%s has broken up. It gathers again behind the lines." % a.title, "")


## The attacker thinks again. It stays in its town, and the week is spent.
func call_off() -> void:
	attacker().steps = 2
	pending = {}


## The defender leaves before the battle starts. It loses a few men and the town.
func can_fall_back() -> bool:
	return not ways_out(defender(), pending.from).is_empty()


func fall_back() -> String:
	var a := defender()
	var to: String = ways_out(a, pending.from)[0]
	var win := attacker()
	var at: String = pending.at
	pending = {}
	a.thin(0.03)
	a.at = to
	win.steps = 2
	_enter(win, at)
	return to


# --- The week ---------------------------------------------------------------

func end_week() -> void:
	if foes_move or not pending.is_empty() or not event.is_empty() or result() >= 0:
		return
	news.clear()
	foes_move = true
	queue = range(armies.size()).filter(func(i): return armies[i].side != player)
	if player == 1:
		Courts.paris(self)


## Moves one army of the foe, or closes the week. Returns {army, from, to, did}, or {} once the week has closed.
func next_step() -> Dictionary:
	if not foes_move or not pending.is_empty():
		return {}
	while not queue.is_empty():
		var i: int = queue[0]
		var a: CampaignArmy = armies[i]
		var to := MapCommander.choose(self, a)
		if to == "" or a.steps > 0:
			if a.steps == 0 and can_build(a) and MapCommander.wants_depot(self, a):
				build(a)
			queue.pop_front()
			continue
		var from := a.at
		var did := march(a, to)
		queue.pop_front()
		return {"army": i, "from": from, "to": to, "did": did}
	foes_move = false
	_close_week()
	return {}


func _close_week() -> void:
	week += 1
	for t in cut.keys():
		cut[t] -= 1
		if cut[t] <= 0:
			cut.erase(t)
	for side in 2:
		_work_on_reforms(side)
		_feed(side)
	if owner.vienna == 0:
		_shake(1, -3.0)
	for t in ["ulm", "milan"]:
		if owner[t] == 1:
			_shake(0, -3.0)
	if player == 1 and week == 1:
		_napoleon_arrives()
	Courts.week(self)
	for l in later.duplicate():
		if l[0] <= week:
			later.erase(l)
			CampaignEvents.apply(self, l[1], armies[l[2]])
	check_orders()
	if result() < 0:
		CampaignEvents.draw(self)


## Napoleon reached the army on 17 April 1809. Until then the French corps stood far apart.
func _napoleon_arrives() -> void:
	shift_will(0, ARRIVES.will)
	for a: CampaignArmy in own_armies(0):
		a.recruits += ARRIVES.recruits
		a.settle_recruits()
	_tell("Napoleon has reached the army. France gathers its corps.", "augsburg")


func _feed(side: int) -> void:
	var mine := side_armies(side)
	var held := 0.0
	for t in TOWNS:
		if owner[t] == side:
			held += TOWNS[t].worth
	var share: int = roundi(held * DRAFT * NATIONS[side].draft * Reforms.state(decreed[side], "draft") / own_armies(side).size())
	var draft := share
	for a: CampaignArmy in mine:
		share = draft if a.court == "" else Courts.recruits(self, a.court)
		if a.away > 0:
			a.away -= 1
			a.recruits += share * 2
			if a.away == 0:
				_return(a)
		elif fed(a):
			a.hungry = 0
			a.recruits += share
			# A week in quarters teaches the rawest most.
			if a.steps == 0:
				for r in a.regiments:
					r.xp += maxf(0.0, 0.5 - r.xp) * 0.08
				_drill(a)
		else:
			a.hungry += 1
			a.thin(minf(0.12, 0.04 * a.hungry))
			_tell("%s has no supplies. Men are falling out." % a.title, a.at)
		a.foraged = maxi(0, a.foraged - 1)
		a.tired = maxi(0, a.tired - 1)
		a.steps = 0
		a.settle_recruits()


func _return(a: CampaignArmy) -> void:
	if a.arrives:
		_arrive(a)
		return
	var homes: Array = depots[a.side].filter(func(d): return owner[d] == a.side and army_at(d) == null)
	if homes.is_empty():
		homes = TOWNS.keys().filter(func(t): return owner[t] == a.side and army_at(t) == null)
	if homes.is_empty():
		a.away = 1
		return
	# As near as possible to the towns it used to guard.
	homes.sort_custom(func(x, y): return distance(x, a.home) < distance(y, a.home))
	a.at = homes[0]
	a.rebuild()
	_drill(a)
	_tell("%s has gathered again at %s." % [a.title, TOWNS[a.at].name], a.at)


## A division that had a long way to come reaches the front.
func _arrive(a: CampaignArmy) -> void:
	var free := TOWNS.keys().filter(func(t): return owner[t] == a.side and army_at(t) == null)
	if free.is_empty():
		a.away = 1
		return
	free.sort_custom(func(x, y): return distance(x, a.home) < distance(y, a.home))
	a.at = free[0]
	a.arrives = false
	_tell("%s has arrived at %s." % [a.title, TOWNS[a.at].name], a.at)


# --- Reforms ----------------------------------------------------------------

## The price of a decree now: {will, recruits}.
func reform_price(id: String) -> Dictionary:
	var r: Dictionary = Reforms.LIST[id]
	return {"will": ceili(r.will * 0.5) if shaken[r.side] > 0 else r.will, "recruits": r.get("recruits", 0)}


## Why a reform cannot be decreed now, or "" if it can.
func reform_block(id: String) -> String:
	var r: Dictionary = Reforms.LIST[id]
	var side: int = r.side
	if id in decreed[side]:
		return "Decreed"
	if decree[side].get("id", "") == id:
		return "%d week%s left" % [decree[side].left, "" if decree[side].left == 1 else "s"]
	if r.has("not") and (r.not in decreed[side] or decree[side].get("id", "") == r.not):
		return "Ruled out by %s" % Reforms.LIST[r.not].name
	if not decree[side].is_empty():
		return "One at a time"
	if will[side] <= reform_price(id).will + 5:
		return "Too little will"
	for a: CampaignArmy in own_armies(side):
		if a.recruits + a.regiments.reduce(func(n, x): return n + x.draft * Division.price(x.arm), 0) < reform_price(id).recruits:
			return "Too few recruits"
	return ""


func start_reform(id: String) -> bool:
	if reform_block(id) != "" or result() >= 0:
		return false
	var r: Dictionary = Reforms.LIST[id]
	var price := reform_price(id)
	shift_will(r.side, -price.will)
	for a: CampaignArmy in own_armies(r.side):
		a.unplan()
		a.recruits -= price.recruits
		a.share_out()
	decree[r.side] = {"id": id, "left": r.weeks}
	return true


## Reforms this army could still drill.
func to_drill(a: CampaignArmy) -> Array:
	if a.court != "":
		return []                  # the German courts keep their own drill books
	return decreed[a.side].filter(func(id): return Reforms.needs_drill(id) and not id in a.reforms)


func _drill(a: CampaignArmy) -> void:
	for id in to_drill(a).slice(0, 1 + int(_deed(a.side, "drill"))):
		a.reforms.append(id)
		_tell("%s has drilled: %s." % [a.title, Reforms.LIST[id].name], a.at)
		if a.side == player and Reforms.LIST[id].has("letter") and not id in letters:
			letters.append(id)
			laurels.append([id, "letter"])


func _work_on_reforms(side: int) -> void:
	shaken[side] = maxi(0, shaken[side] - 1)
	var d: Dictionary = decree[side]
	if d.is_empty():
		if side != player:
			_foe_reforms(side)
		return
	d.left -= 1
	if d.left <= 0:
		grant(side, d.id)


## A reform is ready. Those that need drill wait for each army to stay a week.
func grant(side: int, id: String) -> void:
	if id in decreed[side]:
		return
	decreed[side].append(id)
	if decree[side].get("id", "") == id:
		decree[side] = {}
	for a: CampaignArmy in own_armies(side):
		a.raw = raw(side)
	var name: String = Reforms.LIST[id].name
	if side != player:
		_tell("%s has a reform ready: %s." % [LAND[side], name], "vienna" if side == 1 else "")
	else:
		_tell("%s: ready. %s" % [name, "An army drills it in a week without a march." if Reforms.needs_drill(id) else "It works at once."], "")


## Experience of a recruit.
func raw(side: int) -> float:
	return Division.RAW + Reforms.state(decreed[side], "raw") + _deed(side, "raw")


# --- Orders from the Emperor ------------------------------------------------

## Answers an open order: 0 the Emperor's date, 1 sooner, 2 refuse.
func answer_order(id: String, how: int) -> bool:
	if not can_answer(id):
		return false
	if how == 2:
		refused.append(id)
		shift_will(player, -Orders.REFUSE)
		check_orders()
	else:
		promises[id] = {"due": week + Orders.weeks(id, how), "how": how}
	return true


func can_answer(id: String) -> bool:
	return result() < 0 and Orders.open_on(self, Orders.LIST[id].road) == id and not promises.has(id)


## Finished goals earn their reward, and promises past their date break.
func check_orders() -> void:
	for road in 3:
		var id := Orders.open_on(self, road)
		while id != "" and Orders.met(self, id):
			var how: int = promises[id].how if promises.has(id) else -1
			promises.erase(id)
			deeds.append(id)
			if how >= 0:
				shift_will(player, Orders.KEPT[how])
			laurels.append([id, ["kept", "early"][how] if how >= 0 else "done"])
			_tell("Order carried out: %s." % Orders.LIST[id].name, "")
			var fx: Dictionary = Orders.LIST[id].reward.get("fx", {})
			CampaignEvents.apply(self, fx, own_armies(player)[0])
			id = Orders.open_on(self, road)
	for id in promises.keys():
		if week >= promises[id].due:
			shift_will(player, -Orders.BROKEN[promises[id].how])
			promises.erase(id)
			broken.append(id)
			laurels.append([id, "broken"])
	for i in armies.size():
		if armies[i].side == player and armies[i].court == "":
			armies[i].deeds = deeds
			armies[i].number = i
			armies[i].raw = raw(player)


## The foe reforms after defeats, and now and then without one. Paris is in less of a hurry than Vienna is slow.
## Lost ground makes Vienna call the militia first.
func _foe_reforms(side: int) -> void:
	if rng.randf() > (0.75 if shaken[side] > 0 else [0.30, 0.10][side]):
		return
	var list := Reforms.of(side).filter(func(id): return not Reforms.LIST[id].get("shy", false) and reform_block(id) == "")
	if list.is_empty():
		return
	var id: String = "militia" if "militia" in list and will[1] < 65.0 else list[rng.randi() % list.size()]
	if start_reform(id):
		_tell("%s orders a reform: %s." % [["Paris", "Vienna"][side], Reforms.LIST[id].name], "vienna" if side == 1 else "")


## 0 if France won, 1 if Austria did, -1 while the war goes on.
func result() -> int:
	if will[1] <= 0.0 or "peace" in seen:
		return 0
	if will[0] <= 0.0 or "peace_1" in seen:
		return 1
	if week >= WEEKS:
		return 0 if owner.vienna == 0 or will[1] < TRUCE else 1
	return -1


func ending() -> String:
	return _outcome() + Courts.fate(self)


func _outcome() -> String:
	if player == 1:
		return _outcome_austria()
	if "peace" in seen:
		return "Austria asked for terms, and you accepted. The Emperor signs a quick peace."
	if will[1] <= 0.0:
		return "Austria has lost the will to fight. Its envoys ask for peace."
	if will[0] <= 0.0:
		return "Paris has lost faith in the war. The Emperor gives up Germany and Italy."
	return "July is over and a truce is signed. " + ("Vienna is in French hands, so France dictates the peace." if owner.vienna == 0 else ("Austria is too tired to go on, and accepts hard terms." if will[1] < TRUCE else "Vienna never fell. All Europe has seen that France can be stopped."))


func _outcome_austria() -> String:
	if "peace_1" in seen:
		return "Napoleon asked for terms, and you accepted. Germany breathes out."
	if will[0] <= 0.0:
		return "Paris has lost faith in the war. Napoleon gives up Germany and Italy."
	if will[1] <= 0.0:
		return "Austria has lost the will to fight. The Emperor Francis asks for peace, and pays for it."
	return "July is over and a truce is signed. " + ("Vienna is in French hands. Napoleon dictates the peace." if owner.vienna == 0 else ("Vienna stands, but the country is worn out. It accepts hard terms." if will[1] < TRUCE else "Vienna never fell. All Europe has seen that Napoleon can be stopped."))


func _tell(text: String, at: String) -> void:
	news.append({"text": text, "at": at})


# --- Saving -----------------------------------------------------------------

const KEEP := ["player", "chief", "week", "will", "owner", "depots", "cut", "pending", "queue", "foes_move", "event", "seen", "later", "story", "news", "decree", "decreed", "shaken", "coming", "deeds", "refused", "promises", "broken", "laurels", "letters", "courts"]


func to_dict() -> Dictionary:
	var d := {"armies": armies.map(func(a): return a.to_dict()), "rng_seed": rng.seed, "rng_state": rng.state}
	for k in KEEP:
		var v = get(k)
		d[k] = v.duplicate(true) if v is Dictionary or v is Array else v
	return d


static func from_dict(d: Dictionary) -> Campaign:
	var c := Campaign.new()
	for k in KEEP:
		if not d.has(k):
			continue               # a save from before this field existed
		c.set(k, d[k].duplicate(true) if d[k] is Dictionary or d[k] is Array else d[k])
	c.armies = d.armies.map(func(a): return CampaignArmy.from_dict(a))
	c.rng.seed = d.rng_seed
	c.rng.state = d.rng_state
	for i in c.armies.size():
		if c.armies[i].side == c.player and c.armies[i].court == "":
			c.armies[i].deeds = c.deeds
			c.armies[i].number = i
	return c
