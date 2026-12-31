class_name Moves
extends RefCounted
## What each skill and each foe's attack looks like. Every function returns the seconds to wait until it
## lands; the damage numbers play after that. Rules live elsewhere: changing this file cannot change a fight.

const GOLD := Color("f2c14e")
const RED := Color("e0483a")
const TEAL := Color("8fd0c8")
const PURPLE := Color("a884d8")
const BOLT := Color("fbf0a0")
const BONE := Color("efe2bd")
const GOO := Color("9cbf55")
const DIRT := Color("7d5a3c")

## Which action the figure performs (see Rig.ACTS).
const POSE := {
	"bash": "bash", "settle": "spin", "brace": "brace", "slam": "smash", "taunt": "shout", "ram": "dash", "helm": "swing", "grudge": "smash",
	"quickshot": "shoot", "hook": "shoot", "shackle": "shoot", "drag": "pull", "nettrap": "shoot", "grapple": "shoot", "snap": "pull", "boot": "kick",
	"spark": "cast", "rain": "cast", "stormline": "cast", "totem": "call", "spur": "cast", "drown": "call", "jolt": "cast", "puddlewalk": "brace",
	"accuse": "point", "raise": "smash", "mend": "call", "shatter": "swing", "repeat": "point", "judgement": "call", "damnation": "smash", "absolve": "call",
	"carry": "brace", "unlock": "swing",
}
const FOE_POSE := {
	"ghoul": "bite", "archer": "shoot", "bloater": "swell", "bat": "swoop", "monk": "swing", "censer": "swoop", "hog": "bash", "warden": "ring",
	"gaoler": "pull", "executioner": "smash", "widow": "bite", "revenant": "swing", "sexton": "dig", "choir": "sing", "king": "swing",
	"robber": "swing", "leech": "bite", "mortar": "cast", "drummer": "drum", "butcher": "pull", "angler": "bite", "icon": "shout", "jester": "spin",
	"champion": "swing", "mare": "kick", "bishop": "shout", "queen": "point", "altar": "shout",
}

static func _fly(a: Vector2, b: Vector2, speed := 760.0) -> float:
	return clampf(a.distance_to(b) / speed, 0.07, 0.4)

static func _rain(fx: BattleFx, p: Vector2, wide: float, n: int) -> void:
	for i in n:
		var x := randf_range(-wide, wide)
		fx.bit(p + Vector2(x, -150 + randf_range(-12, 12)), TEAL, {v = Vector2(-30, 640), drag = 0.0, size = 2.5, life = 0.24, delay = randf() * 0.5, kind = "spark"})
	fx.bit(p - Vector2(0, 158), Color.WHITE, {tex = "fx_cloud", size = 38.0 + wide * 0.25, life = 0.95, v = Vector2(12, 0)})
	fx.after(0.25, func(): fx.splash(p, 8))

static func skill(v: BattleView, e: Dictionary) -> float:
	var fx := v.fx
	var id: String = e.skill
	var me: int = e.id
	var foot := v.foot(me)
	var to := BattleView.at(e.x, e.y)
	var body := to - Vector2(0, 34)
	var tip := v.tip(me)
	var h := v.perform(me, POSE.get(id, "cast"), to)
	var on := func(what: Callable) -> void: fx.after(h, what)
	match id:
		"carry":
			fx.dust(foot, 5)
			return 0.1
		"unlock":
			on.call(func(): fx.burst(body, GOLD, 12, 240, {kind = "spark", size = 4.0, life = 0.4}); fx.ring(to, 70, GOLD); fx.shake = 5)
		# ---- knight
		"bash":
			on.call(func(): fx.burst(body, GOLD, 9, 220, {kind = "spark", size = 3.5, life = 0.3}); fx.ring(to, 50, BONE, 0.3); fx.shake = 5)
		"settle":
			on.call(func(): fx.slash(foot - Vector2(0, 26), 0.0, 104, RED, {sweep = 6.2, life = 0.4}); fx.ring(foot, 130, RED, 0.45); fx.shake = 8)
		"brace":
			on.call(func(): fx.ring(foot, 56, TEAL, 0.4); fx.glow(foot - Vector2(0, 40), 60, TEAL))
		"slam":
			for i in 4:
				fx.after(h + i * 0.04, func(): fx.dust(foot.lerp(to, (i + 1) / 5.0), 4))
			fx.after(h + 0.16, func():
				fx.burst(to, DIRT, 12, 170, {tex = "fx_dirt", size = 11.0, life = 0.65, up = 190.0, g = 700.0, floor = to.y + 14})
				fx.ring(to, 125, GOLD, 0.45)
				fx.shake = 11)
			return h + 0.18
		"taunt":
			for i in 3:
				fx.after(h + i * 0.1, func(): fx.ring(foot - Vector2(0, 70), 190, RED, 0.5, {w = 4.0}))
		"ram":
			fx.dust(foot, 8)
			return 0.12
		"helm":
			on.call(func():
				fx.burst(body - Vector2(0, 24), GOLD, 6, 120, {tex = "m_stun", size = 9.0, life = 0.7, up = 50.0})
				for i in 2: fx.ring(body - Vector2(0, 20), 60, GOLD, 0.4, {delay = i * 0.1, w = 3.0})
				fx.shake = 6)
		"grudge":
			on.call(func(): fx.slash(body, -0.3, 84, RED, {sweep = 2.8, life = 0.36}); fx.burst(body, RED, 16, 280, {kind = "spark", size = 4.0, life = 0.4}); fx.ring(to, 90, RED); fx.shake = 14)
		# ---- ranger
		"quickshot":
			var d := _fly(tip, body)
			on.call(func(): fx.shot("fx_arrow", tip, body, d, {size = 40.0}))
			return h + d
		"hook", "shackle", "grapple":
			var d := _fly(tip, body, 800)
			var look := "chain" if id == "shackle" else "rope"
			on.call(func(): fx.shot("fx_hook", tip, body, d, {size = 40.0, rope = look}))
			fx.after(h + d, func():
				fx.burst(body, GOLD, 5, 130, {kind = "spark", size = 3.0, life = 0.25})
				var o = E.unit_at(v.B, e.x, e.y)
				var tid: int = e.at
				fx.tie(func(): return v.tip(me), func(): return v.chest(tid) if tid >= 0 else body, 0.55, look))
			return h + d
		"drag":
			for f in e.chained:
				fx.tie(func(): return v.tip(me), func(): return v.chest(f), h + 0.7)
		"nettrap":
			var d := 0.36
			on.call(func(): fx.shot("fx_net", tip, to - Vector2(0, 14), d, {arc = 80.0, size = 34.0, grow = 2.4, spin = 5.0}))
			fx.after(h + d, func(): fx.bit(to - Vector2(0, 14), Color.WHITE, {tex = "fx_net", size = 58.0, life = 0.7}); fx.dust(to, 8))
			return h + d
		"snap":
			for f in e.chained:
				fx.tie(func(): return v.tip(me), func(): return v.chest(f), h)
				on.call(func(): fx.burst(v.chest(f), Color("c9ccd6"), 7, 230, {tex = "fx_link", size = 9.0, life = 0.6, up = 80.0, g = 600.0}); fx.ring(v.foot(f), 60, BONE); fx.shake = 9)
		"boot":
			on.call(func(): fx.burst(body + Vector2(0, 14), BONE, 7, 160, {kind = "puff", size = 6.0, life = 0.35}); fx.shake = 5)
		# ---- mage: the bolts themselves are drawn when each foe is struck
		"spark", "stormline":
			fx.glow(tip, 44, BOLT, h + 0.1)
		"rain":
			fx.glow(tip, 44, TEAL, h)
			on.call(func(): _rain(fx, to, 82, 34))
			return h + 0.32
		"totem", "raise":
			on.call(func(): fx.burst(to, DIRT, 9, 130, {tex = "fx_dirt", size = 9.0, life = 0.6, up = 170.0, g = 650.0, floor = to.y + 14}); fx.dust(to, 8); fx.shake = 6)
		"spur":
			on.call(func(): fx.bolt(v.tip(me), body, GOLD, 0.3, 4.0); fx.burst(body, GOLD, 5, 50, {tex = "m_vigor", size = 9.0, life = 0.8, up = 90.0}))
		"drown":
			on.call(func():
				for i in 6: fx.after(i * 0.05, func(): _rain(fx, BattleView.at(1 + (i % 3) * 2.5, 1.2 + (i / 3) * 2.6), 100, 18))
				fx.shake = 7)
			return h + 0.4
		"jolt":
			on.call(func(): fx.bolt(to - Vector2(20, 420), body, BOLT, 0.4, 7.0); fx.ring(to, 70, BOLT); fx.shake = 5)
		"puddlewalk":
			fx.splash(foot, 14)
			return 0.16
		# ---- cleric
		"accuse":
			var d := _fly(tip, body, 700)
			on.call(func(): fx.shot("fx_skull", v.tip(me), body, d, {size = 38.0, trail = PURPLE, spin = 0.0}))
			fx.after(h + d, func(): fx.burst(body, PURPLE, 8, 120, {kind = "puff", size = 7.0, life = 0.4}))
			return h + d
		"mend":
			on.call(func(): fx.beam(to, GOLD, 0.8); fx.burst(to, GOLD, 6, 40, {tex = "m_heart", size = 8.0, life = 0.9, up = 80.0}))
		"shatter":
			var d := _fly(tip, body, 700)
			on.call(func(): fx.shot("fx_hammer", tip, body, d, {size = 46.0, spin = 24.0, arc = 36.0}))
			fx.after(h + d, func(): fx.burst(body, Color("8d8b84"), 16, 260, {tex = "fx_shard", size = 10.0, life = 0.6, up = 90.0, g = 500.0}); fx.ring(to, 120, BONE); fx.shake = 10)
			return h + d
		"repeat":
			on.call(func():
				fx.rune(to, 62, PURPLE, 0.8)
				for i in 5: fx.bit(to + Vector2(cos(i * TAU / 5) * 44, sin(i * TAU / 5) * 22), PURPLE, {tex = "fx_skull", size = 11.0, life = 0.7, v = Vector2(0, -90)}))
			return h + 0.1
		"judgement":
			fx.beam(to, GOLD, h + 0.5, 60)
			on.call(func(): fx.shot("fx_hammer", to - Vector2(0, 460), to - Vector2(0, 44), 0.17, {size = 130.0, spin = 0.001, linger = 0.22}))
			fx.after(h + 0.17, func(): fx.burst(to, GOLD, 18, 320, {kind = "spark", size = 5.0, life = 0.45}); fx.ring(to, 140, GOLD, 0.5); fx.dust(to, 10); fx.shake = 16)
			return h + 0.18
		"damnation":
			on.call(func():
				fx.rune(foot, 128, PURPLE, 1.0)
				fx.burst(foot, PURPLE, 7, 130, {tex = "fx_skull", size = 12.0, life = 0.9, up = 60.0, flat = 0.4})
				fx.shake = 7)
		"absolve":
			on.call(func(): fx.beam(to, BONE, 0.7))
			var t = E.unit_at(v.B, e.x, e.y)
			var o = Skills.nearest_foe(v.B, t) if t != null else null
			if o != null:
				var there := v.chest(o.id)
				fx.after(h + 0.1, func(): fx.shot("fx_skull", body, there, 0.34, {arc = 60.0, trail = PURPLE, size = 36.0}))
				return h + 0.4
	return h

static func attack(v: BattleView, e: Dictionary) -> float:
	var fx := v.fx
	var me: int = e.id
	var u: Dictionary = v.V[me].u
	var foot := v.foot(me)
	var cells: Array = e.cells
	var p: String = e.p
	if p == "pop": # a bloater going off: no pose, it is already coming apart
		fx.burst(foot - Vector2(0, 30), GOO, 20, 290, {tex = "fx_goo", size = 11.0, life = 0.65, up = 90.0, g = 480.0})
		fx.ring(foot, 120, GOO, 0.45)
		fx.shake = 10
		return 0.12
	var aim: Vector2 = foot + Vector2(-60, 0)
	if not cells.is_empty():
		aim = BattleView.at(cells[0][0], cells[0][1])
	if p == "sweep" and cells.size() > 1:
		aim = BattleView.at(cells[cells.size() / 2][0], cells[cells.size() / 2][1])
	elif cells.is_empty() and not e.get("path", []).is_empty():
		aim = BattleView.at(e.path[-1][0], e.path[-1][1])
	var body := aim - Vector2(0, 34)
	var pose: String = FOE_POSE.get(u.kind, "bite")
	var look: String = e.get("look", "")
	if look == "rush":
		pose = "dash"
	elif u.kind == "butcher" and p == "sweep":
		pose = "smash"
	if p == "call":
		pose = {king = "call", choir = "sing", sexton = "dig", queen = "call", mare = "shout"}.get(u.kind, "swell")
	elif p == "kneel":
		pose = "shout"
	var h := v.perform(me, pose, aim)
	var tip := v.tip(me)
	var ang := (body - foot + Vector2(0, 30)).angle()
	var on := func(what: Callable) -> void: fx.after(h, what)
	if p == "call":
		on.call(func():
			for i in 3: fx.ring(foot - Vector2(0, 60), 200, GOLD if u.kind == "king" else TEAL, 0.6, {delay = i * 0.1, w = 4.0})
			fx.shake = 5)
		return h + 0.1
	if p == "kneel":
		on.call(func(): fx.ring(foot, 300, RED, 0.6, {w = 10.0}); fx.slash(foot - Vector2(0, 40), PI, 190, RED, {sweep = 4.5, life = 0.45}); fx.shake = 16)
		return h + 0.05
	if p == "drum" or p == "bless":
		var col := RED if p == "drum" else GOLD
		on.call(func():
			for i in 3: fx.ring(foot - Vector2(0, 30), 170, col, 0.55, {delay = i * 0.13, w = 5.0})
			for id in v.V:
				if id != me and v.V[id].u.side == "foe" and not v.V[id].gone:
					fx.burst(v.chest(id), col, 7, 60, {size = 4.0, life = 0.7, up = 90.0})
			fx.shake = 5)
		return h + 0.15
	if p == "zone":
		var n := cells.size()
		var last := 0.0
		for i in n:
			var c := BattleView.at(cells[i][0], cells[i][1])
			var late := foot.distance_to(c) / 2600.0
			last = maxf(last, late)
			match u.kind:
				"sexton":
					fx.after(h + late, func(): fx.burst(c, DIRT, 3, 90, {tex = "fx_dirt", size = 10.0, life = 0.6, up = 230.0, g = 760.0, floor = c.y + 12}); fx.dust(c, 2))
				"choir":
					if i % 2 == 0 or n < 14:
						fx.after(h + randf() * 0.12, func(): fx.shot("fx_note", foot - Vector2(0, 150), c - Vector2(0, 10), 0.24, {size = 34.0, spin = 3.0, arc = 50.0, hit = func(): fx.ring(c, 40, TEAL, 0.35, {w = 4.0})}))
						last = 0.3
				"mare":
					fx.after(h + late, func(): fx.dust(c, 4); fx.burst(c, DIRT, 2, 80, {tex = "fx_dirt", size = 8.0, life = 0.5, up = 160.0, g = 700.0, floor = c.y + 10}))
				"bishop":
					fx.after(h + late, func(): fx.splash(c, 9 if look == "wave" else 6); fx.ring(c, 44, TEAL, 0.4, {w = 5.0}))
				"queen":
					fx.after(h + late, func(): fx.slash(c - Vector2(0, 16), randf() * TAU, 40, PURPLE, {sweep = 2.2, life = 0.32}); fx.burst(c - Vector2(0, 20), Color("a32a33"), 4, 90, {kind = "shard", size = 5.0, life = 0.7, up = 90.0, g = 260.0, floor = c.y + 10}))
				"angler":
					fx.after(h + late, func(): fx.glow(c, 46, Color("ffe9a0"), 0.35); fx.ring(c, 38, TEAL, 0.35))
				"jester":
					fx.after(h, func(): fx.shot("fx_arrow", foot - Vector2(0, 46), c - Vector2(0, 24), 0.1 + late, {size = 26.0, hit = func(): fx.burst(c - Vector2(0, 20), BONE, 4, 130, {kind = "spark", size = 3.0, life = 0.25})}))
					last = 0.2
				_:
					fx.after(h + late, func(): fx.beam(c, GOLD, 0.42, 30); fx.ring(c, 42, GOLD, 0.35))
		on.call(func(): fx.shake = 12)
		return h + last * 0.7 + 0.04
	match "gaoler" if p == "hook" else str(u.kind):
		"archer":
			var d := _fly(tip, body)
			on.call(func(): fx.shot("fx_arrow", tip, body, d, {size = 40.0}))
			return h + d
		"censer":
			var d := 0.34
			on.call(func(): fx.shot("fx_ember", foot - Vector2(0, 40), aim, d, {arc = 110.0, size = 36.0, trail = Color("f0a037"), spin = 7.0}))
			fx.after(h + d, func(): fx.burst(aim, Color("f0a037"), 10, 190, {size = 5.0, life = 0.45, up = 80.0, g = 380.0}); fx.splash(aim); fx.shake = 6)
			return h + d
		"mortar":
			on.call(func(): fx.shot("fx_ember", foot - Vector2(0, 80), aim, 0.42, {arc = 170.0, size = 40.0, trail = GOO, spin = 6.0}))
			fx.after(h + 0.42, func():
				for c in cells: fx.burst(BattleView.at(c[0], c[1]) - Vector2(0, 8), GOO, 6, 130, {tex = "fx_goo", size = 9.0, life = 0.5, up = 90.0, g = 420.0})
				fx.ring(aim, 110, GOO, 0.4)
				fx.shake = 8)
			return h + 0.42
		"queen":
			var d := _fly(tip, body, 620)
			on.call(func(): fx.shot("fx_skull", tip, body, d, {arc = 50.0, size = 46.0, trail = PURPLE, hit = func(): fx.rune(aim, 60, PURPLE, 0.6); fx.shake = 9}))
			return h + d
		"gaoler":
			var d := _fly(tip, body, 850)
			var hits := cells.size() > 0
			on.call(func(): fx.shot("fx_hook", tip, body, d, {size = 46.0, rope = "chain"}))
			if hits:
				var o: int = v.on_cell(cells[0])
				fx.after(h + d, func(): fx.tie(func(): return v.tip(me), func(): return v.chest(o) if o >= 0 else body, 0.6))
			return h + d
		"bloater":
			on.call(func():
				fx.ring(foot, 100, GOO, 0.4)
				for c in cells: fx.burst(BattleView.at(c[0], c[1]) - Vector2(0, 16), GOO, 4, 90, {tex = "fx_goo", size = 9.0, life = 0.45, up = 60.0, g = 300.0}))
		"warden":
			on.call(func():
				for i in 3: fx.ring(foot - Vector2(0, 40), 130, GOLD, 0.5, {delay = i * 0.08, w = 4.0})
				fx.burst(body, GOLD, 8, 200, {kind = "spark", size = 3.5, life = 0.3})
				fx.shake = 6)
		"executioner", "butcher", "champion":
			on.call(func():
				fx.slash(foot - Vector2(0, 30), ang, 128, Color("f4eee4"), {sweep = 2.7, life = 0.4})
				fx.shake = 12)
		"hog":
			on.call(func(): fx.burst(body, BONE, 9, 210, {kind = "puff", size = 8.0, life = 0.4}); fx.shake = 9)
		"ghoul", "widow":
			on.call(func():
				for i in 3: fx.slash(body + Vector2(-10 + i * 10, -8 + i * 8), ang, 40, BONE, {sweep = 1.7, delay = i * 0.03}))
		_:
			on.call(func(): fx.slash(body - Vector2.from_angle(ang) * 26, ang, 66, {monk = TEAL, revenant = Color("a9d8e8"), bat = PURPLE}.get(u.kind, BONE), {sweep = 2.4, life = 0.3}); fx.shake = 4)
	return h

## Bits that come off something when it is hurt.
static func wound(fx: BattleFx, u: Dictionary, p: Vector2, tag: String, big: bool) -> void:
	var n := 12 if big else 6
	match tag:
		"sin":
			fx.burst(p, PURPLE, n, 110, {kind = "puff", size = 8.0, life = 0.55, up = 60.0})
			fx.bit(p, PURPLE, {tex = "fx_skull", size = 14.0, life = 0.6, v = Vector2(0, -70)})
			return
		"shock":
			fx.burst(p, BOLT, n, 220, {kind = "spark", size = 3.0, life = 0.3})
			return
		"chain":
			fx.burst(p, Color("c9ccd6"), n, 170, {kind = "spark", size = 3.0, life = 0.3})
			return
	if u.side == "prop":
		fx.burst(p, Color("8d8b84"), n, 170, {tex = "fx_shard", size = 7.0, life = 0.5, up = 60.0, g = 500.0})
	elif u.side == "coffin":
		fx.burst(p, Color("7a4a2a"), n, 180, {kind = "shard", size = 6.0, life = 0.6, up = 90.0, g = 560.0})
	elif u.kind in ["archer", "widow", "king", "bat", "mare", "drummer", "mortar"]:
		fx.burst(p, BONE, n, 180, {kind = "shard", size = 5.0, life = 0.5, up = 80.0, g = 560.0})
	elif u.kind in ["bloater", "ghoul", "butcher", "leech"]:
		fx.burst(p, GOO, n, 170, {size = 4.5, life = 0.5, up = 70.0, g = 560.0})
	else:
		fx.burst(p, Color("b3262c"), n, 170, {size = 4.0, life = 0.5, up = 80.0, g = 600.0})
