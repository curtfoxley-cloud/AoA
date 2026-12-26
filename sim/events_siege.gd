class_name EventsSiege
extends RefCounted
## Events around a fortress. They can happen in every war with a map, to whoever lies before the walls or behind them.
## The format is that of CampaignEvents. All of them are invented. docs/sieges.md names the customs they rest on.
##
## ours     true if the event is about a town of the player's that is besieged, and false if the player besieges one

const WARS := ["1809", "1747", "1757"]
const LIST := {
	"sg_sortie": {"war": WARS, "ours": false, "title": "A sortie at midnight", "chance": 0.35, "names": "siege",
		"text": "At midnight three hundred men came out of %s without a sound. They drove nails into two of your guns and went home with your breakfast. The gunners think that they will come again.",
		"choices": [
			["Double the guard", "Nobody sleeps. 2 men in 100 fall sick.", {"thin": 0.02}],
			["Leave the trench half empty, and wait", "If they fall into the trap, the walls lose men and guns. If they do not, you lose the week's work.", {"odds": [0.55, {"walls": -0.15}, {"walls": 0.15}]}]]},
	"sg_gate": {"war": WARS, "ours": false, "title": "The useless mouths", "chance": 0.4, "names": "siege",
		"text": "The governor of %s has counted his bread, and then his people. This morning he opened a gate and sent out the old, the sick and the children. They stand between the lines and look at you.",
		"choices": [
			["Let them through", "You gain 3 will. The garrison has bread for one more week.", {"will": 3, "stores": 1}],
			["Send them back", "The garrison has bread for two weeks less. You lose 4 will.", {"stores": -2, "will": -4}]]},
	"sg_mine": {"war": WARS, "ours": false, "title": "Forty barrels", "chance": 0.35, "names": "siege",
		"text": "A captain of miners has listened to the ground before %s with a drum and three peas. He asks for a week, forty barrels of powder and no questions.",
		"choices": [
			["Give him the powder", "In a week the mine opens the wall, or it opens the trench.", {"later": [1, {"odds": [0.6, {"walls": -0.35}, {"thin": 0.03}]}]}],
			["Trust the guns", "The gunners are flattered. They work faster.", {"walls": -0.06}]]},
	"sg_water": {"war": WARS, "ours": false, "title": "Water in the trenches", "chance": 0.35, "names": "siege",
		"text": "It has rained on %s for five days. The trenches are canals. The men stand in them to the knee and cough, and the surgeon has stopped making jokes.",
		"choices": [
			["Pull back and dry out", "The enemy mends a tenth of the walls.", {"walls": 0.10}],
			["Stay in the mud", "3 men in 100 fall sick.", {"thin": 0.03}]]},
	"sg_button": {"war": WARS, "ours": true, "title": "A letter in a button", "chance": 0.45, "names": "siege",
		"text": "A boy has come through the lines from %s. The governor's letter was rolled up in a button of his coat. It says: I can hold, or I can save the garrison. Tell me which you need.",
		"choices": [
			["Hold to the last loaf", "The bread is cut in half. The town can hold for two more weeks.", {"stores": 2}],
			["Save the garrison", "The town opens its gates. Its men march out and join your nearest army.", {"yield": true}]]},
	"sg_bells": {"war": WARS, "ours": true, "title": "Baskets of earth", "chance": 0.4, "names": "siege",
		"text": "Every evening the bells of %s ring, and the townspeople carry earth to the walls. The baker brings flour sacks. The priest brings the pews.",
		"choices": [
			["Send masons and powder", "Your nearest army gives up 60 recruits. A quarter of the walls is mended.", {"near": -60, "walls": 0.25}],
			["Have it printed in every town", "You gain 3 will.", {"will": 3}]]},
}


## The town an event is about: the one this army besieges, or our own town with the weakest walls.
static func town(c: Campaign, a: CampaignArmy, ours: bool) -> String:
	if not ours:
		return Siege.of(c, a)
	var list := c.sieges.keys().filter(func(t): return c.owner[t] == c.player)
	list.sort_custom(func(x, y): return Siege.walls(c, x) < Siege.walls(c, y))
	return "" if list.is_empty() else list[0]


static func can(c: Campaign, id: String) -> int:
	if c.lead != "":
		return -1                  # a small state has no siege of its own
	if LIST[id].ours:
		var t := town(c, null, true)
		return CampaignEvents._first(c, func(_a): return true) if t != "" and c.sieges[t].weeks >= 1 and _up(c) else -1
	return CampaignEvents._first(c, func(a): return Siege.of(c, a) != "" and c.sieges[a.at].weeks >= 1 and not Siege.yields(c, a.at))


static func _up(c: Campaign) -> bool:
	return c.own_armies(c.player).any(func(a): return a.at != "")


static func place(c: Campaign) -> String:
	var t := town(c, c.armies[c.event.army], LIST[c.event.id].ours)
	return Campaign.TOWNS[t].name if t != "" else "the town"


static func apply(c: Campaign, k: String, v, a: CampaignArmy) -> String:
	var ours := Siege.of(c, a) == ""
	var t := town(c, a, ours)
	if t == "":
		return ""
	var name: String = Campaign.TOWNS[t].name
	match k:
		"walls":
			c.walls[t] = clampf(Siege.walls(c, t) + v, 0.0, 1.0)
			return "The walls of %s are %s." % [name, "mended" if v > 0 else "weaker"]
		"stores":
			c.sieges[t].food = maxi(0, c.sieges[t].food + v)
			return "%s has bread for %d week%s." % [name, c.sieges[t].food, "" if c.sieges[t].food == 1 else "s"]
		"yield":
			return Siege.open_gates(c, t)
		"near":
			var near := c.own_armies(c.player).filter(func(x): return x.at != "")
			near.sort_custom(func(x, y): return Campaign.distance(x.at, t) < Campaign.distance(y.at, t))
			near[0].unplan()
			near[0].recruits = maxi(0, near[0].recruits + v)
			near[0].share_out()
	return ""
