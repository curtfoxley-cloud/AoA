class_name Banker
extends RefCounted
## The free city of Frankfurt as the player's state: silver, neutrality, and a few hundred men to guard both.
##
## The player leads no side. Three numbers matter:
##   gold      the city's chest, in thousands of gulden
##   liberty   Campaign holds it as will[SEAT]. It falls when one side is far ahead, and when the city lends to one side only.
##             At 0 the stronger army marches in, and the war is lost.
##   wealth    the chest and all good debts. The player wins with GOAL of it and at least FREE liberty.
##
## Four courts borrow. The silver travels by wagon, one road a week, and gives the borrower's armies recruits and will when it
## arrives. So a loan to the weaker side keeps the balance, and it is also the loan that may never come back.
## Calling a loan in brings part of the money home at once and hurts the borrower. That is how a bank stops a winner.
##
## Free companies hunt the wagons. A train without the city's corps is simply lost. If the corps stands with it, there is a
## battle: the raiders are an army of side 0 and state "raid", which stands on the map only while the battle waits.
## The corps has side 1 for the battle, but no other army sees it. See Campaign.roams().
##
## Campaign holds the state in "bank". docs/frankfurt.md has the sources and the guesses.

const SEAT := 2
const START := 260
const GOAL := 430
const LIBERTY := 70.0
const FREE := 40.0            # liberty needed at the end
const TERM := 6
const SUMS := [40, 80, 120]
const LIMIT := 240            # the most that one court may owe
const FAIR := 11              # tolls and fees each week
const UPKEEP := 1             # each week for a regiment
const BARRELS := 6            # price of hiding silver among the herrings
const HIDDEN := 0.3           # how often raiders still find it
const MORE := 1.4             # what "ask for more" asks for
const RAID := 0.11            # chance each week that raiders find a train
const NEAR := 0.07            # added when an enemy of the borrower stands one road away
const SHOW := 1.9             # soldiers around a wagon tell everyone what is in it
const LEAST_TRUST := 25.0
const AHEAD := 18.0           # a lead in will that the city can live with
const TILT := 130             # so much more owed by one side than by the other looks like taking sides
const GIFT := [30, 8]         # price, liberty
const COMPANY := [20, 220]    # price, men
const REST := 3
const CALLED := 0.8           # share of a loan that comes back when it is called in
const WILL := 0.07            # will for each thousand that arrives, or is called in
const MEN := 7.0              # recruits for each thousand
const GOOD := 0.95            # what a debt is worth while the borrower stands
const POOR := 0.15            # and after it has lost

## rate: interest for the whole loan, in a hundred. town: where the paymaster waits. late: chance of a late payment in a good week.
const COURTS := {
	"gb": {"name": "London", "side": 1, "rate": 20, "town": "eindhoven", "late": 0.0, "trust": 60.0,
		"text": "Pays little and pays on the day. Its paymaster waits in Eindhoven."},
	"nl": {"name": "The Hague", "side": 1, "rate": 27, "town": "denbosch", "late": 0.06, "trust": 60.0,
		"text": "Seven provinces must agree on every payment. The money goes to Den Bosch."},
	"ao": {"name": "Vienna", "side": 1, "rate": 40, "town": "maastricht", "late": 0.22, "trust": 60.0,
		"text": "The Empress offers high interest and a fine letter. The payments come when they come."},
	"fo": {"name": "Versailles", "side": 0, "rate": 30, "town": "namur", "late": 0.08, "trust": 60.0,
		"text": "Borrows more than all the others and hates to be reminded. The money goes to Namur."},
}

const SIZE := 0.55            # of a regiment of the city, against one of a great army
const CORPS := {"name": "Captain Holzhausen", "text": "An invented captain from an old family of the city. He has escorted merchants to the fair for twenty years and has never lost a bale.",
	"trait": ["Knows every inn", "His regiments march a little faster."], "boons": {"march": 1.05},
	"men": [["First Battalion", 0, "ff_line", 0.50], ["Second Battalion", 0, "ff_line", 0.46], ["Hired Swiss", 0, "ff_line", 0.62],
		["City Foresters", 1, "ff_light", 0.56], ["Geleitreiter", 2, "ff_heavy", 0.60], ["Town Guns", 4, "ff_gun", 0.52]]}

## Who hunts the silver. Against trains for the allies ride Frenchmen, and the other way round.
const RAIDERS := [
	{"title": "Croat raiders", "name": "Captain Novak", "coats": ["ao_light", "ao_hussar", "ao_line"], "house": 1},
	{"title": "Free company", "name": "Captain Delorme", "coats": ["fo_light", "fo_hussar", "fo_line"], "house": 0},
]


static func begin(c: Campaign) -> void:
	c.lead = "ff"
	c.will.append(LIBERTY)
	c.decree.append({})
	c.decreed.append([])
	c.shaken.append(0)
	c.bank = {"gold": START, "loans": [], "trains": [], "trust": {}, "cold": {}, "gave": -9, "hired": -9, "moved": false, "prey": -1, "next": 1, "lost": 0}
	for b in COURTS:
		c.bank.trust[b] = COURTS[b].trust


static func corps(c: Campaign) -> CampaignArmy:
	for a in c.armies:
		if a.state == "ff":
			return a
	return null


static func band(c: Campaign) -> CampaignArmy:
	for a in c.armies:
		if a.state == "raid":
			return a
	return null


# --- The sums ---------------------------------------------------------------

static func owed(c: Campaign, court: String) -> int:
	var n := 0
	for l in c.bank.loans + c.bank.trains:
		if l.court == court:
			n += l.owed
	return n


## What the allies owe the city, less what France owes.
static func tilt(c: Campaign) -> int:
	var n := 0
	for b in COURTS:
		n += owed(c, b) * (1 if COURTS[b].side == 1 else -1)
	return n


## Which side is ahead, and by how much: above 0 it is France.
static func ahead(c: Campaign) -> float:
	return c.will[0] - c.will[1]


## What liberty does this week: [[text, change], ...].
static func winds(c: Campaign) -> Array:
	var out := []
	var gap := absf(ahead(c))
	if gap > AHEAD:
		out.append(["%s far ahead in the war" % ("France is" if ahead(c) > 0.0 else "The allies are"), -minf(6.0, (gap - AHEAD) * 0.09)])
	else:
		out.append(["Neither side is far ahead", 0.8])
	var t := tilt(c)
	if absi(t) > TILT:
		out.append(["You lend mostly to %s" % ("the allies" if t > 0 else "France"), -minf(4.0, (absi(t) - TILT) * 0.018)])
	elif owed(c, "fo") > 0 and t + owed(c, "fo") > 0:
		out.append(["You lend to both sides", 0.6])
	if "ff_walls" in c.decreed[SEAT]:
		out.append(["Guns on the walls", 0.5])
	return out


static func bills(c: Campaign) -> Array:
	var out := []
	for l in c.bank.loans:
		out.append(["%s, %d week%s left" % [COURTS[l.court].name, l.left, "" if l.left == 1 else "s"], part(l)])
	out.append(["Tolls and fees of the city", tolls(c)])
	out.append(["Pay for the corps", -UPKEEP * corps(c).regiments.size()])
	return out


static func tolls(c: Campaign) -> int:
	return FAIR + (5 if "ff_exchange" in c.decreed[SEAT] else 0)


static func weekly(c: Campaign) -> int:
	return bills(c).reduce(func(n, b): return n + b[1], 0)


static func part(l: Dictionary) -> int:
	return ceili(l.owed / float(maxi(1, l.left)))


static func broken(c: Campaign, side: int) -> bool:
	return c.will[side] <= 0.0 or (c.result() == 1 - side and c.week < Campaign.WEEKS)


## The chest and what the debts are worth today.
static func wealth(c: Campaign) -> int:
	var n: float = c.bank.gold
	for l in c.bank.loans:
		n += l.owed * (POOR if broken(c, COURTS[l.court].side) else GOOD)
	for t in c.bank.trains:
		n += t.sum
	return roundi(n)


static func won(c: Campaign) -> bool:
	return c.will[SEAT] >= FREE and wealth(c) >= GOAL


# --- Loans ------------------------------------------------------------------

## Interest for a loan today, in a hundred. A court that is losing pays more.
static func rate(c: Campaign, court: String) -> int:
	var b: Dictionary = COURTS[court]
	return roundi(b.rate + clampf((70.0 - c.will[b.side]) * 0.35, 0.0, 16.0) + (3 if "ff_ledgers" in c.decreed[SEAT] else 0))


## Why this court does not borrow now, or "".
static func block(c: Campaign, court: String, sum := 0) -> String:
	if c.bank.trust[court] < LEAST_TRUST:
		return "It does not trust you"
	if c.bank.cold.get(court, 0) > c.week:
		return "Its envoy has left. He is back on %s" % c.date(c.bank.cold[court]).get_slice(" 1", 0)
	if target(c, court) == "":
		return "No road leads to its paymaster"
	if owed(c, court) + maxi(sum, SUMS[0]) > LIMIT:
		return "It owes you enough"
	if c.bank.gold < maxi(sum, SUMS[0]):
		return "Too little silver in the chest"
	return ""


## Chance that a court agrees to pay more.
static func nerve(c: Campaign, court: String) -> float:
	return clampf(0.30 + (72.0 - c.will[COURTS[court].side]) * 0.012 + (c.bank.trust[court] - 50.0) * 0.004, 0.05, 0.9)


## The town the silver goes to: the paymaster's own, or the nearest town that side still holds.
static func target(c: Campaign, court: String) -> String:
	var b: Dictionary = COURTS[court]
	if c.owner[b.town] == b.side:
		return b.town
	var towns := Campaign.TOWNS.keys().filter(func(t): return c.owner[t] == b.side)
	if towns.is_empty():
		return ""
	towns.sort_custom(func(x, y): return Campaign.distance("frankfurt", x) < Campaign.distance("frankfurt", y))
	return towns[0]


## The next town on the way.
static func next_town(from: String, to: String) -> String:
	for n in Campaign.neighbors(from):
		if Campaign.distance(n, to) < Campaign.distance(from, to):
			return n
	return to


## how: "plain", "barrels" or "more". Returns "signed", "refused" or "".
static func lend(c: Campaign, court: String, sum: int, how := "plain") -> String:
	if block(c, court, sum) != "" or c.result() >= 0 or (how == "barrels" and c.bank.gold < sum + BARRELS):
		return ""
	var r := float(rate(c, court))
	if how == "more":
		if c.rng.randf() >= nerve(c, court):
			c.bank.cold[court] = c.week + 2
			trust(c, court, -4.0)
			return "refused"
		r *= MORE
	c.bank.gold -= sum + (BARRELS if how == "barrels" else 0)
	c.bank.trains.append({"id": c.bank.next, "court": court, "sum": sum, "owed": roundi(sum * (1.0 + r / 100.0)), "at": "frankfurt", "to": target(c, court), "hidden": how == "barrels"})
	c.bank.next += 1
	# Nobody likes to see the silver go to the other camp.
	for b in COURTS:
		if COURTS[b].side != COURTS[court].side:
			trust(c, b, -sum * 0.03)
	c._tell("%d,000 gulden are on the road to %s." % [sum, COURTS[court].name], "frankfurt")
	return "signed"


static func called(l: Dictionary) -> int:
	return roundi(l.owed * CALLED)


static func can_call(c: Campaign, l: Dictionary) -> bool:
	return c.will[COURTS[l.court].side] >= 20.0


## Calls a loan in. Most of it comes back at once, and the borrower feels it at the front.
static func call_in(c: Campaign, i: int) -> bool:
	if i < 0 or i >= c.bank.loans.size() or not can_call(c, c.bank.loans[i]) or c.result() >= 0:
		return false
	var l: Dictionary = c.bank.loans[i]
	c.bank.loans.erase(l)
	c.bank.gold += called(l)
	c.shift_will(COURTS[l.court].side, -shock(l))
	for a in clients(c, l.court):
		a.unplan()
		a.recruits = maxi(0, a.recruits - int(l.owed * 1.5))
		a.share_out()
	trust(c, l.court, -25.0)
	c._tell("You called in the loan to %s. Its army waits for its pay." % COURTS[l.court].name, "")
	return true


## The will a borrower loses when its loan is called in.
static func shock(l: Dictionary) -> float:
	return snappedf(3.0 + l.owed * WILL, 0.5)


static func clients(c: Campaign, court: String) -> Array:
	return c.armies.filter(func(a): return a.state == court)


static func trust(c: Campaign, court: String, by: float) -> void:
	c.bank.trust[court] = clampf(c.bank.trust[court] + by, 0.0, 100.0)


# --- The city ---------------------------------------------------------------

static func can_give(c: Campaign) -> bool:
	return c.week - c.bank.gave >= REST and c.bank.gold >= GIFT[0] and c.will[SEAT] < 100.0


static func give(c: Campaign) -> bool:
	if not can_give(c):
		return false
	c.bank.gave = c.week
	c.bank.gold -= GIFT[0]
	c.shift_will(SEAT, GIFT[1])
	return true


static func can_hire(c: Campaign) -> bool:
	return c.week - c.bank.hired >= REST and c.bank.gold >= COMPANY[0]


static func hire(c: Campaign) -> bool:
	if not can_hire(c):
		return false
	c.bank.hired = c.week
	c.bank.gold -= COMPANY[0]
	var a := corps(c)
	a.unplan()
	a.recruits += COMPANY[1]
	a.share_out()
	return true


# --- The road ---------------------------------------------------------------

static func chance(c: Campaign, t: Dictionary) -> float:
	var x: float = RAID + t.sum * 0.0006
	var foe: int = 1 - COURTS[t.court].side
	for n in Campaign.neighbors(t.at) + [t.at]:
		var e := c.army_at(n)
		if e and e.side == foe:
			x += NEAR
			break
	if "ff_passes" in c.decreed[SEAT]:
		x *= 0.75
	if t.at == corps(c).at:
		x *= SHOW
	return minf(0.9, x * (HIDDEN if t.hidden else 1.0))


## Moves every train one road, and the corps with the train it stands beside. Then the raiders come.
## Returns a step for the map if a battle waits, or {}.
static func road(c: Campaign) -> Dictionary:
	if c.bank.is_empty() or c.bank.moved:
		return {}
	c.bank.moved = true
	var a := corps(c)
	var with := {}
	for t in c.bank.trains:
		if t.at == a.at and a.steps == 0 and (with.is_empty() or t.sum > with.sum):
			with = t
	var prey := {}
	var from := ""
	var moves := []
	for t in c.bank.trains.duplicate():
		var was: String = t.at
		# The war may have moved the paymaster.
		if c.owner[t.to] != COURTS[t.court].side:
			t.to = target(c, t.court) if target(c, t.court) != "" else t.to
		moves.append([t, was])
		t.at = next_town(t.at, t.to) if t.at != t.to else t.at
	if not with.is_empty():
		a.at = with.at
	for x in moves:
		var t: Dictionary = x[0]
		var was: String = x[1]
		var guarded: bool = t.at == a.at
		if c.rng.randf() >= chance(c, t):
			continue
		if not guarded:
			_robbed(c, t)
		elif prey.is_empty():
			prey = t
			from = was if was != t.at else Campaign.neighbors(t.at)[0]
	if prey.is_empty():
		return {}
	var b := band(c)
	_muster(c, b, 1 - COURTS[prey.court].side)
	b.at = ""
	c.bank.prey = prey.id
	c.pending = {"att": c.armies.find(b), "def": c.armies.find(a), "at": prey.at, "from": from}
	return {"army": c.armies.find(b), "from": from, "to": prey.at, "did": "battle"}


static func train(c: Campaign, id: int) -> Dictionary:
	for t in c.bank.trains:
		if t.id == id:
			return t
	return {}


static func _robbed(c: Campaign, t: Dictionary) -> void:
	c.bank.trains.erase(t)
	c.bank.lost += t.sum
	trust(c, t.court, -5.0)
	c._tell("Raiders took %d,000 gulden near %s. The silver was for %s." % [t.sum, Campaign.TOWNS[t.at].name, COURTS[t.court].name], t.at)


## A new band for each raid. The bands grow with the war.
static func _muster(c: Campaign, b: CampaignArmy, side: int) -> void:
	var k: Dictionary = RAIDERS[0 if side == 1 else 1]
	b.regiments.clear()
	b.house = k.house
	b.title = k.title
	b.general = {"id": "raider", "name": k.name, "text": "He is paid by the wagon.", "traits": [["Born to the saddle", "His regiments march a little faster.", {"march": 1.05}]], "horse_boons": {}}
	var size := SIZE * (1.02 + 0.014 * c.week + c.rng.randf_range(-0.12, 0.12))
	for r in [["First company", 1, 0, 0.56], ["Second company", 1, 0, 0.52], ["Deserters", 0, 2, 0.42], ["Volunteers", 0, 2, 0.46], ["Hussars", 2 + 1, 1, 0.58]]:
		b._raise(r[0], r[1], k.coats[r[2]], r[3])
		b.regiments[-1].colonel = {}
		b.regiments[-1].full = int(b.regiments[-1].full * size)
		b.regiments[-1].men = b.regiments[-1].full
	b.recruits = 0
	b.tired = 0
	b.hungry = 0


## True if the battle that waits is about silver.
static func raided(c: Campaign) -> bool:
	return not c.bank.is_empty() and not c.pending.is_empty() and c.attacker().state == "raid"


static func settle(c: Campaign, winner: int, lost: Array, rows: Array) -> Dictionary:
	var a := corps(c)
	var t := train(c, c.bank.prey)
	var at: String = c.pending.at
	c.pending = {}
	c.bank.prey = -1
	a.steps = 2
	a.fight = {"week": c.week, "won": winner == 1, "stood": winner == 1}
	var where := at
	if winner == 1:
		a.wins += 1
		c.shift_will(SEAT, 3.0)
		trust(c, t.court, 5.0)
		c._tell("The silver for %s is safe." % COURTS[t.court].name, at)
	else:
		_robbed(c, t)
		c.shift_will(SEAT, -4.0)
		where = "frankfurt" if a.strength() < 0.25 else at
		a.at = where
	a.share_out()
	var foe := band(c)
	var text := "%s, %s. %s %s %s. We lost %d men, the raiders %d." % [Campaign.TOWNS[at].name, c.date(), a.who(), "beat" if winner == 1 else "lost to", foe.named(), lost[1], lost[0]]
	c.story.append(text)
	return {"winner": winner, "lost": lost, "rows": rows, "retreat": "", "loser": "", "at": at,
		"after": "The silver is safe." if winner == 1 else "%d,000 gulden are gone.%s" % [t.sum, " What is left of the corps rides home." if where == "frankfurt" else ""]}


## The captain hands over the wagons, and nobody gets hurt.
static func give_up(c: Campaign) -> void:
	_robbed(c, train(c, c.bank.prey))
	c.pending = {}
	c.bank.prey = -1
	corps(c).steps = 2
	c.shift_will(SEAT, -2.0)


# --- The week ---------------------------------------------------------------

static func week(c: Campaign) -> void:
	if c.bank.is_empty():
		return
	c.bank.moved = false
	for w in winds(c):
		c.shift_will(SEAT, w[1])
	c.bank.gold += tolls(c) - UPKEEP * corps(c).regiments.size()
	c.bank.gold = maxi(0, c.bank.gold)
	for l in c.bank.loans.duplicate():
		_collect(c, l)
	for t in c.bank.trains.duplicate():
		if t.at == t.to:
			_arrive(c, t)
	_care(c)


## Whether a payment comes this week: the chance that it does not.
static func late(c: Campaign, court: String) -> float:
	var b: Dictionary = COURTS[court]
	var w: float = c.will[b.side]
	return 1.0 if w < 15.0 else clampf(b.late + maxf(0.0, 50.0 - w) * 0.014, 0.0, 0.9)


static func _collect(c: Campaign, l: Dictionary) -> void:
	if c.rng.randf() < late(c, l.court):
		l.owed += ceili(part(l) * 0.1)
		l.late += 1
		c._tell("%s has not paid this week. It sends its regrets." % COURTS[l.court].name, "")
		return
	var n := part(l)
	c.bank.gold += n
	l.owed -= n
	l.left -= 1
	if l.owed <= 0 or l.left <= 0:
		c.bank.loans.erase(l)
		trust(c, l.court, 6.0)
		c._tell("%s has paid its loan back." % COURTS[l.court].name, "")


static func _arrive(c: Campaign, t: Dictionary) -> void:
	c.bank.trains.erase(t)
	c.bank.loans.append({"court": t.court, "sum": t.sum, "owed": t.owed, "left": TERM, "late": 0})
	var b: Dictionary = COURTS[t.court]
	trust(c, t.court, 6.0)
	c.shift_will(b.side, t.sum * WILL)
	var them := clients(c, t.court)
	for a: CampaignArmy in them:
		a.unplan()
		a.recruits += int(t.sum * MEN / them.size())
		a.share_out()
	c._tell("%d,000 gulden have reached %s. %s fills its ranks." % [t.sum, Campaign.TOWNS[t.at].name, b.name], t.at)


## The corps lives on the city's money, wherever it stands.
static func _care(c: Campaign) -> void:
	var a := corps(c)
	a.recruits += 35
	if a.steps == 0:
		for r in a.regiments:
			r.xp += maxf(0.0, 0.5 - r.xp) * 0.08
		c._drill(a)
	a.tired = maxi(0, a.tired - 1)
	a.hungry = 0
	a.steps = 0
	a.settle_recruits()


## Effects of events that only the bank knows.
static func apply(c: Campaign, v: Dictionary) -> String:
	var said := []
	for k in v:
		match k:
			"trust":
				for b in v.trust:
					trust(c, b, v.trust[b])
					said.append("%s trusts you %s." % [COURTS[b].name, "more" if v.trust[b] > 0 else "less"])
			"allies", "france":
				var side := 1 if k == "allies" else 0
				c.shift_will(side, v[k])
				said.append("%s %s heart." % ["The allies" if side == 1 else "France", ("take" if side == 1 else "takes") if v[k] > 0 else ("lose" if side == 1 else "loses")])
	return " ".join(said)


static func fate(c: Campaign) -> String:
	if c.will[SEAT] <= 0.0:
		return "%s march through the gate at noon, with a drum. The commissary asks for the keys to the chest. Frankfurt is still called a free city." % ("The French" if ahead(c) > 0.0 else "The allies")
	var sums := " The city is worth %d,000 gulden, and its liberty stands at %d." % [wealth(c), ceili(c.will[SEAT])]
	var rich := wealth(c) >= GOAL
	if rich and c.will[SEAT] >= FREE:
		return "Nobody won much, and everybody owes you. The guns on the walls were never fired." + sums
	if rich:
		return "The chest is full, and too many generals know it. The city buys its safety for the next ten years." + sums
	return ("The city is free, and its chest is thin. The council would like to see your books." if c.will[SEAT] >= FREE else "The chest is thin, and the city has few friends left.") + sums
