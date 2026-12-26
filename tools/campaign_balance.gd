extends SceneTree
## Plays whole campaigns with MapCommander on both sides, and quick battles.
## godot --headless -s tools/campaign_balance.gd -- FIRST COUNT [log] [plain] [austria] [dutch]
## "plain": the player's side never reforms, takes no orders and does not talk to the courts. "austria": the player is Austria.
## "hessian": the player rents out regiments. "home" never rents one, "greedy" takes the best price, Versailles too.
## "bank": the player is the banker of Frankfurt. "idle" and "ally": see _bank().
## "prussia": the war of 1757.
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


## A regent who rents out what he can spare, and keeps the people quiet.
func _regent(c: Campaign, greedy: bool) -> void:
	for id in Landgrave.CORPS:
		if Landgrave.block(c, id) != "" or c.kassel.deals.size() >= 5:
			continue
		var best := ""
		var most := 0.0
		for b in Landgrave.BUYERS:
			if Landgrave.buyer_block(c, b) != "" or (b == "fo" and not greedy):
				continue
			var o := Landgrave.offer(c, id, b)
			var worth: float = o.levy + o.pay * Landgrave.TERM + o.note * 0.6
			if worth > most:
				most = worth
				best = b
		if best != "" and c.week < Campaign.WEEKS - 3:
			Landgrave.rent(c, id, best, Landgrave.nerve(c, id, best) > 0.6)
	if Landgrave.can_relieve(c) and c.will[2] < 45.0:
		Landgrave.relieve(c)
	if Landgrave.can_levy(c) and Landgrave.whole(c) < 0.75 and c.will[2] > 60.0:
		Landgrave.levy(c)


## A banker who feeds the weaker side, hides what he cannot guard, and rides with the biggest train.
## "ally": he lends to the allies only. "idle": he never lends.
func _bank(c: Campaign, only: bool) -> void:
	var weak := 0 if Banker.ahead(c) < 0.0 else 1
	var a := Banker.corps(c)
	for k in 3:
		var best := ""
		var top := -INF
		for b in Banker.COURTS:
			var side: int = Banker.COURTS[b].side
			if Banker.block(c, b, 80) != "" or c.will[side] < 25.0 or (only and side == 0):
				continue
			var t := Banker.tilt(c) + (80 if side == 1 else -80)
			var x := Banker.rate(c, b) * (1.0 - Banker.late(c, b) * 0.5) + (minf(20.0, absf(Banker.ahead(c)) * 0.6) if side == weak else 0.0) - maxf(0.0, absi(t) - 130) * 0.2
			if x > top:
				top = x
				best = b
		if best == "" or c.week > Campaign.WEEKS - 4 or c.bank.gold < 90:
			break
		var guard: bool = a.at == "frankfurt" and not c.bank.trains.any(func(t): return t.at == "frankfurt")
		Banker.lend(c, best, 80, "plain" if guard else "barrels")
	if c.will[2] < 55.0:
		Banker.give(c)
	if a.strength() < 0.7:
		Banker.hire(c)
	# A bank stops a winner.
	if absf(Banker.ahead(c)) > 35.0 and not only:
		for i in range(c.bank.loans.size() - 1, -1, -1):
			if Banker.COURTS[c.bank.loans[i].court].side == 1 - weak:
				Banker.call_in(c, i)
				break


func _escort(c: Campaign) -> void:
	var a := Banker.corps(c)
	if c.bank.trains.any(func(t): return t.at == a.at):
		return
	for k in 2:
		if a.at != "frankfurt" and c.pending.is_empty() and (k == 0 or a.strength() > 0.8):
			var to := Banker.next_town(a.at, "frankfurt")
			if c.can_march(a, to) > 0:
				c.march(a, to)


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
		"prussia":
			if c.will[me] > 60.0 and Temper.level(c, me) < 2.5:
				Temper.act(c, me, "watch")
			elif c.will[me] > 50.0 and c.own_armies(me).any(func(a): return a.strength() < 0.7):
				Temper.act(c, me, "saxony")
			# The King goes where the French are, or where an enemy is close.
			var best := c.king
			var near := func(i: int) -> int: return c.side_armies(0).reduce(func(n, a): return mini(n, Campaign.distance(c.armies[i].at, a.at) if a.at != "" else 99), 99)
			for i in Temper.rides(c):
				if near.call(i) == 1 and (c.armies[c.king].at == "" or near.call(c.king) > 1):
					best = i
			if best != c.king:
				Temper.act(c, me, "ride", str(best))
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
	var prussia := "prussia" in arg
	var kassel := "hessian" in arg
	var bank := "bank" in arg
	var me := int(bank or "austria" in arg or dutch or kassel or prussia)
	var won := [0, 0]
	var tolls := [[0, 0, 0, 0], [0, 0, 0, 0]]     # for each besieger: begun, towns taken, sieges given up, weeks of those that worked
	var good := 0
	for s in range(int(arg[0]), int(arg[0]) + int(arg[1])):
		var c := Campaign.begin_frankfurt(s) if bank else Campaign.begin_kassel(s) if kassel else Campaign.begin_1757(s) if prussia else Campaign.begin_1747(s) if dutch else Campaign.begin(["saint_hilaire", "friant", "broussier", "new_man"][s % 4] if me == 0 else Leaders.CHIEFS.keys()[s % 3], s, true, me)
		var fights := [0, 0]
		var open_sieges := {}
		var events := 0
		var guard := 0
		var raids := [0, 0]
		while c.result() < 0 and guard < 3000:
			guard += 1
			for t in open_sieges.keys():
				if not c.sieges.has(t):
					var o: Array = open_sieges[t]
					tolls[o[0]][1 if c.owner[t] == o[0] else 2] += 1
					tolls[o[0]][3] += o[1] if c.owner[t] == o[0] else 0
					open_sieges.erase(t)
			for t in c.sieges:
				if not open_sieges.has(t):
					tolls[1 - c.owner[t]][0] += 1
				open_sieges[t] = [1 - c.owner[t], c.sieges[t].weeks]
			if not c.event.is_empty():
				events += 1
				var k: int = c.rng.randi() % CampaignEvents.book()[c.event.id].choices.size()
				var id: String = c.event.id
				var said := CampaignEvents.answer(c, 1 if id.trim_prefix("au_") in ["envoy", "peace_talks"] else k)
				if log:
					print("   event ", id, ": ", said)
			elif not c.pending.is_empty():
				if Banker.raided(c):
					raids[int(c.pending_odds() < 0.6)] += 1
				if c.leads(c.defender()) and not MapCommander.stands(c):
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
				if not plain and c.decree[c.seat()].is_empty() and c.will[c.seat()] > 55.0:
					var open := Reforms.of(c.seat(), c.lead).filter(func(id): return c.reform_block(id) == "")
					if not open.is_empty():
						c.start_reform(open[c.rng.randi() % open.size()])
				if not plain:
					if bank:
						if not "idle" in arg:
							_bank(c, "ally" in arg)
					elif kassel:
						if not "home" in arg:
							_regent(c, "greedy" in arg)
					else:
						_state(c, me)
					for road in 3:
						var id := Orders.open_on(c, road)
						if id != "" and c.can_answer(id) and not id in c.broken:
							c.answer_order(id, int(c.rng.randf() < 0.3))
				if not plain:
					if bank or kassel or dutch and "poor" in arg:
						pass
					elif dutch:
						_spend(c)
					elif prussia:
						pass
					elif me == 0:
						Courts.paris(c)
					else:
						_woo(c)
				if bank:
					_escort(c)
				for a in [] if bank else c.mine():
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
						else:
							Siege.mind(c, a)
				if c.pending.is_empty():
					c.end_week()
		won[maxi(0, c.result())] += 1
		if bank:
			good += int(Banker.won(c))
			print("BANK %d wealth %d liberty %d lost %d war %d week %d will %d %d raids %d %d men %.2f" % [int(Banker.won(c)), Banker.wealth(c), c.will[2], c.bank.lost, c.result(), c.week, c.will[0], c.will[1], raids[0], raids[1], Banker.corps(c).strength()])
		if kassel:
			good += int(Landgrave.won(c))
			print("KASSEL %d chest %d men %.2f patience %d exposed %s war %d" % [int(Landgrave.won(c)), Landgrave.wealth(c), Landgrave.whole(c), c.will[2], c.kassel.exposed, c.result()])
		print("courts ", c.courts.keys().map(func(k): return "%s %d%s" % [k.left(3), c.courts[k].trust, " LEFT" if c.courts[k].left else ""]))
		print("temper %s dug %s" % [c.temper, c.armies.map(func(a): return a.dug)])
		print("seed %d winner %d week %d will %s fights %s events %d vienna %d reforms %s %s deeds %s broken %d walls %s" % [s, c.result(), c.week, c.will, fights, events, c.owner[Wars.now.prize], c.armies.map(func(a): return a.reforms.size()), c.decreed.map(func(d): return d.size()), c.deeds, c.broken.size(), c.walls.keys()])
		if dutch:
			print("purse %d debt %d credit %d hired %d home %d" % [c.purse.gold, Purse.debt(c), c.purse.credit, c.purse.hired.size(), c.purse.home.size()])
	if kassel or bank:
		print("REGENT %d" % good)
	print("SIEGES %s" % [tolls])
	print("France %d, %s %d" % [won[0], Campaign.LAND[1], won[1]])
	quit()
