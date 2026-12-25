class_name War
extends Division
## The short war: one division, five set battles. The first army to win three wins the war.
##
## Battle knows nothing about the war. muster() makes regiments for a battle, and finish() reads them afterward.
## The large campaign with a map is in campaign.gd.

const STAGES := [
	["laber_1809", "April 1809", "The Austrians have entered Bavaria."],
	["piave_1809", "May 1809", "New orders send you over the Alps to Italy."],
	["danube_1809", "July 1809", "The Army of Italy joins the Emperor on the Danube."],
	["laber_1809", "August 1809", "The truce fails. The war goes back to Bavaria."],
	["danube_1809", "September 1809", "Both armies are worn out. This battle decides the war."],
]
const FOE_GENERAL := {"laber_1809": "hohenzollern", "piave_1809": "frimont", "danube_1809": "hohenzollern"}
const TO_WIN := 3
const DRAFT := 520            # recruits who arrive after each battle
const HARD_DRAFT := 130      # and more after a defeat
const REST_DRAFT := 280       # more who arrive if the division waits two weeks
const REST_FOE := 0.05        # and what the Austrians gain meanwhile

var stage := 0
var wins := 0
var defeats := 0
var foe := 0.94               # Austrian strength, as a share of full regiments
var rested := false
var story: Array = []         # one line for each battle


static func begin(general_id: String, war_seed: int) -> War:
	var w := War.new()
	w.rng.seed = war_seed
	w.raise_french(general_id)
	return w


func field() -> String:
	return STAGES[stage][0]


func when() -> String:
	return STAGES[stage][1]


## 0 if France won the war, 1 if Austria did, -1 while it goes on.
func result() -> int:
	return 0 if wins >= TO_WIN else (1 if defeats >= TO_WIN else -1)


# --- Camp -------------------------------------------------------------------

## Two weeks in camp. Recruits and wounded colonels arrive. The Austrians gather strength too.
func rest() -> bool:
	if rested:
		return false
	rested = true
	recruits += REST_DRAFT
	foe = minf(1.12, foe + REST_FOE)
	for r in regiments:
		if not r.colonel.is_empty():
			r.colonel.out = false
		r.xp += maxf(0.0, 0.5 - r.xp) * 0.15          # drill helps the rawest most
	return true


# --- Battle -----------------------------------------------------------------

## Takes in the recruits and sets up the next battle.
func march() -> Battle:
	settle()
	return muster()


func muster() -> Battle:
	var list := Scenarios.armies(field())
	var out := take_places(list, 0)
	var enemy: Dictionary = Leaders.AUSTRIANS[FOE_GENERAL[field()]]
	for u in list:
		if u.side == 0:
			continue
		u.men = roundi(u.men * foe)
		u.experience = minf(0.8, u.experience + 0.015 * stage)
		u.boons = enemy.boons.duplicate()
		if u.is_cavalry():
			u.boons = Leaders.join(u.boons, enemy.get("horse", {}))
		u.plain_boons = u.boons.duplicate()
		u.max_men = u.men
		u.morale = 76.0 + 24.0 * u.experience
		out.append(u)
	return Scenarios.start_with(field(), out, rng.randi())


## Reads a finished battle. Returns the report rows of read_back().
func finish(b: Battle) -> Array:
	var won := b.winner == 0
	var honor := "%s, %s" % [Scenarios.LIST[b.scenario].name.trim_prefix("The "), when()]
	var rows := read_back(b, 0, honor)
	story.append("%s: %s. We lost %d men, the Austrians %d." % [honor, "victory" if won else "defeat", b.losses(0), b.losses(1)])
	if won:
		wins += 1
	else:
		defeats += 1
	foe = clampf(foe + 0.07 - 0.25 * b.losses(1) / float(maxi(1, b.start_men[1])) - (0.03 if won else 0.0), 0.75, 1.12)
	recruits += DRAFT + (0 if won else HARD_DRAFT)
	rested = false
	if result() < 0:
		stage += 1
	return rows


# --- Saving -----------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"general": general.duplicate(true), "regiments": regiments.duplicate(true), "stage": stage, "wins": wins, "defeats": defeats,
		"recruits": recruits, "foe": foe, "rested": rested, "story": story.duplicate(), "rng_seed": rng.seed, "rng_state": rng.state}


static func from_dict(d: Dictionary) -> War:
	var w := War.new()
	for k in ["general", "regiments", "stage", "wins", "defeats", "recruits", "foe", "rested", "story"]:
		w.set(k, d[k].duplicate(true) if d[k] is Dictionary or d[k] is Array else d[k])
	w.rng.seed = d.rng_seed
	w.rng.state = d.rng_state
	return w
