extends SceneTree
## Pictures of the Prussian war. godot -s tools/prussia_shots.gd -- OUTDIR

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
	m._menu_choice("campaign:prussia")
	var c: Campaign = m.campaign
	c.rng.seed = 5
	c.event = {}
	await _save(out + "/intro.png")
	m._menu_choice("campaign:map")
	await _save(out + "/start.png")
	m.map.press("nation")
	await _save(out + "/nation.png")
	m._menu_choice("campaign:act:ride")
	await _save(out + "/ride.png")
	m._menu_choice("campaign:act:ride:9")
	m.map._pick(6)
	m.map.spot = "bautzen"
	await _save(out + "/ridden.png")
	m.map.press("orders")
	await _save(out + "/orders.png")
	m._menu_choice("campaign:map")
	m.map.press("reforms")
	await _save(out + "/reforms.png")
	m._menu_choice("campaign:nations")
	await _save(out + "/nations.png")
	m._menu_choice("campaign:rules")
	await _save(out + "/rules.png")
	m._menu_choice("campaign:history:dresden")
	await _save(out + "/history.png")
	m._menu_choice("campaign:map")
	m.map.press("camp")
	await _save(out + "/camp.png")
	m._menu_choice("campaign:map")
	for part in [["bohemia", "king", "karl", "prague", "leitmeritz"], ["saxony", "king", "soubise", "naumburg", "leipzig"], ["silesia", "king", "daun", "breslau", "liegnitz"], ["brandenburg", "moritz", "hildburghausen", "torgau", "wittenberg"]]:
		var ids: Array = Army1757.LIST.keys()
		var a: CampaignArmy = c.armies[ids.find(part[1])]
		var d: CampaignArmy = c.armies[ids.find(part[2])]
		for x in c.armies:
			if x != a and x != d and x.at in [part[3], part[4]]:
				x.at = "berlin" if x.side == 1 else "olmutz"
		a.at = part[4]
		a.steps = 0
		d.at = part[3]
		m.map._pick(c.armies.find(a))
		m.map.spot = part[3]
		await _save(out + "/plan_%s.png" % part[0])
		c.pending = {"att": c.armies.find(a), "def": c.armies.find(d), "at": part[3], "from": part[4]}
		m._map_wants("fight")
		await _save(out + "/menu_%s.png" % part[0])
		m._menu_choice("campaign:fight")
		await _save(out + "/town_%s.png" % part[0])
		for k in 60:
			await process_frame
		m._glance = 1.0
		await _save(out + "/field_%s.png" % part[0])
		m._call_play(Playbook.of(1)[0])
		m.paused = false
		m.fast_lock = true
		await create_timer(9.0).timeout
		if part[0] in ["silesia", "bohemia"]:
			# Let the lines meet, and look at them from the side.
			var t0 := Time.get_ticks_msec()
			while m.battle.time < 330.0 and m.battle.winner < 0 and Time.get_ticks_msec() - t0 < 60000:
				await process_frame
			var busy: Array = m.battle.units.filter(func(r): return r.side == 1 and r.is_infantry() and r.state == 0)
			var foes: Array = m.battle.units.filter(func(r): return r.side == 0 and r.is_infantry() and r.state == 0)
			busy.sort_custom(func(x, y): return foes.map(func(f): return f.pos.distance_to(x.pos)).min() < foes.map(func(f): return f.pos.distance_to(y.pos)).min())
			m.paused = true
			m.focus = busy[0].pos
			m.yaw = PI * 0.5
			m.zoom = 120.0
			for k in 20:
				await process_frame
		await _save(out + "/fight_%s.png" % part[0])
		if part[0] != "brandenburg":
			m._show_map(true)
			c.pending = {}
			m.battle.winner = -1
			m._menu_choice("campaign:map")
	m.battle.concede(0)
	await create_timer(2.5).timeout
	await _save(out + "/report.png")
	quit()


func _save(path: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
