extends SceneTree
## Pictures of the war as the banker of Frankfurt. godot -s tools/bank_shots.gd -- DIR

var m: Node
var out := ""


func _init() -> void:
	_go.call_deferred()


func _snap(n: String) -> void:
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, n])


func _go() -> void:
	out = OS.get_cmdline_user_args()[0]
	SaveGame.clear(SaveGame.CAMPAIGN_PATH)
	m = load("res://view/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.input_kind = Controls.Kind.PAD
	m._menu_choice("campaign:new")
	await _snap("side")
	m._menu_choice("campaign:frankfurt")
	await _snap("intro")
	var c: Campaign = m.campaign
	c.rng.seed = 5
	m._menu_choice("campaign:map")
	await _snap("map")
	m.map.press("purse")
	await _snap("bank")
	m._menu_choice("campaign:court_desk:nl")
	await _snap("court")
	m._menu_choice("campaign:sum:nl:80")
	await _snap("sum")
	m._menu_choice("campaign:lend:nl:80:plain")
	await _snap("signed")
	Banker.lend(c, "fo", 80, "barrels")
	Banker._arrive(c, c.bank.trains[1])
	Banker.lend(c, "gb", 40, "barrels")
	c.bank.trains[1].at = "maastricht"
	c.bank.trains[0].at = "aachen"
	Banker.corps(c).at = "aachen"
	m._menu_choice("campaign:purse")
	await _snap("bank2")
	m._menu_choice("campaign:debt:0")
	await _snap("debt")
	m._menu_choice("campaign:balance")
	await _snap("books")
	m._menu_choice("campaign:history")
	await _snap("history")
	m._menu_choice("campaign:reforms")
	await _snap("reforms")
	m._menu_choice("campaign:map")
	m.map.spot = "aachen"
	await _snap("road")
	var b := Banker.band(c)
	Banker._muster(c, b, 0)
	c.bank.prey = c.bank.trains[0].id
	c.pending = {"att": c.armies.find(b), "def": c.armies.find(Banker.corps(c)), "at": "aachen", "from": "liege"}
	m._battle_menu()
	await _snap("battle")
	m._menu_choice("campaign:fight")
	for k in 40:
		await process_frame
	m.hud.close_menu()
	await create_timer(5.0).timeout
	await _snap("field")
	quit()
