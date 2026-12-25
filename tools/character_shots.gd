extends SceneTree
## Pictures of the national pages, the Dutch instructions, flooded land and the word of command.
## godot -s tools/character_shots.gd -- DIR

var m: Node
var out := ""


func _init() -> void:
	_go.call_deferred()


func _wait(s: float) -> void:
	await create_timer(s).timeout


func _snap(n: String) -> void:
	await _wait(0.4)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, n])


func _choose(id: String) -> void:
	m.hud.menu_choice.emit(id)
	await _wait(0.3)


func _go() -> void:
	out = OS.get_cmdline_user_args()[0]
	m = load("res://view/main.tscn").instantiate()
	root.add_child(m)
	await _wait(0.6)
	m.input_kind = Controls.Kind.PAD
	for k in 2:
		await _choose("campaign:side:%d" % k)
		await _choose(["general:friant", "campaign:chief:charles"][k])
		m.campaign.event = {}
		if k == 1:
			for a in m.campaign.own_armies(1):
				a.dug = 2
		await _choose("campaign:map")
		await _snap("map%d" % k)
		await _choose("campaign:nation")
		await _snap("nation%d" % k)
	await _choose("campaign:dutch")
	m.campaign.event = {}
	await _choose("campaign:map")
	await _choose("campaign:nation")
	await _snap("nation2")
	await _choose("campaign:act:sluices")
	await _snap("sluices")
	await _choose("campaign:act:sluices:bergen")
	await _snap("flood")
	await _choose("campaign:orders")
	await _snap("orders")
	m.campaign = null
	await _choose("title")
	await _choose("field:%s:0" % Scenarios.LIST.keys()[0])
	await _wait(0.5)
	m.hud.close_menu()
	m.selected = [0]
	m._command("cry")
	await _wait(0.1)
	await _snap("cry")
	quit()
