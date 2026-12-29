class_name Foes
extends RefCounted
## What lives in the crypt. `atk.p` is the attack pattern (see E.aim); bosses write their own plans.

const DATA := {
	# The Bone Road
	"ghoul": {name = "Ghoul", hp = 6, move = 3, atk = {p = "melee", dmg = 2}, text = "Bites the tile in front of it."},
	"archer": {name = "Bone Archer", hp = 5, move = 2, atk = {p = "line", dmg = 2, r = 8}, text = "Shoots the first thing in a straight line. Put something else in the way."},
	"bloater": {name = "Bloater", hp = 7, move = 2, atk = {p = "burst", dmg = 2}, text = "Lashes out on all four sides. Bursts when killed, dealing 3 to everything beside it."},
	"bat": {name = "Crypt Bat", hp = 5, move = 4, fly = true, atk = {p = "hunt", dmg = 2, r = 4}, text = "Picks one victim and follows them anywhere within 4 tiles. Flies over pits."},
	# The Drowned Cloister
	"monk": {name = "Drowned Monk", hp = 14, move = 4, atk = {p = "melee", dmg = 4, push = 1}, text = "Strikes the tile in front and Shoves what it hits."},
	"censer": {name = "Censer Wisp", hp = 11, move = 3, fly = true, atk = {p = "lob", dmg = 4, r = 5}, text = "Lobs over obstacles at a fixed offset, and turns the tile to water. Flies."},
	"hog": {name = "Grave Hog", hp = 14, move = 3, atk = {p = "charge", dmg = 4, r = 5, push = 2}, text = "Charges in a line and Shoves the first thing it meets 2 tiles."},
	"warden": {name = "Bell Warden", hp = 15, armor = 1, move = 3, atk = {p = "melee", dmg = 3}, text = "Armoured. After it attacks, foes beside it gain 3 Guard for your next turn."},
	# The Royal Deep
	"gaoler": {name = "Gaoler", hp = 24, move = 3, atk = {p = "hook", dmg = 5, r = 6}, text = "Hooks the first thing in a line and drags it over."},
	"executioner": {name = "Executioner", hp = 26, armor = 1, move = 3, atk = {p = "sweep", dmg = 7}, text = "Armoured. Swings across the three tiles in front of it."},
	"widow": {name = "Bone Widow", hp = 20, move = 2, text = "Keeps its distance and hatches a Ghoul every round."},
	"revenant": {name = "Revenant", hp = 22, move = 4, atk = {p = "hunt", dmg = 5, r = 4}, text = "Swears revenge on one crew member and follows them within 4 tiles."},
	# Bosses
	"sexton": {name = "The Sexton", hp = 80, move = 0, size = 2, boss = true, anchored = true, text = "Digs graves for a living, and is not picky about who is ready. Too heavy to Shove: trying counts as a collision."},
	"choir": {name = "The Choir", hp = 190, move = 0, size = 2, boss = true, anchored = true, text = "Forty monks, one throat. Too heavy to Shove: trying counts as a collision."},
	"king": {name = "Aldric, Late King", hp = 330, move = 0, size = 2, boss = true, anchored = true, text = "Not dead enough. At half HP he shrugs everything off and cannot be hurt again that round. Every HP the coffin has lost gave him 2 more. Too heavy to Shove: trying counts as a collision."},
}

const ZONES := [
	["ghoul", "archer", "bloater", "bat"],
	["monk", "censer", "hog", "warden"],
	["gaoler", "executioner", "widow", "revenant"],
]

static func _spot(B: Dictionary):
	return E.pick(B, E.live(B).filter(func(u): return E.is_friend(u)))

static func _row(y: int) -> Array:
	var out := []
	for x in E.W - 2:
		out.append([x, y])
	return out

## Returns true if this foe has planned its own turn.
static func plan(B: Dictionary, e: Dictionary) -> bool:
	var low: bool = e.hp * 2 <= e.max
	match e.kind:
		"widow":
			var best := [e.x, e.y]
			var far := -1.0
			for c in E.reach(B, e, 2):
				var s := 0.0
				for m in E.crew(B):
					s += mini(4, absi(m.x - c[0]) + absi(m.y - c[1]))
				if s > far:
					far = s
					best = c
			if best[0] != e.x or best[1] != e.y:
				e.x = best[0]
				e.y = best[1]
				E.fx(B, {t = "move", id = e.id, x = e.x, y = e.y})
			e.intent = {p = "special", dmg = 0, label = "Hatches a Ghoul", what = "ghoul", n = 1}
			return true
		"sexton":
			if B.round % 2 == 1 or low:
				var a: Dictionary = _spot(B)
				var cells := _row(a.y)
				var b: Dictionary = _spot(B)
				if b.y != a.y:
					cells.append_array(_row(b.y))
				e.intent = {p = "zone", dmg = 4 if low else 3, cells = cells, label = "Digs whole rows open"}
			else:
				e.intent = {p = "special", dmg = 0, label = "Unearths 2 Ghouls", what = "ghoul", n = 2}
			return true
		"choir":
			match B.round % 3:
				1:
					var cells := []
					for i in 3:
						var a: Dictionary = _spot(B)
						for c in E.plus(a.x, a.y):
							if not cells.has(c):
								cells.append(c)
					e.intent = {p = "zone", dmg = 8 if low else 6, cells = cells, label = "High note"}
				2:
					var y := E.rint(B, 0, E.H - 3)
					e.intent = {p = "zone", dmg = 3, cells = _row(y) + _row(y + 1) + _row(y + 2), push = [-1, 0], label = "Low note: Shoves 1 left"}
				_:
					e.intent = {p = "special", dmg = 0, label = "Calls a Monk. Crew Curse +1", what = "monk", n = 2 if low else 1}
			return true
		"king":
			match B.round % 3:
				1:
					var a: Dictionary = _spot(B)
					var cells := _row(a.y)
					for y in E.H:
						if y != a.y:
							cells.append([a.x, y])
					e.intent = {p = "zone", dmg = 8 if low else 6, cells = cells, label = "Royal decree"}
				2:
					e.intent = {p = "special", dmg = 9 if low else 7, label = "Kneel: drags crew 2 closer, then strikes all beside him", what = "kneel", n = 0}
				_:
					e.intent = {p = "special", dmg = 0, label = "Calls his guard", what = "revenant" if low else "monk", n = 2}
			return true
	return false

static func special(B: Dictionary, e: Dictionary, it: Dictionary) -> void:
	if it.what == "kneel":
		for u in E.crew(B):
			E.pull(B, u, {x = e.x, y = clampi(u.y, e.y, e.y + 1), size = 1, id = e.id}, 2, e)
		var near := E.live(B).filter(func(u): return u.id != e.id and E.dist(u, e) <= 1)
		E.fx(B, {t = "attack", id = e.id, cells = near.map(func(u): return [u.x, u.y])})
		for u in near:
			E.damage(B, u, it.dmg, {foe = e, tag = "foe"})
		return
	for i in it.n:
		if E.foes(B).size() >= 9:
			break
		var p := E.nearest_free(B, e.x - 1, e.y)
		if not p.is_empty():
			E.spawn_foe(B, it.what, p[0], p[1])
	if e.kind == "choir":
		for u in E.crew(B):
			E.curse(B, u, 1)

static func after(B: Dictionary, e: Dictionary, _it: Dictionary, hit: Array) -> void:
	match e.kind:
		"censer":
			for c in hit:
				E.set_tile(B, c[0], c[1], "water")
		"warden":
			for f in E.foes_near(B, e, 1):
				f.fresh["ward"] = 3

static func on_death(B: Dictionary, t: Dictionary, c: Dictionary) -> void:
	if t.kind == "bloater":
		E.fx(B, {t = "attack", id = t.id, cells = E.plus(t.x, t.y)})
		for u in E.live(B):
			if u.id != t.id and E.dist(u, t) <= 1:
				E.damage(B, u, 3, {src = c.src if not E.is_friend(u) else null, tag = "burst"})
