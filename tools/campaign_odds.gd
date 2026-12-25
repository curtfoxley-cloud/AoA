extends SceneTree
## Compares Campaign.odds() with battles fought by AICommander on both sides.
## godot --headless -s tools/campaign_odds.gd -- FIRST COUNT [KIND]   KIND puts every battle on that ground

func _init() -> void:
	var arg := OS.get_cmdline_user_args()
	for s in range(int(arg[0]), int(arg[0]) + int(arg[1])):
		var c := Campaign.begin(["saint_hilaire", "friant", "broussier"][s % 3], s)
		var a: CampaignArmy = c.armies[s % 2]
		var d: CampaignArmy = c.armies[2 + s % 3]
		a.thin(c.rng.randf_range(0.0, 0.35))
		d.thin(c.rng.randf_range(0.0, 0.35))
		c.pending = {"att": s % 2, "def": 2 + s % 3, "at": ["landshut", "udine", "linz"][s % 3], "from": ""}
		if arg.size() > 2:
			for t in Ground.AT:
				if Ground.at(t).kind == arg[2] and (s % 5 != 0 or c.rng.randf() < 0.4):
					c.pending.at = t
				for n in Campaign.neighbors(t):
					if Ground.at(t, n).kind == arg[2] and c.rng.randf() < 0.15:
						c.pending.at = t
						c.pending.from = n
			if s % 4 >= 2:
				# Half of the time the Austrians attack.
				var x: int = c.pending.att
				c.pending.att = c.pending.def
				c.pending.def = x
		var p := c.pending_odds()
		var b := c.open_battle()
		b.ai.append(AICommander.new().setup(b, 0))
		while b.winner < 0:
			b.step()
			b.events.clear()
		print("ODDS %.2f attacker won %d lost %.2f %.2f minutes %.0f %s" % [p, int(b.winner == c.attacker().side), b.losses(0) / float(b.start_men[0]), b.losses(1) / float(b.start_men[1]), b.time / 60.0, b.scenario])
	quit()
