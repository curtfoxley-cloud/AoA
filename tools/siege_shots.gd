extends SceneTree
## Pictures of a siege. godot -s tools/siege_shots.gd -- OUTDIR

func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)
	var m = load("res://view/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	RenderingServer.render_loop_enabled = false
	m.input_kind = Controls.Kind.PAD
	m._menu_choice("campaign:dutch")
	m._menu_choice("campaign:map")
	var c: Campaign = m.campaign
	c.event = {}
	await _save(out + "/map1747.png")
	# The French before Bergen op Zoom, and the Dutch before Antwerp.
	var saxe: CampaignArmy = c.side_armies(0)[0]
	c.army_at("bergen").at = "rotterdam"
	c.army_at("antwerp").at = "bruges"
	saxe.at = "antwerp"
	saxe.steps = 0
	c.foes_move = true
	c.march(saxe, "bergen")
	Siege.week(c)
	Siege.week(c)
	c.foes_move = false
	var a: CampaignArmy = c.army_at("breda")
	a.steps = 0
	m.map._pick(c.armies.find(a))
	m.map._color()
	m.map.spot = "antwerp"
	await _save(out + "/plan.png")
	m.map.spot = "bergen"
	await _save(out + "/theirs.png")
	c.march(a, "antwerp")
	c.sieges["antwerp"].weeks = 1
	a.steps = 0
	m.map._pick(c.armies.find(a))
	m.map._color()
	await _save(out + "/ours.png")
	m.map.press("siege")
	await _save(out + "/sheet.png")
	m._menu_choice("campaign:map")
	c.walls["antwerp"] = 0.0
	a.steps = 0
	await _save(out + "/terms.png")
	c.rng.seed = 3
	m._menu_choice("campaign:siege:storm:antwerp")
	await _save(out + "/storm.png")
	m._menu_choice("campaign:map")
	m._menu_choice("campaign:rules")
	await _save(out + "/rules.png")
	m._menu_choice("campaign:map")
	c.armies.filter(func(x): return x.at == "rotterdam")[0].steps = 0
	c.pending = {"att": c.armies.find(c.army_at("rotterdam")), "def": c.armies.find(saxe), "at": "bergen", "from": "breda"}
	m._battle_menu()
	await _save(out + "/relief.png")
	c.pending = {}
	c.laurels = [["bergen", "lost"]]
	m._laurels()
	await _save(out + "/lost.png")
	m._menu_choice("campaign:austria")
	quit()


func _save(path: String) -> void:
	for i in 30:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png(path)
	RenderingServer.render_loop_enabled = false
