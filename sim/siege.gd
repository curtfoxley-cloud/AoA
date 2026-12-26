class_name Siege
extends RefCounted
## Fortress towns and how they fall.
##
## A fortress does not change hands when an army marches in. The army lies down in front of it, and the town keeps its owner.
## The siege goes on in every week in which the army stays:
##   guns     Heavy guns need wagons. With wagons the walls lose a part of their strength each week. Without them, field guns do little.
##   hunger   The garrison eats its stores. When they are gone, it has to give up.
##   terms    A garrison behind weak walls takes the honors of war: it marches off with its flags, and its men serve again.
##            At a breach it can be told to become prisoners. It may say no.
##   storm    The army can climb the walls at any time. That costs men, and it can fail.
##   relief   An army of the owner can attack the besiegers. They fight in front of the town with the garrison in their back.
## If the besiegers march away or are beaten, the siege is over. The walls are slowly mended.
##
## Campaign keeps the state in "sieges" (town -> {army, weeks, food, asked}) and "walls" (town -> 0..1, missing if whole).
## docs/sieges.md has the sources and says what is a guess.

const NAMES := ["", "Small fortress", "Fortress", "Great fortress"]
## town -> strength 1 to 3
const FORTS := {
	"1809": {"passau": 2, "udine": 1, "verona": 2, "villach": 1, "graz": 1, "vienna": 1, "raab": 1},
	"1747": {"lille": 3, "mons": 1, "namur": 2, "antwerp": 1, "ostend": 1, "sluis": 1, "hulst": 1, "bergen": 3, "breda": 2, "denbosch": 2, "nijmegen": 1, "venlo": 1, "maastricht": 3},
	"1757": {"magdeburg": 3, "wittenberg": 1, "dresden": 2, "glogau": 2, "schweidnitz": 2, "breslau": 2, "neisse": 2, "glatz": 1, "erfurt": 1, "eger": 1, "prague": 2, "olmutz": 3},
}
const BATTER := [0.0, 0.85, 0.42, 0.30]     # part of the walls that siege guns break in a week
const FIELD := 0.25           # the same work without heavy guns
const FOOD := [0, 4, 6, 8]    # weeks of bread in the stores
const MEN := [0, 700, 1300, 2000]           # the garrison
const WEAK := 0.45            # walls at which a garrison takes good terms
const MEND := 0.15            # walls mended in a week without a siege
const CAPTIVE := 0.55         # chance that a garrison at a breach agrees to be prisoners
const TRENCH := 0.008         # men lost each week in the trenches, for each step of strength
const SORTIE := 0.90          # worth of an army that is attacked with a garrison in its back
const GLOOM := 6.0            # morale it lacks in that battle
## How well each side's engineers dig.
const DIG := {"1809": [1.15, 0.90], "1747": [1.20, 1.0], "1757": [1.0, 0.85]}


const ENGINEERS := {"lowendal": 1.3}       # generals known for sieges


static func level(t: String) -> int:
	return FORTS[Wars.id].get(t, 0)


static func walls(c: Campaign, t: String) -> float:
	return c.walls.get(t, 1.0)


## True if an enemy army lies before this town.
static func on(c: Campaign, t: String) -> bool:
	return c.sieges.has(t)


static func army(c: Campaign, t: String) -> CampaignArmy:
	return c.armies[c.sieges[t].army]


## The town this army besieges, or "".
static func of(c: Campaign, a: CampaignArmy) -> String:
	return a.at if c.sieges.has(a.at) and army(c, a.at) == a else ""


## An army arrives before a hostile fortress. Returns false if the town is an open one.
static func begin(c: Campaign, a: CampaignArmy, t: String) -> bool:
	if level(t) == 0:
		return false
	c.sieges[t] = {"army": c.armies.find(a), "weeks": 0, "food": FOOD[level(t)], "asked": -1}
	c._tell("%s besieges %s." % [a.who(), Campaign.TOWNS[t].name], t)
	return true


## Ends every siege whose army is no longer there.
static func tidy(c: Campaign) -> void:
	for t in c.sieges.keys():
		var a := army(c, t)
		if a.at != t or a.side == c.owner[t]:
			c.sieges.erase(t)
			c._tell("%s is free again." % Campaign.TOWNS[t].name, t)


## Wagons bring heavy guns only by road.
static func has_guns(c: Campaign, t: String) -> bool:
	return c.wagons_reach(army(c, t))


## The part of the walls that this army breaks in a week.
static func pace(c: Campaign, a: CampaignArmy, t: String, guns: bool) -> float:
	var full := 0
	var men := 0
	for r in a.regiments:
		if r.arm == Formations.Arm.ARTILLERY:
			full += r.full
			men += r.men
	var gunners := float(men) / maxi(1, full)
	return BATTER[level(t)] * DIG[Wars.id][a.side] * (1.0 if guns else FIELD) * (0.6 + 0.4 * gunners) * ENGINEERS.get(a.general.get("id", ""), 1.0)


## Weeks until the garrison is likely to take terms, if this army sits down now.
static func weeks_left(c: Campaign, a: CampaignArmy, t: String) -> int:
	var going := of(c, a) == t
	var guns: bool = c.wagons_reach(a) if going else c.could_reach(a, t)
	var dig := ceili(maxf(0.0, walls(c, t) - WEAK) / maxf(0.01, pace(c, a, t, guns)) - 0.001)
	if level(t) > 1 and (not going or c.sieges[t].weeks == 0) and dig > 0:
		dig += 1                  # the first week goes into the first trench
	return maxi(0, mini(dig, c.sieges[t].food if going else FOOD[level(t)]))


## Weeks that an order allows on top, because a fortress stands in the way.
static func extra(c: Campaign, towns: Array) -> int:
	var n := 0
	for t in towns:
		if c.owner[t] != c.player and not of_army(c, t):
			n = maxi(n, [0, 1, 3, 4][level(t)])
	return n


static func of_army(c: Campaign, t: String) -> bool:
	return on(c, t) and walls(c, t) < WEAK


# --- The week ---------------------------------------------------------------

static func week(c: Campaign) -> void:
	tidy(c)
	for t in c.walls.keys():
		if not on(c, t):
			c.walls[t] = c.walls[t] + MEND
			if c.walls[t] >= 1.0:
				c.walls.erase(t)
	for t in c.sieges.keys():
		var s: Dictionary = c.sieges[t]
		var a := army(c, t)
		var guns := has_guns(c, t)
		var before := walls(c, t)
		if s.weeks > 0 or level(t) == 1:
			c.walls[t] = maxf(0.0, before - pace(c, a, t, guns))
			a.thin(TRENCH * level(t) * (1.0 if guns else 0.4))
		s.weeks += 1
		s.food = maxi(0, s.food - 1)
		if before > 0.0 and walls(c, t) <= 0.0:
			c._tell("The guns have opened a breach at %s." % Campaign.TOWNS[t].name, t)


# --- The end of a siege -----------------------------------------------------

## True if the garrison would march off with the honors of war.
static func yields(c: Campaign, t: String) -> bool:
	return walls(c, t) <= WEAK or c.sieges[t].food <= 0


## True if the garrison can be told to become prisoners. It answers once a week.
static func can_demand(c: Campaign, t: String) -> bool:
	return (walls(c, t) <= 0.0 or c.sieges[t].food <= 0) and c.sieges[t].asked != c.week


static func honors(c: Campaign, t: String) -> String:
	return open_gates(c, t) if on(c, t) and yields(c, t) else ""


static func open_gates(c: Campaign, t: String) -> String:
	var a := army(c, t)
	var n := _go_free(c, t)
	_fall(c, a, t)
	return "%s opens its gates. The garrison marches off with its flags and its drums. %d of its men will serve again." % [Campaign.TOWNS[t].name, n]


## The free men of the garrison join the nearest army of their side.
static func _go_free(c: Campaign, t: String) -> int:
	var n := roundi(MEN[level(t)] * 0.25)
	var near := c.side_armies(c.owner[t]).filter(func(x): return x.at != "")
	if near.is_empty():
		return 0
	near.sort_custom(func(x, y): return Campaign.distance(x.at, t) < Campaign.distance(y.at, t))
	near[0].recruits += n
	return n


static func demand(c: Campaign, t: String) -> String:
	if not on(c, t) or not can_demand(c, t):
		return ""
	var name: String = Campaign.TOWNS[t].name
	if c.rng.randf() >= CAPTIVE:
		c.sieges[t].asked = c.week
		return "The governor of %s says no. His men have nothing to lose now, and they go back to the walls." % name
	var a := army(c, t)
	c._shake(c.owner[t], -2.0 * level(t))
	_fall(c, a, t)
	return "The garrison of %s lays down its arms. Its flags go home with a courier." % name


## Chance that a storm succeeds.
static func chance(c: Campaign, a: CampaignArmy, t: String) -> float:
	var hold: float = MEN[level(t)] * (0.55 + 3.2 * walls(c, t)) * (0.6 if on(c, t) and c.sieges[t].food <= 0 else 1.0)
	var p := a.power()
	return clampf(p * p / (p * p + hold * hold), 0.03, 0.95)


## Part of the army that falls in a storm.
static func price(c: Campaign, t: String) -> float:
	return 0.05 + 0.025 * level(t) + 0.13 * walls(c, t)


static func can_storm(c: Campaign, t: String) -> bool:
	return on(c, t) and army(c, t).steps == 0 and c.pending.is_empty()


## Climbs the walls. Returns {won, lost, at}.
static func storm(c: Campaign, t: String) -> Dictionary:
	if not can_storm(c, t):
		return {}
	var a := army(c, t)
	var won := c.rng.randf() < chance(c, a, t)
	var share := price(c, t) * (0.8 if won else 1.35) * c.rng.randf_range(0.8, 1.2)
	var before := a.men()
	a.settle()
	for r in a.regiments:
		# The foot goes up the ladders. Horse and guns watch.
		var part: float = share * (1.35 if r.arm <= Formations.Arm.LIGHT_INFANTRY else 0.25)
		var n := int(r.men * minf(0.8, part))
		r.men -= n
		r.lost += n
		if won and r.arm <= Formations.Arm.LIGHT_INFANTRY:
			r.xp = minf(0.97, r.xp + 0.02)
	var lost := before - a.men()
	a.steps = 2
	var name: String = Campaign.TOWNS[t].name
	if won:
		c.story.append("%s, %s. %s stormed the town and lost %d men." % [name, c.date(), a.who(), lost])
		c._shake(c.owner[t], -1.5 * level(t))
		_fall(c, a, t)
	else:
		c.story.append("%s, %s. %s stormed the walls and was thrown back. It lost %d men." % [name, c.date(), a.who(), lost])
		c._shake(a.side, -3.0)
		c._tell("The storm of %s has failed." % name, t)
	return {"won": won, "lost": lost, "at": t, "army": c.armies.find(a)}


## After a storm the soldiers want the town. The commander stops them or looks away.
static func sack(c: Campaign, i: int, let: bool) -> String:
	var a: CampaignArmy = c.armies[i]
	if let:
		a.recruits += 140
		a.share_out()
		c.shift_will(1 - a.side, 5.0)
		return "The town burns for two days. The army gets 140 recruits who heard of the plunder. All Europe hears of the rest, and %s gains 5 will." % Campaign.LAND[1 - a.side].replace("The ", "the ")
	for r in a.regiments:
		r.xp = maxf(0.1, r.xp - 0.01)
	c.shift_will(a.side, 3.0)
	return "Officers stand at the church doors with drawn swords. The men grumble and learn nothing good from it. %s gains 3 will." % Campaign.LAND[a.side]


static func _fall(c: Campaign, a: CampaignArmy, t: String) -> void:
	a.steps = 2
	c.sieges.erase(t)
	c.walls[t] = maxf(0.2, walls(c, t))
	if c.owner[t] == c.player and c.lead == "":
		c.laurels.append([t, "lost"])
	c.take(t, a.side)
	c._tell("%s has taken %s." % [a.who(), Campaign.TOWNS[t].name], t)
	Landgrave.took(c, a, t)
	c.check_orders()


# --- The computer -----------------------------------------------------------

## What a general does with his siege this week, once he has decided to stay.
static func mind(c: Campaign, a: CampaignArmy) -> void:
	var t := of(c, a)
	if t == "" or a.steps > 0:
		return
	if yields(c, t):
		# A general in a hurry takes the town as soon as he can get it.
		if can_demand(c, t) and not _in_danger(c, a) and c.rng.randf() < 0.5:
			demand(c, t)
		else:
			honors(c, t)
	elif chance(c, a, t) > 0.72 and (Campaign.WEEKS - c.week <= weeks_left(c, a, t) or (a.strength() > 0.8 and price(c, t) < 0.12)):
		storm(c, t)


static func _in_danger(c: Campaign, a: CampaignArmy) -> bool:
	return Campaign.neighbors(a.at).any(func(n):
		var e := c.army_at(n)
		return e != null and e.side != a.side)
