extends SceneTree
## Plays AI against AI and prints one line per battle.
## The environment variable FIELD picks the battlefield.
## godot --headless -s tools/balance.gd -- FIRST_SEED COUNT [idle]

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var first := int(a[0]) if a.size() > 0 else 1
	var count := int(a[1]) if a.size() > 1 else 4
	for s in range(first, first + count):
		var b := Scenarios.start(OS.get_environment("FIELD"), s, not "idle" in a)
		# The environment variable PLAY has the French carry out one play, called at the start and again every four minutes.
		var call := OS.get_environment("PLAY")
		var t0 := Time.get_ticks_usec()
		var seen := {}
		var stuck := 0
		var over := 0
		while b.winner < 0 and b.time < 2400.0:
			if call != "" and b.ticks % 2400 == 0:
				b.call_play(0, call)
			b.step()
			if b.ticks % 10 == 0:
				for x in b.units:
					if x.order == Regiment.Order.MOVE and x.fighting() and x.velocity.length() < 0.2 and not x.changing() and x.pos.distance_to(x.order_pos) > 20.0:
						stuck += 1
					for y in b.units:
						if x.id < y.id and Route.solid(x, y) and x.gap_to(y) < -5.0:
							over += 1
			for e in b.events:
				seen[e.type] = seen.get(e.type, 0) + 1
			b.events.clear()
		var us := (Time.get_ticks_usec() - t0) / float(b.ticks)
		print("seed %d winner %d time %.0f fr %.2f au %.2f loss %d/%d  %.0fus/tick held %s stuck %d overlap %d %s" % [s, b.winner, b.time, b.strength(0), b.strength(1), b.losses(0), b.losses(1), us, "".join(b.held.map(func(h): return "-FA"[h + 1])), stuck, over, seen])
		if "log" in a:
			for d in b.ai[0].decisions:
				print("   %5.0f %s: %s" % [d.t, b.unit(d.id).name if d.id >= 0 else "ARMY", d.what])
			for r in b.units:
				print("   %s men %d/%d morale %.0f state %d kills %d" % [r.name, r.men, r.max_men, r.morale, r.state, r.kills])
	quit()
