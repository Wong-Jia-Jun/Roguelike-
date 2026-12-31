extends SceneTree
## Plays whole runs with a simple greedy bot, to catch rule errors and to read balance.
##   godot --headless --path . -s tools/sim.gd -- 40 [first seed] [the bishop's terms, -1 to 5]

func score(B: Dictionary) -> float:
	if B.over == "win":
		return 9999.0
	if B.over == "lose":
		return -9999.0
	var s := 0.0
	for u in B.units:
		if u.side == "foe":
			if not u.dead:
				s -= 7 + u.hp * 1.0 - minf(u.hp, u.sin * 1.3) - (1.5 if u.chained else 0.0) - (2.5 if u.stun else 0.0) - (0.5 if u.soaked else 0.0)
		elif u.side == "crew":
			if u.down:
				s -= 25
			else:
				s += u.hp * 0.5 + u.guard * 0.15 + u.grit * 0.4 - (1.2 if E.in_water(B, u) else 0.0)
	s += B.haul.size() * 5
	var g: Dictionary = B.get("goal", {})
	if g.has("exit"):
		var cf := E.coffin(B)
		s -= 5.0 * steps_out(B, cf)
	elif g.get("kind", "") == "ritual":
		for f in E.foes(B):
			if f.kind == "altar": s -= f.hp * 0.6 + 10
	elif E.cage(B) != null:
		s -= 20
	if E.in_water(B, E.coffin(B)): s -= 6
	var f := E.forecast(B)
	for id in f:
		var u = E.by_id(B, id)
		s -= f[id] * (2.4 if u.side == "coffin" else 1.1) + (15 if f[id] >= u.hp else 0)
	return s

## How many tiles the coffin still has to be carried, going round pits and bone piles.
func steps_out(B: Dictionary, cf: Dictionary) -> int:
	var seen := {Vector2i(cf.x, cf.y): 0}
	var q := [Vector2i(cf.x, cf.y)]
	while not q.is_empty():
		var c: Vector2i = q.pop_front()
		if E.is_exit(B, c.x, c.y):
			return seen[c]
		for d in E.DIRS:
			var n := c + Vector2i(d[0], d[1])
			if not seen.has(n) and not (E.tile(B, n.x, n.y) in ["edge", "rock", "pit"]):
				seen[n] = seen[c] + 1
				q.append(n)
	return 99

func play_turn(B: Dictionary) -> void:
	for pass_n in 1:
		for u0 in [E.current(B)]:
			var guard_n := 0
			while guard_n < 8 and B.over == "":
				guard_n += 1
				var u = E.by_id(B, u0.id)
				if not E.alive(u):
					break
				var base := score(B)
				var best := base + 0.2
				var act := []
				var spots := [[u.x, u.y, 0]]
				if not u.moved:
					spots = E.reach(B, u, u.move)
					if spots.size() > 9:
						spots = [spots[0]] + E.shuffle(B, spots.slice(1)).slice(0, 9)
				for c in spots:
					var C := E.clone(B)
					var cu = E.by_id(C, u.id)
					if c[2] > 0:
						E.move_crew(C, cu, c[0], c[1])
						var s := score(C)
						if s > best:
							best = s
							act = [c, "", 0, 0]
					for id in Skills.kit(C, cu):
						if not E.can_use(C, cu, id):
							continue
						var tg := E.targets(C, cu, id)
						if tg.size() > 7:
							tg = E.shuffle(B, tg).slice(0, 7)
						for t in tg:
							var D := E.clone(C)
							E.use_skill(D, E.by_id(D, u.id), id, t[0], t[1])
							var s := score(D)
							if s > best:
								best = s
								act = [c, id, t[0], t[1]]
				if act.is_empty():
					break
				if act[0][2] > 0:
					E.move_crew(B, u, act[0][0], act[0][1])
				if act[1] != "":
					E.use_skill(B, u, act[1], act[2], act[3])

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var runs := int(args[0]) if args.size() else 10
	var base := int(args[1]) if args.size() > 1 else 1
	var terms := int(args[2]) if args.size() > 2 else 0
	var ties := {}
	var wins := 0
	var ended := {}
	var log := {}
	var joined := 0
	var picks := {}
	var haz := {}
	for n in runs:
		var open := Legacy.GOODS.keys() if n % 2 else []
		var o := {seed = base * 7919 + n * 104729, open = open}
		var cands := Run.candidates(o)
		var crew := []
		for i in 4:
			var c: Dictionary = cands[i * 2 + E.rint(o, 0, 1)]
			Run.set_basics(c, E.shuffle(o, Skills.BASICS[c.cls]).slice(0, 2) if n % 2 else c.skills.slice(0, 2))
			crew.append(c)
		var R := Run.start(o.seed, crew, open, terms)
		var steps := 0
		while R.over == "" and steps < 400:
			steps += 1
			if R.battle != null:
				var goal: String = R.battle.goal.kind
				var key := "%d %s" % [R.region, goal if goal != "" else R.node]
				var hp0 := 0
				for c in Run.active_crew(R):
					hp0 += c.hp
				var cf0: int = R.coffin.hp
				var B: Dictionary = R.battle
				while B.over == "" and B.round < 30:
					B.fx = []
					play_turn(B)
					E.end_turn(B)
				if B.over == "":
					print("STALL ", key, " ", E.foes(B).map(func(f): return [f.kind, f.hp, f.x, f.y]))
					B.over = "lose"
				var L: Dictionary = log.get_or_add(key, {n = 0, lose = 0, rounds = 0, hp = 0, coffin = 0, best = 0})
				L.n += 1
				L.rounds += B.round
				L.best = maxi(L.best, B.best)
				if B.over == "lose":
					L.lose += 1
					ended[key] = ended.get(key, 0) + 1
				var hp1 := 0
				for u in B.units:
					if u.side == "crew" and u.ci >= 0:
						hp1 += u.hp
				L.hp += hp0 - hp1
				L.coffin += cf0 - E.coffin(B).hp
				Run.finish_fight(R)
				continue
			var q := Run.current(R)
			if R.over != "":
				break
			if q.is_empty():
				Run.travel(R, E.pick(R, Run.open_nodes(R)))
				if R.battle != null: haz[R.battle.hazard.kind] = haz.get(R.battle.hazard.kind, 0) + 1
				continue
			match q.type:
				"scar":
					Run.take_scar(R, E.pick(R, q.picks))
				"bond":
					var perk: String = E.pick(R, q.picks)
					ties[perk] = ties.get(perk, 0) + 1
					Folk.settle(R, perk)
				"region", "spoils", "taken", "peace":
					Run.done(R)
				"relic":
					Run.take_relic(R, q.picks[0])
				"join":
					var low := -1
					for i in R.crew.size():
						if R.crew[i].gone or (R.crew[i].hp < 5 and low < 0): low = i
					joined += 1
					Run.join(R, low)
				"draft":
					var raw := Skills.raw(R.crew[q.ci])
					if not raw.is_empty() and (q.picks.is_empty() or E.rnd(R) < 0.4):
						Run.evolve(R, E.pick(R, raw), E.rint(R, 1, 2))
						continue
					var top := ""
					var ts := -1.0
					for id in q.picks:
						var s: float = Run.pairs_with(R, q.ci, id).size() + E.rnd(R) + (0.0 if Skills.is_active(id) else 1.0)
						if s > ts:
							ts = s
							top = id
					picks[top] = picks.get(top, 0) + 1
					Run.learn(R, top)
				"swap":
					Run.swap(R, "")
				"hex":
					Run.take_hex(R, q.picks[0])
				"ambush":
					Run.done(R)
					Run.begin_fight(R, q.kind)
				"event":
					if q.has("result"):
						Run.done(R)
					else:
						Run.choose_event(R, E.pick(R, Run.choices(R, q)))
				"camp":
					Run.camp(R, "mend" if not q.done.has("mend") and R.coffin.hp < R.coffin.max - 4 else ("rest" if not q.done.has("rest") else "train"))
				"shop":
					for i in q.goods.size():
						Run.buy(R, i)
					Run.done(R)
			bytes_to_var(var_to_bytes(R))
		if R.over == "win":
			wins += 1
		print("run %d: %s region %d, fights %d, kills %d, best hit %d, levels %s, hexes %s, relics %d, coffin %d" % [n, R.over, R.region, R.fights, R.kills, R.best, R.crew.map(func(c): return c.level), R.crew.map(func(c): return c.hexes.size()), R.relics.size(), R.coffin.hp])
	print("joined %d, hazards %s, bonds %s" % [joined, haz, ties])
	print("WINS %d / %d" % [wins, runs])
	var keys := log.keys()
	keys.sort()
	for k in keys:
		var L: Dictionary = log[k]
		print("%-10s n=%d lost=%d rounds=%.1f hp lost=%.1f coffin lost=%.1f best=%d" % [k, L.n, L.lose, float(L.rounds) / L.n, float(L.hp) / L.n, float(L.coffin) / L.n, L.best])
	quit()
