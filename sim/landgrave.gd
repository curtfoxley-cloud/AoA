class_name Landgrave
extends RefCounted
## Hesse-Kassel as the player's state: a small, fine army that is rented out by the regiment.
##
## The player leads one Hessian corps on the map. The computer leads the other allied armies. Three numbers matter:
##   gold      the war chest, in thousands of thalers
##   patience  of the people at home. Campaign holds it as will[SEAT]. Every dead man and every levy costs some. At 0 the war is lost.
##   men       of all Hessian regiments, against their full strength
## The player wins with a chest of GOAL and WHOLE of the men, whoever wins the war.
##
## A contract takes a regiment out of the corps and puts it into the army of a buyer for TERM weeks. The buyer pays a levy at
## once, then each week, and blood money for the dead. The regiment comes back with what it has learned, and with fewer men.
## Prices rise when the buyer's army is weak or its war goes badly.
## Versailles buys too. A secret clause keeps Hessians from fighting Hessians: those in French pay stay out of such a battle.
## Each week the deal may come to light.
##
## Campaign holds the state in "kassel". docs/kassel.md has the sources and the guesses.

const SEAT := 2               # place of Kassel in will, decree and decreed
const START := 40
const GOAL := 500
const WHOLE := 0.65
const TERM := 8
const KEEP_BACK := 4          # the corps never gets smaller than this
const FULL_CORPS := 5         # London pays its subsidy only for a corps of this size
const SUBSIDY := 12
const UPKEEP := 2             # each week for a regiment that nobody rents
const BLOOD := 0.05           # for one dead man in foreign pay
const HOSTED := 2
const RECRUITS := 45          # each week, from the cantons
const LEVY := [12, 5, 300]    # price, patience, men
const RELIEF := [40, 8]       # price, patience
const REST := 3               # weeks between two levies, or two gifts to the taxpayers
const GRIEF := 0.018          # patience lost for one dead man
const CALM := 0.8             # patience that comes back each week
const LEAST_TRUST := 25.0
const MORE := 1.33            # what "ask for more" asks for
const PRIZE := 15             # London's gift for a battle the corps wins
const SPOILS := 2             # thalers for each point of worth of a town the corps takes
const PEACE := 0.5            # share of the weekly pay that still comes if peace comes early
const RUIN := 100             # what a French victory costs
const FOUND := 0.16           # chance each week that a French contract comes to light

## rate: against the base price. armies: where the regiment goes. note: pays nothing now, and a promise for later.
const BUYERS := {
	"gb": {"name": "London", "army": ["cumberland"], "rate": 1.0, "trust": 65.0,
		"text": "Pays on the day. It has rented Hessians since the days of King William."},
	"nl": {"name": "The Hague", "army": ["waldeck", "schwartzenberg"], "rate": 1.12, "trust": 60.0,
		"text": "Pays more than London, but late when the war goes badly."},
	"ao": {"name": "Vienna", "army": ["batthyany"], "rate": 1.7, "trust": 60.0, "note": true,
		"text": "Has no money. It writes a note that is worth more, and worth nothing if France wins."},
	"fo": {"name": "Versailles", "army": ["saxe"], "rate": 1.4, "trust": 50.0, "secret": true,
		"text": "Pays best, and in secret. If the allies find out, London stops its subsidy and all three trust you less."},
}

## Regiments: arm, uniform, experience, and the base price of a contract: at once, and each week.
const CORPS := {
	"mansbach": {"name": "Mansbach", "arm": 0, "uniform": "hk_line", "xp": 0.72, "levy": 26, "pay": 5, "text": "It fought almost to the last man at Rocoux in 1746. New men now carry its name."},
	"donop": {"name": "Donop", "arm": 0, "uniform": "hk_line", "xp": 0.66, "levy": 24, "pay": 5, "text": "Tall men, tight coats and three shots a minute."},
	"maximilian": {"name": "Prinz Maximilian", "arm": 0, "uniform": "hk_line", "xp": 0.62, "levy": 22, "pay": 4, "text": "You gave it to your brother. He asks after it in every letter."},
	"grenadiers": {"name": "Hessian Grenadiers", "arm": 0, "uniform": "hk_line", "xp": 0.80, "levy": 36, "pay": 7, "text": "The best men of every regiment. Every envoy asks for them first."},
	"isenburg": {"name": "Isenburg", "arm": 0, "uniform": "hk_line", "xp": 0.58, "levy": 20, "pay": 4, "text": "Farmers' sons from the hills. They march well and complain well."},
	"kanitz": {"name": "Kanitz", "arm": 0, "uniform": "hk_line", "xp": 0.54, "levy": 18, "pay": 4, "text": "The youngest regiment. Its drums are older than its drummers."},
	"jager": {"name": "Hessian Jäger", "arm": 1, "uniform": "hk_light", "xp": 0.70, "levy": 24, "pay": 5, "text": "Foresters with their own rifles. They know what a deer hears."},
	"dragoons": {"name": "Prinz Friedrich Dragoons", "arm": 2, "uniform": "hk_heavy", "xp": 0.66, "levy": 32, "pay": 7, "text": "Heavy men on heavy horses. They eat a great deal."},
	"horse": {"name": "Leib-Regiment Horse", "arm": 2, "uniform": "hk_heavy", "xp": 0.62, "levy": 30, "pay": 6, "text": "Your own regiment of horse. The colonel would rather not be rented."},
	"guns": {"name": "Hessian Battery", "arm": 4, "uniform": "hk_gun", "xp": 0.62, "levy": 26, "pay": 5, "text": "Good guns, cast in Kassel. The gunners come from the same street."},
}


static func begin(c: Campaign) -> void:
	c.lead = "hk"
	c.will.append(100.0)
	c.decree.append({})
	c.decreed.append([])
	c.shaken.append(0)
	c.kassel = {"gold": START, "deals": [], "notes": 0, "trust": {}, "cold": {}, "subsidy": 0, "levied": -9, "relieved": -9, "seen": {}, "exposed": false}
	for b in BUYERS:
		c.kassel.trust[b] = BUYERS[b].trust
	for r in corps(c).regiments:
		c.kassel.seen[r.kassel] = 0


static func corps(c: Campaign) -> CampaignArmy:
	for a in c.armies:
		if a.state == "hk":
			return a
	return null


# --- The sums ---------------------------------------------------------------

## What this week brings and takes: [[text, sum], ...].
static func bills(c: Campaign) -> Array:
	var out := []
	for h in c.kassel.deals:
		if h.here and not BUYERS[h.buyer].has("note"):
			out.append(["%s, for %s" % [BUYERS[h.buyer].name, CORPS[h.id].name], h.pay])
	out.append(["London's subsidy", subsidy(c)])
	out.append(["Bread and pay for the corps", -UPKEEP * corps(c).regiments.size()])
	return out


static func weekly(c: Campaign) -> int:
	return bills(c).reduce(func(n, b): return n + b[1], 0)


static func subsidy(c: Campaign) -> int:
	return SUBSIDY if c.kassel.subsidy <= c.week and corps(c).regiments.size() >= FULL_CORPS else 0


## All Hessian regiments, wherever they serve.
static func regiments(c: Campaign) -> Array:
	return corps(c).regiments + c.kassel.deals.map(func(h): return regiment(c, h))


## Share of the men still under arms.
static func whole(c: Campaign) -> float:
	var all := regiments(c)
	return all.reduce(func(n, r): return n + r.men, 0) / float(all.reduce(func(n, r): return n + r.full, 0))


## The chest at the end of the war, with notes, peace money and the price of defeat.
static func wealth(c: Campaign) -> int:
	var n: int = c.kassel.gold
	var over := c.result()
	if over == 1:
		n += c.kassel.notes
		n += int(PEACE * maxi(0, weekly(c)) * maxi(0, Campaign.WEEKS - c.week))
	elif over == 0:
		n -= RUIN
	return n + int(c.kassel.get("art", 0))


static func won(c: Campaign) -> bool:
	return c.will[SEAT] > 0.0 and wealth(c) >= GOAL and whole(c) >= WHOLE


# --- Contracts --------------------------------------------------------------

static func deal(c: Campaign, id: String) -> Dictionary:
	for h in c.kassel.deals:
		if h.id == id:
			return h
	return {}


## The regiment of a contract. On the road it travels inside the contract.
static func regiment(c: Campaign, h: Dictionary) -> Dictionary:
	if h.has("road"):
		return h.road
	for r in c.armies[h.army].regiments:
		if r.get("kassel", "") == h.id:
			return r
	return {}


## The army a buyer would send a regiment to: the weakest one that has room. Null if there is none.
static func host(c: Campaign, buyer: String) -> CampaignArmy:
	var best: CampaignArmy = null
	for a in c.armies:
		if a.general.id in BUYERS[buyer].army and a.at != "":
			var guests: int = c.kassel.deals.filter(func(h): return c.armies[h.army] == a).size()
			if guests < HOSTED and (best == null or a.strength() < best.strength()):
				best = a
	return best


## How badly a buyer needs men. 1 is an ordinary week.
static func need(c: Campaign, buyer: String) -> float:
	var a := host(c, buyer)
	var side := 0 if buyer == "fo" else 1
	return 1.0 + (0.7 * (1.0 - a.strength()) if a else 0.0) + clampf((70.0 - c.will[side]) / 100.0, 0.0, 0.4)


## {levy, pay, note}: what a buyer offers for a regiment today.
static func offer(c: Campaign, id: String, buyer: String) -> Dictionary:
	var r := _in_corps(c, id)
	var k: Dictionary = CORPS[id]
	var b: Dictionary = BUYERS[buyer]
	var x: float = b.rate * need(c, buyer) * (0.80 + 0.004 * c.kassel.trust[buyer])
	# A regiment that has learned its trade costs more. One with gaps in its ranks costs less.
	if not r.is_empty():
		x *= clampf(1.0 + (r.xp - k.xp), 0.7, 1.3) * (0.4 + 0.6 * r.men / float(r.full))
	if b.has("note"):
		return {"levy": 0, "pay": 0, "note": roundi((k.levy + k.pay * TERM) * x)}
	return {"levy": roundi(k.levy * x), "pay": maxi(1, roundi(k.pay * x)), "note": 0}


static func _in_corps(c: Campaign, id: String) -> Dictionary:
	for r in corps(c).regiments:
		if r.get("kassel", "") == id:
			return r
	return {}


## Why a regiment cannot be rented to anyone now, or "".
static func block(c: Campaign, id: String) -> String:
	if _in_corps(c, id).is_empty():
		return "Under contract"
	if corps(c).at == "":
		return "The corps is broken. It gathers again"
	if corps(c).regiments.size() <= KEEP_BACK:
		return "Your corps needs its last %d regiments" % KEEP_BACK
	if _in_corps(c, id).men < _in_corps(c, id).full * 0.5:
		return "Too few men to rent out"
	return ""


## Why this buyer does not buy now, or "".
static func buyer_block(c: Campaign, buyer: String) -> String:
	if c.kassel.trust[buyer] < LEAST_TRUST:
		return "It does not trust you"
	if c.kassel.cold.get(buyer, 0) > c.week:
		return "Its envoy has left the room. He is back on %s" % c.date(c.kassel.cold[buyer]).get_slice(" 1", 0)
	if host(c, buyer) == null:
		return "It has no room for another regiment"
	return ""


## Chance that a buyer agrees to pay a third more.
static func nerve(c: Campaign, id: String, buyer: String) -> float:
	var r := _in_corps(c, id)
	return clampf(0.15 + 0.7 * (need(c, buyer) - 1.0) + 0.45 * (r.get("xp", 0.5) - 0.4) + 0.003 * (c.kassel.trust[buyer] - 50.0), 0.05, 0.9)


## Signs a contract. "more": the player asked for a third more, and the envoy may walk out. Returns "signed", "refused" or "".
static func rent(c: Campaign, id: String, buyer: String, more := false) -> String:
	if block(c, id) != "" or buyer_block(c, buyer) != "" or c.result() >= 0:
		return ""
	var o := offer(c, id, buyer)
	if more:
		if c.rng.randf() >= nerve(c, id, buyer):
			c.kassel.cold[buyer] = c.week + 2
			trust(c, buyer, -4.0)
			return "refused"
		for k in o:
			o[k] = roundi(o[k] * MORE)
	var a := corps(c)
	a.unplan()
	var r := _in_corps(c, id)
	a.regiments.erase(r)
	a.share_out()
	r.hired = id                  # the host cannot fill it up
	r.school = a.reforms.duplicate()
	c.kassel.gold += o.levy
	c.kassel.deals.append({"id": id, "buyer": buyer, "army": c.armies.find(host(c, buyer)), "left": TERM, "pay": o.pay, "note": o.note, "owed": 0, "late": 0, "here": false, "road": r})
	c._tell("On the road: %s, to %s." % [CORPS[id].name, c.armies[c.kassel.deals[-1].army].named() if buyer != "fo" else "an army nobody names"], a.at)
	return "signed"


## Calling a regiment home early costs half its levy and the buyer's trust, unless the buyer owes money.
static func recall_price(c: Campaign, id: String) -> int:
	var h := deal(c, id)
	return 0 if h.late > 0 else roundi(CORPS[id].levy * 0.5 * BUYERS[h.buyer].rate)


static func recall(c: Campaign, id: String) -> bool:
	var h := deal(c, id)
	if h.is_empty() or c.kassel.gold < recall_price(c, id) or corps(c).at == "":
		return false
	c.kassel.gold -= recall_price(c, id)
	if h.late == 0:
		trust(c, h.buyer, -20.0)
	_home(c, h, "is called home.", false)
	return true


static func trust(c: Campaign, buyer: String, by: float) -> void:
	c.kassel.trust[buyer] = clampf(c.kassel.trust[buyer] + by, 0.0, 100.0)


static func _home(c: Campaign, h: Dictionary, why: String, served: bool) -> void:
	var r := regiment(c, h)
	c.armies[h.army].regiments.erase(r)
	c.kassel.deals.erase(h)
	r.erase("hired")
	r.erase("school")
	r.erase("sulks")
	r.erase("out")
	var a := corps(c)
	a.unplan()
	a.regiments.append(r)
	a.share_out()
	if served:
		c.kassel.notes += h.note
		trust(c, h.buyer, 5.0)
	c._tell("%s %s %d men are back with the corps." % [CORPS[h.id].name, why, r.men], a.at)


# --- At home ----------------------------------------------------------------

static func can_levy(c: Campaign) -> bool:
	return c.week - c.kassel.levied >= REST and c.kassel.gold >= LEVY[0] and c.will[SEAT] > LEVY[1] + 5 and corps(c).at != ""


## Calls up more men than the cantons send by themselves.
static func levy(c: Campaign) -> bool:
	if not can_levy(c):
		return false
	c.kassel.levied = c.week
	c.kassel.gold -= LEVY[0]
	c.shift_will(SEAT, -LEVY[1])
	var a := corps(c)
	a.unplan()
	a.recruits += LEVY[2]
	a.share_out()
	return true


static func can_relieve(c: Campaign) -> bool:
	return c.week - c.kassel.relieved >= REST and c.kassel.gold >= RELIEF[0] and c.will[SEAT] < 100.0


## Forgives a tax. The people see what the blood bought.
static func relieve(c: Campaign) -> bool:
	if not can_relieve(c):
		return false
	c.kassel.relieved = c.week
	c.kassel.gold -= RELIEF[0]
	c.shift_will(SEAT, RELIEF[1])
	return true


## Recruits that come to the corps by themselves each week.
static func recruits(c: Campaign) -> int:
	return roundi(RECRUITS * Reforms.state(c.decreed[SEAT], "draft"))


# --- The week ---------------------------------------------------------------

static func week(c: Campaign) -> void:
	if c.kassel.is_empty():
		return
	c.kassel.gold += subsidy(c) - UPKEEP * corps(c).regiments.size()
	if c.kassel.gold < 0:
		# Soldiers who are not paid write home about it.
		c.kassel.gold = 0
		c.shift_will(SEAT, -4.0)
		c._tell("The chest is empty. Your own men wait for their pay.", corps(c).at)
	c.shift_will(SEAT, CALM)
	_mourn(c)
	for h in c.kassel.deals.duplicate():
		if h.has("road"):
			if c.armies[h.army].at != "":
				c.armies[h.army].regiments.append(h.road)
				h.erase("road")
				h.here = true
			continue
		h.left -= 1
		_collect(c, h)
		if h.left <= 0 and corps(c).at != "":
			_home(c, h, "has served its term.", true)
	if c.result() < 0 and c.kassel.deals.any(func(h): return h.buyer == "fo"):
		if c.rng.randf() < FOUND:
			_exposed(c)


## The pay of one regiment. London is never late. The Hague is, when it is losing.
static func _collect(c: Campaign, h: Dictionary) -> void:
	if h.note > 0:
		return
	if h.buyer == "nl" and c.will[1] < 45.0 and c.rng.randf() < 0.4:
		h.owed += h.pay
		h.late += 1
		regiment(c, h).sulks = true
		c._tell("The Hague has not paid for %s. You may call it home for nothing." % CORPS[h.id].name, "")
		return
	c.kassel.gold += h.pay + h.owed
	h.owed = 0
	h.late = 0
	regiment(c, h).erase("sulks")


## Counts the dead of the week. Buyers pay for theirs. The people at home pay for all.
static func _mourn(c: Campaign) -> void:
	var dead := 0
	for r in regiments(c):
		var n: int = r.lost - c.kassel.seen.get(r.kassel, 0)
		c.kassel.seen[r.kassel] = r.lost
		if n <= 0:
			continue
		dead += n
		var h := deal(c, r.kassel)
		if h.is_empty():
			continue
		var more := mini(r.full - r.men, n / 2)
		r.xp = (r.xp * r.men + 0.45 * more) / maxf(1.0, r.men + more)
		r.men += more
		var price := ceili(n * BLOOD)
		if h.note > 0:
			h.note += price
		else:
			c.kassel.gold += price
		c._tell("%s pays %d,000 thalers for %d dead of %s. You send %d men." % [BUYERS[h.buyer].name, price, n, CORPS[r.kassel].name, more], "")
	if dead > 0:
		c.shift_will(SEAT, -dead * GRIEF * (0.5 if "hk_pensions" in c.decreed[SEAT] else 1.0))


static func _exposed(c: Campaign) -> void:
	c.kassel.exposed = true
	c.kassel.subsidy = c.week + 4
	for b in ["gb", "nl", "ao"]:
		trust(c, b, -22.0)
	c.shift_will(SEAT, -8.0)
	c._tell("The allies know who fights in French pay. London stops its subsidy for four weeks, and the pastors of Hesse preach about Judas.", "")
	if not c.coming.any(func(x): return x[1] == "hk_sold"):
		c.coming.push_front([c.week, "hk_sold", c.armies.find(corps(c))])


# --- War --------------------------------------------------------------------

## The secret clause. If Hessians stand on both sides, the ones in French pay stay in camp.
static func clause(c: Campaign) -> void:
	if c.kassel.is_empty() or c.pending.is_empty():
		return
	var ours := c.attacker() if c.attacker().side == 1 else c.defender()
	var both: bool = ours.regiments.any(func(r): return r.has("kassel"))
	for h in c.kassel.deals:
		if h.here:
			regiment(c, h).out = both and h.buyer == "fo"


## True if the player has a say in the battle that waits: the corps fights, or a rented regiment stands with the allies.
static func concerned(c: Campaign) -> bool:
	for a: CampaignArmy in [c.attacker(), c.defender()]:
		if a.side == 1 and a.regiments.any(func(r): return r.has("kassel")):
			return true
	return false


static func after_battle(c: Campaign, a: CampaignArmy, won_it: bool) -> void:
	if c.kassel.is_empty():
		return
	if a.state == "hk":
		if won_it:
			c.kassel.gold += PRIZE
			trust(c, "gb", 8.0)
			c._tell("London sends %d,000 thalers for the victory." % PRIZE, "")
		else:
			trust(c, "gb", -4.0)


static func took(c: Campaign, a: CampaignArmy, t: String) -> void:
	if not c.kassel.is_empty() and a.state == "hk":
		var n: int = Campaign.TOWNS[t].worth * SPOILS
		c.kassel.gold += n
		c._tell("%s pays you %d,000 thalers to be left in peace." % [Campaign.TOWNS[t].name, n], t)


## Effects of events that only Kassel knows. Returns what to tell the player.
static func apply(c: Campaign, v: Dictionary) -> String:
	if c.kassel.is_empty():
		return ""
	var said := []
	for k in v:
		match k:
			"trust":
				for b in v.trust:
					trust(c, b, v.trust[b])
					said.append("%s trusts you %s." % [BUYERS[b].name, "more" if v.trust[b] > 0 else "less"])
			"subsidy":
				c.kassel.subsidy = maxi(c.week, c.kassel.subsidy) + v.subsidy if v.subsidy > 0 else c.week
				said.append("London stops its subsidy for %d weeks." % v.subsidy if v.subsidy > 0 else "London pays its subsidy again.")
			"art":
				c.kassel.art = c.kassel.get("art", 0) + v.art
			"home":
				# Everyone in French pay comes back.
				for h in c.kassel.deals.duplicate():
					if h.buyer == v.home and corps(c).at != "":
						_home(c, h, "has left the French.", false)
	return " ".join(said)


static func fate(c: Campaign) -> String:
	if c.kassel.is_empty():
		return ""
	if c.will[SEAT] <= 0.0:
		return "The villages of Hesse hide their sons in the woods, and the estates refuse every tax. The regent has no more men to rent."
	var rich := wealth(c) >= GOAL
	var many := whole(c) >= WHOLE
	var sums := " Your chest holds %d,000 thalers, and %d men in 100 are still under arms." % [maxi(0, wealth(c)), roundi(whole(c) * 100.0)]
	if rich and many:
		return "Hesse-Kassel comes out of the war rich, with an army that is still an army. Every court in Europe wants your address." + sums
	if rich:
		return "The chest is full and the villages are empty. You have sold what you cannot buy back." + sums
	if many:
		return "Your regiments march home in good order. Their pay went ahead of them, and it is gone." + sums
	return "Too little money, and too few men to earn more." + sums
