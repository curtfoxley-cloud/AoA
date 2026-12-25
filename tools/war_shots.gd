extends SceneTree
## Pictures of the war screens. godot -s tools/war_shots.gd -- OUTDIR

func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	SaveGame.clear(SaveGame.WAR_PATH)
	var m = load("res://view/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.input_kind = Controls.Kind.PAD
	await _save(out + "/title.png")
	m._menu_choice("war:new")
	await _save(out + "/generals.png")
	m._menu_choice("general:saint_hilaire")
	m.war.rng.seed = 4
	m._menu_choice("war:march")
	m.selected = [0, 1]
	m.focus = Vector2(640, 800)
	m._march(Vector2(640, 760), -PI / 2)
	await _save(out + "/order.png")
	m.battle.ai.append(AICommander.new().setup(m.battle, 0))
	while m.battle.winner < 0:
		m.battle.step()
		m.battle.events.clear()
	m.troops.settle()
	await _save(out + "/battle.png")
	await create_timer(1.5).timeout
	await _save(out + "/report.png")
	var r: Dictionary = m.war.regiments[2]
	if r.choices.is_empty():
		r.colonel = {}
		r.choices = [Leaders.colonel(m.war.rng, r.arm, []), Leaders.colonel(m.war.rng, r.arm, [])]
	m._menu_choice("war:camp")
	m.war.share_out()
	await _save(out + "/camp.png")
	m._menu_choice("regiment:2")
	await _save(out + "/colonel.png")
	quit()


func _save(path: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
