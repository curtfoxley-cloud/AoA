extends SceneTree
## Times the script work for one frame at the height of a battle. It does not time the GPU.

func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var m = load("res://view/main.tscn").instantiate()
	root.add_child(m)
	m._load_battle(Scenarios.start(Scenarios.DANUBE, 3, true))
	m.troops.show_all = true
	m.set_process(false)
	while m.battle.time < 300.0:
		m.battle.step()
	m.battle.events.clear()
	var worst := 0
	var t0 := Time.get_ticks_usec()
	for i in 300:
		var a := Time.get_ticks_usec()
		m.troops.update(0.016, 0.5)
		m._draw_marks()
		worst = maxi(worst, Time.get_ticks_usec() - a)
	print("view script: %.2f ms average, %.2f ms worst" % [(Time.get_ticks_usec() - t0) / 300000.0, worst / 1000.0])
	var ticks: Array = []
	for i in 600:
		var a := Time.get_ticks_usec()
		m.battle.step()
		ticks.append(Time.get_ticks_usec() - a)
	ticks.sort()
	print("battle tick (10 per second): %.2f ms median, %.2f ms worst" % [ticks[300] / 1000.0, ticks[-1] / 1000.0])
	quit()
