extends SceneTree
## Walks through the screens and saves pictures, to check layout without playing.
##   xvfb-run godot --fixed-fps 60 --path . -s tools/shots.gd -- /tmp/shots
var dir := "/tmp/shots"
var main: Node

func snap(name: String, t := 0.4) -> void:
	# Drawing is off while the game plays, so software rendering stays quick. Needs --fixed-fps 60;
	# remove the switch if the game ever gains GPU particles.
	RenderingServer.render_loop_enabled = false
	await create_timer(t).timeout
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, name])

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size(): dir = a[0]
	DirAccess.make_dir_recursive_absolute(dir)
	_go.call_deferred()

func _go() -> void:
	seed(11)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await snap("01_title")
	main.hiring(true)
	main.picked = [0, 2, 5, 7]
	main.hiring()
	await snap("02_hire")
	main.R = Run.start(4242, main.picked.map(func(i): return main.hires[i]))
	var R: Dictionary = main.R
	main.refresh()
	await snap("03_region")
	R.queue.clear()
	main.refresh()
	await snap("04_map")
	R.relics = ["finger", "stormcock", "wedding", "blackcandle"]
	Run.travel(R, 1)
	R.queue.clear()
	main.refresh()
	await snap("05_help", 0.6)
	var v: BattleView = main.root.get_child(0).get_child(0)
	v.add_child(UI.keyword_page())
	await snap("05b_words")
	v.get_child(-1).queue_free()
	v.show_help()
	await snap("06_battle", 1.6)
	for u in E.crew(v.B):
		for id in u.skills:
			if Skills.is_active(id) and Skills.DATA[id].get("who", "") == "foe" and v.skill == "":
				var t := E.targets(v.B, u, id)
				if not t.is_empty():
					v.select(u.id)
					v.pick_skill(id)
					v.hover = Vector2i(t[0][0], t[0][1])
	await snap("07_aim", 0.3)
	v.click(v.hover)
	await snap("08_hit", 0.25)
	await create_timer(1.0).timeout
	var f: Dictionary = E.foes(v.B)[0]
	f.sin = 4
	f.chained = true
	f.soaked = 2
	v.hover = Vector2i(f.x, f.y)
	v.info_key = ""
	await snap("08b_states")
	v.end_turn()
	await snap("09_foes", 0.7)
	await snap("10_round2", 3.0)
	R.battle = null
	for q in [{type = "spoils", gold = 23, crates = 1, kills = 4, best = 12, boss = false}, {type = "relic", n = 3, rare = true}, {type = "draft", ci = 3}, {type = "hex", ci = 0}, {type = "event", id = "vault"}, {type = "camp", left = 2, done = []}, Run.make_shop(R)]:
		R.queue = [q]
		main.refresh()
		await snap("2_" + q.type)
		if q.type == "draft":
			var m := InputEventMouseMotion.new()
			m.position = Vector2(330, 330)
			m.global_position = m.position
			root.push_input(m)
			await snap("2_draft_tip", 0.6)
	R.queue = []
	main.sheet(2)
	await snap("3_sheet")
	for r in [1, 2]:
		R.region = r
		R.at = [5, 0]
		R.flood = 6
		R.fights = 3
		Run.begin_fight(R, "boss" if r == 2 else "elite")
		main.refresh()
		await snap("4_region%d" % r, 1.8)
	R.battle = null
	R.over = "win"
	main.refresh()
	await snap("5_end")
	quit()
