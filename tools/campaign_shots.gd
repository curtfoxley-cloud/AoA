extends SceneTree
## Pictures of the campaign screens. godot -s tools/campaign_shots.gd -- OUTDIR

func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)
	var m = load("res://view/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.input_kind = Controls.Kind.PAD
	await _save(out + "/title.png")
	m._menu_choice("campaign:side:0")
	await _save(out + "/generals.png")
	m._menu_choice("general:saint_hilaire")
	await _save(out + "/intro.png")
	m._menu_choice("campaign:map")
	m.map.spot = "munich"
	await _save(out + "/start.png")
	var c: Campaign = m.campaign
	c.rng.seed = 5
	for t in ["passau", "linz", "salzburg"]:
		c.owner[t] = 0
	c.armies[0].at = "linz"
	c.armies[2].at = "regensburg"
	c.owner.regensburg = 1
	c.armies[3].at = "krems"
	c.armies[1].at = "udine"
	c.armies[1].steps = 2
	c.depots[0].append("passau")
	c.week = 5
	c.will = [84.0, 61.0]
	c.news = [{"text": "Army of Germany took Linz.", "at": "linz"}, {"text": "Army of Italy has no supplies. Men are falling out.", "at": "udine"}]
	m.map._color()
	m.map.spot = "krems"
	await _save(out + "/map.png")
	m.map.spot = "linz"
	await _save(out + "/stay.png")
	m._menu_choice("campaign:history:vienna")
	await _save(out + "/history.png")
	m._menu_choice("campaign:history")
	await _save(out + "/history0.png")
	m.hud.close_menu()
	c.pending = {"att": 0, "def": 3, "at": "krems", "from": "linz"}
	m._map_wants("fight")
	await create_timer(0.7).timeout
	await _save(out + "/fight.png")
	m._menu_choice("campaign:history:krems")
	await _save(out + "/history2.png")
	c.pending = {}
	m._menu_choice("campaign:rules")
	await _save(out + "/rules.png")
	m.hud.close_menu()
	c.event = {"id": "eagle", "army": 0, "reg": "72e Ligne"}
	m._map_wants("event")
	await create_timer(0.6).timeout
	await _save(out + "/event.png")
	c.event = {}
	m.hud.close_menu()
	c.decreed = [["skirmish", "wagon_train"], ["backplates"]]
	c.decree = [{"id": "regiment_guns", "left": 1}, {}]
	c.armies[0].reforms = ["skirmish"]
	m.map.press("reforms")
	await _save(out + "/reforms.png")
	m._menu_choice("campaign:reform:horse_teams")
	await _save(out + "/reform.png")
	c.decree[0] = {}
	m._menu_choice("campaign:reform:horse_teams")
	await _save(out + "/decree.png")
	c.courts.bavaria.trust = 44.0
	c.courts.saxony.trust = 12.0
	c.courts.saxony.talks = 1
	Courts.act(c, "wurttemberg", "promise")
	m.hud.close_menu()
	m.map.press("courts")
	await _save(out + "/courts.png")
	m._menu_choice("campaign:court:bavaria")
	await _save(out + "/court.png")
	m._menu_choice("campaign:map")
	m.map.spot = c.armies.filter(func(x): return x.court == "bavaria")[0].at
	await _save(out + "/ally.png")
	c.deeds = ["inn", "trieste"]
	c.promises = {"danube": {"due": 8, "how": 0}}
	c.refused = ["blood"]
	m.map.press("menu")
	m._menu_choice("campaign:orders")
	await _save(out + "/orders.png")
	m._menu_choice("campaign:order:passes")
	await _save(out + "/order.png")
	c.laurels = [["danube", "early"]]
	m._laurels()
	await _save(out + "/laurels.png")
	c.promises = {}
	m._menu_choice("campaign:map")
	m.map.press("camp")
	await _save(out + "/camp.png")
	m._menu_choice("campaign:map")
	m.map.act("krems")
	await create_timer(0.8).timeout
	await _save(out + "/battle.png")
	m._menu_choice("campaign:leave_it")
	await create_timer(1.4).timeout
	await _save(out + "/report.png")
	quit()


func _save(path: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
