extends SceneTree
## Compares Campaign.odds() with battles fought by AICommander on both sides.
## godot --headless -s tools/campaign_odds.gd -- FIRST COUNT [KIND]   KIND puts every battle on that ground, or is "1747"

func _init() -> void:
	var arg := OS.get_cmdline_user_args()
	for s in range(int(arg[0]), int(arg[0]) + int(arg[1])):
		if arg.size() > 2 and arg[2] == "1747":
			_low_countries(s)
			continue
		if arg.size() > 2 and arg[2] == "1757":
			_silesia(s)
			continue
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
		_fight(c)
	quit()


## Any army against any other, anywhere, in the war of 1747.
func _low_countries(s: int) -> void:
	var c := Campaign.begin_1747(s)
	var france := s % 4
	var allies := 4 + (s / 4) % 4
	for id in ["mansbach", "dragoons"]:
		if c.rng.randf() < 0.5:
			c.purse.gold = 500
			Purse.hire(c, id, c.armies[allies])
	Purse.week(c)
	c.armies[france].thin(c.rng.randf_range(0.0, 0.35))
	c.armies[allies].thin(c.rng.randf_range(0.0, 0.25))
	var towns: Array = Campaign.TOWNS.keys().filter(func(t): return Campaign.TOWNS[t].side != Wars.NEUTRAL)
	var at: String = towns[c.rng.randi() % towns.size()]
	var ways: Array = Campaign.neighbors(at).filter(func(t): return t in towns)
	c.pending = {"att": france if s % 2 == 0 else allies, "def": allies if s % 2 == 0 else france, "at": at, "from": ways[c.rng.randi() % ways.size()]}
	_fight(c)


## The same for the war of 1757.
func _silesia(s: int) -> void:
	var c := Campaign.begin_1757(s)
	var foe := s % 6
	var ours := 6 + (s / 6) % 4
	c.king = ours if c.rng.randf() < 0.3 else -1
	Temper.tilt(c, 1, -c.rng.randf_range(0.0, 3.0))
	c.armies[foe].thin(c.rng.randf_range(0.0, 0.25))
	c.armies[ours].thin(c.rng.randf_range(0.0, 0.35))
	var towns: Array = Campaign.TOWNS.keys()
	var at: String = towns[c.rng.randi() % towns.size()]
	var ways: Array = Campaign.neighbors(at)
	c.pending = {"att": foe if s % 2 == 0 else ours, "def": ours if s % 2 == 0 else foe, "at": at, "from": ways[c.rng.randi() % ways.size()]}
	_fight(c)


func _fight(c: Campaign) -> void:
	var p := c.pending_odds()
	var b := c.open_battle()
	b.ai.append(AICommander.new().setup(b, c.player))      # the player's side has no commander of its own
	while b.winner < 0:
		b.step()
		b.events.clear()
	print("ODDS %.2f %s attacks at %s, won %d lost %.2f %.2f minutes %.0f %s" % [p, Campaign.OF[c.attacker().side], c.pending.at, int(b.winner == c.attacker().side), b.losses(0) / float(b.start_men[0]), b.losses(1) / float(b.start_men[1]), b.time / 60.0, b.scenario])
