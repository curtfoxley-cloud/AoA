extends SceneTree
## Plays battles in which one side does only what the adjutant says, against the computer.
## godot --headless -s tools/helper_balance.gd -- FIELD FIRST LAST [plan]      "plan" also takes the disposition it asks for
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var won := 0
	var n := 0
	var told := {}
	if a.size() == 5 and a[3] == "ai":
		for s in range(int(a[1]), int(a[2]) + 1):
			var b := Scenarios.start(a[0], s, true)
			while b.winner < 0 and b.time < 2400.0:
				b.step()
			n += 1
			won += 1 if b.winner == b.player else 0
		print("RESULT %s computer won %d of %d" % [a[0], won, n])
		quit()
		return
	for s in range(int(a[1]), int(a[2]) + 1):
		var b := Scenarios.start(a[0], s)
		var h := Adjutant.of(b)
		while b.winner < 0 and b.time < 2400.0:
			if b.ticks % 40 == 0 and a.size() < 5:
				var t := h.look()
				if not t.is_empty():
					told[t.key.split(":")[0]] = told.get(t.key.split(":")[0], 0) + 1
					match t.act:
						"plays":
							h.resting[t.key] = b.time + 120.0
							if a.size() > 3:
								b.call_play(b.player, b.suggest_play(b.player))
						"call":
							b.call_play(b.player, t.play)
						"cry":
							b.order_cry(b.player)
						_:
							h.carry_out(t)
			b.step()
		n += 1
		won += 1 if b.winner == b.player else 0
	print("RESULT %s %s won %d of %d. Tips: %s" % [a[0], a[3] if a.size() > 3 else "tips only", won, n, told])
	quit()
