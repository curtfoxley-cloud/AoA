extends SceneTree
## Pictures of the Austrian campaign. godot -s tools/austria_shots.gd -- OUTDIR

func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)
	var m = load("res://view/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.input_kind = Controls.Kind.PAD
	m._menu_choice("campaign:new")
	await _save(out + "/side.png")
	m._menu_choice("campaign:side:1")
	await _save(out + "/chief.png")
	m._menu_choice("campaign:chief:charles")
	await _save(out + "/intro.png")
	m._menu_choice("campaign:map")
	var c: Campaign = m.campaign
	c.rng.seed = 5
	m.map.spot = "munich"
	await _save(out + "/start.png")
	m.map.press("orders")
	await _save(out + "/orders.png")
	m._menu_choice("campaign:order:au_munich")
	await _save(out + "/order.png")
	m._menu_choice("campaign:map")
	c.decreed = [["skirmish"], ["live_fire", "third_rank"]]
	c.decree = [{}, {"id": "backplates", "left": 1}]
	c.own_armies(1)[0].reforms = ["live_fire"]
	m.map.press("reforms")
	await _save(out + "/reforms.png")
	m._menu_choice("campaign:map")
	Courts.act(c, "bavaria", "offer")
	Courts.act(c, "saxony", "silver")
	c.courts.bavaria.trust = 41.0
	m.map.press("courts")
	await _save(out + "/courts.png")
	m._menu_choice("campaign:court:bavaria")
	await _save(out + "/court.png")
	m._menu_choice("campaign:map")
	c.event = {"id": "au_tyrol", "army": 2, "reg": ""}
	m._map_wants("event")
	await create_timer(0.6).timeout
	await _save(out + "/event.png")
	c.event = {}
	m._menu_choice("campaign:map")
	m.map.press("camp")
	await _save(out + "/camp.png")
	m._menu_choice("campaign:map")
	var i := c.armies.find(c.army_at("salzburg"))
	c.armies[0].at = "munich"
	m.map._pick(i)
	m.map.spot = "munich"
	await _save(out + "/plan.png")
	m.map.act("munich")
	await create_timer(0.8).timeout
	await _save(out + "/battle.png")
	m._menu_choice("campaign:fight")
	m.input_kind = Controls.Kind.PAD
	for k in 30:
		await process_frame
	await _save(out + "/field.png")
	m._open_plays()
	await _save(out + "/plans.png")
	m._call_play(Playbook.of(1)[0])
	m.paused = false
	m.fast_lock = true
	await create_timer(14.0).timeout
	await _save(out + "/fighting.png")
	m.battle.concede(0)
	await create_timer(2.5).timeout
	await _save(out + "/report.png")
	quit()


func _save(path: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
