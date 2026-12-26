class_name Campaign
extends RefCounted
## A war on the campaign map. It holds towns, roads, armies, supply, will to fight, and the weeks. Wars says which war.
##
## "player" is the side a person leads: 0 France, 1 the other side. The player moves first, and each march happens at once.
## end_week() then starts the turn of the other side, the foe. next_step() moves one of its armies at a time, so the view can show each march. When all have moved, the week closes.
## A march into an enemy army stops everything. "pending" holds that battle until resolve() or fall_back() settles it.
## Campaign reads battles. Battle does not know about the campaign.

## What differs from war to war comes from Wars. use() fills these in, so they read like constants everywhere else.
static var TOWNS: Dictionary = Wars.LIST["1809"].towns
static var ROADS: Array = Wars.LIST["1809"].roads
static var LAND: Array = Wars.LIST["1809"].land
static var OF: Array = Wars.LIST["1809"].of           # as in "a French town"
static var MEN: Array = Wars.LIST["1809"].men         # as in "the Austrians"
static var NATIONS: Array = Wars.LIST["1809"].nations
static var WEEKS: int = Wars.LIST["1809"].weeks
const REACH := 4              # roads that wagons can cover from a depot
const DRAFT := 3.4            # recruits a week for each point of worth held
const STRAGGLERS := 0.04      # men lost on a forced march
const TOWN_WILL := 0.7       # will lost for each point of worth when a town falls
const STEEP := 6.0            # how fast an edge in strength turns into a sure win. Set from tools/campaign_odds.gd.
const SKILL := {"1809": [1.20, 1.0], "1747": [1.10, 1.0], "1757": [1.0, 1.15]}     # Men for men, the French win more test battles. See tools/campaign_odds.gd.
                               # The lower number keeps the war even, and the odds on the map a little cautious for France.
const ARRIVES := {"will": 6.0, "recruits": 550}     # what Napoleon brings in the second week, if the player leads Austria
const TRUCE := 40.0           # Austria gives in at the truce if its will is below this
const BATTLE_WILL := 8.0
const SMALL_CORPS := [0.54, 0.62]     # the two corps from Bohemia, which face the German divisions, if the player leads France or Austria
const AUSTRIAN_MEN := 0.90    # size of an Austrian regiment at full strength on the map, against a single battle

var player := 0               # the side a person leads
var lead := ""                # the state a person leads, if that is only one of the allies: "hk". The computer then leads the others.
var chief := {}               # who commands all Austrian corps, if the player leads Austria. See Leaders.CHIEFS.
var week := 0
var will := [100.0, 100.0]
var owner := {}               # town -> side
var depots := [[], [], []]     # by owner. The last list stays empty: neutral towns have no depots.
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
var temper: Array = []        # the gauge of each side: élan, order, or the balance of the Republic. See Temper.
var acted := {}               # act -> the week it was last done
var flooded := {}             # Dutch town -> weeks until the water falls
var sieges := {}              # fortress town -> {army, weeks, food, asked}. See Siege.
var walls := {}               # fortress town -> what is left of its walls, 0 to 1. Missing if they are whole.
var drowned: Array = []       # towns that have been flooded once. They pay no more taxes.
var stirred := false          # France has won something this week
var hurried := false          # Austria has lost a battle or forced a march this week
var night := false            # French forced marches cost nothing this week
var kassel := {}              # the war chest and contracts of Hesse-Kassel. See Landgrave. Empty unless the player leads it.
var bank := {}                # the chest, loans and wagon trains of Frankfurt. See Banker. Empty unless the player leads it.
var purse := {}               # money, hired regiments and loans. See Purse. Empty in 1809.
var king := -1                # the army King Frederick rides with, or -1. See Temper.
var courts := {}              # the German courts. See Courts. Empty in a campaign without them.
var rng := RandomNumberGenerator.new()


## rhine: the German courts send their divisions, and Austria brings two more corps against them.
## leader: a general from Leaders.GENERALS for France, or one from Leaders.CHIEFS for Austria.
static func begin(leader: String, campaign_seed: int, rhine := true, side := 0) -> Campaign:
	use("1809")
	var c := Campaign.new()
	c.rng.seed = campaign_seed
	c.player = side
	var general_id := leader if side == 0 else "saint_hilaire"
	if side == 1:
		c.chief = Leaders.chief(leader, c.rng)
	c._lay_out()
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
	Temper.begin(c)
	if rhine:
		Courts.begin(c)
		c._austrian("kolowrat", "laber_1809", "budweis", SMALL_CORPS[c.player])
		c._austrian("bellegarde", "danube_1809", "brunn", SMALL_CORPS[c.player])
	return c


## The war of 1747. The player leads the Dutch Republic and the armies of its allies. The computer leads France.
static func begin_1747(campaign_seed: int) -> Campaign:
	use("1747")
	var c := Campaign.new()
	c.rng.seed = campaign_seed
	c.player = 1
	c._lay_out()
	for id in Army1747.LIST:
		var l: Dictionary = Army1747.LIST[id]
		var a := CampaignArmy.new()
		a.rng.seed = c.rng.randi()
		a.raise_1747(id)
		c._place(a, l.side, l.title, l.at)
	Purse.begin(c)
	Temper.begin(c)
	return c


## The war of 1757. The player leads Prussia. The computer leads Austria, France and the Empire.
static func begin_1757(campaign_seed: int) -> Campaign:
	use("1757")
	var c := Campaign.new()
	c.rng.seed = campaign_seed
	c.player = 1
	c._lay_out()
	for id in Army1757.LIST:
		var l: Dictionary = Army1757.LIST[id]
		var a := CampaignArmy.new()
		a.rng.seed = c.rng.randi()
		a.raise_1757(id)
		c._place(a, l.side, l.title, l.at)
		if a.arrives:
			a.at = ""
		if id == "king":
			c.king = c.armies.size() - 1
	Temper.begin(c)
	Temper.share(c)
	return c


## The same war, led from Kassel. The player has one corps and rents out its regiments.
static func begin_kassel(campaign_seed: int) -> Campaign:
	var c := begin_1747(campaign_seed)
	c.purse = {}
	var a := CampaignArmy.new()
	a.rng.seed = c.rng.randi()
	a.raise_kassel()
	c._place(a, 1, "Hessian corps", "venlo")
	for o in c.own_armies(1):
		for r in o.regiments:
			r.full = int(r.full * Army1747.ALONE)
			r.men = r.full
	Landgrave.begin(c)
	return c


## The same war, seen from the bank in Frankfurt. The player leads a small corps of the city, and both sides march by themselves.
static func begin_frankfurt(campaign_seed: int) -> Campaign:
	var c := begin_1747(campaign_seed)
	c.purse = {}
	for o in c.own_armies(1):
		for r in o.regiments:
			r.full = int(r.full * Army1747.WATCHED)
			r.men = r.full
	for title in ["City corps", "Free company"]:
		var a := CampaignArmy.new()
		a.rng.seed = c.rng.randi()
		if title == "City corps":
			a.raise_frankfurt()
		else:
			a.state = "raid"
			a.general = {"id": "raider", "name": "", "text": "", "traits": [], "horse_boons": {}}
		c._place(a, 1 if a.state == "ff" else 0, title, "frankfurt" if a.state == "ff" else "")
		a.nation = {}
	Banker.begin(c)
	return c


## Puts one war on the table.
static func use(war: String) -> void:
	if Wars.id == war:
		return
	Wars.id = war
	Wars.now = Wars.LIST[war]
	TOWNS = Wars.now.towns
	ROADS = Wars.now.roads
	LAND = Wars.now.land
	OF = Wars.now.of
	MEN = Wars.now.men
	NATIONS = Wars.now.nations
	WEEKS = Wars.now.weeks
	_roads = {}
	_far = {}


func _lay_out() -> void:
	for t in TOWNS:
		owner[t] = TOWNS[t].side
		if TOWNS[t].get("depot", false):
			depots[TOWNS[t].side].append(t)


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
		if a.at == t and not roams(a):
			return a
	return null


## The corps of Frankfurt and the raiders who hunt it. They belong to no side, so no other army sees them on the map.
static func roams(a: CampaignArmy) -> bool:
	return a.state == "ff" or a.state == "raid"


func side_armies(side: int) -> Array:
	return armies.filter(func(a): return a.side == side and not roams(a))


## The armies the state itself raises. Reforms, recruits and the Emperor's orders reach only these.
func own_armies(side: int) -> Array:
	if side == Landgrave.SEAT:
		return armies.filter(func(a): return a.state == lead)
	return armies.filter(func(a): return a.side == side and a.court == "" and a.state != "hk" and not roams(a))


## True if a person gives this army its orders.
func leads(a: CampaignArmy) -> bool:
	return a.side == player and (lead == "" or a.state == lead)


## Every army a person leads.
func mine() -> Array:
	return armies.filter(leads)


## The desk a person sits at: a place in will, decree and decreed. It is the side, or the small state's own.
func seat() -> int:
	return player if lead == "" else Landgrave.SEAT


## The same for the armies that carry out its decrees.
func _seat_of(a: CampaignArmy) -> int:
	return Landgrave.SEAT if a.state in ["hk", "ff"] else a.side


## The chest of the small state a person leads: {gold, ...}. Empty for a great power.
func chest() -> Dictionary:
	return bank if lead == "ff" else kassel


## The name of its money, and of what its people can lose.
func coin() -> String:
	return "gulden" if lead == "ff" else "thalers"


func heart() -> String:
	return {"": "will", "hk": "patience", "ff": "liberty"}[lead]


## The country the person leads.
func home() -> String:
	return {"": LAND[player], "hk": "Hesse-Kassel", "ff": "Frankfurt"}[lead]


func date(of_week := -1) -> String:
	var d: int = Wars.now.start[1] + (of_week if of_week >= 0 else week) * 7
	for m in [["April", 30], ["May", 31], ["June", 30], ["July", 31], ["August", 31], ["September", 30], ["October", 31]]:
		if d <= m[1]:
			return "%d %s %d" % [d, m[0], Wars.now.year]
		d -= m[1]
	return "%d November %d" % [d, Wars.now.year]


func month() -> String:
	return "%s %d" % [date().get_slice(" ", 1), Wars.now.year]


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
	return a.at == "" or a.state == "ff" or a.foraged > 0 or wagons_reach(a)


## True if wagons get to this army. Those who besiege a town are fed from the next one.
func wagons_reach(a: CampaignArmy) -> bool:
	return wagons(a.side).has(a.at) or (Siege.of(self, a) != "" and could_reach(a, a.at))


## True if wagons could follow this army to a hostile town.
func could_reach(a: CampaignArmy, t: String) -> bool:
	var lines := wagons(a.side)
	return neighbors(t).any(func(n): return lines.has(n) and lines[n][0] < reach(a.side))


## A depot takes a week to build. An army has to stay in the town, and wagons must already reach it.
func can_build(a: CampaignArmy) -> bool:
	return _may_act(a) and not roams(a) and a.steps == 0 and not a.at in depots[a.side] and wagons(a.side).has(a.at)


func build(a: CampaignArmy) -> bool:
	if not can_build(a):
		return false
	depots[a.side].append(a.at)
	a.steps = 2
	_tell("%s built a depot at %s." % [a.who(), TOWNS[a.at].name], a.at)
	return true


# --- Marches ----------------------------------------------------------------

func _may_act(a: CampaignArmy) -> bool:
	return a.at != "" and pending.is_empty() and event.is_empty() and result() < 0 and foes_move != leads(a)


## 0 no, 1 a normal march, 2 a forced march.
func can_march(a: CampaignArmy, to: String) -> int:
	if not _may_act(a) or not to in neighbors(a.at) or a.steps > 1 or (a.steps == 1 and a.tired > 0):
		return 0
	if a.state == "ff":
		return a.steps + 1        # a neutral flag, and both sides want the silver
	if owner[to] == Wars.NEUTRAL:
		return 0
	if a.court != "" and Courts.refuses(self, a, to) != "":
		return 0
	var there := army_at(to)
	if there and there.side == a.side:
		return 0
	if a.side == 0 and flooded.has(to):
		return 0
	if Temper.sulks(self, a):
		return 0
	# When the wagons stand across the road, no Austrian corps marches twice.
	if a.steps == 1 and Temper.has(self, "austria") == a.side and Temper.level(self, a.side) <= 0.0:
		return 0
	return a.steps + 1


## What the orders carried out give to a whole state. Only the player gets orders.
func _deed(side: int, key: String) -> float:
	return Orders.state(deeds, key) if side == player else 0.0


## Share of the men lost on a forced march.
func stragglers(side: int) -> float:
	return STRAGGLERS * (1.0 - _deed(side, "straggle")) * (Temper.DESERT if Temper.has(self, "prussia") == side else 1.0)


## Marches one road. Returns "" if it cannot, "moved", or "battle" if an enemy army stands there.
func march(a: CampaignArmy, to: String) -> String:
	var how := can_march(a, to)
	if how == 0:
		return ""
	a.settle()
	if how == 2 and not (night and a.side == 0) and not Temper.inner(self, a, to):
		a.tired = 2
		a.thin(stragglers(a.side))
	if how == 2:
		Temper.forced(self, a.side)
	a.dug = 0
	a.steps += 1
	var foe := army_at(to) if a.state != "ff" else null
	if foe:
		pending = {"att": armies.find(a), "def": armies.find(foe), "at": to, "from": a.at}
		Landgrave.clause(self)
		return "battle"
	_enter(a, to)
	Siege.tidy(self)
	check_orders()
	return "moved"


func _enter(a: CampaignArmy, to: String) -> void:
	a.at = to
	if roams(a):
		return
	if owner[to] != a.side:
		a.steps = 2               # it takes the rest of the week to secure a hostile town
		if Siege.begin(self, a, to):
			return
		take(to, a.side)
		_tell("%s took %s." % [a.who(), TOWNS[to].name], to)
		Landgrave.took(self, a, to)


## A town changes hands. Its loss hurts more than its capture helps.
func take(t: String, side: int) -> void:
	if owner[t] == side:
		return
	owner[t] = side
	sieges.erase(t)
	Temper.took(self, side, TOWNS[t].worth)
	cut.erase(t)
	depots[1 - side].erase(t)
	if TOWNS[t].get("depot", false) and TOWNS[t].side == side:
		depots[side].append(t)
	_shake(1 - side, -TOWNS[t].worth * TOWN_WILL)
	shift_will(side, TOWNS[t].worth * TOWN_WILL * 0.5)


## A blow of the war itself: a lost battle or a lost town. Prices and events use shift_will().
func _shake(side: int, by: float) -> void:
	shift_will(side, by * (Wars.now.steady[side] if player == 1 else 1.0))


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
	return ground_for(defender(), pending.at, pending.from)


## The ground this army holds at a town. Besiegers lie outside the walls, so only a river helps them.
func ground_for(def: CampaignArmy, at: String, from := "") -> Dictionary:
	var g := Ground.at(at, from)
	if Siege.of(self, def) == at and at != "" and g.kind != "river":
		return {"kind": "open", "place": "the siege lines"}
	return g


func battlefield() -> String:
	return Ground.id_of(ground().kind, TOWNS[pending.at].region, defender().side, pending.at + pending.from) + ":" + pending.at


func open_battle() -> Battle:
	var field := battlefield()
	var list := Scenarios.armies(field)
	var out: Array[Regiment] = []
	if Wars.id != "1809":
		# These armies differ in size, so each regiment makes its own place.
		list = []
		for side in 2:
			list.append_array((attacker() if attacker().side == side else defender()).places(side))
		Ground.deploy(field, list)
	for side in 2:
		var a := attacker() if attacker().side == side else defender()
		a.settle()
		for u in a.take_places(list, side):
			u.morale = maxf(55.0, u.morale - a.gloom() - (Siege.GLOOM if a == defender() and Siege.of(self, a) == pending.at else 0.0))
			u.fatigue = 30.0 if a.tired > 0 else 0.0
			if a == defender() and a.dug > 0:
				# Ditches and banks: fewer men are hit, so the ranks shake less.
				u.boons = Leaders.join(u.boons, {"nerve": 1.0 - 0.07 * a.dug, "aim": 1.0 + 0.03 * a.dug})
				u.plain_boons = Leaders.join(u.plain_boons, {"nerve": 1.0 - 0.07 * a.dug, "aim": 1.0 + 0.03 * a.dug})
			out.append(u)
	return Scenarios.start_with(field, out, rng.randi(), false, player)


## Chance that the attacker wins, judged from the men, their experience and the ground the defender holds.
## at and from: where the attack goes, and the town it comes from. Without them the fields are open.
func odds(att: CampaignArmy, def: CampaignArmy, at := "", from := "") -> float:
	var p := pow(att.power() * SKILL[Wars.id][att.side], STEEP)
	var hold := Ground.worth(ground_for(def, at, from).kind if at != "" else "open")
	if at != "" and at == def.at:
		hold *= 1.0 + Temper.DUG_WORTH * def.dug
		if Siege.of(self, def) == at:
			hold *= Siege.SORTIE
	return p / maxf(1.0, p + pow(def.power() * SKILL[Wars.id][def.side] * hold, STEEP))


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
	if Banker.raided(self):
		return Banker.settle(self, winner, lost, rows)
	var at: String = pending.at
	var from: String = pending.from
	var win := attacker() if attacker().side == winner else defender()
	var lose := defender() if win == attacker() else attacker()
	var stood := defender()
	pending = {}
	_shake(1 - winner, -BATTLE_WILL - minf(8.0, lost[1 - winner] * 0.006))
	shift_will(winner, 3.0 + _deed(winner, "glory"))
	shaken[1 - winner] = 3
	win.fight = {"week": week, "won": true, "foe": lose.state, "holding": owner[Wars.now.prize] == 0, "stood": win == stood}
	lose.fight = {"week": week, "won": false}
	win.wins += 1
	Courts.after_battle(self, win, true)
	Courts.after_battle(self, lose, false)
	Temper.after_battle(self, win, lose, win == stood)
	Landgrave.after_battle(self, win, true)
	Landgrave.after_battle(self, lose, false)
	win.steps = 2
	lose.steps = 2
	var where := ""
	if lose.at == at:
		where = _retreat(lose, from)
		_enter(win, at)
		if Temper.pursues(self, win):
			win.steps = 1             # it can march on, if the men can
	elif army_at(lose.at) == lose:
		where = lose.at            # a beaten attacker never left its town
	for a in [win, lose]:
		if a.at != "" and a.strength() < 0.25:
			_break_up(a)
			if a == lose:
				where = ""
		a.share_out()
	Siege.tidy(self)
	var text := "%s, %s. %s beat %s. %s lost %d men, the %s %d." % [TOWNS[at].name, date(), win.who(), lose.named(), "We" if lead == "" else "The allies", lost[player], MEN[1 - player], lost[1 - player]]
	story.append(text)
	_tell("%s won at %s." % [win.who(), TOWNS[at].name], at)
	check_orders()
	return {"winner": winner, "lost": lost, "rows": rows, "retreat": where, "loser": lose.who(), "at": at}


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
	a.away = 1 if Temper.has(self, "austria") == a.side else 2
	a.dug = 0
	_shake(a.side, -6.0)
	_tell("%s has broken up. It gathers again behind the lines." % a.who(), "")


## The attacker thinks again. It stays in its town, and the week is spent.
func call_off() -> void:
	attacker().steps = 2
	pending = {}


## The defender leaves before the battle starts. It loses a few men and the town.
func can_fall_back() -> bool:
	if Banker.raided(self):
		return true
	return not ways_out(defender(), pending.from).is_empty()


func fall_back() -> String:
	var a := defender()
	if Banker.raided(self):
		Banker.give_up(self)
		return a.at
	var to: String = ways_out(a, pending.from)[0]
	var win := attacker()
	var at: String = pending.at
	pending = {}
	if Temper.has(self, "austria") != a.side:
		a.thin(0.05 if Temper.has(self, "prussia") == a.side else 0.03)
	a.at = to
	a.dug = 0
	win.steps = 2
	_enter(win, at)
	Siege.tidy(self)
	return to


# --- The week ---------------------------------------------------------------

func end_week() -> void:
	if foes_move or not pending.is_empty() or not event.is_empty() or result() >= 0:
		return
	news.clear()
	foes_move = true
	queue = range(armies.size()).filter(func(i): return not leads(armies[i]))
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
		if to == "":
			Siege.mind(self, a)
		if to == "" or a.steps > 0:
			if a.steps == 0 and can_build(a) and MapCommander.wants_depot(self, a):
				build(a)
			queue.pop_front()
			continue
		var from := a.at
		var did := march(a, to)
		queue.pop_front()
		if did == "battle" and lead != "" and not Landgrave.concerned(self):
			# Two armies of other people. Their generals settle it.
			if MapCommander.stands(self):
				leave_it()
			else:
				fall_back()
			did = "settled"
		return {"army": i, "from": from, "to": to, "did": did}
	var raid := Banker.road(self)
	if not raid.is_empty():
		return raid
	foes_move = false
	_close_week()
	return {}


func _close_week() -> void:
	week += 1
	for t in cut.keys():
		cut[t] -= 1
		if cut[t] <= 0:
			cut.erase(t)
	for side in decree.size():
		_work_on_reforms(side)
	Siege.week(self)
	for side in 2:
		_feed(side)
	if owner[Wars.now.prize] == 0:
		_shake(1, -3.0)
	for t in Wars.now.dear:
		if owner[t] == 1:
			_shake(0, -3.0)
	Purse.week(self)
	Landgrave.week(self)
	Banker.week(self)
	Temper.week(self)
	Temper.share(self)
	if Wars.id == "1809" and player == 1 and week == 1:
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
		if owner[t] == side and not Siege.on(self, t):
			held += TOWNS[t].worth
	var share: int = roundi(held * DRAFT * NATIONS[side].draft * Reforms.state(decreed[side], "draft") * Temper.draft(self, side) / maxi(1, own_armies(side).filter(func(a): return not a.arrives).size()))
	var draft := share
	for a: CampaignArmy in mine:
		share = draft if a.court == "" else Courts.recruits(self, a.court)
		if a.state == "hk":
			share = Landgrave.recruits(self)
		if a.away > 0:
			a.away -= 1
			a.recruits += 0 if a.arrives and Wars.id == "1757" else share * 2
			if a.away == 0:
				_return(a)
		elif fed(a):
			a.hungry = 0
			a.lives = 0
			a.recruits += share
			# A week in quarters teaches the rawest most.
			if a.steps == 0 and Siege.of(self, a) == "":
				for r in a.regiments:
					r.xp += maxf(0.0, 0.5 - r.xp) * 0.08
				_drill(a)
		elif Temper.has(self, "france") == side and a.court == "" and a.lives < Temper.LIVES:
			a.lives += 1
			_tell("%s lives off the land." % a.who(), a.at)
		else:
			a.hungry += 1
			a.thin(minf(0.12, 0.04 * a.hungry))
			_tell("%s has no supplies. Men are falling out." % a.who(), a.at)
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
	_tell("%s has gathered again at %s." % [a.who(), TOWNS[a.at].name], a.at)


## A division that had a long way to come reaches the front.
func _arrive(a: CampaignArmy) -> void:
	var free := TOWNS.keys().filter(func(t): return owner[t] == a.side and army_at(t) == null)
	if free.is_empty():
		a.away = 1
		return
	free.sort_custom(func(x, y): return distance(x, a.home) < distance(y, a.home))
	a.at = free[0]
	a.arrives = false
	_tell("%s has arrived at %s." % [a.who(), TOWNS[a.at].name], a.at)


# --- Reforms ----------------------------------------------------------------

## The price of a decree now: {will, recruits}.
func reform_price(id: String) -> Dictionary:
	var r: Dictionary = Reforms.LIST[id]
	return {"will": ceili(r.will * 0.5) if shaken[r.side] > 0 or (r.side == 1 and Temper.has(self, "republic") == 1 and Temper.level(self, 1) >= 4.0) else r.will, "recruits": r.get("recruits", 0), "gold": r.get("gold", 0)}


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
		return "Too little will" if side < 2 else "Too little %s" % heart()
	if reform_price(id).gold > 0 and chest().get("gold", 0) < reform_price(id).gold:
		return "Not enough money (%d,000)" % reform_price(id).gold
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
	if price.gold > 0:
		chest().gold -= price.gold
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
	return decreed[_seat_of(a)].filter(func(id): return Reforms.needs_drill(id) and not id in a.reforms)


func _drill(a: CampaignArmy) -> void:
	for id in to_drill(a).slice(0, 1 + int(_deed(a.side, "drill"))):
		a.reforms.append(id)
		_tell("%s has drilled: %s." % [a.who(), Reforms.LIST[id].name], a.at)
		if leads(a) and Reforms.LIST[id].has("letter") and not id in letters:
			letters.append(id)
			laurels.append([id, "letter"])


func _work_on_reforms(side: int) -> void:
	shaken[side] = maxi(0, shaken[side] - 1)
	var d: Dictionary = decree[side]
	if d.is_empty():
		if side != seat():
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
	if side != seat():
		_tell("%s has a reform ready: %s." % [LAND[side], name], Wars.now.prize if side == 1 else "")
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
		promises[id] = {"due": week + order_weeks(id, how), "how": how}
	return true


## Weeks for an order. A fortress on the way buys time.
func order_weeks(id: String, how: int) -> int:
	var more := Siege.extra(self, Orders.LIST[id].goal.get("towns", []))
	return Orders.weeks(id, how) + (more if how == 0 else ceili(more * 0.5))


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
	var list := Reforms.of(side, lead).filter(func(id): return not Reforms.LIST[id].get("shy", false) and reform_block(id) == "")
	if list.is_empty():
		return
	var id: String = "militia" if "militia" in list and will[1] < 65.0 else list[rng.randi() % list.size()]
	if start_reform(id):
		_tell("%s orders a reform: %s." % [Wars.now.capital[side], Reforms.LIST[id].name], Wars.now.prize if side == 1 else "")


## 0 if France won, 1 if Austria did, -1 while the war goes on.
func result() -> int:
	if lead != "" and will[seat()] <= 0.0:
		return 0
	if will[1] <= 0.0 or "peace" in seen:
		return 0
	if will[0] <= 0.0 or "peace_1" in seen:
		return 1
	if week >= WEEKS:
		return 0 if owner[Wars.now.prize] == 0 or will[1] < TRUCE else 1
	return -1


## True if the person at the table has won. Kassel can win a war that its friends lose.
func won() -> bool:
	if lead == "ff":
		return Banker.won(self)
	return result() == player if lead == "" else Landgrave.won(self)


func ending() -> String:
	if lead != "":
		return ("" if will[seat()] <= 0.0 else _outcome() + " ") + (Banker.fate(self) if lead == "ff" else Landgrave.fate(self))
	return _outcome() + Courts.fate(self) + Purse.fate(self)


func _outcome() -> String:
	if Wars.id == "1747":
		return Army1747.outcome(self)
	if Wars.id == "1757":
		return Army1757.outcome(self)
	if player == 1:
		return _outcome_austria()
	if "peace" in seen:
		return "Austria asked for terms, and you accepted. The Emperor signs a quick peace."
	if will[1] <= 0.0:
		return "Austria has lost the will to fight. Its envoys ask for peace."
	if will[0] <= 0.0:
		return "Paris has lost faith in the war. The Emperor gives up Germany and Italy."
	return "July is over and a truce is signed. " + ("Vienna is in French hands, so France dictates the peace." if owner[Wars.now.prize] == 0 else ("Austria is too tired to go on, and accepts hard terms." if will[1] < TRUCE else "Vienna never fell. All Europe has seen that France can be stopped."))


func _outcome_austria() -> String:
	if "peace_1" in seen:
		return "Napoleon asked for terms, and you accepted. Germany breathes out."
	if will[0] <= 0.0:
		return "Paris has lost faith in the war. Napoleon gives up Germany and Italy."
	if will[1] <= 0.0:
		return "Austria has lost the will to fight. The Emperor Francis asks for peace, and pays for it."
	return "July is over and a truce is signed. " + ("Vienna is in French hands. Napoleon dictates the peace." if owner[Wars.now.prize] == 0 else ("Vienna stands, but the country is worn out. It accepts hard terms." if will[1] < TRUCE else "Vienna never fell. All Europe has seen that Napoleon can be stopped."))


func _tell(text: String, at: String) -> void:
	news.append({"text": text, "at": at})


# --- Saving -----------------------------------------------------------------

const KEEP := ["sieges", "walls", "king", "temper", "acted", "flooded", "drowned", "stirred", "hurried", "night", "lead", "kassel", "bank", "purse", "player", "chief", "week", "will", "owner", "depots", "cut", "pending", "queue", "foes_move", "event", "seen", "later", "story", "news", "decree", "decreed", "shaken", "coming", "deeds", "refused", "promises", "broken", "laurels", "letters", "courts"]


func to_dict() -> Dictionary:
	var d := {"war": Wars.id, "armies": armies.map(func(a): return a.to_dict()), "rng_seed": rng.seed, "rng_state": rng.state}
	for k in KEEP:
		var v = get(k)
		d[k] = v.duplicate(true) if v is Dictionary or v is Array else v
	return d


static func from_dict(d: Dictionary) -> Campaign:
	use(d.get("war", "1809"))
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
