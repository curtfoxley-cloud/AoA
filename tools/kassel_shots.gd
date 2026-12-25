extends SceneTree
## Pictures of the war as the regent of Hesse-Kassel. godot -s tools/kassel_shots.gd -- DIR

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
	m._menu_choice("campaign:hesse")
	await _snap("intro")
	var c: Campaign = m.campaign
	c.rng.seed = 5
	m._menu_choice("campaign:map")
	await _snap("map")
	m.map.press("purse")
	await _snap("contracts")
	m._menu_choice("campaign:rent:grenadiers")
	await _snap("rent")
	m._menu_choice("campaign:deal:grenadiers:nl")
	await _snap("deal")
	m._menu_choice("campaign:sign:grenadiers:nl:plain")
	await _snap("signed")
	Landgrave.rent(c, "mansbach", "gb")
	Landgrave.rent(c, "isenburg", "fo")
	Landgrave.rent(c, "guns", "ao")
	Landgrave.week(c)
	m._menu_choice("campaign:purse")
	await _snap("contracts2")
	m._menu_choice("campaign:ledger")
	await _snap("ledger")
	m._menu_choice("campaign:buyers")
	await _snap("buyers")
	m._menu_choice("campaign:history")
	await _snap("history")
	m._menu_choice("campaign:reforms")
	await _snap("reforms")
	m._menu_choice("campaign:map")
	c.armies[0].at = "liege"
	c.armies[0].steps = 0
	var ally: CampaignArmy = c.armies[Landgrave.deal(c, "mansbach").army]
	m.map.spot = ally.at
	await _snap("ally")
	c.pending = {"att": 0, "def": c.armies.find(ally), "at": ally.at, "from": "liege"}
	m._battle_menu()
	await _snap("battle")
	m._menu_choice("campaign:fight")
	for k in 40:
		await process_frame
	m.hud.close_menu()
	await _snap("field")
	quit()
