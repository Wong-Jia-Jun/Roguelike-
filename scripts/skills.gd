class_name Skills
extends RefCounted
## Every class skill. Entries with a `cost` are active (used with Vigor); the rest are passive
## and do their work in hooks.gd. `gives` / `wants` drive the "pairs with" hint on draft cards.
##
## aim: self | dir | line | unit | tile | stone | water | down

const DATA := {
	# ------------------------------------------------------------ KNIGHT: hoards Grit, then spends it
	"bash": {cls = "knight", name = "Shield Bash", cost = 1, aim = "line", r = 1, who = "foe", start = true, text = "Deal 2 to an adjacent foe and Shove it 1.", gives = ["shove"], wants = []},
	"settle": {cls = "knight", name = "Settle Scores", cost = 2, aim = "self", start = true, text = "Spend all Grit. Adjacent foes take 1 plus that much, and are Shoved 1.", gives = ["shove", "spend"], wants = ["grit"]},
	"brace": {cls = "knight", name = "Brace", cost = 1, aim = "self", text = "Gain 4 Guard and 1 Grit.", gives = ["grit", "guard"], wants = []},
	"slam": {cls = "knight", name = "Grave Slam", cost = 2, aim = "tile", r = 3, text = "Deal 3 to whatever stands on a tile. Shove everything beside it outward 1.", gives = ["shove"], wants = []},
	"taunt": {cls = "knight", name = "Insult Their Mother", cost = 1, aim = "self", text = "Gain 3 Guard. Foes within 3 re-aim at you if they can.", gives = ["guard", "grit"], wants = []},
	"ram": {cls = "knight", name = "Battering Ram", cost = 2, aim = "dir", text = "Charge until something stops you. It takes 2 plus the distance run and is Shoved 2.", gives = ["shove"], wants = []},
	"helm": {cls = "knight", name = "Ring Their Helm", cost = 2, aim = "line", r = 1, who = "foe", text = "Deal 1 to an adjacent foe and Stun it, so its attack never comes.", gives = ["stun"], wants = []},
	"grudge": {cls = "knight", name = "The Long Grudge", cost = 2, aim = "line", r = 1, who = "foe", rare = true, text = "Spend all Grit. Deal 2 plus double that to one adjacent foe.", gives = ["spend"], wants = ["grit"]},
	"oldarmour": {cls = "knight", name = "Old Armour", text = "Your Guard no longer fades between turns (holds up to 10).", gives = [], wants = ["guard"]},
	"simmer": {cls = "knight", name = "Simmer", text = "Whenever you gain Grit, adjacent foes take 1.", gives = [], wants = ["grit"]},
	"bottomless": {cls = "knight", name = "Bottomless Grudge", rare = true, text = "Grit has no limit, and spending it only costs you half.", gives = ["grit"], wants = ["spend"]},
	"spikes": {cls = "knight", name = "Spiked Mail", text = "Foes that hit you take 3.", gives = [], wants = ["guard"]},
	"standin": {cls = "knight", name = "Stand In", text = "Damage to the coffin or a friend beside you lands on you instead, reduced by 1.", gives = ["grit"], wants = ["guard"]},
	"concussion": {cls = "knight", name = "Concussion", rare = true, text = "The first foe the crew makes collide between your turns is Stunned.", gives = ["stun"], wants = ["shove"]},
	"stout": {cls = "knight", name = "Stout", text = "+6 max HP. Foes cannot shove or drag you.", gives = [], wants = []},

	# ------------------------------------------------------------ RANGER: drags foes about and chains them together
	"quickshot": {cls = "ranger", name = "Quick Shot", cost = 1, aim = "line", r = 5, who = "foe", start = true, text = "Deal 2 to the first foe in a line.", gives = [], wants = []},
	"hook": {cls = "ranger", name = "Hook Arrow", cost = 2, aim = "line", r = 6, start = true, text = "Drag the first thing in a line up to 3 tiles toward you. Foes also take 2. Works on friends and the coffin.", gives = ["shove"], wants = []},
	"shackle": {cls = "ranger", name = "Shackle Shot", cost = 1, aim = "unit", r = 5, who = "foe", text = "Chain a foe and the foe nearest to it.", gives = ["chain"], wants = []},
	"drag": {cls = "ranger", name = "Drag the Chain", cost = 2, aim = "self", text = "Every Chained foe takes 1 and is dragged 2 toward you.", gives = ["shove"], wants = ["chain"]},
	"nettrap": {cls = "ranger", name = "Weighted Net", cost = 2, aim = "tile", r = 5, text = "Foes in a plus shape take 1 and become Chained.", gives = ["chain"], wants = []},
	"grapple": {cls = "ranger", name = "Grapple", cost = 1, aim = "line", r = 7, rock = true, text = "Fly to the first thing in a line. If it is a foe, it becomes Chained.", gives = ["chain"], wants = []},
	"snap": {cls = "ranger", name = "Snap the Chain", cost = 2, aim = "self", rare = true, text = "Every Chained foe takes 2 for each Chained foe on the field, then the chain breaks.", gives = [], wants = ["chain"]},
	"boot": {cls = "ranger", name = "Muddy Boot", cost = 1, aim = "line", r = 1, text = "Shove anything beside you 3 tiles. Foes also take 1.", gives = ["shove"], wants = []},
	"barbed": {cls = "ranger", name = "Barbed Heads", text = "Foes take 1 for every tile you Shove or drag them.", gives = [], wants = ["shove"]},
	"trickknot": {cls = "ranger", name = "Trick Knot", text = "The first foe you hit each turn becomes Chained.", gives = ["chain"], wants = []},
	"scavenger": {cls = "ranger", name = "Scavenger's Eye", text = "Whenever a Chained foe dies, gain 1 Vigor.", gives = ["vigor"], wants = ["chain"]},
	"heavydraw": {cls = "ranger", name = "Heavy Draw", text = "Collisions caused by the crew deal 2 more.", gives = [], wants = ["shove"]},
	"agony": {cls = "ranger", name = "Shared Agony", rare = true, text = "Chained foes pass on all of the damage they take, not half.", gives = [], wants = ["chain"]},
	"safehands": {cls = "ranger", name = "Safe Hands", text = "Friends and the coffin gain 4 Guard when you move them.", gives = ["guard"], wants = []},
	"firstblood": {cls = "ranger", name = "First Blood", text = "You deal 2 more to foes at full HP.", gives = [], wants = []},

	# ------------------------------------------------------------ MAGE: makes things Wet, then electrocutes them
	"spark": {cls = "mage", name = "Spark", cost = 1, aim = "unit", r = 4, who = "foe", start = true, text = "Shock 2.", gives = ["shock"], wants = ["wet"]},
	"rain": {cls = "mage", name = "Conjure Rain", cost = 1, aim = "tile", r = 4, start = true, text = "A plus shape becomes water. Foes standing in it are Wet.", gives = ["wet"], wants = []},
	"stormline": {cls = "mage", name = "Stormline", cost = 2, aim = "dir", text = "Every foe in a full line takes 3 as Shock, without arcs.", gives = ["shock"], wants = []},
	"totem": {cls = "mage", name = "Storm Totem", cost = 2, aim = "tile", r = 3, free = true, text = "Raise a 3 HP totem that acts right after you. It Shocks the nearest foe within 3 for 2.", gives = ["shock"], wants = ["wet"]},
	"spur": {cls = "mage", name = "Spur On", cost = 0, aim = "unit", r = 4, who = "friend", text = "Give a friend 2 Vigor. It stings: they take 1.", gives = ["vigor"], wants = []},
	"drown": {cls = "mage", name = "Drown the Sky", cost = 2, aim = "self", rare = true, text = "Every Wet foe on the field takes 6.", gives = ["shock"], wants = ["wet"]},
	"jolt": {cls = "mage", name = "Jolt Awake", cost = 2, aim = "down", r = 3, text = "Raise a fallen friend with 6 HP, or heal a standing one 4.", gives = [], wants = []},
	"puddlewalk": {cls = "mage", name = "Puddle Walk", cost = 1, aim = "water", r = 9, text = "Step out of any water tile. Foes beside it take Shock 1.", gives = ["shock"], wants = ["wet"]},
	"forked": {cls = "mage", name = "Forked Tongue", text = "Each arc of a Shock deals 1 more than the last.", gives = [], wants = ["wet", "shock"]},
	"barefoot": {cls = "mage", name = "Barefoot", text = "Water never curses you, and starting a turn in it gives 1 Vigor.", gives = ["vigor"], wants = ["wet"]},
	"numbing": {cls = "mage", name = "Numbing", text = "Shocked foes deal 1 less on their next attack.", gives = [], wants = ["shock"]},
	"feedback": {cls = "mage", name = "Feedback", text = "When a Shock hits 3 or more foes, gain 1 Vigor.", gives = ["vigor"], wants = ["wet", "shock"]},
	"overload": {cls = "mage", name = "Overload", text = "Foes killed by Shock burst, Shocking the foes beside them for 2.", gives = ["shock"], wants = ["shock"]},
	"conscience": {cls = "mage", name = "Burning Conscience", text = "Shock also deals half of the target's Sin.", gives = [], wants = ["sin", "shock"]},
	"conductor": {cls = "mage", name = "Conductor", rare = true, text = "Chained foes count as Wet, and Shock arcs between them at any distance.", gives = ["wet"], wants = ["chain", "shock"]},

	# ------------------------------------------------------------ CLERIC: piles on Sin and raises gravestones
	"accuse": {cls = "cleric", name = "Accuse", cost = 1, aim = "unit", r = 4, who = "foe", start = true, text = "Deal 1 and give 2 Sin.", gives = ["sin"], wants = []},
	"raise": {cls = "cleric", name = "Raise Gravestone", cost = 1, aim = "tile", r = 4, free = true, start = true, text = "Raise a 3 HP gravestone. It blocks paths and attacks, and things break against it.", gives = ["stone"], wants = ["shove"]},
	"mend": {cls = "cleric", name = "Mend", cost = 2, aim = "unit", r = 4, who = "friend", incl = true, text = "Heal a friend 4 and give them 2 Guard.", gives = ["guard"], wants = []},
	"shatter": {cls = "cleric", name = "Shatter Stone", cost = 1, aim = "stone", r = 6, text = "Blow up a gravestone. Foes around it take 3 and gain 2 Sin.", gives = ["sin"], wants = ["stone"]},
	"repeat": {cls = "cleric", name = "Repeat Offender", cost = 1, aim = "unit", r = 5, who = "foe", text = "Double a foe's Sin.", gives = ["sin"], wants = ["sin"]},
	"judgement": {cls = "cleric", name = "Judgement", cost = 2, aim = "unit", r = 5, who = "foe", text = "Deal damage equal to a foe's Sin. At 5 or more, Stun it too.", gives = ["stun"], wants = ["sin"]},
	"damnation": {cls = "cleric", name = "Damnation Circle", cost = 2, aim = "self", text = "Around you, foes gain 3 Sin and friends gain 3 Guard.", gives = ["sin", "guard"], wants = []},
	"absolve": {cls = "cleric", name = "Absolve", cost = 1, aim = "unit", r = 4, who = "friend", incl = true, text = "Lift 2 Curse from a friend. The nearest foe gains 3 Sin.", gives = ["sin"], wants = []},
	"unforgiven": {cls = "cleric", name = "Unforgiven", rare = true, text = "Sin no longer fades.", gives = [], wants = ["sin"]},
	"guilt": {cls = "cleric", name = "Guilt by Association", text = "When a foe with Sin dies, the nearest foe inherits all of it.", gives = ["sin"], wants = ["sin"]},
	"vigil": {cls = "cleric", name = "Vigil", text = "The crew starts each fight with 3 Guard and heals 2 after winning.", gives = ["guard"], wants = []},
	"stern": {cls = "cleric", name = "Stern", text = "Any Sin given is increased by 1.", gives = ["sin"], wants = ["sin"]},
	"hallowed": {cls = "cleric", name = "Hallowed Ground", text = "At the start of your turn, gravestones give 2 Sin to foes beside them.", gives = ["sin"], wants = ["stone"]},
	"burial": {cls = "cleric", name = "Instant Burial", text = "Foes killed by Sin leave a gravestone where they fell.", gives = ["stone"], wants = ["sin"]},
	"crushing": {cls = "cleric", name = "Crushing Guilt", text = "Foes with 4 or more Sin deal 2 less.", gives = [], wants = ["sin"]},
}

static func pool(cls: String) -> Array:
	return DATA.keys().filter(func(k): return DATA[k].cls == cls and not DATA[k].get("start", false))

static func starters(cls: String) -> Array:
	return DATA.keys().filter(func(k): return DATA[k].cls == cls and DATA[k].get("start", false))

static func is_active(id: String) -> bool:
	return DATA[id].has("cost")

static func _dir(u: Dictionary, x: int, y: int) -> Array:
	return [signi(x - u.x), 0] if x != u.x else [0, signi(y - u.y)]

static func use(id: String, B: Dictionary, u: Dictionary, x: int, y: int, t) -> void:
	var s := {src = u}
	var d := _dir(u, x, y)
	match id:
		# ---- knight
		"bash":
			E.damage(B, t, 2, s)
			E.shove(B, t, d[0], d[1], 1, u)
		"settle":
			var p := E.spend_grit(B, u)
			for f in E.foes_near(B, u, 1):
				E.damage(B, f, 1 + p, s)
				var a := E.toward(u, f)
				E.shove(B, f, a[0], a[1], 1, u)
		"brace":
			E.guard(B, u, 4)
			E.grit(B, u, 1)
		"slam":
			if t != null and not E.is_friend(t):
				E.damage(B, t, 3, s)
			for a in E.DIRS:
				var o = E.unit_at(B, x + a[0], y + a[1])
				if o != null and o.id != u.id and (t == null or o.id != t.id):
					E.shove(B, o, a[0], a[1], 1, u)
		"taunt":
			E.guard(B, u, 3)
			for f in E.foes_near(B, u, 3):
				if f.intent == null or not Foes.DATA[f.kind].has("atk"):
					continue
				for o in E.options(B, f, f.x, f.y):
					if E.aim(B, f, o, f.x, f.y).hit.any(func(c): return c[0] == u.x and c[1] == u.y):
						f.intent = o
						E.fx(B, {t = "say", id = f.id, s = "How dare you"})
						break
		"ram":
			var n := 0
			while E.open_at(B, u.x + d[0], u.y + d[1]):
				u.x += d[0]
				u.y += d[1]
				n += 1
			if n:
				E.fx(B, {t = "move", how = "dash", id = u.id, x = u.x, y = u.y})
				E.grab(B, u)
			var o = E.unit_at(B, u.x + d[0], u.y + d[1])
			if o != null and not E.is_friend(o):
				E.damage(B, o, 2 + n, s)
				E.shove(B, o, d[0], d[1], 2, u)
		"helm":
			E.damage(B, t, 1, s)
			E.stun(B, t)
		"grudge":
			E.damage(B, t, 2 + 2 * E.spend_grit(B, u), s)
		# ---- ranger
		"quickshot":
			E.damage(B, t, 2, s)
		"hook":
			if not E.is_friend(t):
				E.damage(B, t, 2, s)
			E.pull(B, t, u, 3, u)
		"shackle":
			E.chain_up(B, t)
			var o = nearest_foe(B, t)
			if o != null:
				E.chain_up(B, o)
		"drag":
			var list := E.foes(B).filter(func(f): return f.chained)
			list.sort_custom(func(a, b): return E.dist(u, a) < E.dist(u, b))
			for f in list:
				E.damage(B, f, 1, {src = u, echo = true})
				E.pull(B, f, u, 2, u)
		"nettrap":
			for f in E.units_in(B, E.plus(x, y)):
				if f.side == "foe":
					E.damage(B, f, 1, s)
					E.chain_up(B, f)
		"grapple":
			while (u.x + d[0] != x or u.y + d[1] != y) and E.dist(u, {x = x, y = y, size = 1}) > 1:
				if t != null and E.dist(u, t) <= 1:
					break
				u.x += d[0]
				u.y += d[1]
			if E.tile(B, u.x, u.y) == "pit":
				u.x -= d[0]
				u.y -= d[1]
			E.fx(B, {t = "move", how = "leap", id = u.id, x = u.x, y = u.y})
			E.grab(B, u)
			if t != null:
				E.chain_up(B, t)
		"snap":
			var list := E.foes(B).filter(func(f): return f.chained)
			for f in list:
				f.chained = false
			for f in list:
				E.damage(B, f, 2 * list.size(), s)
		"boot":
			if not E.is_friend(t):
				E.damage(B, t, 1, s)
			E.shove(B, t, d[0], d[1], 3, u)
		# ---- mage
		"spark":
			E.shock(B, t, 2, u)
		"rain":
			for c in E.plus(x, y):
				E.set_tile(B, c[0], c[1], "water")
				var f = E.unit_at(B, c[0], c[1])
				if f != null and f.side == "foe":
					E.soak(f)
		"stormline":
			for i in range(1, 9):
				var f = E.unit_at(B, u.x + d[0] * i, u.y + d[1] * i)
				if f != null and f.side == "foe":
					E.fx(B, {t = "zap", a = u.id, b = f.id, sky = true})
					E.damage(B, f, 3, {src = u, tag = "shock"})
		"totem":
			E.spawn(B, "prop", "totem", x, y, {hp = 3, max = 3, owner = u.id, name = "Storm Totem", speed = u.speed})
			B.order.insert(B.turn + 1, B.uid)
		"spur":
			E.vigor(B, t, 2)
			E.damage(B, t, 1)
		"drown":
			for f in E.foes(B).filter(func(q): return E.is_wet(B, q)):
				E.fx(B, {t = "zap", a = u.id, b = f.id, sky = true})
				E.damage(B, f, 6, {src = u, tag = "shock"})
		"jolt":
			var q = E.fallen_at(B, x, y)
			if t != null:
				E.heal(B, t, 4)
			elif q != null:
				q.down = false
				q.hp = mini(6, q.max)
				q.vigor = E.VIGOR
				q.moved = false
				q.used = []
				E.fx(B, {t = "spawn", u = q.duplicate(true)})
		"puddlewalk":
			u.x = x
			u.y = y
			E.fx(B, {t = "move", how = "splash", id = u.id, x = x, y = y})
			E.grab(B, u)
			for f in E.foes_near(B, u, 1):
				if E.alive(f):
					E.shock(B, f, 1, u)
		# ---- cleric
		"accuse":
			E.damage(B, t, 1, s)
			E.sin_(B, t, 2, u)
		"raise":
			E.spawn(B, "prop", "stone", x, y, {hp = 3, max = 3, name = "Gravestone"})
		"mend":
			E.heal(B, t, 4)
			E.guard(B, t, 2)
		"shatter":
			E.die(B, t)
			for f in E.around8(B, x, y):
				if f.side == "foe":
					E.damage(B, f, 3, s)
					E.sin_(B, f, 2, u)
		"repeat":
			if t.side == "foe":
				E.sin_(B, t, t.sin, u)
		"judgement":
			var n: int = t.sin
			E.damage(B, t, n, s)
			if n >= 5:
				E.stun(B, t)
		"damnation":
			for o in E.around8(B, u.x, u.y):
				if o.side == "foe":
					E.sin_(B, o, 3, u)
				elif E.is_friend(o):
					E.guard(B, o, 3)
		"absolve":
			E.curse(B, t, -2)
			var o = nearest_foe(B, t)
			if o != null:
				E.sin_(B, o, 3, u)

static func nearest_foe(B: Dictionary, t: Dictionary):
	var best = null
	for f in E.foes(B):
		if f.id != t.id and (best == null or E.dist(t, f) < E.dist(t, best)):
			best = f
	return best
