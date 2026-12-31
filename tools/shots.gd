extends SceneTree
## Walks through the screens and saves pictures, to check layout without playing.
##   xvfb-run godot --fixed-fps 60 --path . -s tools/shots.gd -- /tmp/shots [rooms | folk]     (every kind of fight, and evolving | people, encounters and the parish)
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
	Legacy.elsewhere("user://test_legacy.save")
	if a.has("rooms"): _rooms.call_deferred()
	elif a.has("folk"): _folk.call_deferred()
	else: _go.call_deferred()

func _folk() -> void:
	seed(5)
	var L := Legacy.data()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.parish()
	await snap("8_parish_new")
	L.favours = 31
	L.best = 2
	L.open = ["toad", "revenant", "cellar", "letters"]
	L.hall = [{name = "Brunna", cls = "knight", race = "dwarf", level = 9, skill = "spikes", k = 2, quirk = "loyal"}, {name = "Late Edith", cls = "mage", race = "revenant", level = 7, skill = "conductor", k = 1, quirk = "gossip"}]
	main.title()
	await snap("8_title")
	main.parish()
	await snap("8_parish")
	main.hiring(true)
	main.terms = 3
	main.picked = [0, 2, 5, 7]
	main.hiring()
	await snap("8_hire")
	main.taught = {5: L.hall[1]}
	main.packing()
	await snap("8_packing")
	main.R = Run.start(4242, main.picked.map(func(i): return main.hires[i]), L.open)
	var R: Dictionary = main.R
	main.refresh()
	await snap("8_region")
	var c: Array = R.crew
	Folk.give(c[0], "limp")
	c[1].hexes = ["gills"]
	for b in [[0, 1, 4, "back"], [0, 2, -3, "tally"], [0, 3, 2, ""]]:
		var t := Folk.between(R, c[b[0]].name, c[b[1]].name)
		t.n = b[2]
		t.perk = b[3]
	for q in [{type = "bond", a = c[0].name, b = c[1].name}, {type = "bond", a = c[0].name, b = c[2].name}, {type = "peace", a = c[0].name, b = c[2].name}, {type = "scar", ci = 1}, {type = "camp", left = 2, done = []},
			{type = "spoils", gold = 23, crates = 1, kills = 4, best = 12, boss = false, goal = "haul", close = [["Maud", "Durn", 1], ["Pim", "Wat", -1], ["Maud", "Wat", 1]]}]:
		R.queue = [q]
		main.refresh()
		await snap("8_%s%s" % [q.type, "_feud" if q.get("feud", false) else ""])
	for id in Data.EVENTS:
		R.gold = 60
		R.queue = [Run.encounter(R, id)]
		main.refresh()
		await snap("9_" + id, 0.1)
	R.queue = [Run.encounter(R, "lastorders")]
	Run.choose_event(R, 1)
	main.refresh()
	await snap("9_result")
	R.queue = []
	main.sheet(0)
	await snap("8_sheet")
	Run.begin_fight(R, "fight")
	main.refresh()
	var v: BattleView = main.root.get_child(0).get_child(0)
	if v.help: v.show_help()
	v.hover = Vector2i(R.battle.units[1].x, R.battle.units[1].y)
	v.info_key = ""
	await snap("8_battle", 1.6)
	R.battle = null
	R.fights = 9
	R.trophies = 1
	R.over = "lose"
	main.refresh()
	await snap("8_end")
	main.retiring(1, "")
	await snap("8_retire")
	quit()

func _rooms() -> void:
	seed(5)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.hiring(true)
	main.picked = [0, 2, 5, 7]
	main.packing()
	await snap("6_packing")
	main.R = Run.start(4242, main.picked.map(func(i): return main.hires[i]))
	var R: Dictionary = main.R
	R.fights = 1
	R.queue = [{type = "draft", ci = 1}]
	main.refresh()
	await snap("6_draft")
	R.queue[0].type = "evolve"
	R.queue[0].id = "hook"
	main.refresh()
	await snap("6_evolve")
	Run.evolve(R, "hook", 1)
	R.queue = [{type = "join", who = Run._prisoner(R)}]
	main.refresh()
	await snap("6_join")
	R.queue = [{type = "spoils", gold = 23, crates = 1, kills = 4, best = 12, boss = false, goal = "haul"}]
	main.refresh()
	await snap("6_spoils")
	R.queue = []
	R.at = [0, 1]
	main.refresh()
	await snap("6_map")
	var n := 0
	for g in [["haul", "bell"], ["hold", "crumble"], ["ritual", "urns"], ["rescue", "bell"]]:
		R.region = n % 3
		R.at = [1, 0]
		R.flood = 3
		Run.begin_fight(R, "fight", g[0])
		var B: Dictionary = R.battle
		B.hazard = {kind = g[1], left = 3, next = 2}
		if g[1] == "urns":
			for i in 3:
				var p := Rooms._spot(B, 4, 7)
				E.spawn(B, "prop", "urn", p[0], p[1], {hp = 2, max = 2, name = "Bloated urn"})
		Rooms.settle(B)
		main.refresh()
		var v: BattleView = main.root.get_child(0).get_child(0)
		if n == 0: await snap("7_%s_note" % g[0])
		if v.met:
			v.met.queue_free()
			v.met = null
		v.see = false
		await snap("7_" + g[0], 1.6)
		if g[0] == "rescue":
			E.set_free(B, E.cage(B))
			v._changed()
			await snap("7_freed", 1.5)
		if g[1] in ["bell", "crumble"]:
			B.round += 1
			Rooms.turn_over(B)
			v._changed()
			await snap("7_%s_goes" % g[1], 0.3)
		R.battle = null
		n += 1
	quit()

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
