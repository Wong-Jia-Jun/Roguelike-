class_name Folk
extends RefCounted
## What makes the crew people: quirks they arrive with, scars they pick up, and what they think of each other.
##
## Quirks are ids in c.quirks (u.quirks in a fight). Bonds are R.bonds: {a, b (names), n (how well they get on),
## perk ("" until it settles), why}. A fight carries the settled ones as B.bonds, and counts changes in B.close.

## hp, speed and move are plain changes; everything else happens in run(). `scar` ones only come from falling.
const QUIRKS := {
	"brawler": {name = "Pub Brawler", up = "Deals 2 more to foes right beside them.", down = "Deals 1 less to anything further away."},
	"nightshift": {name = "Night Shift", up = "+1 Vigor every turn from round 4 on.", down = "1 less Vigor on the first turn."},
	"cellar": {name = "Raised in a Cellar", up = "Heals 2 when starting a turn in water.", down = "-1 Speed.", speed = -1},
	"magpie": {name = "Magpie", up = "Picking up a crate gives 2 Vigor.", down = "Pockets 4 of your gold after every fight."},
	"elbows": {name = "All Elbows", up = "Deals 1 more.", down = "Takes 1 more from every hit."},
	"worrier": {name = "Worrier", up = "Friends beside them when their turn starts gain 3 Guard.", down = "Deals 1 less."},
	"loner": {name = "Loner", up = "Gains 3 Guard when starting a turn with no friend beside them.", down = "Slow to make friends."},
	"loyal": {name = "Loyal Subject", up = "Beside the coffin, every hit on them is reduced by 1.", down = "Deals 1 less when more than 3 tiles from it."},
	"mourner": {name = "Professional Mourner", up = "Heals 2 when a foe dies within 2 tiles.", down = "-2 max HP.", hp = -2},
	"longlegs": {name = "Mostly Legs", up = "+1 movement.", down = "-2 max HP.", hp = -2, move = 1},
	"eater": {name = "Big Eater", up = "+4 max HP.", down = "-2 Speed.", hp = 4, speed = -2},
	"devout": {name = "Devout", up = "Loses 1 Curse after every fight.", down = "-1 max HP.", hp = -1},
	"gossip": {name = "Gossip", up = "What others think of them changes twice as fast.", down = "For better or worse."},
	"showoff": {name = "Show-off", up = "Their first kill each fight gives them 2 Vigor.", down = "Foes prefer to attack them."},
	"riser": {name = "Early Riser", up = "+2 Speed.", down = "-1 max HP.", hp = -1, speed = 2},
	"limp": {name = "Old Limp", scar = true, up = "Gains 3 Guard at the start of every turn.", down = "-1 movement.", move = -1},
	"flinch": {name = "Flinch", scar = true, up = "Starts each fight with 6 Guard.", down = "-2 Speed.", speed = -2},
	"personal": {name = "Took It Personally", scar = true, up = "Deals 2 more to bosses, elites and Crowned foes.", down = "Takes 1 more from them."},
	"nothing": {name = "Nothing to Lose", scar = true, up = "+1 Vigor each turn at half HP or less.", down = "-3 max HP.", hp = -3},
	"whitehair": {name = "White Hair", scar = true, up = "+1 range on ranged skills.", down = "Gains 1 Curse every fight."},
}

const FRIEND := 4
const FEUD := -3

const BONDS := {
	"back": {name = "Back to Back", text = "While they stand beside each other, every hit on either is reduced by 2."},
	"cheer": {name = "Loudest Supporter", text = "When one of them makes a kill, the other gains 1 Vigor."},
	"body": {name = "Over My Dead Body", text = "Once a fight, when one of them would fall while the other stands, they stay up with 5 HP."},
	"mark": {name = "Finish My Sentence", text = "Each deals 2 more to a foe the other has hurt since its last turn."},
	"tally": {name = "Keeping Count", feud = true, text = "Whichever of them makes the first kill in a fight deals 2 more for the rest of it."},
	"apart": {name = "Not Speaking", feud = true, text = "While they are 3 or more tiles apart, each deals 1 more."},
}
const SOUR := "While they stand beside each other, each deals 1 less."

const WHY := {
	good = ["carried a piano together once, and still laugh about it", "come from the same village, which is now a lake", "were both sacked by the same abbey", "share a tooth", "once hid in the same barrel"],
	bad = ["were married, briefly, to the same person", "each say the other cheated at the harvest wrestling", "have not spoken since the business with the goose", "both claim the same hat", "disagree about soup"],
}

# ---------- quirks
static func roll(o: Dictionary, not_these := [], scar := false) -> String:
	return E.pick(o, QUIRKS.keys().filter(func(k): return QUIRKS[k].get("scar", false) == scar and not not_these.has(k)))

static func give(c: Dictionary, id: String) -> void:
	if not c.has("quirks"):
		c.quirks = []
	if c.quirks.has(id):
		return
	c.quirks.append(id)
	_hp(c, QUIRKS[id].get("hp", 0))

static func take(c: Dictionary, id: String) -> void:
	if c.get("quirks", []).has(id):
		c.quirks.erase(id)
		_hp(c, -QUIRKS[id].get("hp", 0))

static func _hp(c: Dictionary, n: int) -> void:
	c.max = maxi(4, c.max + n)
	c.hp = clampi(c.hp + maxi(0, n), 1, c.max)

static func scarred(c: Dictionary) -> bool:
	return c.get("quirks", []).any(func(k): return QUIRKS[k].get("scar", false))

static func stat(c: Dictionary, what: String) -> int:
	var n := 0
	for k in c.get("quirks", []):
		n += QUIRKS[k].get(what, 0)
	return n

static func has(u: Dictionary, id: String) -> bool:
	return u.get("quirks", []).has(id)

static func line(id: String) -> String:
	return "%s: %s %s" % [QUIRKS[id].name, QUIRKS[id].up, QUIRKS[id].down]

## Same events as Hooks.run, for one quirk of one standing crew member.
static func run(ev: String, id: String, B: Dictionary, c: Dictionary, me: Dictionary) -> void:
	var hits: bool = ev == "mod" and c.n > 0 and c.src != null and c.src.id == me.id and c.t.side == "foe" and not (c.tag in ["sin", "chain"])
	var takes: bool = ev == "mod" and c.n > 0 and c.t.id == me.id
	var mine: bool = ev == "turn" and c.u.id == me.id
	match id:
		"brawler":
			if hits:
				c.n = c.n + 2 if E.dist(me, c.t) <= 1 else maxf(1, c.n - 1)
		"nightshift":
			if mine and B.round == 1:
				me.vigor = maxi(0, me.vigor - 1)
			elif mine and B.round >= 4:
				me.vigor += 1
		"cellar":
			if mine and E.in_water(B, me):
				E.heal(B, me, 2)
		"magpie":
			if ev == "grab" and c.u.id == me.id:
				E.vigor(B, me, 2)
		"elbows":
			if hits or takes:
				c.n += 1
		"worrier":
			if hits:
				c.n = maxf(1, c.n - 1)
			elif mine:
				for u in _beside(B, me):
					E.guard(B, u, 3)
		"loner":
			if mine and _beside(B, me).is_empty():
				E.guard(B, me, 3)
		"loyal":
			if takes and E.dist(me, E.coffin(B)) <= 1:
				c.n = maxf(1, c.n - 1)
			elif hits and E.dist(me, E.coffin(B)) > 3:
				c.n = maxf(1, c.n - 1)
		"mourner":
			if ev == "kill" and E.dist(me, c.t) <= 2:
				E.heal(B, me, 2)
		"showoff":
			if ev == "kill" and c.src != null and c.src.id == me.id and not B.once.has("show%d" % me.id):
				B.once["show%d" % me.id] = true
				E.vigor(B, me, 2)
		"limp":
			if mine:
				E.guard(B, me, 3)
		"flinch":
			if ev == "start":
				E.guard(B, me, 6)
		"personal":
			if hits and (c.t.boss or c.t.elite):
				c.n += 2
			elif takes and c.foe != null and (c.foe.boss or c.foe.elite):
				c.n += 1
		"nothing":
			if mine and me.hp * 2 <= me.max:
				me.vigor += 1
		"whitehair":
			if ev == "start":
				E.curse(B, me, 1)

static func _beside(B: Dictionary, me: Dictionary) -> Array:
	return E.crew(B).filter(func(u): return u.id != me.id and E.dist(u, me) <= 1)

# ---------- bonds
static func between(R: Dictionary, a: String, b: String) -> Dictionary:
	if not R.has("bonds"):
		R.bonds = []
	for q in R.bonds:
		if (q.a == a and q.b == b) or (q.a == b and q.b == a):
			return q
	var q := {a = a, b = b, n = 0, perk = "", why = ""}
	R.bonds.append(q)
	return q

## What the four of them already think when they first pick up the coffin.
static func first_impressions(R: Dictionary) -> void:
	var c := E.shuffle(R, R.crew)
	var good := between(R, c[0].name, c[1].name)
	good.n = 2
	good.why = E.pick(R, WHY.good)
	var bad := between(R, c[2].name, c[3].name)
	bad.n = -2
	bad.why = E.pick(R, WHY.bad)

static func state(q: Dictionary) -> String:
	if q.perk != "":
		return "Feud" if BONDS[q.perk].get("feud", false) else "Friends"
	return "Getting on" if q.n > 0 else ("Getting on each other's nerves" if q.n < 0 else "Strangers")

## Moves a bond and, when it tips over, queues the choice of what it turns into. Returns how far it moved.
static func shift(R: Dictionary, a: Dictionary, b: Dictionary, n: int) -> int:
	if n == 0 or a.name == b.name:
		return 0
	if a.get("quirks", []).has("gossip") or b.get("quirks", []).has("gossip"):
		n *= 2
	if n > 1 and (a.get("quirks", []).has("loner") or b.get("quirks", []).has("loner")):
		n = 1
	var q := between(R, a.name, b.name)
	var feud: bool = q.perk != "" and BONDS[q.perk].get("feud", false)
	if q.perk != "" and not feud:
		return 0 # friends stay friends
	q.n += n
	if feud:
		if q.n >= 0:
			q.perk = ""
			R.queue.append({type = "peace", a = a.name, b = b.name})
	elif q.n >= FRIEND or q.n <= FEUD:
		if not R.queue.any(func(w): return w.type == "bond" and w.a == q.a and w.b == q.b):
			R.queue.append({type = "bond", a = q.a, b = q.b})
	return n

## The two ways a bond can settle, plus whether it is a feud.
static func offers(R: Dictionary, feud: bool) -> Array:
	return E.shuffle(R, BONDS.keys().filter(func(k): return BONDS[k].get("feud", false) == feud)).slice(0, 2)

static func settle(R: Dictionary, perk: String) -> void:
	var q: Dictionary = R.queue[0]
	var bond := between(R, q.a, q.b)
	bond.perk = perk
	if perk == "":
		# made to shake hands
		bond.n = 0
		for c in R.crew:
			if not c.gone and (c.name == q.a or c.name == q.b):
				c.curse += 2
		Run.check_curses(R)
	Run.done(R)

## Bonds of one crew member with the rest, for showing.
static func of(R: Dictionary, c: Dictionary) -> Array:
	var out := []
	for q in R.get("bonds", []):
		var other: String = q.b if q.a == c.name else (q.a if q.b == c.name else "")
		if other != "" and (q.n != 0 or q.perk != "") and R.crew.any(func(m): return m.name == other and not m.gone):
			out.append({name = other, bond = q})
	return out

## Settled bonds between people who are on the field, by unit id.
static func enter(B: Dictionary, bonds: Array) -> void:
	B.bonds = []
	B.close = {}
	for q in bonds:
		if q.perk == "":
			continue
		var two: Array = B.units.filter(func(u): return u.side == "crew" and (u.name == q.a or u.name == q.b))
		if two.size() == 2:
			B.bonds.append({a = two[0].id, b = two[1].id, perk = q.perk})

## Something one of them did for, or to, another.
static func note(B: Dictionary, a: Dictionary, b: Dictionary, n: int) -> void:
	if not B.has("close") or a.id == b.id or a.get("ci", -1) < 0 or b.get("ci", -1) < 0 or a.side != "crew" or b.side != "crew":
		return
	var key := "%d|%d" % [mini(a.ci, b.ci), maxi(a.ci, b.ci)]
	B.close[key] = clampi(B.close.get(key, 0) + n, -2, 2)

## Whoever was about to be hit by a foe that has just died remembers who did it.
static func rescued(B: Dictionary, foe: Dictionary, src) -> void:
	if src == null or src.side != "crew" or foe.intent == null or foe.intent.p == "special" or not B.has("close"):
		return
	for u in E.units_in(B, E.aim(B, foe, foe.intent, foe.x, foe.y).hit):
		if u.side == "crew" and u.id != src.id:
			note(B, src, u, 1)
			E.fx(B, {t = "say", id = u.id, s = "Thanks, %s!" % src.name})

## Same events as Hooks.run, for one settled bond.
static func pair(ev: String, q: Dictionary, B: Dictionary, c: Dictionary) -> void:
	if not (ev in ["mod", "hurt", "kill", "fallen"]):
		return
	var a = E.by_id(B, q.a)
	var b = E.by_id(B, q.b)
	if a == null or b == null or a.down or b.down:
		return
	var src = c.get("src")
	var by = a if src != null and src.id == a.id else (b if src != null and src.id == b.id else null)
	var other = null if by == null else (b if by == a else a)
	var hits: bool = ev == "mod" and by != null and c.n > 0 and c.t.side == "foe" and not (c.tag in ["sin", "chain"])
	if hits and BONDS[q.perk].get("feud", false) and E.dist(a, b) <= 1:
		c.n = maxf(1, c.n - 1)
	match q.perk:
		"back":
			if ev == "mod" and c.n > 0 and (c.t.id == a.id or c.t.id == b.id) and E.dist(a, b) <= 1:
				c.n = maxf(1, c.n - 2)
		"cheer":
			if ev == "kill" and by != null:
				E.vigor(B, other, 1)
		"body":
			if ev == "fallen" and (c.t.id == a.id or c.t.id == b.id) and c.saved == 0:
				var key := "body%d|%d" % [a.id, b.id]
				if not B.once.has(key):
					B.once[key] = true
					c.saved = 5
		"mark":
			if hits and c.t.fresh.has("by%d" % other.id):
				c.n += 2
			elif ev == "hurt" and by != null and c.t.side == "foe" and c.lost > 0:
				c.t.fresh["by%d" % by.id] = true
		"tally":
			var key := "tally%d|%d" % [a.id, b.id]
			if ev == "kill" and by != null and not B.once.has(key):
				B.once[key] = by.id
				E.fx(B, {t = "say", id = by.id, s = "That is one!"})
			elif hits and B.once.get(key, -1) == by.id:
				c.n += 2
		"apart":
			if hits and E.dist(a, b) >= 3:
				c.n += 1

## After a fight: what it did to everyone. Returns [[name, name, change]] for the spoils screen.
static func after(R: Dictionary, B: Dictionary) -> Array:
	var out := []
	var close: Dictionary = B.get("close", {}).duplicate()
	var here := range(R.crew.size()).filter(func(i): return not R.crew[i].gone)
	if here.size() > 1:
		# and two of them get talking on the way out
		var two := E.shuffle(R, here).slice(0, 2)
		var key := "%d|%d" % [mini(two[0], two[1]), maxi(two[0], two[1])]
		close[key] = close.get(key, 0) + (1 if E.rnd(R) < 0.65 else -1)
	for key in close:
		var i := int(key.get_slice("|", 0))
		var j := int(key.get_slice("|", 1))
		if R.crew[i].gone or R.crew[j].gone:
			continue
		var n := shift(R, R.crew[i], R.crew[j], close[key])
		if n != 0:
			out.append([R.crew[i].name, R.crew[j].name, n])
	return out
