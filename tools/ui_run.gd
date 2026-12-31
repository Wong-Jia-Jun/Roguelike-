extends "res://tools/sim.gd"
## Lets the bot play a whole run through the real screens, to catch errors in the interface.
##   godot --headless --fixed-fps 60 --path . -s tools/ui_run.gd -- 3

func _init() -> void:
	_go.call_deferred()

func _go() -> void:
	BattleView.pace = 5.0
	Legacy.elsewhere("user://test_legacy.save")
	var a := OS.get_cmdline_user_args()
	var o := {seed = (int(a[0]) if a.size() else 1) * 7717, open = Legacy.GOODS.keys()}
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var cands := Run.candidates(o)
	main.R = Run.start(o.seed, [cands[0], cands[2], cands[4], cands[6]], o.open)
	main.refresh()
	var seen := {}
	var steps := 0
	while main.R.over == "" and steps < 300:
		steps += 1
		await process_frame
		var R: Dictionary = main.R
		if R.battle != null:
			var v: BattleView = main.root.get_child(0).get_child(0)
			if v.help: v.show_help()
			while v.B.over == "":
				# aim every skill once a turn, so previews are exercised too
				for u in [E.current(v.B)]:
					v.select(u.id)
					v.over_id = u.id
					for id in u.skills + ["carry"]:
						v.hover_skill = id
						v._show_info()
						if Skills.is_active(id):
							v.pick_skill(id)
							for t in v.targets.slice(0, 3):
								v.hover = Vector2i(t[0], t[1])
								v._preview()
								v._show_info()
							v.skill = ""
				v.hover_skill = ""
				var u0 = E.current(v.B)
				v.select(u0.id)
				if not v.reach.is_empty():
					var c: Array = v.reach[-1]
					v.click(Vector2i(c[0], c[1]))
					while v.busy(): await process_frame
					if v.B.over == "": v.do_undo()
				play_turn(v.B)
				v._changed()
				while v.busy() and not v.ended: await process_frame
				v.end_turn()
				while v.busy() and not v.ended: await process_frame
			print("fight %d %s after %d rounds" % [R.fights, v.B.over, v.B.round])
			while main.R.battle != null and main.R.over == "": await process_frame
			continue
		var q := Run.current(R)
		if q.is_empty():
			Run.travel(R, E.pick(R, Run.open_nodes(R)))
			main.refresh()
			continue
		seen[q.type] = true
		match str(q.type):
			"relic": Run.take_relic(R, q.picks[0])
			"draft":
				var raw := Skills.raw(R.crew[q.ci])
				if not raw.is_empty() and (q.picks.is_empty() or E.rnd(R) < 0.5): q.type = "evolve"
				else: Run.learn(R, E.pick(R, q.picks))
			"evolve": Run.evolve(R, E.pick(R, Skills.raw(R.crew[q.ci])), E.rint(R, 1, 2))
			"join": Run.join(R, E.rint(R, -1, 3))
			"swap": Run.swap(R, E.pick(R, R.crew[q.ci].skills.filter(func(k): return Skills.is_active(k))))
			"hex": Run.take_hex(R, q.picks[0])
			"event":
				if q.has("result"): Run.done(R)
				else: Run.choose_event(R, E.pick(R, Run.choices(R, q)))
			"scar": Run.take_scar(R, E.pick(R, q.picks))
			"bond": Folk.settle(R, E.pick(R, q.picks + [""]) if q.feud else E.pick(R, q.picks))
			"camp": Run.camp(R, "pray" if not q.done.has("pray") else "rest")
			"shop":
				for i in q.goods.size(): Run.buy(R, i)
				Run.done(R)
			_: Run.done(R)
		main.refresh()
		main.sheet(0)
	await process_frame
	print("finished: %s in region %d after %d fights, screens seen %s" % [main.R.over, main.R.region, main.R.fights, seen.keys()])
	quit()
