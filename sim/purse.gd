class_name Purse
extends RefCounted
## The purse of the Dutch Republic: one number, in thousands of guilders. It pays for hired regiments and for loans.
##
## There is no other economy. The provinces pay for the Dutch army itself. What is left comes in each week, and towns that
## fall take their share with them. The purse buys three things: regiments from Hesse-Kassel, recruits, and time.
##
## A contract runs for TERM weeks. It costs levy money at once and pay each week. Each dead man costs blood money, and the
## landgrave then sends another man for every second one. If the pay does not come, the regiment loses heart. After two
## unpaid weeks it goes home. A regiment that goes home keeps its name, men and experience, and can be hired again.
##
## The bankers of Frankfurt lend against good news. "credit" runs from 0 to 100. Loans come back in equal parts each week.
## A missed payment costs credit. Below LEAST_CREDIT nobody lends.
##
## Campaign holds the state in "purse": {gold, first, credit, taxed, hired, home, loans, coming}. docs/purse.md has the sources.

const START := 170
const GRANT := 8              # what the provinces send each week, beside the taxes of the towns
const TERM := 8
const BLOOD := 0.05           # for one dead man
const HOSTED := 2             # hired regiments that one army can take in
const PATIENCE := 2           # unpaid weeks until a hired regiment leaves
const SULK := 1.18            # how much more losses shake a regiment that is owed money
const LOAN_WEEKS := 10
const LEAST_CREDIT := 35.0
const LEAST_WILL := 30.0      # bankers read the news too
const TAX := 90
const TAX_WILL := 6
const TAX_REST := 4
const RECRUITS := [70, 300]   # price, men

## What Hesse-Kassel has to rent. xp: its regiments drill all year. levy: paid at once. pay: each week.
const CORPS := {
	"mansbach": {"name": "Mansbach", "arm": 0, "uniform": "hk_line", "xp": 0.72, "levy": 45, "pay": 8, "text": "It fought almost to the last man at Rocoux in 1746. New men now carry its name."},
	"donop": {"name": "Donop", "arm": 0, "uniform": "hk_line", "xp": 0.66, "levy": 40, "pay": 7, "text": "Tall men, tight coats and three shots a minute."},
	"maximilian": {"name": "Prinz Maximilian", "arm": 0, "uniform": "hk_line", "xp": 0.62, "levy": 36, "pay": 7, "text": "The regent gave it to his brother, and watches how it is used."},
	"grenadiers": {"name": "Hessian Grenadiers", "arm": 0, "uniform": "hk_line", "xp": 0.80, "levy": 60, "pay": 11, "text": "The best men of every regiment. The regent asks a high price, and gets it."},
	"dragoons": {"name": "Prinz Friedrich Dragoons", "arm": 2, "uniform": "hk_heavy", "xp": 0.66, "levy": 55, "pay": 11, "text": "Heavy men on heavy horses. They eat a great deal."},
}
const SUMS := [100, 200]      # what one can ask for in Frankfurt


static func begin(c: Campaign) -> void:
	c.purse = {"gold": START, "first": "hesse", "credit": 60.0, "taxed": -9, "hired": [], "home": {}, "loans": [], "arrears": 0}


# --- The sums ---------------------------------------------------------------

static func income(c: Campaign) -> int:
	var n := GRANT + Temper.taxes(c)
	for t in Campaign.TOWNS:
		if c.owner[t] == 1 and not t in c.drowned and not Siege.on(c, t):
			n += Campaign.TOWNS[t].get("tax", 0)
	return n


## What falls due at the end of this week: [[text, sum], ...].
static func bills(c: Campaign) -> Array:
	var out := []
	for h in c.purse.hired:
		out.append(["Pay for %s" % CORPS[h.id].name, CORPS[h.id].pay + h.owed])
	for l in c.purse.loans:
		out.append(["Frankfurt, %d weeks left" % l.left, part(l)])
	return out


static func due(c: Campaign) -> int:
	return bills(c).reduce(func(n, b): return n + b[1], 0)


static func part(loan: Dictionary) -> int:
	return ceili(loan.owed / float(loan.left))


## Interest for the whole loan, in a hundred.
static func interest(c: Campaign) -> int:
	var n := 10 if c.purse.credit >= 70.0 else (15 if c.purse.credit >= 50.0 else 25)
	return n - (n + 2) / 3 if Temper.has(c, "republic") == 1 and Temper.level(c, 1) <= -4.0 else n


# --- Hired regiments --------------------------------------------------------

static func levy(c: Campaign, id: String) -> int:
	# A regent who was left unpaid asks for his money first.
	return CORPS[id].levy + c.purse.arrears


static func contract(c: Campaign, id: String) -> Dictionary:
	for h in c.purse.hired:
		if h.id == id:
			return h
	return {}


## Armies a regiment can join.
static func hosts(c: Campaign) -> Array:
	return c.own_armies(1).filter(func(a): return a.at != "" and _guests(c, a) < HOSTED)


static func _guests(c: Campaign, a: CampaignArmy) -> int:
	return c.purse.hired.filter(func(h): return c.armies[h.army] == a).size()


## Why a regiment cannot be hired now, or "".
static func block(c: Campaign, id: String) -> String:
	if not contract(c, id).is_empty():
		return "Under contract"
	if c.purse.gold < levy(c, id):
		return "Not enough money"
	return ""


## The regiment takes a week on the road, so it joins when the week closes.
static func hire(c: Campaign, id: String, a: CampaignArmy) -> bool:
	if block(c, id) != "" or not a in hosts(c):
		return false
	c.purse.gold -= levy(c, id)
	c.purse.arrears = 0
	c.purse.hired.append({"id": id, "army": c.armies.find(a), "left": TERM, "owed": 0, "late": 0, "here": false, "seen": 0})
	c._tell("%s is on the road to %s." % [CORPS[id].name, a.named()], a.at)
	return true


static func renew_price(id: String) -> int:
	return roundi(CORPS[id].levy * 0.4)


static func can_renew(c: Campaign, id: String) -> bool:
	var h := contract(c, id)
	return not h.is_empty() and h.left <= 3 and c.purse.gold >= renew_price(id)


static func renew(c: Campaign, id: String) -> bool:
	if not can_renew(c, id):
		return false
	c.purse.gold -= renew_price(id)
	contract(c, id).left += TERM
	return true


static func regiment(c: Campaign, h: Dictionary) -> Dictionary:
	for r in c.armies[h.army].regiments:
		if r.get("hired", "") == h.id:
			return r
	return {}


static func _join(c: Campaign, h: Dictionary) -> void:
	var a: CampaignArmy = c.armies[h.army]
	h.here = true
	if c.purse.home.has(h.id):
		a.regiments.append(c.purse.home[h.id])
		c.purse.home.erase(h.id)
		a.regiments[-1].marks = {}
	else:
		var k: Dictionary = CORPS[h.id]
		var old := a.house
		a.house = 3
		a._raise(k.name, k.arm, k.uniform, k.xp)
		a.house = old
		a.regiments[-1].hired = h.id
		a.regiments[-1].house = 3
	h.seen = a.regiments[-1].lost
	c._tell("%s has joined %s." % [CORPS[h.id].name, a.named()], a.at)


static func _leave(c: Campaign, h: Dictionary, why: String) -> void:
	var a: CampaignArmy = c.armies[h.army]
	var r := regiment(c, h)
	c.purse.hired.erase(h)
	if not r.is_empty():
		a.regiments.erase(r)
		c.purse.home[h.id] = r
	c._tell("%s %s" % [CORPS[h.id].name, why], a.at)


# --- Loans ------------------------------------------------------------------

static func debt(c: Campaign) -> int:
	return c.purse.loans.reduce(func(n, l): return n + l.owed, 0)


## The most that Frankfurt will have out at one time.
static func limit(c: Campaign) -> int:
	return int(c.purse.credit * 5.0)


static func loan_block(c: Campaign, sum: int) -> String:
	if c.purse.credit < LEAST_CREDIT:
		return "Your word is worth nothing in Frankfurt now"
	if c.will[1] < LEAST_WILL:
		return "The bankers think you are losing"
	if debt(c) + sum > limit(c):
		return "Too much debt. They stop at %d" % limit(c)
	return ""


static func borrow(c: Campaign, sum: int) -> bool:
	if loan_block(c, sum) != "":
		return false
	c.purse.gold += sum
	c.purse.loans.append({"owed": ceili(sum * (1.0 + interest(c) / 100.0)), "left": LOAN_WEEKS, "sum": sum})
	return true


## Pays a loan back at once. The bankers like that, but the interest stays.
static func settle(c: Campaign) -> bool:
	if c.purse.loans.is_empty() or c.purse.gold < c.purse.loans[0].owed:
		return false
	c.purse.gold -= c.purse.loans[0].owed
	c.purse.loans.pop_front()
	c.purse.credit = minf(100.0, c.purse.credit + 8.0)
	return true


# --- Other ways to turn money into war --------------------------------------

static func can_tax(c: Campaign) -> bool:
	return c.week - c.purse.taxed >= TAX_REST and c.will[1] > TAX_WILL + 5


static func tax(c: Campaign) -> bool:
	if not can_tax(c):
		return false
	c.purse.taxed = c.week
	c.purse.gold += TAX
	c.shift_will(1, -TAX_WILL)
	return true


static func recruit(c: Campaign, a: CampaignArmy) -> bool:
	if c.purse.gold < RECRUITS[0] or a.at == "" or a.side != 1:
		return false
	c.purse.gold -= RECRUITS[0]
	a.unplan()
	a.recruits += RECRUITS[1]
	a.share_out()
	return true


## Who waits if the money does not reach: "hesse" is paid first, or "frankfurt" is.
static func turn_round(c: Campaign) -> void:
	c.purse.first = "frankfurt" if c.purse.first == "hesse" else "hesse"


# --- The week ---------------------------------------------------------------

static func week(c: Campaign) -> void:
	if c.purse.is_empty():
		return
	c.purse.gold += income(c)
	for who in (["hesse", "frankfurt"] if c.purse.first == "hesse" else ["frankfurt", "hesse"]):
		if who == "hesse":
			_pay_hesse(c)
		else:
			_pay_frankfurt(c)
	for h in c.purse.hired.duplicate():
		if not h.here:
			if c.armies[h.army].at != "":
				_join(c, h)
			continue
		h.left -= 1
		if h.late >= PATIENCE:
			c.purse.arrears += h.owed
			_leave(c, h, "has marched home. It was not paid.")
		elif h.left <= 0:
			_leave(c, h, "has served its term and marches home.")
	# At home the ranks fill up again, with raw men.
	for id in c.purse.home:
		var r: Dictionary = c.purse.home[id]
		var n: int = mini(r.full - r.men, int(r.full * 0.08))
		r.xp = (r.xp * r.men + 0.45 * n) / maxf(1.0, r.men + n)
		r.men += n


static func _pay_hesse(c: Campaign) -> void:
	for h in c.purse.hired:
		if not h.here:
			continue
		var r := regiment(c, h)
		var due: int = CORPS[h.id].pay + h.owed
		if c.purse.gold >= due:
			c.purse.gold -= due
			h.owed = 0
			h.late = 0
			r.erase("sulks")
		else:
			h.owed = due
			h.late += 1
			r.sulks = true
			c._tell("%s was not paid. %s" % [CORPS[h.id].name, "It will wait one more week." if h.late < PATIENCE else "It packs its wagons."], c.armies[h.army].at)
		# Blood money for the men who did not come back. The regent sends a man for every second one.
		var dead: int = r.lost - h.seen
		var price := ceili(dead * BLOOD)
		if dead > 0 and c.purse.gold >= price:
			c.purse.gold -= price
			h.seen = r.lost
			var more := mini(r.full - r.men, dead / 2)
			r.xp = (r.xp * r.men + 0.45 * more) / maxf(1.0, r.men + more)
			r.men += more
			c._tell("Hesse-Kassel gets %d,000 guilders for the dead of %s, and sends %d men." % [price, CORPS[h.id].name, more], "")


static func _pay_frankfurt(c: Campaign) -> void:
	for l in c.purse.loans.duplicate():
		var due := part(l)
		if c.purse.gold >= due:
			c.purse.gold -= due
			l.owed -= due
			l.left -= 1
			c.purse.credit = minf(100.0, c.purse.credit + 1.5)
			if l.owed <= 0 or l.left <= 0:
				c.purse.loans.erase(l)
				c._tell("The loan from Frankfurt is paid back.", "")
		else:
			c.purse.credit = maxf(0.0, c.purse.credit - 15.0)
			l.owed += ceili(due * 0.1)
			c.shift_will(1, -2.0)
			c._tell("You missed a payment to Frankfurt. All Amsterdam knows it.", "")


## Boons of a hired regiment that is owed money.
static func boons(r: Dictionary) -> Dictionary:
	return {"nerve": SULK, "steel": 0.94} if r.get("sulks", false) else {}


## A last word on the money, for the end of the war.
static func fate(c: Campaign) -> String:
	if c.purse.is_empty() or debt(c) == 0:
		return ""
	return " The Republic still owes Frankfurt %d,000 guilders." % debt(c)
