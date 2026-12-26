extends SceneTree
## Times the parts of a frame, in microseconds of CPU. It cannot time a graphics card.
## godot -s tools/profile.gd -- [field]      with xvfb-run on a machine without a screen

func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var field: String = args[0] if args else "danube_1809"
	SaveGame.clear()
	var t := Time.get_ticks_msec()
	var m = load("res://view/main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	print("title ready: %d ms" % (Time.get_ticks_msec() - t))
	await _frames(3)
	_card("title")
	t = Time.get_ticks_msec()
	m._menu_choice("field:%s:0" % field)
	print("battle ready: %d ms" % (Time.get_ticks_msec() - t))
	m.hud.close_menu()
	RenderingServer.render_loop_enabled = false
	m._process(0.016)
	var b: Battle = m.battle
	m.troops.show_all = true
	print("regiments %d, figures %d" % [b.units.size(), b.units.reduce(func(n, r): return n + Formations.figures(r.men, r.arm), 0)])
	for part in ["early", "late"]:
		if part == "late":
			while b.time < 420.0 and b.winner < 0:
				b.step()
		_time("sim step (10 a second), " + part, 100, func(): b.step())
		_time("troops, " + part, 60, func(): m.troops.update(0.016, 0.5))
		_time("look, " + part, 60, func(): m._look())
		_time("marks, " + part, 60, func(): m._draw_marks())
		_time("hud, " + part, 60, func(): m.hud.refresh())
		_time("camera, " + part, 60, func(): m._place_camera())
	RenderingServer.render_loop_enabled = true
	await _frames(3)
	_card("battle")
	m._menu_choice("campaign:dutch")
	m._menu_choice("campaign:map")
	m.campaign.event = {}
	RenderingServer.render_loop_enabled = false
	_time("map", 60, func(): m.map.update(0.016))
	_time("map draw", 1, func(): m.map.queue_redraw())
	RenderingServer.render_loop_enabled = true
	await _frames(3)
	_card("map")
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _time(what: String, n: int, f: Callable) -> void:
	var worst := 0
	var all := 0
	for i in n:
		var t := Time.get_ticks_usec()
		f.call()
		t = Time.get_ticks_usec() - t
		all += t
		worst = maxi(worst, t)
	print("%-34s %6d us, worst %6d" % [what, all / n, worst])


func _card(where: String) -> void:
	var i := func(k): return RenderingServer.get_rendering_info(k)
	print("%s: %d draws, %d triangles, %d MB of pictures" % [where, i.call(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), i.call(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), i.call(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) >> 20])
