extends SceneTree
## Films skills and foe attacks as frames, to check the motion.
##   xvfb-run godot --fixed-fps 60 --path . -s tools/film.gd -- /tmp/film bash,settle foe:archer walk
var dir: String

func _init() -> void:
	_go.call_deferred()

func frames(name: String, v: BattleView, n: int, every: int) -> void:
	for i in n * every:
		RenderingServer.render_loop_enabled = i % every >= every - 2
		await process_frame
		if i % every == every - 1:
			root.get_texture().get_image().get_region(Rect2i(240, 40, 780, 540)).save_png("%s/%s_%03d.png" % [dir, name.replace(":", "_"), i / every])

func _go() -> void:
	var a := OS.get_cmdline_user_args()
	dir = a[0]
	DirAccess.make_dir_recursive_absolute(dir)
	seed(4)
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for job in " ".join(a.slice(1)).replace(",", " ").split(" "):
		var o := {seed = 77}
		var crew := []
		for q in [["knight", "human"], ["ranger", "elf"], ["mage", "orc"], ["cleric", "dwarf"]]:
			crew.append(Run.recruit(o, q[0], q[1]))
		var R := Run.start(77, crew)
		main.R = R
		R.queue.clear()
		R.fights = 1
		# foe:king:cleave films one move of a boss; foe:king picks for itself
		var bits := job.split(":")
		var boss := false
		for i in 3:
			if bits.size() > 1 and bits[1] in Data.BOSSES[i]:
				R.region = i
				R.bosses[i] = bits[1]
				boss = true
		Run.begin_fight(R, "boss" if boss else "fight")
		main.refresh()
		await process_frame
		var v: BattleView = main.root.get_child(0).get_child(0)
		var B := v.B
		B.tiles.fill("floor")
		B.waves = [{round = 9, kinds = []}]
		var spots := [[1, 1], [3, 2], [2, 5], [1, 2], [3, 4]]
		for i in 5:
			B.units[i].x = spots[i][0]
			B.units[i].y = spots[i][1]
		var kind := bits[1] if job.begins_with("foe:") else "ghoul"
		var boss_u = null
		for f in E.foes(B):
			if f.boss: boss_u = f
			else: f.dead = true
		var extra := []
		if not boss:
			for c in [[4, 2], [5, 2], [5, 4], [4, 5]]:
				extra.append(E.spawn_foe(B, kind if extra.is_empty() else "ghoul", c[0], c[1]))
			for f in extra:
				f.hp = 20; f.max = 20; f.chained = job in ["drag", "snap"]; f.sin = 5 if job in ["judgement", "repeat"] else 0
		B.fx = []
		v.V.clear()
		for u in B.units:
			if not u.dead: v.V[u.id] = v._shown(u)
		v.queue.clear()
		v.wait = 0
		if job.begins_with("foe:"):
			var f: Dictionary = boss_u if boss else extra[0]
			if bits.size() > 2: f.hand = [bits[2]]
			E.plan(B, f, 1)
			if f.kind == "icon": E.plan(B, f, 1)
			if not boss and Foes.DATA[f.kind].has("atk"):
				f.x = 4; f.y = 2
				var opts := E.options(B, f, 4, 2)
				for p in opts:
					if E.aim(B, f, p, 4, 2).hit.any(func(c): return c[0] == 3 and c[1] == 2): f.intent = p
				if f.kind in ["archer", "gaoler", "hog", "censer", "butcher", "mortar"]:
					f.x = 7; f.y = 4; extra[2].dead = true; v.V.erase(extra[2].id)
					for p in E.options(B, f, 7, 4):
						if E.aim(B, f, p, 7, 4).hit.any(func(c): return c[0] == 3 and c[1] == 4): f.intent = p
			v.V[f.id] = v._shown(f)
			B.fx = []
			E.act(B, f)
		elif job == "walk":
			E.move_crew(B, B.units[1], 2, 0)
		else:
			var u: Dictionary = B.units.filter(func(q): return q.cls == Skills.DATA[job].cls)[0]
			u.vigor = 9
			u.grit = 3
			if job == "shatter": E.spawn(B, "prop", "stone", 4, 3, {hp = 3, max = 3})
			if job == "boot": u.x = 3; u.y = 5
			if job in ["snap", "drag"]: u.vigor = 9
			if job == "jolt": B.units[1].hp = 5
			if job == "puddlewalk": B.tiles[5 * 8 + 3] = "water"
			B.fx = []
			v.V.clear()
			for q in B.units:
				if not q.dead: v.V[q.id] = v._shown(q)
			v.tiles = B.tiles.duplicate()
			var t := E.targets(B, u, job)
			t = t.filter(func(c): return Skills.DATA[job].aim == "self" or c[0] > u.x) if t.any(func(c): return c[0] > u.x) else t
			if t.is_empty():
				print("nothing to aim at: ", job)
				continue
			E.use_skill(B, u, job, t[0][0], t[0][1])
		v.queue.append_array(B.fx)
		B.fx = []
		await frames(job, v, 36 if a[0].contains("clip") else 12, 2 if a[0].contains("clip") else 6)
	RenderingServer.render_loop_enabled = true
	quit()
