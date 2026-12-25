extends SceneTree
## Renders the real game at chosen moments and saves pictures.
## The environment variable FIELD picks the battlefield.
## godot -s tools/shots.gd -- OUTDIR SECONDS[,SECONDS...] [zoom] [x,y or uID] [yaw]

func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var a := OS.get_cmdline_user_args()
	var m = load("res://view/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await _save(a[0] + "/title.png")
	m._load_battle(Scenarios.start(OS.get_environment("FIELD"), 3, true))
	m._begin()
	m.input_kind = Controls.Kind.PAD
	m.troops.show_all = true
	if OS.get_environment("PLAYS") != "":
		m.battle.ai.pop_back()
		m._open_plays()
		await _save(a[0] + "/plays.png")
		m._call_play(OS.get_environment("PLAYS"))
	for t in a[1].split(","):
		while m.battle.time < float(t) and m.battle.winner < 0:
			m.battle.step()
			if m.battle.time < float(t) - 6.0:
				m.battle.events.clear()
				m.troops.settle()
			else:
				m._hear()
				m.troops.remember()
				m.troops.update(Battle.TICK, 1.0)
		if a.size() > 2:
			m.zoom = float(a[2])
		if a.size() > 3:
			m.focus = m.battle.unit(int(a[3].substr(1))).pos if a[3].begins_with("u") else Vector2(float(a[3].split(",")[0]), float(a[3].split(",")[1]))
		if a.size() > 4:
			m.yaw = float(a[4])
		m.selected = []
		if OS.get_environment("DRAW") != "":
			m.selected = [0, 1, 2, 3]
			m._line_from = m.focus + Vector2(-230, 0)
			m._draw_line_to(m.focus + Vector2(230, -40))
			m._placing = true
		await _save(a[0] + "/t%s.png" % t)
	quit()


func _save(path: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
