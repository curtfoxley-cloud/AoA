extends SceneTree
## Pictures of the Dutch war. godot -s tools/dutch_shots.gd -- OUTDIR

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
	m._menu_choice("campaign:dutch")
	var c: Campaign = m.campaign
	c.rng.seed = 5
	await _save(out + "/intro.png")
	m._menu_choice("campaign:map")
	await _save(out + "/start.png")
	m.map.press("purse")
	await _save(out + "/purse.png")
	m._menu_choice("campaign:hire:mansbach")
	await _save(out + "/hire.png")
	m._menu_choice("campaign:join:mansbach:%d" % c.armies.find(Purse.hosts(c)[0]))
	m._menu_choice("campaign:join:dragoons:%d" % c.armies.find(Purse.hosts(c)[-1]))
	m._menu_choice("campaign:loans")
	await _save(out + "/loans.png")
	m._menu_choice("campaign:borrow:200")
	m._menu_choice("campaign:tax")
	await _save(out + "/purse2.png")
	m._menu_choice("campaign:map")
	Purse.week(c)
	m._menu_choice("campaign:bills")
	await _save(out + "/bills.png")
	m._menu_choice("campaign:history:bergen")
	await _save(out + "/history.png")
	m._menu_choice("campaign:map")
	m.map.spot = "kassel"
	await _save(out + "/kassel.png")
	m.map.press("reforms")
	await _save(out + "/reforms.png")
	m._menu_choice("campaign:nations")
	await _save(out + "/nations.png")
	m._menu_choice("campaign:map")
	m.map.press("camp")
	await _save(out + "/camp.png")
	m._menu_choice("campaign:map")
	c.event = {"id": "landgrave", "army": c.armies.find(c.own_armies(1)[0]), "reg": ""}
	m._map_wants("event")
	await create_timer(0.6).timeout
	await _save(out + "/event.png")
	c.event = {}
	m._menu_choice("campaign:map")
	var a: CampaignArmy = c.own_armies(1)[0]
	m.map._pick(c.armies.find(a))
	c.armies[0].at = "antwerp"
	c.armies[3].at = "ghent"
	m.map.spot = "antwerp"
	await _save(out + "/plan.png")
	m.map.act("antwerp")
	await create_timer(0.8).timeout
	await _save(out + "/battle.png")
	m._menu_choice("campaign:fight")
	for k in 30:
		await process_frame
	await _save(out + "/field.png")
	m._call_play(Playbook.of(1)[0])
	m.paused = false
	m.fast_lock = true
	await create_timer(16.0).timeout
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
