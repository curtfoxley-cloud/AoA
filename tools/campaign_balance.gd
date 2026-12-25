extends SceneTree
## Plays whole campaigns with MapCommander on both sides, and quick battles.
## godot --headless -s tools/campaign_balance.gd -- FIRST COUNT [log] [plain] [austria] [dutch]
## "plain": the player's side never reforms, takes no orders and does not talk to the courts. "austria": the player is Austria.
## "dutch": the war of 1747. "poor": the Dutch reform, but never hire, borrow or buy recruits. "plain" leaves out both.

## What a careful Austrian player would say to the courts.
func _woo(c: Campaign) -> void:
	for id in c.courts:
		for what in Courts.words(c, id):
			if c.will[1] > 55.0:
				Courts.act(c, id, what)


## What a sensible treasurer would do: hire what the income can carry, and borrow for it once.
func _spend(c: Campaign) -> void:
	for id in Purse.CORPS:
		var out: int = Purse.bills(c).reduce(func(n, b): return n + b[1], 0)
		if out + Purse.CORPS[id].pay > Purse.income(c) + 5:
			break
		if Purse.block(c, id) == "Not enough money" and c.purse.loans.is_empty():
			Purse.borrow(c, 100)
		var hosts := Purse.hosts(c)
		if Purse.block(c, id) == "" and not hosts.is_empty():
			hosts.sort_custom(func(a, b): return a.power() > b.power())
			Purse.hire(c, id, hosts[0])
	for h in c.purse.hired:
		if h.left <= 1:
			Purse.renew(c, h.id)
	if c.purse.gold > 130 and not Purse.hosts(c).is_empty():
		Purse.recruit(c, Purse.hosts(c)[0])


## Acts of state, as a sensible player would use them.
func _state(c: Campaign, me: int) -> void:
	match Temper.id_of(me):
		"france":
			if c.will[me] < 80.0 and Temper.level(c, me) >= 2.5:
				Temper.act(c, me, "bulletin")
			elif Temper.level(c, me) >= 3.5 and c.own_armies(me).any(func(a): return a.strength() < 0.8):
				Temper.act(c, me, "class")
		"austria":
			if c.own_armies(me).any(func(a): return a.strength() < 0.8):
				Temper.act(c, me, "landwehr")
			elif c.will[me] < 80.0:
				Temper.act(c, me, "council")
		"republic":
			if c.purse.gold > 90 and Temper.level(c, me) < 2.0:
				Temper.act(c, me, "orange")
			elif c.purse.gold < 30:
				Temper.act(c, me, "regents")
			for t in Temper.wet(c):
				if c.army_at(t) == null and Campaign.TOWNS[t].worth >= 7 and Campaign.neighbors(t).any(func(n): return c.army_at(n) and c.army_at(n).side == 0):
					Temper.act(c, me, "sluices", t)
					break


func _init() -> void:
	var arg := OS.get_cmdline_user_args()
	var log := "log" in arg
	var plain := "plain" in arg
	var dutch := "dutch" in arg
	var me := int("austria" in arg or dutch)
	var won := [0, 0]
	for s in range(int(arg[0]), int(arg[0]) + int(arg[1])):
		var c := Campaign.begin_1747(s) if dutch else Campaign.begin(["saint_hilaire", "friant", "broussier", "new_man"][s % 4] if me == 0 else Leaders.CHIEFS.keys()[s % 3], s, true, me)
		var fights := [0, 0]
		var events := 0
		var guard := 0
		while c.result() < 0 and guard < 3000:
			guard += 1
			if not c.event.is_empty():
				events += 1
				var k: int = c.rng.randi() % CampaignEvents.book()[c.event.id].choices.size()
				var id: String = c.event.id
				var said := CampaignEvents.answer(c, 1 if id.trim_prefix("au_") in ["envoy", "peace_talks"] else k)
				if log:
					print("   event ", id, ": ", said)
			elif not c.pending.is_empty():
				if c.defender().side == me and not MapCommander.stands(c):
					c.fall_back()
				else:
					var r := c.leave_it()
					fights[r.winner] += 1
					if log:
						print("   ", c.story[-1], "  retreat to ", r.retreat)
			elif c.foes_move:
				var step := c.next_step()
				if log and not step.is_empty():
					print("   foe ", c.armies[step.army].general.name, " ", step.from, " > ", step.to)
				if step.is_empty() and log:
					print(c.date(), " will ", c.will, " ", c.armies.map(func(a): return "%s@%s %d%s" % [a.general.name.left(5), a.at, a.men(), " hungry" if a.hungry else ""]))
			else:
				if not plain and c.decree[me].is_empty() and c.will[me] > 55.0:
					var open := Reforms.of(me).filter(func(id): return c.reform_block(id) == "")
					if not open.is_empty():
						c.start_reform(open[c.rng.randi() % open.size()])
				if not plain:
					_state(c, me)
					for road in 3:
						var id := Orders.open_on(c, road)
						if id != "" and c.can_answer(id) and not id in c.broken:
							c.answer_order(id, int(c.rng.randf() < 0.3))
				if not plain:
					if dutch and "poor" in arg:
						pass
					elif dutch:
						_spend(c)
					elif me == 0:
						Courts.paris(c)
					else:
						_woo(c)
				for a in c.side_armies(me):
					if a.steps == 0 and c.pending.is_empty() and c.event.is_empty():
						if c.can_build(a) and MapCommander.wants_depot(c, a):
							c.build(a)
							continue
						var to := MapCommander.choose(c, a)
						if to != "":
							if log:
								print("   we  ", a.general.name, " ", a.at, " > ", to)
							c.march(a, to)
							if not c.pending.is_empty():
								break
				if c.pending.is_empty():
					c.end_week()
		won[maxi(0, c.result())] += 1
		print("courts ", c.courts.keys().map(func(k): return "%s %d%s" % [k.left(3), c.courts[k].trust, " LEFT" if c.courts[k].left else ""]))
		print("temper %s dug %s" % [c.temper, c.armies.map(func(a): return a.dug)])
		print("seed %d winner %d week %d will %s fights %s events %d vienna %d reforms %s %s deeds %s broken %d" % [s, c.result(), c.week, c.will, fights, events, c.owner[Wars.now.prize], c.armies.map(func(a): return a.reforms.size()), c.decreed.map(func(d): return d.size()), c.deeds, c.broken.size()])
		if dutch:
			print("purse %d debt %d credit %d hired %d home %d" % [c.purse.gold, Purse.debt(c), c.purse.credit, c.purse.hired.size(), c.purse.home.size()])
	print("France %d, %s %d" % [won[0], Campaign.LAND[1], won[1]])
	quit()
