class_name Temper
extends RefCounted
## What a state is like, and what that does to its war. Each state has one gauge that no other state has.
##
## France     Élan, 0 to 5. Victories and captured towns raise it. Every week without one lowers it. At 0 Paris loses heart.
## Austria    Order, 0 to 5. It grows in quiet weeks. Defeats and forced marches break it.
## Prussia    Drill, 0 to 5. It starts high. Battles use it up, and quiet weeks bring some of it back.
## Coalition  Accord, 0 to 5. Prussian victories break it. At 0 only the Austrians march.
## Republic   The balance between the regents and the House of Orange, -5 to 5. The regents bring money. Orange brings soldiers.
##
## Each state also marches, holds and falls back in its own way:
##   France   A victorious attacker may march on in the same week. An army can live off the land for LIVES weeks.
##   Austria  A corps that stays in a town digs in, up to DUG_TOP. It falls back without loss, and a broken corps returns a week sooner.
##   Republic It can flood its own land. No enemy marches into a flooded town for FLOOD weeks. The town pays no more taxes.
##
##   Prussia  A forced march between its own towns is free. The King rides with one army and can change to another.
##            The Austrians of 1757 dig in as those of 1809 do.
##
## The player spends the gauge on acts. The computer plays by the same gauge, so a French enemy feels French.
## Campaign holds the state in "temper" (one gauge for each side), "acted" and "flooded". docs/character.md has the sources.

const TOP := 5.0
const LIVES := 2
const DUG_TOP := 2
const DUG_WORTH := 0.05       # how much stronger one week of digging makes an army that is attacked
const FLOOD := 4
const WET := ["sluis", "hulst", "middelburg", "bergen", "breda", "rotterdam", "denbosch"]

const LIST := {
	"france": {"name": "France", "gauge": "Élan", "start": 3.0,
		"line": "Speed is the plan. Win, march on, and win again.",
		"now": [[4.0, "Nothing can stop them. Austria loses 1 will each week."], [2.5, "The army sings on the road."], [1.0, "The army does what it is told."], [0.01, "The songs have stopped."], [-1.0, "Paris loses heart. France loses 1 will each week."]],
		"moves": "A victory gives 1, and a captured town a half. A week without either takes a quarter. Each point above 2 makes regiments hit 2% harder and march 1% faster.",
		"traits": [
			["Pursuit", "An army that wins an attack can march again in the same week.", true],
			["Living off the land", "An army without wagons eats for two weeks before it goes hungry. It gets no recruits in that time.", true],
			["Columns", "French columns hit 10% harder. The foot changes formation faster than any other.", true],
			["Few guns, good guns", "French guns shoot 6% better, but there are fewer of them.", true],
			["Boys from the depots", "The veterans are in Spain. Green regiments shake 12% sooner under fire.", false]],
		"acts": {
			"bulletin": {"name": "Print a bulletin", "cost": 2.0, "text": "France gains 9 will. Half of it is even true."},
			"night": {"name": "March by night", "cost": 1.0, "text": "This week no French army loses men or tires on a forced march."},
			"class": {"name": "Call next year's class", "cost": 1.0, "text": "Each French army gets 250 recruits, a year too young. France loses 3 will.", "will": 3}}},
	"austria": {"name": "Austria", "gauge": "Order", "start": 1.5,
		"line": "Take good ground, dig in, and let him come.",
		"now": [[4.0, "The machine runs. Every corps gets a quarter more recruits."], [2.5, "The wagons arrive on the day."], [1.0, "The staff writes orders. Some arrive."], [0.01, "The wagons stand across the road."], [-1.0, "Nobody knows where the wagons are. No corps can make a forced march."]],
		"moves": "A quiet week gives a half, and a battle won on the defense gives 1. A lost battle takes 1, and a forced march a half. Each point above 1 makes losses shake regiments 2% less.",
		"traits": [
			["Earthworks", "A corps that stays in a town digs in, for up to two weeks. Each week makes it 5% stronger when it is attacked.", true],
			["Orderly retreat", "A corps falls back without losing a man. A broken corps gathers again in one week.", true],
			["The closed mass", "A steady mass of Austrian foot throws back horse.", true],
			["Many guns, light shot", "Austrian batteries have a quarter more guns than French ones. Each hits 8% less hard.", true],
			["Iron only in front", "Cuirassiers wear no backplate and hit 6% less hard. The foot changes formation slowly and skirmishes poorly.", false]],
		"acts": {
			"redoubts": {"name": "Throw up redoubts", "cost": 1.5, "text": "Every corps that has not marched this week is fully dug in at once."},
			"landwehr": {"name": "Call out the Landwehr", "cost": 1.5, "text": "Each corps gets 220 men with old muskets and new hats."},
			"council": {"name": "Hold a council of war", "cost": 2.0, "text": "Austria gains 4 will, and a reform under way is ready one week sooner."}}},
	"republic": {"name": "The Republic", "gauge": "Regents or Orange", "start": -2.0,
		"line": "Money, water and seven provinces that never agree.",
		"now": [[4.0, "One man commands. Decrees cost half the will."], [1.0, "The crowd wears orange. The regents count their spoons."], [-0.99, "Nobody rules, and everybody signs."], [-3.99, "The regents rule. The bookkeeping is excellent."], [-9.0, "The regents rule alone. Loans in Frankfurt cost a third less."]],
		"moves": "It moves by your choices. Each point toward Orange makes losses shake Dutch regiments 1% less. Each point toward the regents brings 2,000 guilders a week.",
		"traits": [
			["The water line", "You can flood seven of your own towns. No enemy can march in for four weeks. The town pays no more taxes.", true],
			["The purse", "The Republic can rent regiments and borrow money.", true],
			["Fire by platoons", "Dutch foot shoots 5% better than French foot.", true],
			["Thirty years of peace", "Dutch regiments shake 6% sooner, and Dutch horse is weak.", false],
			["Seven provinces", "Recruits come late. Nobody can order anybody.", false]],
		"acts": {
			"orange": {"name": "Speak for the Prince", "tilt": 1.5, "gold": 20, "text": "The balance moves toward Orange. The parade costs 20,000 guilders."},
			"regents": {"name": "Dine with the regents", "tilt": -1.5, "will": 3, "text": "The balance moves toward the regents, and they leave 25,000 guilders under a plate. The crowd sees your coach. The Republic loses 3 will."},
			"sluices": {"name": "Open the sluices", "gold": 10, "will": 2, "text": "Flood one of your towns. No enemy can march in for four weeks. It costs 10,000 guilders and 2 will."}}},
	"prussia": {"name": "Prussia", "gauge": "Drill", "start": 4.5,
		"line": "An army with a state. It is perfect in April. Every battle uses some of it up.",
		"now": [[4.0, "The line turns like a door on its hinge."], [2.5, "The old sergeants still carry the young ones."], [1.0, "There are gaps where the old sergeants stood."], [-1.0, "Farm boys in dead men's coats."]],
		"moves": "It starts high. A battle won takes a half, and a battle lost takes 1.25. A week without a battle gives back a third. Each point above 2 makes the foot load 2.5% faster and turn 1.5% faster.",
		"traits": [
			["Inner lines", "You stand in the middle. A second march in one week from one of your towns to another costs no men and tires nobody.", true],
			["The King is there", "One army has the King. It fights better. If it wins you gain 2 will. If it loses you lose 4 more.", true],
			["Iron ramrods", "Prussian foot loads 12% faster than French foot, and closes its ranks 12% sooner.", true],
			["Pressed men", "Half of them never asked to come. Forced marches cost half again as many men, and a retreat costs 5 in 100.", false],
			["No eyes in the woods", "Croats own the hedges. Prussian free battalions are few, raw and unloved.", false]],
		"acts": {
			"ride": {"name": "The King rides over", "rest": 1, "text": "King Frederick joins another army tonight, with two servants and a flute. He can ride once a week."},
			"saxony": {"name": "Squeeze Saxony", "tilt": -0.5, "will": 3, "text": "Each army gets 200 pressed Saxons. You need Dresden or Leipzig. Drill falls by a half, and Prussia loses 3 will."},
			"watch": {"name": "Drill with a watch", "tilt": 1.0, "will": 4, "text": "Five shots a minute, or no supper. Drill rises by 1. Prussia loses 4 will."}}},
	"concert": {"name": "The coalition", "gauge": "Accord", "start": 1.5,
		"line": "Four courts, one enemy and no plan.",
		"now": [[4.0, "The envoys toast each other. Prussia loses 1 will each week."], [2.0, "They have agreed on a date."], [0.01, "Every court waits for another court to go first."], [-1.0, "They have quarreled. The French and the Empire stay in camp."]],
		"moves": "", "traits": [], "acts": {}},
}
## King Frederick rides with one army at a time.
const KING := {"nerve": 0.94, "order": 1.08, "form": 0.95}
const KING_POWER := 1.05
const KING_WON := 2.0
const KING_LOST := 4.0
const DESERT := 1.5           # men a Prussian army loses on a forced march, against any other

const REST := 2               # weeks between two acts of the same kind

## The word of command that each state has in battle. "side" of a battle uses that of its largest contingent of foot.
## arms: who obeys. boons: while it lasts. seconds. after: what the men are like for the same time again.
const CRIES := {
	"fr": {"name": "En avant!", "seconds": 40.0, "text": "The foot goes forward faster and hits much harder. Then it is tired.",
		"arms": [0, 1], "boons": {"march": 1.20, "steel": 1.25, "nerve": 0.80}, "tire": 0.14, "after": {}},
	"au": {"name": "Stand like a wall!", "seconds": 60.0, "text": "Losses shake foot and guns much less. Nobody moves fast.",
		"arms": [0, 1, 4], "boons": {"nerve": 0.60, "march": 0.60, "mass": 1.25}, "tire": 0.0, "after": {}},
	"pr": {"name": "Oblique order!", "seconds": 45.0, "text": "The foot goes in at a slant, faster, without losing its order. It hits harder and shoots less.",
		"arms": [0, 1], "boons": {"march": 1.18, "form": 0.70, "steel": 1.18, "order": 1.30, "aim": 0.90}, "tire": 0.08, "after": {}},
	"re": {"name": "For Emperor and Empire!", "seconds": 35.0, "text": "Losses shake the foot a little less. Some of them know the words.",
		"arms": [0, 1], "boons": {"nerve": 0.85}, "tire": 0.0, "after": {}},
	"fo": {"name": "À la baïonnette!", "seconds": 35.0, "text": "The foot stops shooting well and hits very hard.",
		"arms": [0, 1], "boons": {"steel": 1.35, "march": 1.12, "aim": 0.75, "nerve": 0.85}, "tire": 0.12, "after": {}},
	"nl": {"name": "By platoons, fire!", "seconds": 35.0, "text": "A rolling fire along the whole line. Then the muskets are hot and slow.",
		"arms": [0, 1], "boons": {"load": 1.45, "aim": 1.05}, "tire": 0.0, "after": {"load": 0.85}},
	"ff": {"name": "Around the wagons!", "seconds": 45.0, "text": "Losses shake the foot and guns less, and they shoot a little better. Nobody moves fast.",
		"arms": [0, 1, 4], "boons": {"nerve": 0.68, "aim": 1.10, "march": 0.70}, "tire": 0.0, "after": {}},
	"hk": {"name": "Quick fire!", "seconds": 30.0, "text": "Four shots a minute, as long as the arms hold out.",
		"arms": [0, 1], "boons": {"load": 1.65}, "tire": 0.10, "after": {"load": 0.90}},
	"gb": {"name": "Wait for it!", "seconds": 40.0, "text": "The line stands still under fire, and shoots very well.",
		"arms": [0, 1], "boons": {"nerve": 0.75, "aim": 1.18, "march": 0.80}, "tire": 0.0, "after": {}},
	"ao": {"name": "Close the ranks!", "seconds": 50.0, "text": "Losses shake the foot much less, and it moves slowly.",
		"arms": [0, 1], "boons": {"nerve": 0.65, "march": 0.75}, "tire": 0.0, "after": {}},
	"ba": {"name": "For King Max!", "seconds": 40.0, "text": "Losses shake the foot less, and it hits a little harder.",
		"arms": [0, 1], "boons": {"nerve": 0.78, "steel": 1.10}, "tire": 0.05, "after": {}},
	"wu": {"name": "Jäger to the front!", "seconds": 45.0, "text": "The light foot shoots much better.",
		"arms": [1], "boons": {"aim": 1.35, "load": 1.15}, "tire": 0.05, "after": {}},
	"sa": {"name": "The horse will ride!", "seconds": 35.0, "text": "The heavy horse hits much harder. Then it is tired.",
		"arms": [2], "boons": {"steel": 1.30, "nerve": 0.80}, "tire": 0.18, "after": {}},
}
const TIMES := 2              # how often one battle hears it
const PAUSE := 90.0           # seconds between the two


# --- On the map -------------------------------------------------------------

static func begin(c: Campaign) -> void:
	c.temper = [of(c, 0).get("start", 0.0), of(c, 1).get("start", 0.0)]


## The state a side is, for the gauge. Wars names it. Versailles in 1747 has none.
static func id_of(side: int) -> String:
	return Wars.now.temper[side]


static func of(_c: Campaign, side: int) -> Dictionary:
	return LIST.get(id_of(side), {})


static func has(c: Campaign, id: String) -> int:
	# The side that is this state, or -1. A save from before the gauge has none.
	if c.temper.is_empty():
		return -1
	return 0 if id_of(0) == id else (1 if id_of(1) == id else -1)


static func level(c: Campaign, side: int) -> float:
	return c.temper[side] if side < c.temper.size() else 0.0


static func tilt(c: Campaign, side: int, by: float) -> void:
	if side >= c.temper.size() or id_of(side) == "":
		return
	c.temper[side] = clampf(c.temper[side] + by, -TOP if id_of(side) == "republic" else 0.0, TOP)
	share(c)


## What the gauge says now, in words.
static func word(c: Campaign, side: int) -> String:
	for w in of(c, side).get("now", []):
		if level(c, side) >= w[0]:
			return w[1]
	return ""


## Boons for every regiment the state itself raises.
static func boons(c: Campaign, side: int) -> Dictionary:
	var x := level(c, side)
	match id_of(side) if side < c.temper.size() else "":
		"france":
			return {"steel": 1.0 + 0.02 * (x - 2.0), "march": 1.0 + 0.01 * (x - 2.0)}
		"austria":
			return {"nerve": 1.0 - 0.02 * (x - 1.0)}
		"republic":
			return {"nerve": 1.0 - 0.01 * x}
		"prussia":
			return {"load": 1.0 + 0.025 * (x - 2.0), "form": 1.0 - 0.015 * (x - 2.0)}
	return {}


## The same as an estimate, for battles that a general fights alone.
static func power(c: Campaign, side: int) -> float:
	var x := level(c, side)
	match id_of(side) if side < c.temper.size() else "":
		"france":
			return 1.0 + 0.010 * (x - 2.0)
		"austria":
			return 1.0 + 0.010 * (x - 1.0)
		"republic":
			return 1.0 + 0.005 * x
		"prussia":
			return 1.0 + 0.012 * (x - 2.0)
	return 1.0


## Share of the usual recruits.
static func draft(c: Campaign, side: int) -> float:
	return 1.25 if has(c, "austria") == side and level(c, side) >= 4.0 else 1.0


## Guilders the regents add each week, or keep back.
static func taxes(c: Campaign) -> int:
	return roundi(-2.0 * minf(0.0, level(c, 1))) if has(c, "republic") == 1 else 0


static func week(c: Campaign) -> void:
	if c.temper.is_empty():
		return
	for t in c.flooded.keys():
		c.flooded[t] -= 1
		if c.flooded[t] <= 0:
			c.flooded.erase(t)
			c._tell("The water falls at %s. The road is open again." % Campaign.TOWNS[t].name, t)
	var fr := has(c, "france")
	if fr >= 0:
		if not c.stirred:
			tilt(c, fr, -0.25)
		if level(c, fr) <= 0.0:
			c.shift_will(fr, -1.0)
		elif level(c, fr) >= 4.0:
			c.shift_will(1 - fr, -1.0)
	var au := has(c, "austria")
	if au >= 0:
		if not c.hurried:
			tilt(c, au, 0.5)
		for a: CampaignArmy in c.own_armies(au):
			if a.at != "" and a.steps == 0:
				a.dug = mini(DUG_TOP, a.dug + 1)
	var pr := has(c, "prussia")
	if pr >= 0:
		if not c.stirred:
			tilt(c, pr, 0.35)
		for a: CampaignArmy in c.own_armies(1 - pr):
			if a.state == "ao" and a.at != "" and a.steps == 0:
				a.dug = mini(DUG_TOP, a.dug + 1)
	var four := has(c, "concert")
	if four >= 0:
		if not c.hurried:
			tilt(c, four, 0.25)
		if level(c, four) >= 4.0:
			c.shift_will(1 - four, -1.0)
	c.stirred = false
	c.hurried = false
	c.night = false
	for side in 2:
		if side != c.player or c.lead != "":
			_computer(c, side)


static func after_battle(c: Campaign, win: CampaignArmy, lose: CampaignArmy, stood: bool) -> void:
	if c.temper.is_empty():
		return
	var fr := has(c, "france")
	var au := has(c, "austria")
	if win.side == fr:
		tilt(c, fr, 1.0)
		c.stirred = true
	if win.side == au and stood:
		tilt(c, au, 1.0)
	if lose.side == au:
		tilt(c, au, -1.0)
		c.hurried = true
	var pr := has(c, "prussia")
	if pr >= 0:
		c.stirred = true
		tilt(c, pr, -0.5 if win.side == pr else -1.25)
		tilt(c, 1 - pr, -1.0 if win.side == pr else 1.0)
		c.hurried = win.side == pr
		if with_king(c, win):
			c.shift_will(pr, KING_WON)
		elif with_king(c, lose):
			c.shift_will(pr, -KING_LOST)
	win.dug = 0 if not stood else win.dug
	lose.dug = 0


static func took(c: Campaign, side: int, worth: int) -> void:
	if not c.temper.is_empty() and has(c, "france") == side and worth >= 3:
		tilt(c, side, 0.5)
		c.stirred = true


static func forced(c: Campaign, side: int) -> void:
	if not c.temper.is_empty() and has(c, "austria") == side:
		tilt(c, side, -0.5)
		c.hurried = true


## True if King Frederick rides with this army.
static func with_king(c: Campaign, a: CampaignArmy) -> bool:
	return c.king >= 0 and c.king < c.armies.size() and c.armies[c.king] == a


## True if a forced march runs from one Prussian town to another. The roads are known, and bread waits at the end.
static func inner(c: Campaign, a: CampaignArmy, to: String) -> bool:
	return has(c, "prussia") == a.side and c.owner[a.at] == a.side and c.owner[to] == a.side


## True if an ally of Austria stays where it is, because the four courts have quarreled.
static func sulks(c: Campaign, a: CampaignArmy) -> bool:
	return has(c, "concert") == a.side and a.state != "ao" and level(c, a.side) <= 0.0


## How much the computer fears a lost battle. Four courts that agree push their generals forward.
static func caution(c: Campaign, side: int) -> float:
	return 0.55 if has(c, "concert") == side and level(c, side) >= 2.0 else 1.0


## Armies the King could ride to now.
static func rides(c: Campaign) -> Array:
	return range(c.armies.size()).filter(func(i): return c.armies[i].side == has(c, "prussia") and c.armies[i].at != "" and i != c.king)


## True if an army may march on after it has won an attack.
static func pursues(c: Campaign, a: CampaignArmy) -> bool:
	return has(c, "france") == a.side and a.court == "" and a.tired == 0


## Hands the gauge on to the armies, which carry its boons into battle.
static func share(c: Campaign) -> void:
	if c.temper.is_empty():
		return
	for side in 2:
		for a: CampaignArmy in c.own_armies(side):
			a.spirit = boons(c, side)
			a.heart = power(c, side)
			if with_king(c, a):
				a.spirit = Leaders.join(a.spirit, KING)
				a.heart *= KING_POWER


# --- Acts -------------------------------------------------------------------

## Why an act cannot be done now, or "".
static func block(c: Campaign, side: int, act: String) -> String:
	var a: Dictionary = of(c, side).acts[act]
	if c.temper.is_empty() or c.result() >= 0:
		return "Not now"
	if c.week - c.acted.get(act, -9) < a.get("rest", REST):
		return "Again on %s" % c.date(c.acted[act] + a.get("rest", REST)).trim_suffix(" %d" % Wars.now.year)
	if a.has("cost") and level(c, side) < a.cost:
		return "Too little %s" % of(c, side).gauge.to_lower()
	if a.has("gold") and c.purse.get("gold", 0) < a.gold:
		return "Not enough money"
	if c.will[side] <= a.get("will", 0) + 5:
		return "Too little will"
	if act == "sluices" and wet(c).is_empty():
		return "No town left to flood"
	if act == "ride" and rides(c).is_empty():
		return "No other army"
	if act == "saxony" and c.owner.dresden != side and c.owner.leipzig != side:
		return "You hold no part of Saxony"
	if act == "watch" and level(c, side) >= TOP:
		return "They are perfect already"
	if act == "council" and c.decree[side].is_empty() and c.will[side] > 95.0:
		return "Nothing to discuss"
	return ""


## Dutch towns that can still be flooded.
static func wet(c: Campaign) -> Array:
	return WET.filter(func(t): return c.owner.get(t, -1) == 1 and not c.flooded.has(t) and not t in c.drowned and not Siege.on(c, t))


static func act(c: Campaign, side: int, what: String, town := "") -> bool:
	if block(c, side, what) != "" or (what == "sluices" and not town in wet(c)) or (what == "ride" and not int(town) in rides(c)):
		return false
	var a: Dictionary = of(c, side).acts[what]
	c.acted[what] = c.week
	tilt(c, side, -a.get("cost", 0.0) + a.get("tilt", 0.0))
	c.shift_will(side, -a.get("will", 0))
	if a.has("gold"):
		c.purse.gold -= a.gold
	match what:
		"bulletin":
			c.shift_will(side, 9.0)
		"night":
			c.night = true
		"class", "landwehr":
			for x: CampaignArmy in c.own_armies(side):
				x.unplan()
				x.recruits += 250 if what == "class" else 220
				x.share_out()
		"ride":
			c.king = int(town)
			share(c)
			c._tell("The King has joined %s." % c.armies[c.king].named(), c.armies[c.king].at)
		"saxony":
			for x: CampaignArmy in c.own_armies(side):
				x.unplan()
				x.recruits += 200
				x.share_out()
		"redoubts":
			for x: CampaignArmy in c.own_armies(side):
				if x.at != "" and x.steps == 0:
					x.dug = DUG_TOP
		"council":
			c.shift_will(side, 4.0)
			var d: Dictionary = c.decree[side]
			if not d.is_empty():
				d.left -= 1
				if d.left <= 0:
					c.grant(side, d.id)
		"regents":
			c.purse.gold += 25
		"sluices":
			c.flooded[town] = FLOOD
			c.drowned.append(town)
			c._tell("The sluices are open at %s. The land is a lake." % Campaign.TOWNS[town].name, town)
	return true


## The computer spends its gauge too, on one act at a time.
static func _computer(c: Campaign, side: int) -> void:
	match id_of(side):
		"france":
			if c.will[side] < 60.0 and act(c, side, "bulletin"):
				c._tell("Paris reads a proud bulletin. France gains 9 will.", "")
		"austria":
			if c.own_armies(side).any(func(a): return a.strength() < 0.7) and act(c, side, "landwehr"):
				c._tell("Vienna calls out the Landwehr.", "vienna")
		"republic":
			# The other allies lead themselves, so only the water matters here.
			for t in wet(c):
				if c.army_at(t) == null and Campaign.TOWNS[t].worth >= 7 and Campaign.neighbors(t).any(func(n): return c.army_at(n) and c.army_at(n).side == 0):
					c.flooded[t] = FLOOD
					c.drowned.append(t)
					c._tell("The Dutch have flooded the land at %s." % Campaign.TOWNS[t].name, t)
					return


# --- In battle --------------------------------------------------------------

## The state whose word of command a side uses: the one with the most foot.
static func voice(b: Battle, side: int) -> String:
	var men := {}
	for r in b.units:
		if r.side == side and r.is_infantry():
			var s: String = r.uniform.left(2)
			men[s] = men.get(s, 0) + r.max_men
	var best := "fr" if side == 0 else "au"
	for s in men:
		if CRIES.has(s) and men[s] > men.get(best, 0):
			best = s
	return best
