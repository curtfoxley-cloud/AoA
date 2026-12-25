class_name MapCommander
extends RefCounted
## Chooses marches on the campaign map. It plays by the player's rules and sees what the player sees: every army and town.
## The game uses it for the side the player does not lead. Tools let it lead both.
##
## For each town the army could reach this week, and for staying, it adds up what the place offers and what it risks.
## The best total wins. The weights are below.

const HEART := [["ulm", "milan"], ["vienna"]]     # towns each side must not lose
const STAY := 1.0
const LOSS := 22.0            # what a lost battle costs
const SAFE := 1.0             # what a place is worth where a close enemy would lose
const DRILL := 5.0            # what a week of drill is worth


static func choose(c: Campaign, a: CampaignArmy) -> String:
	if a.at == "" or a.steps > 0:
		return ""
	var best := ""
	var top := _worth(c, a, a.at) + STAY
	if not c.to_drill(a).is_empty() and c.fed(a):
		top += DRILL
	for t in Campaign.neighbors(a.at):
		if c.can_march(a, t) == 0:
			continue
		var w := _worth(c, a, t) + c.rng.randf_range(-1.0, 1.0)
		if w > top:
			top = w
			best = t
	return best


static func _worth(c: Campaign, a: CampaignArmy, t: String) -> float:
	var foe := 1 - a.side
	var w := 0.0
	var there := c.army_at(t)
	var enemy := there if there and there.side == foe else null
	var win := 1.0
	if enemy:
		win = c.odds(a, enemy, t, a.at)
		# A beaten enemy with no way out loses half its men.
		var trapped := Campaign.neighbors(t).all(func(n): return n == a.at or c.owner[n] != foe or c.army_at(n) != null)
		w += win * (14.0 + (12.0 if trapped else 0.0)) - (1.0 - win) * LOSS
	if c.owner[t] == foe:
		w += win * (4.0 + Campaign.TOWNS[t].worth * 0.9)
	# Supply. A town just taken counts as reached if wagons get to the town before it.
	var lines := c.wagons(a.side)
	var got: bool = lines.has(t) or (c.owner[t] == foe and lines.has(a.at) and lines[a.at][0] < c.reach(a.side))
	if not got:
		w -= 9.0 + 6.0 * a.hungry
	# What lies beyond: towns to take, one or two roads further on.
	for n in Campaign.TOWNS:
		var far := Campaign.distance(t, n)
		if far > 0 and far <= 3 and c.owner[n] == foe:
			w += Campaign.TOWNS[n].worth * 0.20 / far
	# Enemies near this place who could strike it next.
	if t != a.at or not enemy:
		var risk := -1.0
		for n in Campaign.neighbors(t):
			var e := c.army_at(n)
			if e and e.side == foe and e != enemy:
				# They would attack us here, so the ground works for us.
				risk = maxf(risk, c.odds(e, a, t, n))
		if risk >= 0.0:
			# Strong ground takes away a danger. It is no reason to sit there for ever.
			w += clampf((0.45 - risk) * 9.0, -9.0, SAFE)
	# The towns that must not fall. The nearer the enemy, the more an army belongs beside them.
	for h in HEART[a.side]:
		if c.owner[h] != a.side:
			w -= 2.5 * Campaign.distance(t, h) if a.side == 1 or c.armies.find(a) == (0 if h == "ulm" else 1) else 0.0
			continue
		var near := 99
		for e in c.side_armies(foe):
			if e.at != "":
				near = mini(near, Campaign.distance(e.at, h))
		if near <= 3:
			var mine := Campaign.distance(t, h)
			# One guard is enough. The nearest army takes the post.
			var guarded := c.side_armies(a.side).any(func(o): return o != a and o.at != "" and Campaign.distance(o.at, h) < Campaign.distance(a.at, h))
			w -= maxf(0.0, mine - maxi(0, near - 1)) * (2.0 if guarded else 7.0)
	# A town left behind falls if an enemy army stands next to it.
	if t != a.at and c.owner[a.at] == a.side:
		for n in Campaign.neighbors(a.at):
			var e := c.army_at(n)
			if e and e.side == foe and e != enemy:
				w -= 3.0 + Campaign.TOWNS[a.at].worth * 0.7
				break
	# Each army has its own part of the map.
	w -= 1.5 * maxi(0, Campaign.distance(t, a.home) - 2)
	# A weak army keeps away from the enemy and fills up.
	if a.strength() < 0.6 and got:
		for e in c.side_armies(foe):
			if e.at != "":
				w += mini(3, Campaign.distance(t, e.at)) * 3.0
	return w


static func wants_depot(c: Campaign, a: CampaignArmy) -> bool:
	var lines := c.wagons(a.side)
	return lines.has(a.at) and lines[a.at][0] >= 3 and a.strength() > 0.5


## Answers for a side that nobody plays: fights at fair odds, falls back at bad ones.
static func stands(c: Campaign) -> bool:
	return not c.can_fall_back() or c.pending_odds() < 0.68
