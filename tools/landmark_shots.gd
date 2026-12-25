extends SceneTree
## Renders both campaign maps, one history page, and battles near landmarks.
## godot -s tools/landmark_shots.gd -- OUTDIR

func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var m = load("res://view/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.input_kind = Controls.Kind.PAD
	for war in ["1809", "1747"]:
		for id in (["campaign:side:0", "general:friant"] if war == "1809" else ["campaign:dutch"]):
			m.hud.menu_choice.emit(id)
			await create_timer(0.3).timeout
		m.campaign.event = {}
		m._campaign_choice(["campaign", "map"] as PackedStringArray)
		await _save(out + "/map_%s.png" % war)
		m._campaign_choice(["campaign", "history", "graz" if war == "1809" else "bruges"] as PackedStringArray)
		await _save(out + "/page_%s.png" % war)
	for f in [["hill", "danube", 1, "vienna", 0.0], ["hill", "bavaria", 1, "salzburg", 0.5], ["open", "flanders", 1, "antwerp", -0.2], ["river", "veneto", 0, "verona", PI]]:
		m._load_battle(Scenarios.start(Ground.id_of(f[0], f[1], f[2], f[3]) + ":" + f[3], 3, true))
		m._show_map(false)
		m._begin()
		await create_timer(0.5).timeout
		m._glance = 0.2
		await _save(out + "/town_%s.png" % f[3])
		m._glance = 1.0
		m.troops.show_all = true
		m.selected = []
		m.yaw = f[4]
		m.zoom = 260.0
		m.focus = Vector2(800, 250 if f[2] == 1 else 850)
		await _save(out + "/battle_%s.png" % f[3])
	quit()


func _save(path: String) -> void:
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
