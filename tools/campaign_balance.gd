extends SceneTree
## Plays whole campaigns with MapCommander on both sides, and quick battles.
## godot --headless -s tools/campaign_balance.gd -- FIRST COUNT [log] [plain]   "plain" means that France never reforms

## What a careful player would say to the courts.
func _talk(c: Campaign) -> void:
	for id in c.courts:
		if c.courts[id].left:
			Courts.act(c, id, "back")
			continue
		if Courts.heading(c, id) < 45.0:
			if id != "wurttemberg" and c.courts[id].promise == "" and c.owner[Courts.LIST[id].prize] == 0:
				Courts.act(c, id, "promise")
			Courts.set_levy(c, id, 0)
			if c.courts[id].trust < 32.0 and not Courts.act(c, id, "letter"):
				Courts.act(c, id, "threat")


func _init() -> void:
	var arg := OS.get_cmdline_user_args()
	var log := arg.size() > 2
	var won := [0, 0]
	for s in range(int(arg[0]), int(arg[0]) + int(arg[1])):
		var c := Campaign.begin(["saint_hilaire", "friant", "broussier", "new_man"][s % 4], s)
		var fights := [0, 0]
		var events := 0
		var guard := 0
		while c.result() < 0 and guard < 3000:
			guard += 1
			if not c.event.is_empty():
				events += 1
				var k: int = c.rng.randi() % CampaignEvents.LIST[c.event.id].choices.size()
				var id: String = c.event.id
				var said := CampaignEvents.answer(c, 1 if id == "envoy" else k)
				if log:
					print("   event ", id, ": ", said)
			elif not c.pending.is_empty():
				if c.defender().side == 0 and not MapCommander.stands(c):
					c.fall_back()
				else:
					var r := c.leave_it()
					fights[r.winner] += 1
					if log:
						print("   ", c.story[-1], "  retreat to ", r.retreat)
			elif c.foes_move:
				var step := c.next_step()
				if log and not step.is_empty():
					print("   AU ", c.armies[step.army].general.name, " ", step.from, " > ", step.to)
				if step.is_empty() and log:
					print(c.date(), " will ", c.will, " ", c.armies.map(func(a): return "%s@%s %d%s" % [a.general.name.left(5), a.at, a.men(), " hungry" if a.hungry else ""]))
			else:
				if arg.size() < 4 and c.decree[0].is_empty() and c.will[0] > 55.0:
					var open := Reforms.of(0).filter(func(id): return c.reform_block(id) == "")
					if not open.is_empty():
						c.start_reform(open[c.rng.randi() % open.size()])
				if arg.size() < 4:
					for road in 3:
						var id := Orders.open_on(c, road)
						if id != "" and c.can_answer(id) and not id in c.broken:
							c.answer_order(id, int(c.rng.randf() < 0.3))
				if arg.size() < 4:
					_talk(c)
				for a in c.side_armies(0):
					if a.steps == 0 and c.pending.is_empty() and c.event.is_empty():
						if c.can_build(a) and MapCommander.wants_depot(c, a):
							c.build(a)
							continue
						var to := MapCommander.choose(c, a)
						if to != "":
							if log:
								print("   FR ", a.general.name, " ", a.at, " > ", to)
							c.march(a, to)
							if not c.pending.is_empty():
								break
				if c.pending.is_empty():
					c.end_week()
		won[maxi(0, c.result())] += 1
		print("courts ", c.courts.keys().map(func(k): return "%s %d%s" % [k.left(3), c.courts[k].trust, " LEFT" if c.courts[k].left else ""]))
		print("seed %d winner %d week %d will %s fights %s events %d vienna %d reforms %s %s deeds %s broken %d" % [s, c.result(), c.week, c.will, fights, events, c.owner.vienna, c.armies.map(func(a): return a.reforms.size()), c.decreed.map(func(d): return d.size()), c.deeds, c.broken.size()])
	print("France %d, Austria %d" % won)
	quit()
