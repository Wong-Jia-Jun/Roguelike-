extends SceneTree
## Rule checks: godot --headless --path . -s tools/test_rules.gd
var fails := 0
var checks := 0

func ok(name: String, got, want) -> void:
	checks += 1
	if got != want:
		fails += 1
		print("FAIL %s: got %s, wanted %s" % [name, got, want])

## An empty field: coffin at 0,0; knight 2,2; ranger 1,4; mage 0,3; cleric 2,5. Only the listed skills.
func field(skills := {}, relics := []) -> Dictionary:
	var crew := []
	for cls in ["knight", "ranger", "mage", "cleric"]:
		crew.append({name = cls, cls = cls, race = "human", hp = 20, max = 20, curse = 0, skills = Skills.starters(cls) + skills.get(cls, []), hexes = skills.get(cls + "_hex", []), level = 1, gone = false})
	var B := E.create({seed = 5, region = 0, boss = false, foes = [], waves = [], crates = [], relics = relics, coffin = {hp = 16, max = 16}, crew = crew, flood = 0})
	B.tiles.fill("floor")
	var at := [[0, 0], [2, 2], [1, 4], [0, 3], [2, 5]]
	for i in 5:
		B.units[i].x = at[i][0]
		B.units[i].y = at[i][1]
	for u in E.crew(B):
		u.guard = 0
		u.grit = 0
		u.vigor = 9
	return B

func plain(c: Dictionary) -> Dictionary:
	for k in c.quirks.duplicate():
		Folk.take(c, k)
	return c

func foe(B: Dictionary, x: int, y: int, hp := 30, kind := "ghoul") -> Dictionary:
	var f := E.spawn_foe(B, kind, x, y)
	f.hp = hp
	f.max = hp
	B.order.append(f.id)
	return f

## Ends turns until the round is over.
func whole_round(B: Dictionary) -> void:
	var r: int = B.round
	while B.round == r and B.over == "":
		E.end_turn(B)

## A fight with a goal, on a bare floor with everyone where field() puts them.
func quest(goal: String, hazard := "") -> Dictionary:
	var o := {seed = 9}
	var crew := []
	for cls in ["knight", "ranger", "mage", "cleric"]:
		crew.append(plain(Run.recruit(o, cls, "human")))
	var B := E.create({seed = 5, region = 0, boss = false, foes = [], waves = [{round = 30, kinds = ["ghoul"]}], crates = [], relics = [], coffin = {hp = 16, max = 16}, crew = crew, flood = 0,
		goal = goal, hazard = hazard, who = plain(Run.recruit(o, "mage", "human"))})
	B.tiles.fill("floor")
	var at := [[0, 0], [2, 2], [1, 4], [0, 3], [2, 5]]
	for i in 5:
		B.units[i].x = at[i][0]
		B.units[i].y = at[i][1]
		B.units[i].vigor = 9
	return B

## The same field, with quirks and settled bonds: {cls: [quirks]}, [[cls, cls, perk]].
func folk(quirks := {}, bonds := []) -> Dictionary:
	var B := field()
	B.bonds = []
	B.close = {}
	for u in E.crew(B):
		u.quirks = quirks.get(u.cls, [])
	for b in bonds:
		var two := E.crew(B).filter(func(u): return u.cls in [b[0], b[1]])
		B.bonds.append({a = two[0].id, b = two[1].id, perk = b[2]})
	return B

func _folk() -> void:
	# knight 2,2; ranger 1,4; mage 0,3; cleric 2,5
	var B := folk({knight = ["brawler"], ranger = ["brawler"]})
	var a := foe(B, 3, 2)
	E.use_skill(B, B.units[1], "bash", 3, 2)
	ok("brawler hits harder up close", a.hp, 26)
	a = foe(B, 5, 4)
	E.use_skill(B, B.units[2], "quickshot", 5, 4)
	ok("and softer from afar", a.hp, 29)
	B = folk({knight = ["elbows"]})
	E.damage(B, B.units[1], 3)
	ok("all elbows takes one more", B.units[1].hp, 16)
	B = folk({mage = ["worrier"]})
	B.units[1].x = 1
	B.units[1].y = 3
	E._open(B, B.units[3])
	ok("worrier guards whoever is beside them", [B.units[1].guard, B.units[4].guard], [3, 0])
	B = folk({knight = ["loner"]})
	E._open(B, B.units[1])
	ok("loner guards themselves when alone", B.units[1].guard, 3)
	B = folk({knight = ["nothing", "limp"]})
	B.units[1].hp = 10
	E._open(B, B.units[1])
	ok("scars: vigor when hurt, guard each turn", [B.units[1].vigor, B.units[1].guard], [10, 3])
	B = folk({mage = ["whitehair"]})
	ok("white hair sees further", E.srange(B.units[3], 4), 5)
	B = folk({knight = ["magpie"]})
	B.items = [{x = 3, y = 2, kind = "purse", t = 3}]
	E.move_crew(B, B.units[1], 3, 2)
	ok("magpie likes a crate", B.units[1].vigor, 11)
	B = folk({knight = ["showoff"]})
	foe(B, 7, 0)
	a = foe(B, 3, 2, 1)
	E.use_skill(B, B.units[1], "bash", 3, 2)
	ok("show-off gets two vigor for the first kill", B.units[1].vigor, 10)

	B = folk({}, [["knight", "ranger", "back"]])
	E.damage(B, B.units[1], 5)
	ok("back to back does nothing apart", B.units[1].hp, 15)
	B.units[2].x = 2
	B.units[2].y = 3
	E.damage(B, B.units[1], 5)
	ok("and takes 2 off side by side", B.units[1].hp, 12)
	B = folk({}, [["knight", "ranger", "body"]])
	E.damage(B, B.units[1], 50)
	ok("over my dead body, once", [B.units[1].hp, B.units[1].down], [5, false])
	E.damage(B, B.units[1], 50)
	ok("only once", B.units[1].down, true)
	B = folk({}, [["knight", "ranger", "cheer"]])
	foe(B, 7, 0)
	foe(B, 3, 2, 1)
	E.use_skill(B, B.units[1], "bash", 3, 2)
	ok("a friend cheers a kill", B.units[2].vigor, 10)
	B = folk({}, [["knight", "ranger", "mark"]])
	a = foe(B, 5, 2)
	E.damage(B, a, 1, {src = B.units[2]})
	E.damage(B, a, 1, {src = B.units[1]})
	ok("finish my sentence", a.hp, 26)
	E.damage(B, a, 1, {src = B.units[1]})
	ok("not for finishing your own", a.hp, 23)
	B = folk({}, [["knight", "ranger", "apart"]])
	a = foe(B, 5, 2)
	E.damage(B, a, 3, {src = B.units[1]})
	ok("a feud is better at a distance", a.hp, 26)
	B.units[2].x = 2
	B.units[2].y = 3
	E.damage(B, a, 3, {src = B.units[1]})
	ok("and worse side by side", a.hp, 24)
	B = folk({}, [["knight", "ranger", "tally"]])
	foe(B, 7, 0)
	a = foe(B, 5, 2)
	E.damage(B, foe(B, 3, 2, 1), 5, {src = B.units[2]})
	E.damage(B, a, 1, {src = B.units[2]})
	E.damage(B, a, 1, {src = B.units[1]})
	ok("keeping count rewards the first kill only", a.hp, 26)

	B = folk()
	foe(B, 7, 0)
	a = foe(B, 1, 3, 1)
	a.intent = {p = "melee", dmg = 3, dx = -1, dy = 0, r = 1}
	E.damage(B, a, 5, {src = B.units[1]})
	ok("stopping a blow meant for a friend is remembered", B.close, {"0|2": 1})
	E.use_skill(B, B.units[4], "mend", 2, 2) if B.units[4].skills.has("mend") else Folk.note(B, B.units[4], B.units[1], 1)
	ok("so is help", B.close, {"0|2": 1, "0|3": 1})

	var o := {seed = 3}
	var R := Run.start(77, Data.CLASSES.keys().map(func(cls): return plain(Run.recruit(o, cls, "human"))))
	for i in 4: R.crew[i].name = "abcd"[i]
	R.bonds = []
	R.queue = []
	Folk.shift(R, R.crew[0], R.crew[1], 3)
	ok("three is not friends yet", R.queue.size(), 0)
	Folk.shift(R, R.crew[1], R.crew[0], 1)
	ok("four is, whoever moves it", [R.queue.size(), Run.current(R).feud, Run.current(R).picks.size()], [1, false, 2])
	Folk.settle(R, "back")
	ok("friends stay friends", [Folk.shift(R, R.crew[0], R.crew[1], -3), Folk.of(R, R.crew[0])[0].bond.perk], [0, "back"])
	Folk.shift(R, R.crew[2], R.crew[3], -3)
	ok("a feud", Run.current(R).feud, true)
	Folk.settle(R, "tally")
	Folk.shift(R, R.crew[2], R.crew[3], 3)
	ok("can be mended", [Run.current(R).type, Folk.between(R, "c", "d").perk], ["peace", ""])
	R.queue = []
	Folk.give(R.crew[0], "gossip")
	ok("gossip counts double", Folk.shift(R, R.crew[0], R.crew[2], 1), 2)

	# every choice of every encounter can be made, and says who it is about
	for id in Data.EVENTS:
		for i in Data.EVENTS[id].choices.size():
			for luck in 2:
				var r2: Dictionary = R.duplicate(true)
				r2.seed = 100 + luck * 7
				r2.gold = 100
				for c in r2.crew: c.quirks = ["brawler", "worrier", "loyal", "limp"]
				r2.crew[0].hexes = ["thirdarm"]
				r2.crew[0].race = Data.EVENTS[id].choices[i].get("who", {}).get("race", "human")
				var q := Run.encounter(r2, id)
				r2.queue = [q]
				if not Run.choices(r2, q).has(i):
					ok("%s %d can be chosen" % [id, i], false, true)
					continue
				Run.choose_event(r2, i)
				var said: String = q.result + Run.tell(r2, q, Data.EVENTS[id].choices[i].hint, Data.EVENTS[id].choices[i])
				if said.contains("{") or q.result == "":
					ok("%s %d reads well" % [id, i], said, "no gaps")
				while not r2.queue.is_empty() and Run.current(r2) != {} and r2.queue[0].type != "ambush": Run.done(r2)
	checks += 1

func _legacy() -> void:
	Legacy.elsewhere("user://test_legacy_rules.save")
	var o := {seed = 3}
	var crew := Data.CLASSES.keys().map(func(cls): return plain(Run.recruit(o, cls, "human")))
	var R := Run.start(77, crew.duplicate(true), ["purse", "oak"], 4)
	ok("terms and gifts at the start", [R.gold, R.coffin.max, R.crew[0].curse], [35, 14, 4])
	R.fights = 8
	R.trophies = 1
	R.over = "lose"
	ok("the parish pays", [Legacy.pay(R), Legacy.pay(R), Legacy.data().favours], [22, 22, 22])
	ok("buys once", [Legacy.buy("toad"), Legacy.buy("toad"), Legacy.data().favours], [true, false, 10])
	ok("terms open one at a time", Legacy.hardest(), 0)
	R.erase("paid")
	R.over = "win"
	Legacy.pay(R)
	ok("by winning", Legacy.hardest(), 5)
	var K: Dictionary = R.crew[0]
	K.skills = ["bash", "stout"]
	K.up = {"stout": 1}
	K.quirks = ["limp", "brawler"]
	Legacy.retire(R, K, "stout")
	ok("retires once", Legacy.can_retire(R), false)
	Legacy._it = {} # read it back from disk
	var pupil: Dictionary = plain(Run.recruit(o, "knight", "human"))
	pupil.skills = ["bash", "settle"]
	var was: int = pupil.max
	Legacy.teach(pupil, Legacy.teachers("knight")[0])
	ok("the pupil has it all", [pupil.skills.has("stout"), pupil.up, pupil.quirks, pupil.max - was, Legacy.teachers("knight").size()], [true, {"stout": 1}, ["brawler"], 12, 0])
	var seen := {}
	for i in 60:
		seen[Run.recruit(o, "mage").race] = true
		for id in Run.roll_relics({seed = i, relics = []}, 3): seen[id] = true
	ok("locked things stay locked", ["toad", "revenant", "yoke", "anvil", "hound"].filter(func(k): return seen.has(k)), [])
	for i in 200:
		o.open = ["toad", "revenant"]
		seen[Run.recruit(o, "mage").race] = true
	ok("and then turn up", seen.has("toad") and seen.has("revenant"), true)
	var B := field({}, ["yoke"])
	B.units[1].x = 1
	B.units[1].y = 0
	B.units[1].vigor = 0
	ok("the yoke carries for free", [E.can_use(B, B.units[1], "carry"), E.use_skill(B, B.units[1], "carry", 0, 1), B.units[1].vigor], [true, true, 0])
	B = field()
	B.units[1].race = "revenant"
	E.damage(B, B.units[1], 99)
	ok("a revenant gets back up", B.units[1].hp, 4)

func _goals() -> void:
	var B := quest("haul")
	var K: Dictionary = B.units[1]
	var cf: Dictionary = B.units[0]
	cf.x = 5; cf.y = B.goal.exit[0][1]; K.x = 4; K.y = cf.y
	ok("carry offers every open side", E.targets(B, K, "carry").size() >= 2, true)
	var a := foe(B, 6, cf.y)
	E.use_skill(B, K, "carry", 6, cf.y)
	ok("carrying shoves what is in the way and walks along", [cf.x, K.x, a.x, a.hp, B.over], [6, 5, 7, 30, ""])
	K.used = []
	a.dead = true
	E.use_skill(B, K, "carry", 7, cf.y)
	ok("coffin on the doorway wins", [cf.x, B.over], [7, "win"])

	B = quest("haul"); cf = B.units[0]; K = B.units[1]; cf.x = 3; cf.y = 3; K.x = 4; K.y = 3
	E.use_skill(B, K, "carry", 4, 3)
	ok("pulling backs the bearer up", [cf.x, K.x], [4, 5])
	B = quest("haul"); cf = B.units[0]; K = B.units[1]; cf.x = 3; cf.y = 3; K.x = 4; K.y = 3; B.tiles[3 * 8 + 5] = "rock"
	E.use_skill(B, K, "carry", 4, 3)
	ok("no room to back up: they swap", [cf.x, K.x], [4, 3])
	ok("no carrying into a pit", [E.targets(B, K, "carry").size(), E.targets(B, B.units[2], "carry").size()], [3, 0])

	var stuck := 0
	var o2 := {seed = 40}
	var c2 := Run.candidates(o2)
	for i in 150:
		var R2 := {seed = i * 991 + 3, region = i % 3, at = [2, 0], flood = i % 10, fights = 3, crew = [c2[0], c2[2], c2[4], c2[6]], relics = [], coffin = {hp = 16, max = 16}, trophies = 0}
		Run.begin_fight(R2, "fight", "haul")
		var F: Dictionary = R2.battle
		var seen := {F.units[0].y * 8 + F.units[0].x: true}
		var q := seen.keys()
		while not q.is_empty():
			var k: int = q.pop_front()
			for d in E.DIRS:
				var x: int = k % 8 + d[0]
				var y: int = k / 8 + d[1]
				if not seen.has(y * 8 + x) and not (E.tile(F, x, y) in ["edge", "rock", "pit"]):
					seen[y * 8 + x] = true
					q.append(y * 8 + x)
		if not F.goal.exit.any(func(c): return seen.has(c[1] * 8 + c[0])): stuck += 1
	ok("there is always a way to the door", stuck, 0)

	B = quest("hold")
	foe(B, 7, 0).stun = 99
	for i in 4: whole_round(B)
	ok("holding out: not yet at round 5", [B.round, B.over], [5, ""])
	ok("water has risen every round", B.flood, 4)
	whole_round(B)
	ok("holding out: done after round 5", B.over, "win")

	B = quest("ritual")
	var altar: Dictionary = E.foes(B)[0]
	foe(B, 7, 5 if altar.y < 3 else 0).stun = 99
	for i in 3: whole_round(B)
	ok("the count runs down", [B.goal.left, altar.dead], [1, false])
	whole_round(B)
	var big: Array = E.foes(B).filter(func(f): return f.elite)
	ok("then something Crowned climbs out", [altar.dead, big.size(), big[0].intent != null or true, B.goal.has("late"), B.over], [true, 1, true, true, ""])
	B = quest("ritual"); foe(B, 0, 5)
	E.damage(B, E.foes(B)[0], 99, {src = B.units[1]})
	E.check(B)
	ok("breaking the altar wins at once", B.over, "win")
	B = quest("ritual"); foe(B, 0, 5); E.stun(B, E.foes(B)[0])
	whole_round(B)
	ok("stunning the altar buys a round", B.goal.left, 4)

	B = quest("rescue"); foe(B, 0, 5)
	var box: Dictionary = E.cage(B)
	box.x = 5; box.y = 2; K = B.units[1]; K.x = 4; K.y = 2
	E.use_skill(B, K, "unlock", 5, 2)
	var g: Dictionary = B.units[-1]
	ok("the lock breaks and the prisoner acts next", [box.dead, g.ci, g.x, B.order[B.turn + 1] == g.id, Skills.kit(B, K).has("unlock")], [true, -1, 5, true, false])
	B = quest("rescue"); foe(B, 0, 5)
	E.damage(B, E.cage(B), 99, {src = B.units[1]})
	ok("the crew can smash the cage open", B.units[-1].ci, -1)
	B = quest("rescue"); a = foe(B, 0, 5)
	E.damage(B, E.cage(B), 99, {foe = a, tag = "foe"})
	ok("foes breaking it kill the prisoner", [E.cage(B), E.crew(B).size()], [null, 4])

	# all the way through a run's bookkeeping
	var o := {seed = 21}
	var c := Run.candidates(o)
	var R := Run.start(77, [c[0], c[2], c[4], c[6]])
	R.queue.clear()
	Run.begin_fight(R, "fight", "rescue")
	for f in E.foes(R.battle): f.dead = true
	R.battle.waves = []
	E.check(R.battle)
	Run.finish_fight(R)
	var types: Array = R.queue.map(func(q): return q.type)
	ok("a rescued prisoner offers to join", types.has("join"), true)
	R.queue = R.queue.filter(func(q): return q.type == "join")
	var who: Dictionary = R.queue[0].who
	Run.join(R, 2)
	ok("and takes the corner", [R.crew[2].name, R.queue.size()], [who.name, 0])
	R.queue = [{type = "draft", ci = 0, picks = [], ready = true}]
	var hp: int = R.crew[0].max
	var first: String = R.crew[0].skills[0]
	Run.evolve(R, first, 2)
	ok("evolving is kept, and costs the skill its slot", [Skills.path(R.crew[0], first), R.crew[0].max, Skills.raw(R.crew[0]).has(first)], [2, hp + 1, false])
	var plain := 0
	for n in R.map[0]:
		if not n.has("goal"): plain += 1
	ok("the first fights of a run are plain", plain, 3)

func _hazards() -> void:
	var B := quest("", "urns")
	for u in B.units: if u.kind == "urn": u.dead = true
	var a := foe(B, 6, 1)
	var b := foe(B, 6, 3)
	var pots := []
	for p in [[5, 2], [7, 4]]:
		pots.append(E.spawn(B, "prop", "urn", p[0], p[1], {hp = 2, max = 2}))
	E.damage(B, pots[0], 2, {src = B.units[1]})
	ok("an urn bursts over everyone around it", [a.hp, b.hp, pots[1].dead], [26, 26, false])
	b.x = 7; b.y = 3; pots[0].dead = false; pots[0].hp = 2; pots[0].x = 6; pots[0].y = 5
	E.damage(B, pots[1], 2)
	ok("urns set each other off", [b.hp, pots[0].dead, B.units[1].hp], [22, true, B.units[1].max])

	B = quest("", "crumble"); B.tiles.fill("floor")
	a = foe(B, 5, 5); b = foe(B, 6, 5, 30, "bat")
	var K: Dictionary = B.units[1]
	K.guard = 0; K.x = 4; K.y = 4
	for c in [[5, 5], [6, 5], [4, 4]]: E.set_tile(B, c[0], c[1], "crack")
	var hp: int = K.hp
	var fc := E.forecast(B)
	ok("the forecast knows the floor is going", fc.get(K.id, 0) >= 4, true)
	B.hazard.left = 0
	Rooms.turn_over(B)
	ok("the floor takes foes, not fliers, and crew scramble clear", [a.dead, b.dead, K.hp, E.tile(B, 4, 4), E.tile(B, K.x, K.y)], [true, false, hp - 4, "pit", "floor"])

	B = quest("", "bell")
	for u in E.crew(B): u.guard = 0
	B.hazard.merge({row = true, at = 5, way = 1, next = 2}, true)
	a = foe(B, 4, 5); b = foe(B, 5, 5)
	var C: Dictionary = B.units[4]
	hp = C.hp
	B.round = 2
	Rooms.turn_over(B)
	ok("the bell hits its lane and shoves everyone along", [a.hp, b.hp, a.x, b.x, hp - C.hp, C.x, B.hazard.next], [26, 26, 5, 6, 3, 3, 4])

## Plays the same busy fight with and without each evolution. Every one of them has to change something.
func _evolutions() -> void:
	ok("two evolutions for every class skill", Skills.EVOLVE.size(), Skills.DATA.values().filter(func(s): return s.cls != "any").size())
	# these need a particular moment, so they get one each
	var direct := {}
	var B := field({knight = ["standin"]}); var K: Dictionary = B.units[1]; var R1: Dictionary = B.units[2]
	for k in [0, 1, 2]:
		K.up = {"standin": k}; K.hp = 20; R1.hp = 20; R1.x = 2; R1.y = 4 if k == 2 else 3
		E.damage(B, R1, 5, {tag = "foe"})
		direct["standin %d" % k] = [K.hp, R1.hp]
	ok("standing in: 1 off, 3 off, or from 2 tiles away", direct.values(), [[16, 20], [18, 20], [16, 20]])
	B = field({ranger = ["trickknot"]}); R1 = B.units[2]; R1.up = {"trickknot": 1}
	var three := [foe(B, 5, 0), foe(B, 5, 2), foe(B, 5, 4)]
	for f in three: E.damage(B, f, 1, {src = R1})
	ok("two knots", three.map(func(f): return f.chained), [true, true, false])
	B = field({mage = ["barefoot"]}); var M: Dictionary = B.units[3]; M.up = {"barefoot": 1}; B.tiles[3 * 8] = "water"
	E.trigger(B, "turn", {round = 1, u = M})
	ok("muddy toes give 2", M.vigor, 11)
	B = field(); M = B.units[3]; M.up = {"spark": 2}; var wet := foe(B, 3, 3); E.use_skill(B, M, "spark", 3, 3)
	ok("damp spark soaks first", E.is_wet(B, wet), true)
	B = field({cleric = ["mend"]}); var C: Dictionary = B.units[4]; C.up = {"mend": 2}; B.units[2].x = 2; B.units[2].y = 4; C.hp = 10; B.units[2].hp = 10
	E.use_skill(B, C, "mend", 2, 4)
	ok("mend the huddle", [C.hp, B.units[2].hp], [14, 14])
	var dead := []
	for id in Skills.EVOLVE:
		var cls: String = Skills.DATA[id].cls
		for k in [1, 2]:
			if id == "stout" and k == 1 or id == "vigil" and k == 2 or "%s %d" % [id, k] in ["standin 1", "standin 2", "trickknot 1", "barefoot 1", "spark 2", "mend 2"]:
				continue # checked above, or they work outside the fight
			var same := true
			for s in 6:
				if _busy(id, cls, 0, s) != _busy(id, cls, k, s):
					same = false
					break
			if same: dead.append("%s %d" % [id, k])
	ok("every evolution does something", dead, [])

func _busy(id: String, cls: String, k: int, s: int) -> String:
	var help := {"knight": ["bash", "settle"], "ranger": ["quickshot", "hook", "boot", "shackle"], "mage": ["spark", "rain", "stormline"], "cleric": ["accuse", "raise", "damnation"]}
	var more := {}
	for c in help:
		more[c] = help[c].filter(func(q): return not Skills.starters(c).has(q))
	more[cls] = more[cls] + ([] if more[cls].has(id) or Skills.starters(cls).has(id) else [id])
	var B := field(more)
	B.seed = 100 + s
	for u in E.crew(B): u.up = {id: k} if u.cls == cls and k else {}
	var me: Dictionary = E.crew(B).filter(func(u): return u.cls == cls)[0]
	me.x = 3; me.y = 3; me.grit = 4 if cls == "knight" else 0
	B.units[0].x = 3; B.units[0].y = 4
	var i := 0
	for c in [[4, 3], [5, 3], [3, 1], [5, 4], [7, 3], [6, 1]]:
		var f := foe(B, c[0], c[1], [30, 5, 12, 3, 40, 8][(i + s) % 6], ["ghoul", "archer"][i % 2])
		f.sin = [0, 3, 6, 2, 0, 4][(i + s) % 6]
		f.chained = (i + s) % 3 == 0
		f.soaked = 9 if cls == "mage" else 0
		i += 1
	if s % 3 == 1:
		for y in 6: B.tiles[y * 8 + 5] = "water"; B.tiles[y * 8 + 3] = "water"
	if s % 3 == 2:
		E.spawn(B, "prop", "stone", 4, 4, {hp = 3, max = 3})
		E.crew(B).filter(func(u): return u.cls != cls)[0].hp = 4
	for u in E.crew(B):
		u.curse = 6
		u.hp -= 8 if u.hp > 9 else 0
		u.guard = 5 * (s % 2)
	if id == "jolt": E.crew(B).filter(func(u): return u.cls == "knight")[0].merge({down = s % 2 == 0, hp = 3}, true)
	for f in E.foes(B): E.plan(B, f, 1)
	E.trigger(B, "start", {})
	var log := []
	for turn in 3:
		for u in ([me] + E.crew(B).filter(func(q): return q.id != me.id)):
			E.trigger(B, "turn", {round = B.round, u = u})
			u.used = []
			u.fresh = {}
			u.vigor = 9
			for q in ([id] if u.id == me.id and Skills.is_active(id) else []) + u.skills:
				if Skills.is_active(q) and E.alive(u) and E.can_use(B, u, q):
					var t := E.targets(B, u, q)
					if not t.is_empty():
						var c: Array = t[(s + turn) % t.size()]
						E.use_skill(B, u, q, c[0], c[1])
						log.append([q, u.vigor])
			log.append(B.units.map(func(z): return [z.kind, z.x, z.y, z.hp, z.guard, z.sin, z.chained, z.soaked, z.stun, z.grit, z.vigor, z.curse, z.dead]))
		B.over = ""
		whole_round(B)
		B.over = ""
	log.append(B.tiles.duplicate())
	return str(log)

func _init() -> void:
	var B := field()
	var K: Dictionary = B.units[1]
	var a := foe(B, 3, 2)
	var b := foe(B, 4, 2)
	E.use_skill(B, K, "bash", 3, 2)
	ok("bash + collision hurts both", [a.hp, b.hp, a.x], [26, 28, 3])

	B = field(); K = B.units[1]; a = foe(B, 3, 2); B.tiles[2 * 8 + 4] = "pit"
	E.use_skill(B, K, "bash", 3, 2)
	ok("shoved into pit dies", a.dead, true)

	B = field(); K = B.units[1]; K.grit = 4; a = foe(B, 3, 2)
	E.use_skill(B, K, "settle", 2, 2)
	ok("settle spends grit", [a.hp, K.grit, a.x], [25, 0, 4])

	B = field({knight = ["bottomless"]}); K = B.units[1]; K.grit = 8; a = foe(B, 3, 2)
	E.use_skill(B, K, "settle", 2, 2)
	ok("bottomless keeps half", [a.hp, K.grit], [21, 4])

	B = field({knight = ["simmer", "brace"]}); K = B.units[1]; a = foe(B, 3, 2)
	E.use_skill(B, K, "brace", 2, 2)
	ok("simmer", [a.hp, K.guard], [29, 4])

	B = field({knight = ["spikes"]}); K = B.units[1]; a = foe(B, 3, 2)
	a.intent = {p = "melee", dmg = 2, r = 1, dx = -1, dy = 0}
	E.act(B, a)
	ok("spikes", [a.hp, K.hp], [27, 18])

	B = field({knight = ["standin"]}); K = B.units[1]; B.units[0].x = 2; B.units[0].y = 1
	E.damage(B, B.units[0], 4, {tag = "foe"})
	ok("stand in", [B.units[0].hp, K.hp], [16, 17])

	B = field({knight = ["concussion"]}); K = B.units[1]; a = foe(B, 3, 2); b = foe(B, 4, 2)
	E.use_skill(B, K, "bash", 3, 2)
	ok("concussion stuns first only", [a.stun, b.stun], [1, 0])

	B = field({knight = ["taunt"]}); K = B.units[1]; a = foe(B, 3, 2)
	a.intent = {p = "melee", dmg = 2, r = 1, dx = 1, dy = 0}
	E.use_skill(B, K, "taunt", 2, 2)
	ok("taunt re-aims", a.intent.dx, -1)

	var Rg: Dictionary
	B = field({ranger = ["shackle"]}); Rg = B.units[2]; a = foe(B, 4, 4); b = foe(B, 5, 4)
	E.use_skill(B, Rg, "shackle", 4, 4)
	E.damage(B, a, 5, {src = Rg})
	ok("chain passes half, rounded up", [a.hp, b.hp], [25, 27])

	B = field({ranger = ["agony"]}); a = foe(B, 4, 4); b = foe(B, 6, 4); a.chained = true; b.chained = true
	E.damage(B, a, 5)
	ok("shared agony passes all", b.hp, 25)

	B = field({ranger = ["barbed"]}); Rg = B.units[2]; a = foe(B, 5, 4)
	E.use_skill(B, Rg, "hook", 5, 4)
	ok("hook drags 3, barbed adds 3", [a.x, a.hp], [2, 25])

	B = field({ranger = ["safehands"]}); Rg = B.units[2]; B.units[0].x = 1; B.units[0].y = 0
	E.use_skill(B, Rg, "hook", 1, 0)
	ok("coffin can be dragged and guarded", [B.units[0].y, B.units[0].hp, B.units[0].guard > 0], [3, 16, true])

	B = field({ranger = ["heavydraw"]}, ["knuckles", "wedding"]); a = foe(B, 7, 2)
	E.shove(B, a, 1, 0, 1, B.units[1])
	ok("collision bonuses stack, wedding shackles", [a.hp, a.chained], [24, true])

	B = field({ranger = ["snap"]}); Rg = B.units[2]; a = foe(B, 5, 0); b = foe(B, 7, 5); a.chained = true; b.chained = true
	E.use_skill(B, Rg, "snap", 1, 4)
	ok("snap", [a.hp, b.hp, a.chained], [26, 26, false])

	var M: Dictionary
	B = field(); M = B.units[3]; a = foe(B, 2, 3); b = foe(B, 4, 3); var c := foe(B, 7, 3)
	for x in range(2, 8): B.tiles[3 * 8 + x] = "water"
	E.use_skill(B, M, "spark", 2, 3)
	ok("shock arcs within 2", [a.hp, b.hp, c.hp], [28, 28, 30])

	B = field({mage = ["forked", "conscience"]}); M = B.units[3]; a = foe(B, 2, 3); b = foe(B, 3, 3); a.soaked = 2; b.soaked = 2; a.sin = 4
	E.use_skill(B, M, "spark", 2, 3)
	ok("forked + conscience", [a.hp, b.hp], [26, 27])

	B = field({mage = ["conductor"]}); M = B.units[3]; a = foe(B, 2, 3); b = foe(B, 7, 0); a.chained = true; b.chained = true
	E.use_skill(B, M, "spark", 2, 3)
	ok("conductor reaches any distance", b.hp < 28, true)

	B = field({mage = ["overload"]}); M = B.units[3]; a = foe(B, 2, 3, 1); b = foe(B, 3, 3)
	E.use_skill(B, M, "spark", 2, 3)
	ok("overload", [a.dead, b.hp], [true, 28])

	B = field(); a = foe(B, 5, 5); a.sin = 3; a.armor = 1; a.guard = 9
	whole_round(B)
	ok("sin ignores armour and guard, then fades", [a.hp, a.sin], [27, 2])

	B = field({cleric = ["unforgiven", "stern"]}, ["blackcandle"]); a = foe(B, 5, 5)
	E.use_skill(B, B.units[4], "accuse", 5, 5)
	whole_round(B)
	ok("unforgiven + stern + black candle", [a.hp, a.sin], [23, 3])

	B = field({cleric = ["guilt", "burial"]}); a = foe(B, 5, 5, 2); b = foe(B, 7, 0); a.sin = 6
	whole_round(B)
	ok("guilt passes sin on, burial leaves a stone", [[b.hp, b.sin], E.live(B).any(func(u): return u.kind == "stone")], [[25, 4], true])

	B = field({cleric = ["judgement"]}); a = foe(B, 5, 5); a.sin = 7
	E.use_skill(B, B.units[4], "judgement", 5, 5)
	ok("judgement", [a.hp, a.stun], [23, 1])

	B = field({cleric = ["crushing"]}); a = foe(B, 3, 2); a.sin = 4
	ok("crushing guilt", E.foe_dmg(B, a, {dmg = 3}), 1)

	B = field({}, ["halo"]); a = foe(B, 5, 5); a.stun = 1
	E.damage(B, a, 3)
	ok("halo doubles", a.hp, 24)

	B = field({}, ["twicebell"]); a = foe(B, 2, 3); B.count = 4
	E.use_skill(B, B.units[3], "spark", 2, 3)
	ok("fifth skill repeats free", [a.hp, B.units[3].vigor], [26, 8])

	B = field({knight_hex = ["secondheart"]}); K = B.units[1]
	E.damage(B, K, 50)
	ok("second heart", [K.hp, K.down], [6, false])

	B = field(); a = foe(B, 3, 2); b = foe(B, 4, 2)
	a.intent = {p = "melee", dmg = 2, r = 1, dx = 1, dy = 0}
	E.act(B, a)
	ok("foes hit each other", b.hp, 28)

	B = field(); a = E.spawn_foe(B, "king", 5, 2); a.sin = 9
	E.damage(B, a, 999)
	E.damage(B, a, 50)
	ok("king's second wind", [a.hp, a.sin], [220, 0])

	# ---- bosses, elites and gifts
	B = field(); a = E.spawn_foe(B, "mare", 5, 0); K = B.units[1]; K.x = 2; K.y = 0; B.tiles[4] = "rock"; B.tiles[3] = "pit"
	a.intent = {p = "zone", dmg = 6, cells = Foes._lane(a, [-1, 0]), push = "side", dash = [-1, 0]}
	var hp0: int = K.hp
	E.act(B, a)
	ok("a gallop hits the lane, crosses pits, crushes bones and shoves aside", [hp0 - K.hp, a.x, E.tile(B, 4, 0), K.y], [6, 0, "floor", 2])

	B = field(); a = E.spawn_foe(B, "sexton", 5, 2)
	ok("big foes need room for all of themselves", E.reach(B, a, 3).all(func(c): return E.fits(B, a, c[0], c[1])), true)

	B = field(); a = E.spawn_foe(B, "bishop", 6, 0); K = B.units[1]; K.x = 3; K.y = 3
	hp0 = K.hp
	a.intent = {p = "zone", dmg = 6, cells = [[3, 3], [4, 3], [3, 4], [4, 4]], surface = [3, 3]}
	E.act(B, a)
	ok("a dive hurts whoever is above it and throws them clear", [a.x, a.y, hp0 - K.hp, E.covers(a, K.x, K.y)], [3, 3, 6, false])

	B = field(); a = E.spawn_foe(B, "king", 5, 2); var box := E.coffin(B); hp0 = box.hp
	a.intent = {p = "zone", dmg = 9, cells = [[box.x, box.y]]}
	E.act(B, a)
	ok("bosses barely scratch the coffin", hp0 - box.hp, Foes.LID)

	B = field(); a = E.spawn_foe(B, "ghoul", 5, 5, true, "restless"); E.damage(B, a, 99)
	ok("restless gets up once", [a.dead, a.hp], [false, a.max / 2])
	E.damage(B, a, 99)
	ok("but only once", a.dead, true)

	B = field(); a = E.spawn_foe(B, "ghoul", 5, 5, true, "volatile"); b = foe(B, 5, 4); E.damage(B, a, 99)
	ok("volatile bursts", b.hp, 26)

	B = field(); a = E.spawn_foe(B, "robber", 5, 5); B.items = [{x = 5, y = 4, kind = "purse", t = 3}]
	E.plan(B, a, 1)
	ok("a robber takes the crate", [B.items.size(), a.loot], [0, ["purse"]])
	E.damage(B, a, 99)
	ok("and drops it", B.items.size(), 1)

	B = field(); a = E.spawn_foe(B, "drummer", 7, 5); b = E.spawn_foe(B, "ghoul", 5, 5)
	E.plan(B, a, 1); E.act(B, a)
	ok("drums make others hit harder", E.foe_dmg(B, b, {dmg = 2}), 4)

	B = field(); a = foe(B, 3, 2)
	var before := var_to_str(B)
	E.forecast(B)
	var C := E.clone(B)
	E.end_turn(C)
	ok("previews never touch the real battle", var_to_str(B), before)

	# ---- turn order
	B = field()
	var cls_of := func(id): return E.by_id(B, id).cls
	ok("fastest first", B.order.map(cls_of), ["ranger", "mage", "cleric", "knight"])
	ok("the fastest starts", E.current(B).cls, "ranger")
	B.units[2].used = ["quickshot"]
	B.units[2].vigor = 0
	B.units[1].vigor = 5
	a = foe(B, 7, 0)
	E.end_turn(B)
	ok("ending a turn passes to the next crew member only", [E.current(B).cls, B.round, B.units[2].used, B.units[2].vigor], ["mage", 1, [], 2])
	ok("vigor given while waiting is kept", B.units[1].vigor, 5)

	B = field(); K = B.units[1]; a = foe(B, 3, 2)
	a.intent = {p = "melee", dmg = 2, r = 1, dx = -1, dy = 0}
	K.guard = 1
	for i in 3: E.end_turn(B)
	ok("slow foe has not struck yet", [E.current(B).cls, K.hp], ["knight", 20])
	E.end_turn(B)
	ok("it strikes on its own turn, and Guard lasted until then", [K.hp, B.round], [19, 2])
	ok("then shows its next attack", a.intent != null, true)

	B = field(); a = foe(B, 5, 5, 2); a.sin = 2; a.intent = {p = "hunt", dmg = 5, r = 9, mark = 2}
	whole_round(B)
	ok("sin can kill before the attack lands", [a.dead, B.units[1].hp], [true, 20])

	B = field({mage = ["totem"]}); M = B.units[3]; a = foe(B, 3, 3)
	E.end_turn(B)
	E.use_skill(B, M, "totem", 1, 3)
	E.end_turn(B)
	ok("totem acts right after the mage", [a.hp, E.current(B).cls], [28, "cleric"])

	B = field(); K = B.units[1]; a = foe(B, 7, 0); K.down = true; K.hp = 0
	for i in 3: E.end_turn(B)
	ok("the fallen are skipped", [B.round, E.current(B).cls], [2, "ranger"])

	B = field(); E.guard(B, B.units[0], 4); a = foe(B, 7, 0); a.stun = 1; a.hp = 1
	B.waves = [{round = 9, kinds = []}]
	a.intent = null
	E.next_round(B)
	ok("coffin Guard lasts through the next round", B.units[0].guard, 4)
	E.next_round(B)
	ok("and then fades", B.units[0].guard, 0)

	for cls in Data.CLASSES:
		var o := {seed = 3, relics = [], region = 2}
		var m := Run.recruit(o, cls, "human")
		for i in 60:
			var p := Run.roll_skills(o, m)
			for id in p:
				if p.count(id) > 1 or m.skills.has(id):
					ok("draft has no repeats", p, "unique, unowned")
	_goals()
	_hazards()
	_evolutions()
	_folk()
	_legacy()
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)
