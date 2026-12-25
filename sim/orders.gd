class_name Orders
extends RefCounted
## Orders from the Emperor: a tree of goals on three roads. Each order opens the next one on its road.
##
## The player answers an open order in one of three ways:
##   obey      do it by the Emperor's date. A little will if kept, a little lost if broken.
##   sooner    promise it in about half the time. Much will if kept, much lost if broken.
##   refuse    it costs will at once and earns nothing, but the next order opens.
## The deed itself always earns the named reward, promised or not, early or late. A broken promise costs only will.
##
## road      0 Vienna, 1 Italy, 2 the army
## goal      see met()          weeks    the Emperor's date, counted from the answer
## reward    {name, text, who, arms, boons, state, power, fx}
##   who     index of the French army that gets the boons, or -1 for both
##   state   like Reforms: {draft, raw, straggle, drill, glory}
##   fx      effects at once, as in CampaignEvents.apply()
## docs/orders.md says what each one rests on.

const ROADS := ["The road to Vienna", "The war in Italy", "The army"]
const REFUSE := 4.0           # will lost by refusing
const KEPT := [2.0, 7.0]      # will gained by a promise kept: the Emperor's date, or sooner
const BROKEN := [3.0, 8.0]

const LIST := {
	"inn": {"road": 0, "name": "Over the Inn", "weeks": 5, "goal": {"towns": ["salzburg"]}, "ask": "Take Salzburg.",
		"text": "The Austrians think they are the ones attacking. Correct them. I want my dispatches dated from Salzburg.",
		"reward": {"name": "The Tyrol hunters", "text": "Bavarian foresters join your light regiments. They shoot 8% better in both armies.",
			"who": -1, "arms": [1], "boons": {"aim": 1.08}, "power": 1.05}},
	"danube": {"road": 0, "name": "The bridges of the Danube", "weeks": 5, "goal": {"towns": ["linz", "krems"]}, "ask": "Hold Linz and Krems.",
		"text": "They will burn every bridge between you and Vienna. I do not wish to hear about bridges. I wish to hear that you have crossed.",
		"reward": {"name": "The pontoon train", "text": "Boats on wagons follow your armies. Forced marches cost half as many men.",
			"state": {"straggle": 0.5}}},
	"vienna": {"road": 0, "name": "The keys of Vienna", "weeks": 5, "goal": {"towns": ["vienna"]}, "ask": "Take Vienna.",
		"text": "I slept at Schönbrunn in 1805. The beds were good. Have my room made ready.",
		"reward": {"name": "The Vienna arsenal", "text": "The arsenal falls with its guns and powder. Your batteries fire 10% faster.",
			"who": -1, "arms": [4], "boons": {"load": 1.10}, "power": 1.06}},
	"thunder": {"road": 0, "name": "One clap of thunder", "weeks": 4, "goal": {"wins_with": "vienna"}, "ask": "Win a battle while you hold Vienna.",
		"text": "A capital is only a city. An army is a war. Find theirs and finish it.",
		"reward": {"name": "A marshal's baton", "text": "Your general gets his baton on the field. Losses shake both armies 5% less, and Austria loses 6 will.",
			"who": -1, "arms": [0, 1, 2, 3, 4], "boons": {"nerve": 0.95}, "power": 1.04, "fx": {"foe_will": -6}}},

	"trieste": {"road": 1, "name": "A harbor for the Emperor", "weeks": 5, "goal": {"towns": ["trieste"]}, "ask": "Take Trieste.",
		"text": "The English unload silver at Trieste as if it were London. Close the shop.",
		"reward": {"name": "The warehouses of Trieste", "text": "English cloth and boots for everyone. Both armies tire 8% more slowly.",
			"who": -1, "arms": [0, 1, 2, 3, 4], "boons": {"wind": 0.92}, "power": 1.02}},
	"passes": {"road": 1, "name": "Through the passes", "weeks": 5, "goal": {"towns": ["villach", "laibach"]}, "ask": "Hold Villach and Laibach.",
		"text": "There are forts in the passes, and men in the forts. I crossed worse mountains with worse shoes.",
		"reward": {"name": "Mountain guides", "text": "Guides lead the Army of Italy by the short paths. Its regiments march 6% faster.",
			"who": 1, "arms": [0, 1, 2, 3, 4], "boons": {"march": 1.06}, "power": 1.03}},
	"join": {"road": 1, "name": "The two armies meet", "weeks": 4, "goal": {"meet": true}, "ask": "Bring both armies within one road of each other, both on Austrian soil.",
		"text": "Two armies apart are two errands. Two armies together are a hammer.",
		"reward": {"name": "One Grande Armée", "text": "The staffs share a table. Each army learns every reform the other has drilled.",
			"fx": {"share": true, "will": 3}}},
	"raab": {"road": 1, "name": "A granddaughter of Marengo", "weeks": 4, "goal": {"towns": ["raab"]}, "ask": "Take Raab.",
		"text": "They gather again at Raab, behind the river, with half of Hungary. Do not let them finish.",
		"reward": {"name": "The Iron Crown", "text": "The Emperor hands out the Iron Crown. Foot in the Army of Italy hits 8% harder.",
			"who": 1, "arms": [0, 1], "boons": {"steel": 1.08}, "power": 1.05}},

	"blood": {"road": 2, "name": "Boys into soldiers", "weeks": 5, "goal": {"wins": 2}, "ask": "Win two battles.",
		"text": "You write that your men are boys. So was I. Show them a victory.",
		"reward": {"name": "The bulletin", "text": "Paris reads of you at breakfast. Each victory gives France 2 more will.",
			"state": {"glory": 2.0}}},
	"school": {"road": 2, "name": "A school of war", "weeks": 5, "goal": {"drilled": 1}, "ask": "Have both armies drill the same reform.",
		"text": "Everyone sends me plans. Send me two armies that drill alike.",
		"reward": {"name": "The model camp", "text": "Straw huts in straight rows. An army can drill two reforms in one week.",
			"state": {"drill": 1.0}}},
	"honors": {"road": 2, "name": "Names for the flags", "weeks": 5, "goal": {"honors": 5}, "ask": "Your regiments hold five battle honors between them.",
		"text": "There is still white silk on your flags. I dislike white silk.",
		"reward": {"name": "Into the Guard", "text": "Your most honored regiment joins the Guard. It hits 10% harder, and losses shake it 12% less.",
			"fx": {"guard": true}}},
	"mustaches": {"road": 2, "name": "Old mustaches", "weeks": 5, "goal": {"xp": 0.72}, "ask": "Bring one army to an average experience of 72.",
		"text": "I want an army that grumbles. Only veterans grumble well.",
		"reward": {"name": "The grumblers", "text": "Old soldiers take the young ones in hand. Recruits arrive much less raw.",
			"state": {"raw": 0.12}}},
}


static func on(road: int) -> Array:
	return LIST.keys().filter(func(id): return LIST[id].road == road)


## The order now open on a road, or "" once the road is done.
static func open_on(c: Campaign, road: int) -> String:
	for id in on(road):
		if not id in c.deeds and not id in c.refused:
			return id
	return ""


## True if the goal is met now.
static func met(c: Campaign, id: String) -> bool:
	var g: Dictionary = LIST[id].goal
	var mine := c.own_armies(0)
	if g.has("towns"):
		return g.towns.all(func(t): return c.owner[t] == 0)
	if g.has("wins_with"):
		return c.owner[g.wins_with] == 0 and mine.any(func(a): return a.fight.get("won", false) and a.fight.week >= c.week - 1 and a.fight.get("holding", false))
	if g.has("meet"):
		return mine.all(func(a): return a.at != "" and Campaign.TOWNS[a.at].side == 1) and Campaign.distance(mine[0].at, mine[1].at) <= 1
	return progress(c, id)[0] >= progress(c, id)[1]


## How far a counted goal has come: [now, needed].
static func progress(c: Campaign, id: String) -> Array:
	var g: Dictionary = LIST[id].goal
	var mine := c.own_armies(0)
	if g.has("towns"):
		return [g.towns.filter(func(t): return c.owner[t] == 0).size(), g.towns.size()]
	if g.has("wins"):
		return [mine.reduce(func(n, a): return n + a.wins, 0), g.wins]
	if g.has("drilled"):
		return [mine[0].reforms.filter(func(r): return r in mine[1].reforms).size(), g.drilled]
	if g.has("honors"):
		return [mine.reduce(func(n, a): return n + a.regiments.reduce(func(k, r): return k + r.honors.size(), 0), 0), g.honors]
	if g.has("xp"):
		var top := 0.0
		for a in mine:
			top = maxf(top, a.regiments.reduce(func(n, r): return n + r.xp * r.men, 0.0) / maxf(1.0, a.men()))
		return [int(top * 100), int(g.xp * 100)]
	return [int(met(c, id)), 1]


## Weeks for a promise. "how" is 0 for the Emperor's date and 1 for sooner.
static func weeks(id: String, how: int) -> int:
	return LIST[id].weeks if how == 0 else ceili(LIST[id].weeks * 0.5)


## Boons and power that finished orders give to one arm of one army.
static func boons(deeds: Array, army: int, arm: int) -> Dictionary:
	var out := {}
	for id in deeds:
		if _touches(id, army, arm):
			out = Leaders.join(out, LIST[id].reward.boons)
	return out


static func power(deeds: Array, army: int, arm: int) -> float:
	var p := 1.0
	for id in deeds:
		if _touches(id, army, arm):
			p *= LIST[id].reward.power
	return p


static func _touches(id: String, army: int, arm: int) -> bool:
	var r: Dictionary = LIST[id].reward
	return r.has("boons") and r.who in [-1, army] and arm in r.arms


## What finished orders do to the whole state: the sum of a key.
static func state(deeds: Array, key: String) -> float:
	return deeds.reduce(func(x, id): return x + LIST[id].reward.get("state", {}).get(key, 0.0), 0.0)
