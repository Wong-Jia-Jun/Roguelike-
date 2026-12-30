extends SceneTree
## Selects, moves, uses skills and ends turns with real mouse events, the way a player does.
##   xvfb-run godot --fixed-fps 60 --path . -s tools/click_test.gd [-- first last]   (battles 0 to 12, to split over cores)
var v: BattleView

func mouse(p: Vector2, press := true) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	root.push_input(m)
	await process_frame
	await process_frame
	if press:
		for down in [true, false]:
			var b := InputEventMouseButton.new()
			b.button_index = MOUSE_BUTTON_LEFT
			b.pressed = down
			b.position = p
			b.global_position = p
			root.push_input(b)
			await process_frame
	await process_frame

func press(key: Key) -> void:
	for down in [true, false]:
		var k := InputEventKey.new()
		k.keycode = key
		k.pressed = down
		root.push_input(k)
		await process_frame

func card_for(id: String) -> Vector2:
	var u = v.unit(v.sel)
	var i: int = u.skills.filter(func(k): return Skills.is_active(k)).find(id)
	return Vector2(110 + i * 206, 650)

func _init() -> void:
	_go.call_deferred()

func _go() -> void:
	# nothing here looks at the picture; needs --fixed-fps 60
	RenderingServer.render_loop_enabled = false
	BattleView.pace = 3.0
	var a := OS.get_cmdline_user_args()
	var from := int(a[0]) if a.size() > 1 else 0
	var to_n := int(a[1]) if a.size() > 1 else 12
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var tried := 0
	var worked := 0
	for s in range(from, to_n):
		var o := {seed = 100 + s * 77}
		var c := Run.candidates(o)
		main.R = Run.start(o.seed, [c[0], c[2], c[4], c[6]])
		main.R.queue.clear()
		BattleView.spin = 0
		main.R.fights = 1
		if s % 3 == 2:
			main.R.region = s / 3 % 3
			Run.begin_fight(main.R, "boss")
		else:
			Run.travel(main.R, 0)
		main.refresh()
		await process_frame
		v = main.root.get_child(0).get_child(0)
		while v.busy(): await process_frame
		# play from every side of the field, and half the time with everyone faded
		for i in s % 4:
			await press(KEY_R)
			while v.busy(): await process_frame
		tried += 1
		if BattleView.spin == s % 4: worked += 1
		else: print("did not turn: ", BattleView.spin)
		if s % 2:
			await press(KEY_F)
			for i in 20: await process_frame
			tried += 1
			if v.ghost == 1.0: worked += 1
			else: print("did not fade")
		for n in 4:
			if v.B.over != "": break
			var u = E.current(v.B)
			await mouse(BattleView.at(u.x, u.y))
			# half the crew walk first, by clicking a pale tile
			if u.id % 2 == 0 and v.sel == u.id and not v.reach.is_empty():
				var free := v.reach.filter(func(c): return E.targets(v.B, u, u.skills[0]) != null)
				var to: Array = free[free.size() / 2]
				tried += 1
				await mouse(BattleView.at(to[0], to[1]))
				if u.x == to[0] and u.y == to[1]: worked += 1
				else: print("no move: ", u.cls, " to ", to, " hover ", v.hover)
				while v.busy() and not v.ended: await process_frame
			if v.sel != u.id:
				print("could not select ", u.cls)
				tried += 1
				continue
			for id in u.skills:
				if v.B.over != "" or not E.alive(u) or not Skills.is_active(id) or not E.can_use(v.B, u, id): continue
				var t := E.targets(v.B, u, id)
				if t.is_empty(): continue
				await mouse(card_for(id))
				if v.skill != id:
					print("card click ignored: ", id, " sel ", v.sel, " skill '", v.skill, "'")
					tried += 1
					continue
				tried += 1
				# aim where a player would: at the figure's body, not its feet, unless it is faded
				var body := E.unit_at(v.B, t[0][0], t[0][1]) != null
				await mouse(BattleView.at(t[0][0], t[0][1]) - Vector2(0, 45 if body and not v.see else 0))
				if u.used.has(id): worked += 1
				else: print("no effect: ", id, " at ", t[0], " aim body ", body, " hover ", v.hover)
				while v.busy() and not v.ended: await process_frame
				v.skill = ""
				v._retarget()
			# the turn has to end from the button, and only that one
			if v.B.over != "": break
			if E.current(v.B) != u: continue
			var others := E.crew(v.B).filter(func(q): return q.id != u.id)
			if not others.is_empty():
				# waiting crew can be looked at but not used
				tried += 1
				await mouse(BattleView.at(others[0].x, others[0].y))
				if v.sel == others[0].id and v.reach.is_empty() and v.targets.is_empty(): worked += 1
				else: print("looking at someone waiting went wrong")
			tried += 1
			await mouse(Vector2(1178, 662))
			while v.busy() and not v.ended: await process_frame
			var now = E.current(v.B)
			if v.B.over != "" or (now != u and now.side == "crew" and v.sel == now.id): worked += 1
			else: print("end turn ignored")
	print("%d of %d clicks worked" % [worked, tried])
	quit(0 if worked == tried else 1)
