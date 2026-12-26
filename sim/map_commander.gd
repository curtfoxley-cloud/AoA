class_name MapCommander
extends RefCounted
## Chooses marches on the campaign map. It plays by the player's rules and sees what the player sees: every army and town.
## The game uses it for the side the player does not lead. Tools let it lead both.
##
## For each town the army could reach this week, and for staying, it adds up what the place offers and what it risks.
## The best total wins. The weights are below.

const STAY := 1.0
const LOSS := 22.0            # what a lost battle costs
const SAFE := 1.0             # what a place is worth where a close enemy would lose
const PATIENCE := 5.0         # what the trenches already dug are worth, and more each week
const SIEGE := 0.15           # how much each week of a siege takes from the worth of the town
const DRILL := 5.0            # what a week of drill is worth


## Without "moods" it throws no dice, so asking does not change the campaign.
static func choose(c: Campaign, a: CampaignArmy, moods := true) -> String:
	if a.at == "" or a.steps > 0:
		return ""
	var best := ""
	var top := _worth(c, a, a.at) + STAY
	if not c.to_drill(a).is_empty() and c.fed(a) and Siege.of(c, a) == "":
		top += DRILL
	for t in Campaign.neighbors(a.at):
		if c.can_march(a, t) == 0:
			continue
		var w := _worth(c, a, t) + (c.rng.randf_range(-1.0, 1.0) if moods else 0.0)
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
		w += win * (14.0 + (12.0 if trapped else 0.0)) - (1.0 - win) * LOSS * Temper.caution(c, a.side)
	if c.owner[t] == foe:
		var gain: float = 4.0 + Campaign.TOWNS[t].worth * 0.9
		if Siege.level(t) > 0:
			# A siege pays late, and it may never pay before the war ends.
			var left := Siege.weeks_left(c, a, t)
			gain *= 0.0 if left >= Campaign.WEEKS - c.week else 1.0 / (1.0 + SIEGE * left)
		if Siege.of(c, a) == t:
			gain += PATIENCE + 2.0 * c.sieges[t].weeks
		w += win * gain
	elif Siege.on(c, t) and enemy:
		# Our own town calls for help.
		w += win * (3.0 + Campaign.TOWNS[t].worth * 0.8) * (1.6 - 0.6 * Siege.walls(c, t))
	# Supply. A town just taken counts as reached if wagons get to the town before it.
	var lines := c.wagons(a.side)
	var got: bool = lines.has(t) or (t == a.at and c.wagons_reach(a)) or (c.owner[t] == foe and lines.has(a.at) and lines[a.at][0] < c.reach(a.side))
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
	for h in Wars.now.heart[a.side]:
		if c.owner[h] != a.side:
			w -= 2.5 * Campaign.distance(t, h) if a.side == 1 or c.side_armies(0).find(a) == Wars.now.heart[0].find(h) else 0.0
			continue
		var near := 99
		for e in c.side_armies(foe):
			if e.at != "":
				near = mini(near, Campaign.distance(e.at, h))
		if near <= 3:
			var mine := Campaign.distance(t, h)
			# One guard is enough. The nearest army takes the post.
			var guarded := c.side_armies(a.side).any(func(o): return o != a and o.at != "" and Campaign.distance(o.at, h) < Campaign.distance(a.at, h))
			w -= maxf(0.0, mine - maxi(0, near - 1)) * (2.0 if guarded else 7.0) * (1.0 if Siege.on(c, h) else 1.0 if h == Wars.now.heart[a.side][0] and Siege.level(h) == 1 else [1.0, 0.7, 0.45, 0.3][Siege.level(h)])
	# A town left behind falls if an enemy army stands next to it.
	if t != a.at and c.owner[a.at] == a.side:
		for n in Campaign.neighbors(a.at):
			var e := c.army_at(n)
			if e and e.side == foe and e != enemy:
				w -= (3.0 + Campaign.TOWNS[a.at].worth * 0.7) * (0.35 if Siege.level(a.at) > 0 else 1.0)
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
