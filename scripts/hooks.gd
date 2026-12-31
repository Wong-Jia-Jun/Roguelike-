class_name Hooks
extends RefCounted
## Everything that reacts to an event. engine.gd calls run() for each skill, hex and race of each
## standing crew member (`me`), and run_relic() for each piece of loot.
##
## Events: start, round, turn (c.u is whoever is starting theirs), mod (change c.n / c.t before damage), hurt, kill, fallen, fell,
##         bump (change c.n), bumped, shoved, shock (change c.n), shocked, sin (change c.n),
##         grit, spent, skill, foe_dmg (change c.n)

static func _mine(c: Dictionary, me: Dictionary) -> bool:
	return c.get("src") != null and c.src.id == me.id

## True the first time it is asked per unit per turn.
static func _fresh(me: Dictionary, key: String) -> bool:
	if me.fresh.has(key):
		return false
	me.fresh[key] = true
	return true

## The same, for things that may happen `n` times a turn.
static func _upto(me: Dictionary, key: String, n: int) -> bool:
	me.fresh[key] = me.fresh.get(key, 0) + 1
	return me.fresh[key] <= n

static func run(ev: String, id: String, B: Dictionary, c: Dictionary, me: Dictionary) -> void:
	var k := Skills.path(me, id) # which way it has evolved, see Skills.EVOLVE
	match id:
		# ================= knight
		"oldarmour":
			if k == 1 and ev == "turn" and c.u.id == me.id:
				E.guard(B, me, 2)
			elif k == 2 and ev == "mod" and _mine(c, me) and c.t.side == "foe" and c.tag != "sin":
				c.n += me.guard / 4
		"bottomless":
			if k == 1 and ev == "turn" and c.u.id == me.id:
				E.grit(B, me, 1)
			elif k == 2 and ev == "start":
				E.grit(B, me, 4)
		"stout":
			if k == 2 and ev == "start":
				E.guard(B, me, 5)
		"simmer":
			if ev == "grit" and c.t.id == me.id:
				for f in E.foes_near(B, me, 2 if k == 2 else 1):
					E.damage(B, f, 2 if k == 1 else 1, {src = me, tag = "simmer"})
		"spikes":
			if ev == "hurt" and c.t.id == me.id and c.foe != null:
				E.damage(B, c.foe, 6 if k == 1 else 3, {src = me, tag = "spikes"})
				if k == 2:
					E.sin_(B, c.foe, 2, me)
		"standin":
			if ev == "mod" and E.is_friend(c.t) and c.t.id != me.id and E.dist(me, c.t) <= (2 if k == 2 else 1) and c.tag in ["foe", "water"] and not c.has("moved"):
				c.t = me
				c.n = maxi(1, int(c.n) - (3 if k == 1 else 1))
				c.moved = true
		"concussion":
			if ev == "bumped" and c.src != null and c.src.side == "crew":
				for f in [c.a, c.b]:
					if f != null and f.side == "foe" and E.alive(f) and _upto(me, "concussion", 2 if k == 1 else 1):
						E.stun(B, f)
						if k == 2:
							E.damage(B, f, 4, {src = me})
		# ================= ranger
		"barbed":
			if ev == "shoved" and c.t.side == "foe" and (_mine(c, me) or (k == 2 and c.src != null and c.src.side == "crew")):
				E.damage(B, c.t, c.n * (2 if k == 1 else 1), {src = me, tag = "barbed"})
		"trickknot":
			if ev == "hurt" and _mine(c, me) and c.t.side == "foe" and E.alive(c.t) and _upto(me, "knot", 2 if k == 1 else 1):
				E.chain_up(B, c.t)
				if k == 2:
					E.sin_(B, c.t, 2, me)
		"scavenger":
			if ev == "kill" and c.t.chained:
				E.vigor(B, me, 2 if k == 1 else 1)
				if k == 2:
					E.heal(B, me, 2)
		"heavydraw":
			if ev == "bump" and c.src != null and c.src.side == "crew":
				c.n += 4 if k == 1 else 2
				for f in [c.a, c.b]:
					if k == 2 and f != null and f.side == "foe":
						E.soak(f)
		"agony":
			if k == 1 and ev == "start" and not E.foes(B).is_empty():
				var top: Dictionary = E.foes(B)[0]
				for f in E.foes(B):
					if f.hp > top.hp:
						top = f
				E.chain_up(B, top)
		"safehands":
			if ev == "shoved" and _mine(c, me) and E.is_friend(c.t):
				E.guard(B, c.t, 8 if k == 1 else 4)
				if k == 2:
					E.heal(B, c.t, 2)
		"firstblood":
			if ev == "mod" and _mine(c, me) and c.t.side == "foe" and (c.t.hp == c.t.max or (k == 2 and c.t.hp * 2 > c.t.max)):
				c.n += 4 if k == 1 else 2
		# ================= mage
		"barefoot":
			if ev == "turn" and c.u.id == me.id and E.in_water(B, me):
				E.vigor(B, me, 2 if k == 1 else 1)
				if k == 2:
					E.heal(B, me, 2)
		"numbing":
			if ev == "shocked":
				for f in c.list:
					f.numb = maxi(f.numb, 3 if k == 1 else 1)
				if k == 2 and c.list.size() >= 3:
					E.stun(B, c.list[0])
		"feedback":
			if ev == "shocked" and _mine(c, me) and c.list.size() >= (2 if k == 1 else 3):
				E.vigor(B, me, 2 if k == 2 else 1)
		"overload":
			if ev == "kill" and c.tag == "shock":
				if k == 2:
					for q in E.plus(c.t.x, c.t.y):
						E.set_tile(B, q[0], q[1], "water")
				for f in E.foes_near(B, c.t, 1):
					if E.alive(f):
						E.shock(B, f, 5 if k == 1 else 2, me)
		"conscience":
			if ev == "mod" and c.tag == "shock":
				c.n += c.t.sin if k == 1 else ceilf(c.t.sin / 2.0)
			elif k == 2 and ev == "shocked":
				for f in c.list:
					E.sin_(B, f, 1, me)
		"conductor":
			if k == 1 and ev == "mod" and c.tag == "shock" and c.t.chained:
				c.n += 2
			elif k == 2 and ev == "shocked" and _mine(c, me) and _fresh(me, "live"):
				E.chain_up(B, c.list[0])
		# ================= cleric
		"guilt":
			if ev == "kill" and c.t.sin > 0:
				var heirs := E.foes(B).filter(func(f): return f.id != c.t.id)
				heirs.sort_custom(func(a, b): return E.dist(c.t, a) * 100 + a.id < E.dist(c.t, b) * 100 + b.id)
				for o in heirs.slice(0, 2 if k == 1 else 1):
					o.sin += c.t.sin
					E.fx(B, {t = "say", id = o.id, s = "Sin +%d" % c.t.sin})
				if k == 2:
					var worst = null
					for u in E.crew(B):
						if worst == null or u.max - u.hp > worst.max - worst.hp:
							worst = u
					if worst != null:
						E.heal(B, worst, 3)
		"unforgiven":
			if k == 2 and ev == "start":
				for f in E.foes(B):
					E.sin_(B, f, 2, me)
		"vigil":
			if ev == "start":
				for u in E.crew(B):
					E.guard(B, u, 6 if k == 1 else 3)
		"stern":
			if ev == "sin":
				c.n += 2 if k == 1 else 1
				if k == 2:
					E.damage(B, c.t, 1, {src = me, tag = "stern"})
		"hallowed":
			if ev == "turn" and c.u.id == me.id:
				for s in E.live(B):
					if s.kind == "stone":
						for f in E.foes_near(B, s, 1):
							E.sin_(B, f, 4 if k == 1 else 2, me)
						for u in E.crew(B):
							if k == 2 and E.dist(u, s) <= 1:
								E.guard(B, u, 3)
		"burial":
			if ev == "kill" and c.t.size == 1 and (c.tag == "sin" or (k == 1 and c.src != null and c.src.side == "crew")) and E.open_at(B, c.t.x, c.t.y):
				E.stone(B, c.t.x, c.t.y)
				if k == 2:
					Skills._beside(B, c.t.x, c.t.y, 3, me)
		"crushing":
			if ev == "foe_dmg" and c.e.sin >= (3 if k == 1 else 4):
				c.n -= 4 if k == 1 else 2
			elif k == 2 and ev == "mod" and c.t.side == "foe" and c.t.sin >= 4 and c.tag != "sin":
				c.n += 1
		# ================= hexes
		"gills":
			if ev == "turn" and c.u.id == me.id and E.in_water(B, me):
				E.vigor(B, me, 2)
		"stoneskin":
			if ev == "start":
				me.armor = 1
			elif ev == "turn":
				me.armor = 1
		"thirdarm":
			if ev == "turn" and c.u.id == me.id:
				me.vigor += 1
		"coldblood":
			if ev == "mod" and c.t.id == me.id and not B.once.has("cold%d" % me.id):
				B.once["cold%d" % me.id] = true
				c.n = 0
		"sirenthroat":
			if ev == "turn" and c.u.id == me.id:
				for f in E.foes(B):
					if E.dist(me, f) > 1 and E.dist(me, f) <= 4 and not f.anchored:
						E.pull(B, f, me, 1, me)
		"wolfteeth":
			if ev == "kill" and _mine(c, me):
				E.heal(B, me, 2)
		"blackblood":
			if ev == "hurt" and c.t.id == me.id:
				for f in E.foes_near(B, me, 1):
					E.sin_(B, f, 2, me)
		"secondheart":
			if ev == "fallen" and c.t.id == me.id and not B.once.has("heart%d" % me.id):
				B.once["heart%d" % me.id] = true
				c.saved = 6
		"glasshands":
			if ev == "mod" and _mine(c, me) and c.tag != "sin":
				c.n += 2
		# ================= races
		"orc":
			if ev == "mod" and _mine(c, me) and me.hp * 2 <= me.max:
				c.n += 2
		"toad":
			if ev == "turn" and c.u.id == me.id and E.in_water(B, me):
				E.guard(B, me, 3)
		"revenant":
			if ev == "fallen" and c.t.id == me.id and c.saved == 0 and not B.once.has("grave%d" % me.id):
				B.once["grave%d" % me.id] = true
				c.saved = 4
		"ratfolk":
			if ev == "turn" and c.u.id == me.id and B.round == 1:
				me.vigor += 1

static func run_relic(ev: String, id: String, B: Dictionary, c: Dictionary) -> void:
	match id:
		"finger":
			if ev == "start":
				for u in E.crew(B):
					E.guard(B, u, 3)
		"knuckles":
			if ev == "bump":
				c.n += 2
		"smallsins":
			if ev == "sin" and not B.once.has("sin%d" % B.round):
				B.once["sin%d" % B.round] = true
				c.n *= 2
		"cockerel":
			if ev == "round" and B.round == 1:
				for u in E.crew(B):
					u.vigor += 1
		"coppercrown":
			if ev == "shock":
				c.n += 1
		"manacles":
			if ev == "start":
				for f in E.shuffle(B, E.foes(B)).slice(0, 2):
					E.chain_up(B, f)
		"holywater":
			if ev == "start":
				for f in E.foes(B):
					E.soak(f, 3)
		"shovel":
			if ev == "fell":
				B.haul.append("dirt")
				for u in E.crew(B):
					E.vigor(B, u, 1)
		"gloves":
			if ev == "mod" and c.src != null and c.src.side == "crew" and c.t.side == "foe" and E.dist(c.src, E.coffin(B)) <= 1:
				c.n += 1
		"twicebell":
			if ev == "skill" and not c.free:
				B.count += 1
				if B.count % 5 == 0 and E.alive(c.u):
					E.fx(B, {t = "say", id = c.u.id, s = "Twice-rung!"})
					E.use_skill(B, c.u, c.id, c.x, c.y, true)
		"courtesy":
			if ev == "kill" and c.over == 0 and c.src != null and c.src.side == "crew":
				E.vigor(B, c.src, 2)
		"hourglass":
			if ev == "round" and B.round % 3 == 0:
				for u in E.crew(B):
					E.vigor(B, u, 2)
		"wedding":
			if ev == "bumped":
				for f in [c.a, c.b]:
					if f != null:
						E.chain_up(B, f)
		"stormcock":
			if ev == "bumped":
				for f in [c.a, c.b]:
					if f != null and f.side == "foe" and E.alive(f):
						E.shock(B, f, 1, c.src)
		"halo":
			if ev == "mod" and c.t.stun > 0:
				c.n *= 2
		"pickledheart":
			if ev == "mod" and c.src != null and c.src.side == "crew" and c.t.side == "foe":
				c.n += c.src.hexes.size()
		"ferryman":
			if ev == "fallen" and not B.once.has("ferry"):
				B.once.ferry = true
				c.saved = maxi(1, c.t.max / 2)
		"moondial":
			if ev == "mod" and c.t.side == "foe" and c.tag != "sin" and E.is_wet(B, c.t):
				c.n += 2
		"wardrum":
			if ev == "spent":
				for u in E.crew(B):
					if u.id != c.u.id:
						E.guard(B, u, c.n)
		"pins":
			if ev == "kill":
				for f in E.foes(B):
					E.sin_(B, f, 1)
		"hound":
			if ev == "start" and not E.foes(B).is_empty():
				E.stun(B, E.pick(B, E.foes(B)))
		"horn":
			if ev == "mod" and c.src != null and c.src.side == "crew" and c.t.side == "foe" and c.tag != "sin" and E.crew(B).any(func(u): return u.id != c.src.id and E.dist(u, c.src) <= 1):
				c.n += 1
		"whetstone":
			if ev == "mod" and c.src != null and c.src.side == "crew" and c.t.side == "foe" and c.tag != "sin" and not B.once.has("whet%d" % c.src.id):
				B.once["whet%d" % c.src.id] = true
				c.n += 3
		"lantern":
			if ev == "round":
				for f in E.foes(B):
					if E.is_wet(B, f):
						E.sin_(B, f, 2)
		"knot":
			if ev == "kill" and c.t.chained:
				for f in E.foes(B):
					if f.chained and f.id != c.t.id:
						E.damage(B, f, 3, {src = c.src, tag = "chain", echo = true})
		"anvil":
			if ev == "skill" and Skills.path(c.u, c.id) > 0:
				E.guard(B, c.u, 2)
		"teeth":
			if ev == "mod" and c.src != null and c.src.side == "crew" and c.t.side == "foe" and c.tag != "sin":
				c.n += B.trophies
