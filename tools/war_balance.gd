extends SceneTree
## Plays whole wars. The computer commands both sides and shares out recruits evenly.
## godot --headless -s tools/war_balance.gd -- GENERAL FIRST_SEED COUNT [rest]

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	for s in range(int(a[1]), int(a[1]) + int(a[2])):
		var w := War.begin(a[0], s)
		while w.result() < 0:
			if "rest" in a:
				w.rest()
			w.share_out()
			var men := 0
			for r in w.regiments:
				men += r.men + r.draft
			var foe := w.foe
			var b := w.march()
			b.ai.append(AICommander.new().setup(b, 0))
			while b.winner < 0 and b.time < 2400.0:
				b.step()
				b.events.clear()
			if b.winner < 0:
				b.concede(0)
			w.finish(b)
			print("%s %d %s men %d foe %.2f winner %d loss %d/%d xp %s honors %d vacant %d" % [a[0], s, b.scenario, men, foe, b.winner, b.losses(0), b.losses(1),
				",".join(w.regiments.map(func(r): return "%.2f" % r.xp)), w.regiments.reduce(func(n, r): return n + r.honors.size(), 0), w.vacancies().size()])
		print("%s %d WAR %d-%d" % [a[0], s, w.wins, w.defeats])
	quit()
