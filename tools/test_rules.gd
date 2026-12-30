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
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)
