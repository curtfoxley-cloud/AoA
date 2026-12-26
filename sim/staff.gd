class_name Staff
extends RefCounted
## The player's helper on the campaign map. It asks the computer's own commander what it would do with each army, and says why.
## Nothing here changes the campaign.
##
## A piece of advice is {key, what, army, town, say, why}. "what" is "march", "stay", "depot", "siege", "orders", "reforms" or "week".

## The advice for this moment. "seen" holds the keys of papers the player has already looked at this week.
static func advice(c: Campaign, picked: int, seen := {}) -> Dictionary:
	if c.lead == "ff" or c.foes_move or not c.pending.is_empty() or not c.event.is_empty() or c.result() >= 0:
		return {}
	for a: CampaignArmy in c.mine():
		var t := Siege.of(c, a)
		if t != "" and a.steps == 0 and Siege.yields(c, t) and not seen.has("siege:" + t):
			return _say("siege:" + t, "siege", c, a, t, "Talk to the garrison of %s." % name_of(t), "It is ready to give up, or the walls are broken.")
	for k in 3:
		var id := Orders.open_on(c, k)
		if id != "" and c.can_answer(id) and not id in c.broken and not seen.has("orders"):
			return _say("orders", "orders", c, null, "", "Read the order that waits.", "An order you carry out earns a lasting reward. Your answer sets the date.")
	# The picked army comes first. Then the others, in turn.
	var list: Array = c.mine().filter(func(a): return a.at != "" and a.steps == 0)
	var now: CampaignArmy = c.armies[picked] if picked >= 0 and picked < c.armies.size() else null
	list.sort_custom(func(a, b): return a == now and b != now)
	var held := {}
	for a: CampaignArmy in list:
		var t := MapCommander.choose(c, a, false)
		if t != "":
			return _say("march:%d:%s" % [c.armies.find(a), t], "march", c, a, t, _order(c, a, t), _why(c, a, t))
		if held.is_empty() and not seen.has("stay:%d" % c.armies.find(a)):
			if c.can_build(a) and MapCommander.wants_depot(c, a):
				held = _say("stay:%d" % c.armies.find(a), "depot", c, a, a.at, "Build a depot at %s." % name_of(a.at), "Your wagons are at the end of their road. A depot lets them go four roads more.")
			else:
				held = _say("stay:%d" % c.armies.find(a), "stay", c, a, a.at, "Leave %s at %s." % [c_title(a), name_of(a.at)], _why_stay(c, a))
	if not held.is_empty():
		return held
	if c.decree[c.seat()].is_empty() and c.will[c.seat()] > 55.0 and not seen.has("reforms") and Reforms.of(c.seat(), c.lead).any(func(id): return c.reform_block(id) == ""):
		return _say("reforms", "reforms", c, null, "", "Think about a reform.", "Nobody works on one now, and your people can bear the price.")
	return _say("week", "week", c, null, "", "End the week.", "Every army has its orders. The enemy moves next.")


static func _say(key: String, what: String, c: Campaign, a: CampaignArmy, t: String, say: String, why: String) -> Dictionary:
	return {"key": key, "what": what, "army": c.armies.find(a) if a else -1, "town": t, "say": say, "why": why}


static func name_of(t: String) -> String:
	return Campaign.TOWNS[t].name


static func c_title(a: CampaignArmy) -> String:
	return a.who().replace("The ", "the ")


static func _order(c: Campaign, a: CampaignArmy, t: String) -> String:
	var there := c.army_at(t)
	var who := c_title(a)
	if there and there.side != a.side:
		return "Attack at %s with %s." % [name_of(t), who]
	if c.owner[t] != a.side and Siege.level(t) > 0:
		return "Besiege %s with %s." % [name_of(t), who]
	return "March %s to %s." % [who, name_of(t)]


static func _in_ten(p: float) -> String:
	return "You would win about %d battles in 10 there." % clampi(roundi(p * 10.0), 1, 9)


static func _why(c: Campaign, a: CampaignArmy, t: String) -> String:
	var foe := 1 - a.side
	var there := c.army_at(t)
	if there and there.side == foe:
		var s := _in_ten(c.odds(a, there, t, a.at))
		return s + (" They would have no way out." if c.ways_out(there, a.at).is_empty() else "")
	if c.owner[t] == foe:
		if Siege.level(t) > 0:
			var n := Siege.weeks_left(c, a, t)
			return "No army guards it. The siege takes about %d week%s." % [n, "" if n == 1 else "s"]
		return "No army guards it. It falls at once, and the loss wears down their will."
	if not c.fed(a) and c.wagons(a.side).has(t):
		return "Your men are short of food, and wagons reach that town."
	var heart: String = Wars.now.heart[a.side][0]
	for e in c.side_armies(foe):
		if e.at != "" and Campaign.distance(e.at, heart) <= 3 and Campaign.distance(t, heart) < Campaign.distance(a.at, heart):
			return "An enemy army comes near %s. From there you can cover it." % name_of(heart)
	for n in Campaign.neighbors(a.at):
		var e := c.army_at(n)
		if e and e.side == foe and c.odds(e, a, a.at, n) > 0.55:
			return "A stronger enemy stands one road from here."
	var goal := ""
	for n in Campaign.TOWNS:
		if c.owner[n] == foe and (goal == "" or Campaign.distance(t, n) < Campaign.distance(t, goal)):
			goal = n
	return "It brings you closer to %s." % name_of(goal) if goal != "" and Campaign.distance(t, goal) < Campaign.distance(a.at, goal) else "It is a better place to wait for them."


static func _why_stay(c: Campaign, a: CampaignArmy) -> String:
	if Siege.of(c, a) != "":
		return "The siege goes on only while the army is there."
	if not c.to_drill(a).is_empty() and c.fed(a):
		return "It drills the new reform this week."
	for n in Campaign.neighbors(a.at):
		var e := c.army_at(n)
		if e and e.side != a.side:
			var p := 1.0 - c.odds(e, a, a.at, n)
			return "An enemy stands one road away. If it attacks, you would win about %d battles in 10." % clampi(roundi(p * 10.0), 1, 9)
	if a.strength() < 0.85 and c.fed(a):
		return "Recruits come with the wagons. A week of rest fills the ranks."
	return "Nothing within reach is worth the risk this week."
