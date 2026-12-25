class_name Division
extends RefCounted
## A general and his regiments: what lasts from battle to battle. War and CampaignArmy build on it.

const RAW := 0.30             # experience of a recruit
const LEAST := 0.20           # below this share of its strength a regiment stays in camp

var general := {}
var regiments: Array = []     # dictionaries. See _raise().
var recruits := 0
var house := 0                # whose colonels it has: 0 French, 1 Austrian
var raw := RAW                # reforms can change it
var rng := RandomNumberGenerator.new()


## The nine regiments of one of the French generals in Leaders.GENERALS.
func raise_french(general_id: String) -> void:
	general = Leaders.general(general_id, rng)
	recruits = general.recruits
	var A := Formations.Arm
	var g := general
	for i in 4:
		_raise(g.line[i], A.LINE_INFANTRY, "fr_line", g.xp + [0.12, 0.0, -0.04, -0.08][i])
	_raise(g.light, A.LIGHT_INFANTRY, "fr_light", g.xp + 0.06)
	_raise(g.heavy[0], A.HEAVY_CAVALRY, g.heavy[1], g.xp + 0.06)
	_raise(g.horse, A.LIGHT_CAVALRY, "fr_hussar", g.xp + 0.04)
	_raise("1re Batterie", A.ARTILLERY, "fr_gun", g.xp + 0.04)
	_raise("2e Batterie", A.ARTILLERY, "fr_gun", g.xp - 0.02)


func _raise(name: String, arm: int, uniform: String, xp: float) -> void:
	var men: int = Formations.ARM[arm].men if arm != Formations.Arm.ARTILLERY else Nations.crew(uniform)
	regiments.append({"name": name, "arm": arm, "uniform": uniform, "men": men, "full": men, "xp": xp,
		"colonel": Leaders.colonel(rng, arm, _names(), house), "choices": [], "draft": 0, "battles": 0, "honors": [], "kills": 0, "lost": 0, "last": {}})


func _names() -> Array:
	var out := [general.name]
	for r in regiments:
		if not r.colonel.is_empty():
			out.append(r.colonel.name)
		for c in r.choices:
			out.append(c.name)
	return out


# --- Camp -------------------------------------------------------------------

## Horses and guns cost more than muskets, so a trooper or a gunner takes the place of two recruits.
static func price(arm: int) -> int:
	return 1 if Formations.is_infantry(arm) else 2


## Plans recruits for a regiment. Nothing is final until the division marches. Returns the change.
func give(i: int, n: int) -> int:
	var r: Dictionary = regiments[i]
	var p := price(r.arm)
	if r.has("hired"):
		return 0                   # its own state fills it up. See Purse.
	n = clampi(n, -r.draft, mini(r.full - r.men - r.draft, recruits / p))
	r.draft += n
	recruits -= n * p
	return n


func unplan() -> void:
	for i in regiments.size():
		give(i, -regiments[i].draft)


## Shares the recruits so that the weakest regiments fill up first.
func share_out() -> void:
	unplan()
	while true:
		var worst := -1
		var least := 0.995
		for i in regiments.size():
			var r: Dictionary = regiments[i]
			if r.has("hired"):
				continue
			var part: float = (r.men + r.draft) / float(r.full)
			if part < least and recruits >= price(r.arm):
				least = part
				worst = i
		if worst < 0 or give(worst, 10) == 0:
			return


func appoint(i: int, choice: int) -> void:
	regiments[i].colonel = regiments[i].choices[choice]
	regiments[i].choices = []


func vacancies() -> Array:
	return range(regiments.size()).filter(func(i): return not regiments[i].choices.is_empty())


## Experience of a regiment once its planned recruits have joined.
func mixed_xp(r: Dictionary) -> float:
	return (r.xp * r.men + raw * r.draft) / maxf(1.0, r.men + r.draft)


## The general's boons for one regiment, with its colonel's and those of its battle honors.
func boons(r: Dictionary, with_colonel := true) -> Dictionary:
	var out := {}
	for t in general.traits:
		out = Leaders.join(out, t[2])
	if Formations.is_cavalry(r.arm):
		out = Leaders.join(out, general.get("horse_boons", {}))
	if not r.honors.is_empty():
		out = Leaders.join(out, {"nerve": 1.0 - 0.015 * mini(4, r.honors.size())})
	if with_colonel and not r.colonel.is_empty() and not r.colonel.out:
		out = Leaders.join(out, Leaders.TRAITS[r.colonel.trait].boons)
	return out


# --- Battle -----------------------------------------------------------------

## Takes in the recruits, and fills every empty colonel's post.
func settle() -> void:
	for i in vacancies():
		appoint(i, 0)
	for r in regiments:
		r.xp = mixed_xp(r)
		r.men += r.draft
		r.draft = 0


## A place for every regiment, whatever their number. Ground.deploy() puts them in line.
func places(side: int) -> Array[Regiment]:
	var out: Array[Regiment] = []
	for r in regiments:
		out.append(Scenarios._make(side, r.name, r.arm, r.uniform, r.xp, Vector2.ZERO, [Formations.Form.LINE, Formations.Form.SKIRMISH, Formations.Form.LINE, Formations.Form.LINE, Formations.Form.DEPLOYED][r.arm]))
	return out


## The regiments take the places of the scenario's own, each in a place of its arm.
## Returns the ones of this side that are strong enough to fight.
func take_places(list: Array, side: int) -> Array[Regiment]:
	var out: Array[Regiment] = []
	var left := regiments.duplicate()
	for u: Regiment in list:
		if u.side != side:
			continue
		# A division of another state can have fewer regiments of an arm than the place offers.
		var k := left.find_custom(func(x): return x.arm == u.arm)
		if k < 0:
			continue
		var r: Dictionary = left.pop_at(k)
		if r.men < r.full * LEAST or r.get("out", false):
			continue
		u.name = r.name
		u.uniform = r.uniform
		u.experience = r.xp
		u.men = r.men
		u.max_men = r.men
		u.morale = 76.0 + 24.0 * r.xp
		u.boons = boons(r)
		u.plain_boons = boons(r, false)
		if not r.colonel.is_empty() and not r.colonel.out:
			u.colonel = r.colonel.name
			u.character = Leaders.TRAITS[r.colonel.trait].name
		out.append(u)
	return out


## Reads a finished battle. Returns one report row for each regiment that fought:
## {name, men, lost, back, kills, news}.
func read_back(b: Battle, side: int, honor: String) -> Array:
	var won := b.winner == side
	var rows := []
	for r in regiments:
		var u: Regiment = null
		for x in b.units:
			if x.side == side and x.name == r.name:
				u = x
		if u == null:
			tally(r, {}, won, honor)
			continue
		rows.append(tally(r, {"lost": u.max_men - u.men, "kills": u.kills, "gone": u.state == Regiment.State.GONE and not u.escaped,
			"steady": u.fighting() and u.routs == 0, "fate": u.fate, "care": u.boon("care"), "learn": u.boon("learn")}, won, honor))
	return rows


## Writes one regiment's battle into its record. "did" is empty if it stayed out.
func tally(r: Dictionary, did: Dictionary, won: bool, honor: String) -> Dictionary:
	if not r.colonel.is_empty() and r.colonel.out:
		r.colonel.out = false              # the wound has had time to heal
	if did.is_empty():
		r.last = {}
		return {}
	var lost: int = did.lost
	var back := int(lost * minf(0.7, (0.45 if won else 0.28) * did.care * (0.8 if did.gone else 1.0)))
	r.men = r.men - lost + back
	r.battles += 1
	r.kills += did.kills
	r.lost += lost - back
	var news := []
	# A hard fight teaches more than a quiet day. The last steps to mastery come slowly.
	var lesson: float = 0.05 + 0.10 * minf(1.0, did.kills / (0.3 * r.full)) + (0.02 if won else 0.0)
	r.xp = minf(0.97, r.xp + (1.0 - r.xp) * lesson * did.learn)
	if (won and did.kills > maxf(lost * 1.3, 0.2 * r.full) and did.steady) or did.kills > 0.45 * r.full:
		r.honors.append(honor)
		news.append("Battle honor")
	if not r.colonel.is_empty():
		r.colonel.battles += 1
		if did.fate == 1:
			r.colonel.out = true
			news.append("Col. %s wounded" % r.colonel.name)
		elif did.fate == 2:
			news.append("Col. %s killed" % r.colonel.name)
			r.colonel = {}
			for k in 2:
				r.choices.append(Leaders.colonel(rng, r.arm, _names(), r.get("house", house)))
			while r.choices[1].trait == r.choices[0].trait:
				r.choices[1] = Leaders.colonel(rng, r.arm, _names(), r.get("house", house))
	r.last = {"lost": lost, "back": back, "kills": did.kills}
	return {"name": r.name, "men": r.men, "lost": lost, "back": back, "kills": did.kills, "news": ", ".join(news)}
