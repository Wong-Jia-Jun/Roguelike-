class_name Run
extends RefCounted
## One descent: crew, map, loot, and a queue of screens waiting for a decision.
## All state is one plain Dictionary (R), written to disk after every step.

const SAVE := "user://run.save"
const LAYERS := 6
const MAX_ACTIVE := 5

# ---------- crew
## Races or loot that can turn up in this run: `o.open` holds what the parish has unlocked.
static func known(o: Dictionary, from: Dictionary) -> Array:
	return from.keys().filter(func(k): return not from[k].has("lock") or o.get("open", []).has(from[k].lock))

static func recruit(o: Dictionary, cls: String, race := "") -> Dictionary:
	if race == "":
		race = E.pick(o, known(o, Data.RACES))
	var hp: int = Data.CLASSES[cls].hp + Data.RACES[race].get("hp", 0)
	var skills := Skills.starters(cls)
	skills.append(E.pick(o, Skills.pool(cls).filter(func(k): return not Skills.DATA[k].get("rare", false) and not Skills.BASICS[cls].has(k))))
	if skills.has("stout"):
		hp += 6
	var c := {name = E.pick(o, Data.NAMES[race]), cls = cls, race = race, hp = hp, max = hp, curse = 0, skills = skills, up = {}, hexes = [], level = 1, gone = false, quirks = []}
	Folk.give(c, Folk.roll(o))
	return c

## Swaps a new recruit's two basics for the ones the player chose. What they already knew stays last.
static func set_basics(c: Dictionary, two: Array) -> void:
	c.skills = two + c.skills.filter(func(k): return not Skills.BASICS[c.cls].has(k))

static func candidates(o: Dictionary) -> Array:
	var out := []
	var used := []
	var odd := []
	for cls in Data.CLASSES:
		var races := E.shuffle(o, known(o, Data.RACES))
		for i in 2:
			var c := recruit(o, cls, races[i])
			while used.has(c.name):
				c.name = E.pick(o, Data.NAMES[c.race])
			used.append(c.name)
			# eight strangers, eight quirks
			var q: String = c.quirks[0]
			Folk.take(c, q)
			Folk.give(c, q if not odd.has(q) else Folk.roll(o, odd))
			odd.append(c.quirks[0])
			out.append(c)
	if o.get("open", []).has("letters"):
		var c: Dictionary = E.pick(o, out)
		_grow(c, c.skills[-1], E.rint(o, 1, 2))
		_gain(c, E.pick(o, Skills.pool(c.cls).filter(func(k): return not c.skills.has(k) and not Skills.is_active(k) and not Skills.DATA[k].get("rare", false))))
		c.veteran = true
	return out

static func start(run_seed: int, crew: Array, open := [], terms := 0) -> Dictionary:
	var R := {seed = run_seed, crew = crew, relics = [], gold = 20, coffin = {hp = 16, max = 16}, region = 0, map = [], at = [-1, 0], flood = 0,
		queue = [], battle = null, node = "", trophies = 0, over = "", fights = 0, kills = 0, best = 0, seen = [], bark = "", bosses = [], open = open.duplicate(), terms = terms, bonds = []}
	R.gold += 15 if open.has("purse") else 0
	R.coffin.max += (2 if open.has("oak") else 0) - (4 if terms >= 2 else 0)
	R.coffin.hp = R.coffin.max
	if terms >= 4:
		for c in crew:
			c.curse += 4
	Folk.first_impressions(R)
	for two in Data.BOSSES:
		R.bosses.append(E.pick(R, two))
	enter_region(R)
	return R

## Which boss waits at the end of this level. Runs saved before there was a choice get the first of each.
static func boss_of(R: Dictionary) -> String:
	return R.bosses[R.region] if R.has("bosses") else Data.BOSSES[R.region][0]

static func active_crew(R: Dictionary) -> Array:
	return R.crew.filter(func(c): return not c.gone)

# ---------- map
static func enter_region(R: Dictionary) -> void:
	R.at = [-1, 0]
	R.flood = 0
	R.map = []
	var kinds := [
		["fight", "fight", "fight"],
		E.shuffle(R, ["fight", "vault", "event"]),
		E.shuffle(R, ["fight", "elite", "event"]),
		E.shuffle(R, ["fight", E.pick(R, ["vault", "event"]), "elite"]),
		E.shuffle(R, ["camp", "shop", "camp"]),
		["boss"],
	]
	# every level deals out all four goals; the very first fight of a run is a plain one
	var goals := E.shuffle(R, Rooms.GOALS.keys())
	var plain: int = E.rint(R, 0, 2)
	for l in LAYERS:
		var row := []
		for i in kinds[l].size():
			var links := []
			if l == LAYERS - 2:
				links = [0]
			elif l < LAYERS - 2:
				links = [i]
				for j in [i - 1, i + 1]:
					if j >= 0 and j < 3 and E.rnd(R) < 0.45:
						links.append(j)
			var node := {type = kinds[l][i], links = links}
			if node.type == "fight" and (l > 0 or (R.region > 0 and i != plain)):
				if goals.is_empty():
					goals = E.shuffle(R, Rooms.GOALS.keys())
				node.goal = goals.pop_back()
			row.append(node)
		R.map.append(row)
	R.queue.append({type = "region"})
	bark(R)

static func bark(R: Dictionary) -> void:
	R.bark = E.pick(R, Data.BARKS.map[R.region])

static func open_nodes(R: Dictionary) -> Array:
	var l: int = R.at[0]
	if l < 0:
		return range(R.map[0].size())
	if l >= LAYERS - 1:
		return []
	return R.map[l][R.at[1]].links

static func travel(R: Dictionary, i: int) -> void:
	if not open_nodes(R).has(i):
		return
	R.at = [R.at[0] + 1, i]
	R.flood += 1
	for c in active_crew(R):
		c.curse += 1 # the dark gets in
	check_curses(R)
	bark(R)
	var type: String = R.map[R.at[0]][i].type
	match type:
		"fight", "elite", "boss":
			begin_fight(R, type, R.map[R.at[0]][i].get("goal", ""))
		"vault":
			R.queue.append({type = "event", id = "vault"})
		"event":
			var could := Data.EVENTS.keys().filter(func(k): return k != "vault" and (active_crew(R).size() > 1 or not Data.EVENTS[k].has("pair")))
			var ids := could.filter(func(k): return not R.seen.has(k))
			if ids.is_empty():
				R.seen = []
				ids = could
			var id: String = E.pick(R, ids)
			R.seen.append(id)
			R.queue.append(encounter(R, id))
		"camp":
			R.queue.append({type = "camp", left = 2, done = []})
		"shop":
			R.queue.append(make_shop(R))

# ---------- fights
static func begin_fight(R: Dictionary, kind: String, goal := "") -> void:
	var r: int = R.region
	var layer: int = R.at[0]
	var pool: Array = Foes.ZONES[r]
	var foes := []
	var waves := []
	if kind == "boss":
		foes.append({kind = boss_of(R)})
		for i in [2, 3, 3][r]:
			foes.append({kind = E.pick(R, pool)})
		for k in range(3, 21, 2):
			waves.append({round = k, kinds = [E.pick(R, pool)]})
	else:
		var n: int = [4, 5, 5][r] + (1 if layer >= 2 else 0)
		if kind == "elite" or kind == "vault":
			if kind == "elite" and E.rnd(R) < 0.7:
				foes.append({kind = E.pick(R, Foes.ELITES[r]), elite = true})
			else:
				foes.append({kind = E.pick(R, pool.filter(func(k): return k != "widow" and k != "robber")), elite = true, gift = E.pick(R, Foes.TRAITS.keys())})
			n -= 1
		n -= {haul = 2, hold = 2, ritual = 1}.get(goal, 0)
		if R.get("terms", 0) >= 3:
			n += 1
		for i in n:
			foes.append({kind = E.pick(R, pool)})
		# no more than one widow, or the field drowns in ghouls
		var widows := 0
		for f in foes:
			if f.kind == "widow":
				widows += 1
				if widows > 1:
					f.kind = "gaoler"
		var steady := pool.filter(func(k): return k != "widow")
		if goal == "haul":
			for k in range(3, 16):
				waves.append({round = k, kinds = [E.pick(R, steady)]})
		elif goal == "hold":
			for k in range(3, Rooms.HOLD + 1):
				waves.append({round = k, kinds = [E.pick(R, steady)] + ([E.pick(R, steady)] if k == 4 or r > 0 else [])})
		elif r > 0:
			waves.append({round = 3, kinds = [E.pick(R, pool.filter(func(k): return k != "widow"))]})
			waves.append({round = 4, kinds = [E.pick(R, Foes.ZONES[r - 1])]})
		if r == 2 and layer >= 2 and not (goal in ["haul", "hold"]):
			waves.append({round = 5, kinds = [E.pick(R, Foes.ZONES[1])]})
	var crates := ["purse"]
	if kind == "vault":
		crates = ["purse", "purse", "relic"]
	elif E.rnd(R) < 0.6:
		crates.append(E.pick(R, ["purse", "tonic", "tonic", "relic"]))
	R.node = kind
	var hazard := ""
	if kind != "boss" and R.fights > 0 and E.rnd(R) < 0.7:
		# falling floors could cut the coffin off from the door
		hazard = E.pick(R, Rooms.HAZARDS.keys().filter(func(k): return k != "crumble" or goal != "haul"))
	var who = null
	if goal == "rescue":
		who = _prisoner(R)
	R.seed = (R.seed * 31 + 7) & 0x7fffffff
	R.battle = E.create({goal = goal, hazard = hazard, who = who, seed = R.seed, region = r, boss = kind == "boss", foes = foes, waves = waves, crates = crates, relics = R.relics, coffin = R.coffin, crew = R.crew, bonds = R.get("bonds", []), terms = R.get("terms", 0),
		flood = R.flood, trophies = R.trophies, boss_hp = (R.coffin.max - R.coffin.hp) * 2 if kind == "boss" and boss_of(R) == "king" else 0})

## Someone about as far along as the crew.
static func _prisoner(R: Dictionary) -> Dictionary:
	var crew := active_crew(R)
	var c := recruit(R, E.pick(R, Data.CLASSES.keys()))
	while R.crew.any(func(q): return q.name == c.name):
		c.name = E.pick(R, Data.NAMES[c.race])
	var total := 0
	for q in crew:
		total += q.level
	for i in total / crew.size() - 1:
		var raw := Skills.raw(c)
		if i % 2 == 1 and not raw.is_empty():
			_grow(c, E.pick(R, raw), E.rint(R, 1, 2))
			continue
		var full: bool = c.skills.filter(func(k): return Skills.is_active(k)).size() >= MAX_ACTIVE
		var ids := Skills.pool(c.cls).filter(func(k): return not c.skills.has(k) and not (full and Skills.is_active(k)))
		if not ids.is_empty():
			_gain(c, E.pick(R, ids))
	return c

## Call once R.battle.over is set. Brings the crew home and queues the spoils.
static func finish_fight(R: Dictionary) -> void:
	var B: Dictionary = R.battle
	R.battle = null
	R.fights += 1
	R.kills += B.kills
	R.best = maxi(R.best, B.best)
	R.coffin.hp = maxi(0, E.coffin(B).hp)
	var hurt_badly := []
	for u in B.units:
		if u.side == "crew" and u.ci >= 0:
			var c: Dictionary = R.crew[u.ci]
			c.hp = u.hp
			c.curse = u.curse
			if u.down or u.hp <= 0:
				c.hp = maxi(1, c.max / 3)
				hurt_badly.append(u.ci)
	if B.over == "lose":
		R.over = "lose"
		return
	var vigil := 0
	for c in active_crew(R):
		if c.skills.has("vigil"):
			vigil = maxi(vigil, 5 if Skills.path(c, "vigil") == 2 else 2)
	for c in active_crew(R):
		c.hp = mini(c.max, c.hp + 1 + vigil + (2 if R.relics.has("bread") else 0))
	if B.boss:
		R.trophies += 1
		if R.region == 2:
			R.over = "win"
			return
	var gold: int = {fight = 14, elite = 26, vault = 26, boss = 45}[R.node] + E.rint(R, 0, 6) + R.flood
	var goal: String = B.get("goal", {}).get("kind", "")
	var met: bool = goal != "" and not B.goal.has("late")
	if met:
		gold += 8
	var found := 0
	for h in B.haul:
		match h:
			"purse": gold += 12
			"dirt": gold += 6
			"relic": found += 1
	for c in active_crew(R):
		if c.race == "goblin":
			gold += 7
		if Folk.has(c, "magpie"):
			gold = maxi(0, gold - 4)
		if Folk.has(c, "devout"):
			c.curse = maxi(0, c.curse - 1)
	gold = add_gold(R, gold)
	var hurt := active_crew(R)
	hurt.sort_custom(func(a, b): return a.level < b.level)
	var spoils := {type = "spoils", gold = gold, crates = B.haul.size(), kills = B.kills, best = B.best, boss = B.boss, goal = goal if met else ""}
	R.queue.append(spoils)
	for i in hurt_badly:
		if not Folk.scarred(R.crew[i]):
			R.queue.append({type = "scar", ci = i})
	if goal == "rescue":
		var guest: Array = B.units.filter(func(u): return u.side == "crew" and u.ci == -1)
		if E.cage(B) != null or (not guest.is_empty() and E.alive(guest[0])):
			var c: Dictionary = B.goal.who
			c.hp = guest[0].hp if not guest.is_empty() else c.max
			R.queue.append({type = "join", who = c})
	for i in found:
		R.queue.append({type = "relic", n = 1})
	match R.node:
		"boss": R.queue.append({type = "relic", n = 3, rare = true})
		"elite", "vault": R.queue.append({type = "relic", n = 3})
		_:
			if met or (goal == "" and E.rnd(R) < 0.5):
				R.queue.append({type = "relic", n = 2})
	var learners := 2 if R.node == "fight" else (3 if R.node != "boss" else 4)
	for c in hurt.slice(0, learners):
		R.queue.append({type = "draft", ci = R.crew.find(c)})
	spoils.close = Folk.after(R, B)
	check_curses(R)
	if B.boss:
		R.region += 1
		R.coffin.hp = mini(R.coffin.max, R.coffin.hp + 5)
		for c in active_crew(R):
			c.hp = mini(c.max, c.hp + c.max / 3)
		enter_region(R)

static func add_gold(R: Dictionary, n: int) -> int:
	if n > 0 and R.relics.has("fatpurse"):
		n = int(n * 1.5)
	R.gold = maxi(0, R.gold + n)
	return n

static func check_curses(R: Dictionary) -> void:
	for ci in R.crew.size():
		var c: Dictionary = R.crew[ci]
		if not c.gone and c.curse >= E.CURSE_MAX and not R.queue.any(func(q): return q.type == "hex" and q.ci == ci):
			R.queue.append({type = "hex", ci = ci})

# ---------- the queue of decisions
## The decision on screen now, or {} when the crew is standing on the map.
static func current(R: Dictionary) -> Dictionary:
	while not R.queue.is_empty():
		var q: Dictionary = R.queue[0]
		if _prepare(R, q):
			return q
		R.queue.pop_front()
	return {}

static func _prepare(R: Dictionary, q: Dictionary) -> bool:
	if q.has("ready"):
		return true
	q.ready = true
	match q.type:
		"relic":
			q.picks = roll_relics(R, q.n, q.get("rare", false))
			if q.has("only") and not R.relics.has(q.only):
				q.picks = [q.only]
			return not q.picks.is_empty()
		"draft":
			if R.crew[q.ci].gone:
				return false
			q.picks = roll_skills(R, R.crew[q.ci])
			return not q.picks.is_empty() or not Skills.raw(R.crew[q.ci]).is_empty()
		"hex":
			var c: Dictionary = R.crew[q.ci]
			if c.gone:
				return false
			if c.hexes.size() >= 2:
				q.type = "taken"
				c.gone = true
				if active_crew(R).is_empty():
					R.over = "lose"
				return true
			q.picks = E.shuffle(R, Data.HEXES.keys().filter(func(h): return not c.hexes.has(h))).slice(0, 2)
		"scar":
			if R.crew[q.ci].gone or Folk.scarred(R.crew[q.ci]):
				return false
			var one := Folk.roll(R, [], true)
			q.picks = [one, Folk.roll(R, [one], true)]
		"bond", "peace":
			for who in [q.a, q.b]:
				if not R.crew.any(func(c): return c.name == who and not c.gone):
					return false
			q.feud = Folk.between(R, q.a, q.b).n < 0
			if q.type == "bond":
				q.picks = Folk.offers(R, q.feud)
	return true

static func done(R: Dictionary) -> void:
	R.queue.pop_front()

static func roll_relics(R: Dictionary, n: int, rare := false) -> Array:
	var out := []
	for i in n:
		var want_rare := rare or E.rnd(R) < 0.22
		var left := known(R, Data.RELICS).filter(func(k): return not R.relics.has(k) and not out.has(k) and not Data.RELICS[k].has("found"))
		var ids := left.filter(func(k): return Data.RELICS[k].get("rare", false) == want_rare)
		if ids.is_empty():
			ids = left
		if not ids.is_empty():
			out.append(E.pick(R, ids))
	return out

static func roll_skills(R: Dictionary, c: Dictionary) -> Array:
	var ids := Skills.pool(c.cls).filter(func(k): return not c.skills.has(k))
	var n := 3 + (1 if c.race == "human" else 0) + (1 if R.relics.has("dice") else 0)
	var out := []
	while out.size() < n and not ids.is_empty():
		var id: String = E.pick(R, ids)
		if Skills.DATA[id].get("rare", false) and E.rnd(R) > 0.4 + 0.15 * R.region:
			continue
		ids.erase(id)
		out.append(id)
	return out

## Other crew skills that this one sets up or feeds on, as [{name, skill}].
static func pairs_with(R: Dictionary, ci: int, id: String) -> Array:
	var s: Dictionary = Skills.DATA[id]
	var out := []
	for i in R.crew.size():
		var c: Dictionary = R.crew[i]
		if c.gone:
			continue
		for k in c.skills:
			var o: Dictionary = Skills.DATA[k]
			if k != id and (s.gives.any(func(g): return o.wants.has(g)) or s.wants.any(func(g): return o.gives.has(g))):
				out.append({name = c.name, skill = o.name, own = i == ci})
	return out

static func learn(R: Dictionary, id: String) -> void:
	var q: Dictionary = R.queue[0]
	var c: Dictionary = R.crew[q.ci]
	if Skills.is_active(id) and c.skills.filter(func(k): return Skills.is_active(k)).size() >= MAX_ACTIVE:
		q.type = "swap"
		q.id = id
		return
	_gain(c, id)
	done(R)

static func swap(R: Dictionary, old: String) -> void:
	var q: Dictionary = R.queue[0]
	if old != "":
		R.crew[q.ci].skills.erase(old)
		R.crew[q.ci].get("up", {}).erase(old)
		_gain(R.crew[q.ci], q.id)
	done(R)

static func _gain(c: Dictionary, id: String) -> void:
	c.skills.append(id)
	c.level += 1
	c.max += 1
	c.hp += 1
	if id == "stout":
		c.max += 6
		c.hp += 6

## Evolves a skill, for good: `k` is 1 or 2, see Skills.EVOLVE.
static func evolve(R: Dictionary, id: String, k: int) -> void:
	_grow(R.crew[R.queue[0].ci], id, k)
	done(R)

static func _grow(c: Dictionary, id: String, k: int) -> void:
	if not c.has("up"):
		c.up = {}
	c.up[id] = k
	c.level += 1
	var more := 7 if id == "stout" and k == 1 else 1
	c.max += more
	c.hp += more

## The freed prisoner takes corner `i` of the coffin, or goes home if that is -1.
static func join(R: Dictionary, i: int) -> void:
	if i >= 0:
		R.crew[i] = R.queue[0].who
		# whatever the one who left was about to decide no longer matters
		R.queue = [R.queue[0]] + R.queue.slice(1).filter(func(q): return q.get("ci", -1) != i or q.type == "draft")
	else:
		add_gold(R, 30)
	done(R)

static func skip_draft(R: Dictionary) -> void:
	var c: Dictionary = R.crew[R.queue[0].ci]
	c.hp = mini(c.max, c.hp + 5)
	done(R)

static func take_relic(R: Dictionary, id: String) -> void:
	if id != "":
		R.relics.append(id)
	done(R)

static func take_hex(R: Dictionary, id: String) -> void:
	var c: Dictionary = R.crew[R.queue[0].ci]
	c.hexes.append(id)
	c.curse = 0
	c.max = maxi(4, c.max + Data.HEXES[id].get("hp", 0))
	c.hp = mini(c.hp, c.max)
	done(R)

static func move_of(c: Dictionary) -> int:
	var m: int = Data.CLASSES[c.cls].move
	for h in c.hexes:
		m += Data.HEXES[h].get("move", 0)
	return maxi(1, m + Folk.stat(c, "move"))

static func speed_of(c: Dictionary) -> int:
	return maxi(1, Data.CLASSES[c.cls].speed + Data.RACES[c.race].get("speed", 0) + Folk.stat(c, "speed"))

static func take_scar(R: Dictionary, id: String) -> void:
	Folk.give(R.crew[R.queue[0].ci], id)
	done(R)

# ---------- encounters
static func encounter(R: Dictionary, id: String) -> Dictionary:
	var q := {type = "event", id = id}
	var two := E.shuffle(R, active_crew(R)).slice(0, 2)
	if Data.EVENTS[id].has("pair") and two.size() == 2:
		q.a = two[0].name
		q.b = two[1].name
	return q

## The crew member who can make this choice, {} if it needs nobody in particular, or null if nobody here can.
static func able(R: Dictionary, ch: Dictionary):
	if not ch.has("who"):
		return {}
	for c in active_crew(R):
		var w: Dictionary = ch.who
		var ok := false
		if w.has("cls"): ok = c.cls == w.cls
		elif w.has("race"): ok = c.race == w.race
		elif w.has("quirk"): ok = Folk.has(c, w.quirk)
		elif w.any == "hexed": ok = not c.hexes.is_empty()
		elif w.any == "scarred": ok = Folk.scarred(c)
		elif w.any == "friends": ok = Folk.of(R, c).any(func(b): return b.bond.perk != "" and b.bond.n > 0)
		if ok:
			return c
	return null

## Choices on offer right now, as indices. Ones that cost more gold than there is are listed by `shown`, not here.
static func choices(R: Dictionary, q: Dictionary, shown := false) -> Array:
	var all: Array = Data.EVENTS[q.id].choices
	return range(all.size()).filter(func(i): return able(R, all[i]) != null and (shown or R.gold >= all[i].get("need", 0)))

## Fills in who an encounter is about.
static func tell(R: Dictionary, q: Dictionary, text: String, ch := {}) -> String:
	var who = able(R, ch)
	return text.format({a = q.get("a", ""), b = q.get("b", ""), who = who.name if who else "", one = q.get("one", "")})

static func choose_event(R: Dictionary, i: int) -> void:
	var q: Dictionary = R.queue[0]
	var ch: Dictionary = Data.EVENTS[q.id].choices[i]
	var o: Dictionary = ch.out
	if o.has("odds"):
		o = o.win if E.rnd(R) < o.odds else o.lose
	var who = able(R, ch)
	var one: Dictionary = who if who else E.pick(R, active_crew(R))
	for c in active_crew(R):
		if o.has("on") and c.name == q.get(o.on, ""):
			one = c
	q.one = one.name
	q.result = tell(R, q, o.text, ch)
	apply(R, o, one, q)

static func apply(R: Dictionary, o: Dictionary, one: Dictionary, q := {}) -> void:
	add_gold(R, o.get("gold", 0))
	R.flood = maxi(0, R.flood + o.get("flood", 0))
	var crew := active_crew(R)
	for c in crew:
		c.hp = clampi(c.hp + o.get("hp", 0), 1, c.max)
		c.curse = maxi(0, c.curse + o.get("curse", 0))
	one.max += o.get("max_one", 0)
	one.hp = clampi(one.hp + o.get("hp_one", 0) + o.get("max_one", 0), 1, one.max)
	one.curse = maxi(0, one.curse + o.get("curse_one", 0))
	if o.has("quirk_one"):
		var had: Array = one.get("quirks", []).filter(func(k): return not Folk.QUIRKS[k].get("scar", false))
		var fresh: String = Folk.roll(R, had) if o.quirk_one == "new" else o.quirk_one
		if not had.is_empty():
			Folk.take(one, had[0])
		Folk.give(one, fresh)
		q.quirk = fresh
	if o.has("unscar"):
		for k in one.get("quirks", []).duplicate():
			if Folk.QUIRKS[k].get("scar", false):
				Folk.take(one, k)
	if o.has("unhex") and not one.hexes.is_empty():
		one.max -= Data.HEXES[one.hexes.pop_back()].get("hp", 0)
	if o.has("bond"):
		var two := crew.filter(func(c): return c.name == q.a or c.name == q.b)
		if two.size() == 2:
			Folk.shift(R, two[0], two[1], o.bond)
	if o.has("bond_all"):
		for i in crew.size():
			for j in i:
				Folk.shift(R, crew[i], crew[j], o.bond_all)
	for i in o.get("draft_one", 0):
		R.queue.append({type = "draft", ci = R.crew.find(one)})
	R.coffin.max += o.get("coffin_max", 0)
	R.coffin.hp = clampi(R.coffin.hp + o.get("coffin", 0) + o.get("coffin_max", 0), 1, R.coffin.max)
	if o.has("relic"):
		var w := {type = "relic", n = o.relic, rare = o.get("rare", false)}
		if o.has("only"):
			w.only = o.only
		R.queue.append(w)
	for i in o.get("draft", 0):
		R.queue.append({type = "draft", ci = R.crew.find(E.pick(R, crew))})
	if o.has("hex"):
		R.queue.append({type = "hex", ci = R.crew.find(one)})
	if o.has("recruit"):
		if not hire(R):
			add_gold(R, o.else_gold)
	if o.has("fight"):
		R.queue.append({type = "ambush", kind = o.fight})
	check_curses(R)

static func hire(R: Dictionary) -> bool:
	for i in R.crew.size():
		if R.crew[i].gone:
			var have := active_crew(R).map(func(c): return c.cls)
			var left := Data.CLASSES.keys().filter(func(k): return not have.has(k))
			var c := recruit(R, E.pick(R, left if not left.is_empty() else Data.CLASSES.keys()))
			while R.crew.any(func(q): return q.name == c.name):
				c.name = E.pick(R, Data.NAMES[c.race])
			for n in R.region + 1:
				_gain(c, E.pick(R, Skills.pool(c.cls).filter(func(k): return not c.skills.has(k) and not Skills.is_active(k))))
			R.crew[i] = c
			return true
	return false

const CAMP := {
	"rest": ["Sleep in shifts", "Everyone heals half their HP"],
	"pray": ["Say the old prayers", "Everyone loses 4 Curse"],
	"mend": ["Mend the coffin", "Coffin repaired 7"],
	"train": ["Spar by candlelight", "The least experienced crew member learns or evolves a skill"],
	"talk": ["Swap stories", "The two who get on worst get on better by 3"],
	"bail": ["Dig a drain", "Water falls by 4"],
}

static func camp(R: Dictionary, what: String) -> void:
	var q: Dictionary = R.queue[0]
	q.left -= 1
	q.done.append(what)
	var crew := active_crew(R)
	match what:
		"rest":
			for c in crew:
				c.hp = mini(c.max, c.hp + int(ceil(c.max / 2.0)))
		"pray":
			for c in crew:
				c.curse = maxi(0, c.curse - 4)
		"mend":
			R.coffin.hp = mini(R.coffin.max, R.coffin.hp + 7)
		"talk":
			var low := []
			for i in crew.size():
				for j in i:
					if low.is_empty() or Folk.between(R, crew[i].name, crew[j].name).n < Folk.between(R, low[0].name, low[1].name).n:
						low = [crew[i], crew[j]]
			if not low.is_empty():
				Folk.shift(R, low[0], low[1], 3)
		"bail":
			R.flood = maxi(0, R.flood - 4)
		"train":
			crew.sort_custom(func(a, b): return a.level < b.level)
			R.queue.append({type = "draft", ci = R.crew.find(crew[0])})
	if q.left <= 0:
		done(R)

static func make_shop(R: Dictionary) -> Dictionary:
	var goods := []
	for id in roll_relics(R, 3):
		goods.append({what = "relic", id = id, price = 70 if Data.RELICS[id].get("rare", false) else 48})
	goods.append({what = "lesson", price = 35})
	goods.append({what = "heal", price = 22})
	goods.append({what = "coffin", price = 25})
	if R.crew.any(func(c): return c.gone):
		goods.append({what = "hire", price = 30})
	else:
		goods.append({what = "pardon", price = 25})
	return {type = "shop", goods = goods}

static func buy(R: Dictionary, i: int) -> bool:
	var g: Dictionary = R.queue[0].goods[i]
	if g.has("sold") or R.gold < g.price:
		return false
	g.sold = true
	R.gold -= g.price
	var crew := active_crew(R)
	match g.what:
		"relic": R.relics.append(g.id)
		"lesson":
			crew.sort_custom(func(a, b): return a.level < b.level)
			R.queue.append({type = "draft", ci = R.crew.find(crew[0])})
		"heal":
			for c in crew:
				c.hp = mini(c.max, c.hp + 7)
		"coffin": R.coffin.hp = mini(R.coffin.max, R.coffin.hp + 6)
		"pardon":
			for c in crew:
				c.curse = maxi(0, c.curse - 3)
		"hire": hire(R)
	return true

# ---------- saving
static func save(R: Dictionary) -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_var(R)

static func load_run() -> Dictionary:
	if not FileAccess.file_exists(SAVE):
		return {}
	var f := FileAccess.open(SAVE, FileAccess.READ)
	var v = f.get_var() if f else null
	if not v is Dictionary or v.get("over", "x") != "":
		return {}
	if v.battle != null and not v.battle.has("order"):
		E.upgrade(v.battle, v.crew)
	return v

static func clear_save() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
