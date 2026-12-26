class_name CampaignArmy
extends Division
## An army on the campaign map. Both sides use it, so Austrian regiments keep their losses too.

var side := 0
var court := ""               # the German court this division belongs to, or "". See Courts.
var state := ""               # whose flag flies over it, if that is not the flag of its side: the first letters of a uniform
var arrives := false          # it is still on the way to the war
var title := ""
var at := ""                  # town, or "" while a broken army gathers again
var home := ""                # where it started
var steps := 0                # marches made this week. 2 means the week is spent.
var tired := 0                # weeks until a forced march is forgotten
var hungry := 0               # weeks without supply
var foraged := 0              # weeks of food taken from the country
var away := 0                 # weeks until a broken army returns
var wins := 0
var nation := {}              # boons from the head of state
var deeds: Array = []          # the orders carried out. Campaign fills it in.
var number := 0               # place among the armies
var dug := 0                  # weeks an Austrian corps has dug in here. See Temper.
var lives := 0                # weeks a French army has lived off the land
var spirit := {}              # boons from the temper of its state
var heart := 1.0              # the same, as an estimate
var fight := {}               # its last battle: {week, won}
const ALLY_MEN := 0.68        # size of a German regiment against a French one
var reforms: Array = []       # reforms this army has drilled. See Reforms.


## The title inside a sentence: "the Army of Germany", but "Hiller's corps".
func named() -> String:
	return title if "'s " in title else "the " + title


## The same at the start of a sentence: "The Army of Germany".
func who() -> String:
	return title if "'s " in title else "The " + title


## colonels: only a corps of the player has named colonels.
func raise_austrian(general_id: String, field: String, size: float, colonels := false) -> void:
	house = 1
	var g: Dictionary = Leaders.AUSTRIANS[general_id]
	general = {"id": general_id, "name": g.name, "text": g.text, "traits": [[g.trait[0], g.trait[1], g.boons]], "horse_boons": g.get("horse", {})}
	recruits = 250
	for u in Scenarios.armies(field):
		if u.side == 1:
			_raise(g.names[regiments.size()] if g.has("names") else u.name, u.arm, u.uniform, u.experience)
			if not colonels:
				regiments[-1].colonel = {}
			regiments[-1].full = int(regiments[-1].full * size)
			regiments[-1].men = regiments[-1].full


## An army of the war of 1747, from Army1747.
func raise_1747(id: String) -> void:
	_raise_from(id, Army1747.LIST[id], Army1747.SIZE)


## An army of the war of 1757, from Army1757.
func raise_1757(id: String) -> void:
	var g: Dictionary = Army1757.LIST[id]
	_raise_from(id, g, Army1757.SIZE)
	if g.has("late"):
		arrives = true
		away = g.late


func _raise_from(id: String, g: Dictionary, size: Array) -> void:
	house = g.house
	state = g.get("state", "fo")
	general = {"id": id, "name": g.name, "text": g.text, "traits": [[g.trait[0], g.trait[1], g.boons]], "horse_boons": {}}
	recruits = g.recruits
	for m in g.men:
		_raise(m[0], m[1], m[2], m[3])
		regiments[-1].full = int(regiments[-1].full * size[g.side] * (m[4] if m.size() > 4 else 1.0))
		regiments[-1].men = regiments[-1].full
		if g.side == 0:
			regiments[-1].colonel = {}


## The army of Hesse-Kassel, from Landgrave.
func raise_kassel() -> void:
	var g := Army1747.HESSIAN
	house = 3
	state = "hk"
	general = {"id": "frederick", "name": g.name, "text": g.text, "traits": [[g.trait[0], g.trait[1], g.boons]], "horse_boons": {}}
	recruits = 100
	for id in Landgrave.CORPS:
		var k: Dictionary = Landgrave.CORPS[id]
		_raise(k.name, k.arm, k.uniform, k.xp)
		regiments[-1].kassel = id
		regiments[-1].house = 3


## The small corps of the city of Frankfurt, from Banker.
func raise_frankfurt() -> void:
	var g := Banker.CORPS
	house = 3
	state = "ff"
	general = {"id": "holzhausen", "name": g.name, "text": g.text, "traits": [[g.trait[0], g.trait[1], g.boons]], "horse_boons": {}}
	recruits = 60
	for m in g.men:
		_raise(m[0], m[1], m[2], m[3])
		regiments[-1].full = int(regiments[-1].full * Banker.SIZE)
		regiments[-1].men = regiments[-1].full


## A division of the Confederation: the arms of a French one, with fewer men in each regiment.
func raise_ally(court_id: String) -> void:
	court = court_id
	var g: Dictionary = Leaders.ALLIES[Courts.LIST[court_id].general]
	general = {"id": Courts.LIST[court_id].general, "name": g.name, "text": g.text, "traits": [[g.trait[0], g.trait[1], g.boons]], "horse_boons": {}}
	recruits = 150
	var A := Formations.Arm
	var arms := [A.LINE_INFANTRY, A.LINE_INFANTRY, A.LINE_INFANTRY, A.LINE_INFANTRY, A.LIGHT_INFANTRY, A.HEAVY_CAVALRY, A.LIGHT_CAVALRY, A.ARTILLERY, A.ARTILLERY]
	for i in 9:
		_raise(g.names[i], arms[i], g.coats[arms[i]], g.xp[i])
		regiments[-1].colonel = {}
		regiments[-1].full = int(regiments[-1].full * ALLY_MEN)
		regiments[-1].men = regiments[-1].full


func boons(r: Dictionary, with_colonel := true) -> Dictionary:
	return Leaders.join(spirit, Leaders.join(Orders.boons(deeds, number, r.arm), Leaders.join(Leaders.join(Leaders.join(super(r, with_colonel), nation), Reforms.boons(reforms + r.get("school", []), r.arm)), Leaders.join(r.get("marks", {}), Purse.boons(r)))))


func men() -> int:
	return regiments.reduce(func(n, r): return n + r.men, 0)


func strength() -> float:
	return men() / float(regiments.reduce(func(n, r): return n + r.full, 0))


## Fighting value. A trooper or a gunner counts for more than one man on foot.
func power() -> float:
	var p := 0.0
	for r in regiments:
		if r.men >= r.full * LEAST and not r.get("out", false):
			p += r.men * [1.0, 1.0, 1.7, 1.4, 4.0][r.arm] * (0.55 + 0.75 * r.xp) * Reforms.power(reforms + r.get("school", []), r.arm) * Orders.power(deeds, number, r.arm)
	return p * heart * (1.0 - gloom() * 0.008)


## Morale lost before a battle to hunger and hard marches.
func gloom() -> float:
	return minf(24.0, 7.0 * hungry + (7.0 if tired > 0 else 0.0))


## Men lost on the road.
func thin(share: float) -> void:
	for r in regiments:
		var n := int(r.men * share)
		r.men -= n
		r.lost += n


## New recruits are shared out by themselves. The player can change the plan in camp until the army marches.
func settle_recruits() -> void:
	settle()
	share_out()


func rebuild() -> void:
	share_out()
	settle()
	for r in regiments:
		r.men = maxi(r.men, int(r.full * 0.45))
	hungry = 0


## A battle the player did not fight. "share" is the part of the army that falls.
func rough_battle(share: float, won: bool, honor: String) -> Array:
	var rows := []
	for r in regiments:
		if r.men < r.full * LEAST or r.get("out", false):
			tally(r, {}, won, honor)
			continue
		var part := clampf(share * rng.randf_range(0.5, 1.5), 0.02, 0.8)
		var b := boons(r)
		var fate := 0
		if not r.colonel.is_empty() and rng.randf() < 0.55 * part * b.get("risk", 1.0):
			fate = 2 if rng.randf() < 0.4 else 1
		rows.append(tally(r, {"lost": int(r.men * part), "kills": int(r.men * share * rng.randf_range(0.4, 1.5)), "gone": false, "steady": won and part < share,
			"fate": fate, "care": b.get("care", 1.0), "learn": b.get("learn", 1.0)}, won, honor))
	return rows


const KEEP := ["dug", "lives", "spirit", "heart", "house", "state", "court", "arrives", "general", "regiments", "recruits", "side", "title", "at", "home", "steps", "tired", "hungry", "foraged", "away", "wins", "nation", "reforms", "raw", "fight"]


func to_dict() -> Dictionary:
	var d := {"rng_seed": rng.seed, "rng_state": rng.state}
	for k in KEEP:
		var v = get(k)
		d[k] = v.duplicate(true) if v is Dictionary or v is Array else v
	return d


static func from_dict(d: Dictionary) -> CampaignArmy:
	var a := CampaignArmy.new()
	for k in KEEP:
		if not d.has(k):
			continue               # a save from before this field existed
		a.set(k, d[k].duplicate(true) if d[k] is Dictionary or d[k] is Array else d[k])
	a.rng.seed = d.rng_seed
	a.rng.state = d.rng_state
	return a
