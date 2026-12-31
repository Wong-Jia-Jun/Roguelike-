class_name Foes
extends RefCounted
## What lives in the crypt. `atk.p` is the attack pattern (see E.aim); bosses write their own plans.

const DATA := {
	# The Bone Road
	"ghoul": {name = "Ghoul", hp = 6, speed = 5, move = 3, atk = {p = "melee", dmg = 2}, text = "Bites the tile in front of it."},
	"archer": {name = "Bone Archer", hp = 5, speed = 6, move = 2, atk = {p = "line", dmg = 2, r = 8}, text = "Shoots the first thing in a straight line. Put something else in the way."},
	"bloater": {name = "Bloater", hp = 7, speed = 2, move = 2, atk = {p = "burst", dmg = 2}, text = "Lashes out on all four sides. Bursts when killed, dealing 3 to everything beside it."},
	"bat": {name = "Crypt Bat", hp = 5, speed = 8, move = 4, fly = true, atk = {p = "hunt", dmg = 2, r = 4}, text = "Picks one victim and follows them anywhere within 4 tiles. Flies over pits."},
	"robber": {name = "Grave Robber", hp = 6, speed = 7, move = 4, atk = {p = "melee", dmg = 2}, text = "Goes for the crates first. Kill it to get back what it took."},
	# The Drowned Cloister
	"monk": {name = "Drowned Monk", hp = 14, speed = 4, move = 4, atk = {p = "melee", dmg = 4, push = 1}, text = "Strikes the tile in front and Shoves what it hits."},
	"censer": {name = "Censer Wisp", hp = 11, speed = 6, move = 3, fly = true, atk = {p = "lob", dmg = 4, r = 5}, text = "Lobs over obstacles at a fixed offset, and turns the tile to water. Flies."},
	"hog": {name = "Grave Hog", hp = 14, speed = 7, move = 3, atk = {p = "charge", dmg = 4, r = 5, push = 2}, text = "Charges in a line and Shoves the first thing it meets 2 tiles."},
	"warden": {name = "Bell Warden", hp = 15, speed = 3, armor = 1, move = 3, atk = {p = "melee", dmg = 3}, text = "Armoured. After it attacks, foes beside it gain 3 Guard."},
	"leech": {name = "Vestry Leech", hp = 13, speed = 5, move = 3, drain = true, atk = {p = "melee", dmg = 4}, text = "Heals itself for whatever it bites off."},
	# The Royal Deep
	"gaoler": {name = "Gaoler", hp = 24, speed = 3, move = 3, atk = {p = "hook", dmg = 5, r = 6}, text = "Hooks the first thing in a line and drags it over."},
	"executioner": {name = "Executioner", hp = 26, speed = 2, armor = 1, move = 3, atk = {p = "sweep", dmg = 7}, text = "Armoured. Swings across the three tiles in front of it."},
	"widow": {name = "Bone Widow", hp = 20, speed = 5, move = 2, text = "Keeps its distance and hatches a Ghoul every turn."},
	"revenant": {name = "Revenant", hp = 22, speed = 8, move = 4, atk = {p = "hunt", dmg = 5, r = 4}, text = "Swears revenge on one crew member and follows them within 4 tiles."},
	"mortar": {name = "Pot of Aunts", hp = 19, speed = 4, move = 2, atk = {p = "mortar", dmg = 4, r = 7}, text = "Lobs an urn over anything in the way. It bursts on the tile it hits and the four around it."},
	# Named elites
	"drummer": {name = "Bone Drummer", hp = 20, speed = 9, move = 3, elite = true, text = "Hangs back and drums. Every other foe gains 2 Guard and hits 2 harder on its next attack."},
	"butcher": {name = "Plague Butcher", hp = 28, speed = 3, move = 3, elite = true, atk = {p = "hook", dmg = 2, r = 6}, text = "Hooks someone in on one turn, then chops the three tiles in front of him on the next."},
	"angler": {name = "Lantern Angler", hp = 38, speed = 6, move = 3, elite = true, text = "Lures: hurts everyone within 3 tiles along its row and column, and drags them 2 tiles closer."},
	"icon": {name = "Weeping Icon", hp = 34, speed = 5, armor = 1, move = 0, elite = true, text = "Never moves. Heals every other foe for 5 on one turn, then burns along its diagonals on the next."},
	"jester": {name = "Royal Jester", hp = 44, speed = 9, move = 6, fly = true, elite = true, text = "Leaps over anything and throws knives 3 tiles along the diagonals. Stand beside it, not cornerwise."},
	"champion": {name = "King's Champion", hp = 46, speed = 5, armor = 1, move = 4, elite = true, atk = {p = "sweep", dmg = 6}, text = "Armoured. Raises his shield for 7 Guard every turn. Sin and collisions with a pit do not care about shields."},
	# Not a creature, but it has a turn
	"altar": {name = "Kneeling Altar", hp = 18, speed = 1, move = 0, anchored = true, text = "Something is being called through it. Break it before the count runs out. Stunning it buys a round. Cannot be Shoved: trying counts as a collision."},
	# Bosses. Two for each level; a run meets one of them.
	"sexton": {name = "The Sexton", hp = 100, speed = 3, move = 2, size = 2, boss = true, anchored = true, text = "Digs graves for a living, and is not picky about who is ready. Leaves pits behind."},
	"mare": {name = "The Hearse Mare", hp = 95, speed = 7, move = 4, size = 2, boss = true, anchored = true, text = "Still pulling. Gallops the length of the field and flattens whatever is in the lane. At half HP she breaks loose and gets faster."},
	"choir": {name = "The Choir", hp = 260, speed = 4, move = 2, size = 2, boss = true, anchored = true, text = "Forty monks, one throat. Learn the song: every note covers different tiles."},
	"bishop": {name = "Bishop of the Well", hp = 250, speed = 5, move = 2, size = 2, boss = true, anchored = true, text = "Dives, and comes up under someone. Everything he does makes more water, and he likes you standing in it."},
	"king": {name = "Aldric, Late King", hp = 440, speed = 5, move = 2, size = 2, boss = true, anchored = true, text = "Not dead enough. At half HP he shrugs everything off and cannot be hurt until his next turn. Every HP the coffin has lost gave him 2 more."},
	"queen": {name = "Maud, Twice Widowed", hp = 450, speed = 6, move = 3, size = 2, boss = true, anchored = true, text = "She has come for her husband. Strikes along every line a chess queen could, and heals by drinking from whoever stands too close."},
}
const HEAVY := "Too heavy to Shove: trying counts as a collision. Walks through bone piles. Deals at most 2 to the coffin."
const LID := 2 # bosses are here for the crew; without a cap one bad round ends the run

## What a Crowned foe may be blessed with.
const TRAITS := {
	"swift": {name = "Swift", text = "3 more Speed and 2 more tiles of movement."},
	"plated": {name = "Plated", text = "2 Armour more than usual."},
	"restless": {name = "Restless", text = "The first time it dies, it gets back up with half its HP. Pits still work."},
	"volatile": {name = "Volatile", text = "Bursts when killed, dealing 4 to everything beside it."},
}

const ELITES := [["drummer", "butcher"], ["angler", "icon"], ["jester", "champion"]]

const ZONES := [
	["ghoul", "archer", "bloater", "bat", "robber"],
	["monk", "censer", "hog", "warden", "leech"],
	["gaoler", "executioner", "widow", "revenant", "mortar"],
]

## Each boss works through its own shuffled hand of moves, so nothing repeats until the hand is empty.
const HANDS := {
	"sexton": ["rows", "swing", "graves", "ghouls"],
	"mare": ["gallop", "bucks", "gallop", "whinny", "hearse"],
	"choir": ["high", "low", "round", "discord", "monks"],
	"bishop": ["dive", "spit", "undertow", "dive", "sermon"],
	"king": ["decree", "progress", "cleave", "kneel", "tax", "guard"],
	"queen": ["gambit", "mourning", "embrace", "roses", "suitors", "gambit"],
}

static func move_of(e: Dictionary) -> int:
	return DATA[e.kind].move + (2 if e.get("gift", "") == "swift" else 0) + (1 if e.get("rage", false) and e.kind in ["sexton", "mare", "king"] else 0)

## The attack a foe picks its aim from. The butcher has two and takes them in turn.
static func atk_of(e: Dictionary) -> Dictionary:
	if e.kind == "butcher" and e.get("beat", 0) % 2 == 1:
		return {p = "sweep", dmg = 5}
	return DATA[e.kind].atk

static func full_name(e: Dictionary) -> String:
	if DATA[e.kind].get("elite", false) or not e.elite:
		return DATA[e.kind].name
	return "%s %s" % [TRAITS[e.gift].name if e.get("gift", "") != "" else "Crowned", DATA[e.kind].name]

## Who a boss goes for: nearly always the crew.
static func _spot(B: Dictionary):
	return E.pick(B, E.crew(B)) if not E.crew(B).is_empty() and E.rnd(B) < 0.9 else E.coffin(B)

# ---------- shapes
static func _cells(ok: Callable) -> Array:
	var out := []
	for y in E.H:
		for x in E.W:
			if ok.call(x, y):
				out.append([x, y])
	return out

static func _row(y: int) -> Array:
	return _cells(func(_a, b): return b == y)

## How many tiles (x, y) is outside a foe's own footprint, on each axis.
static func _off(e: Dictionary, x: int, y: int) -> Vector2i:
	return Vector2i(maxi(maxi(x - (e.x + e.size - 1), e.x - x), 0), maxi(maxi(y - (e.y + e.size - 1), e.y - y), 0))

static func _ring(e: Dictionary, r: int) -> Array:
	return _cells(func(x, y):
		var o := _off(e, x, y)
		return maxi(o.x, o.y) > 0 and maxi(o.x, o.y) <= r)

## The lane as wide as the foe, from its edge to the wall.
static func _lane(e: Dictionary, d: Array, r := 99, wide := 0) -> Array:
	return _cells(func(x, y):
		var o := _off(e, x, y)
		if d[0] != 0:
			return o.y <= wide and o.x > 0 and o.x <= r and signi(x - e.x) == d[0]
		return o.x <= wide and o.y > 0 and o.y <= r and signi(y - e.y) == d[1])

static func _merge(a: Array, b: Array) -> Array:
	for c in b:
		if not a.has(c):
			a.append(c)
	return a

## What an attack on these tiles would be worth, for choosing between places to stand.
static func _worth(B: Dictionary, e: Dictionary, cells: Array) -> int:
	var n := 0
	for u in E.units_in(B, cells):
		if u.id != e.id:
			n += 3 if u.side == "crew" else (2 if u.side == "coffin" else (-1 if u.side == "foe" else 0))
	return n

# ---------- getting about
static func _go(B: Dictionary, e: Dictionary, c: Array) -> void:
	if c[0] != e.x or c[1] != e.y:
		E.walk(B, e, move_of(e), c[0], c[1])

## Walks to wherever `value` (called with the foe standing there) scores best.
static func _seek(B: Dictionary, e: Dictionary, value: Callable) -> void:
	var from := [e.x, e.y]
	var best := from
	var top := -9999.0
	for c in E.reach(B, e, move_of(e)):
		e.x = c[0]
		e.y = c[1]
		var s: float = value.call() + E.rnd(B) * 0.5
		if s > top:
			top = s
			best = c
	e.x = from[0]
	e.y = from[1]
	_go(B, e, best)

static func _close_in(B: Dictionary, e: Dictionary, t: Dictionary) -> void:
	_seek(B, e, func(): return -float(E.dist(e, t)))

static func _keep_away(B: Dictionary, e: Dictionary) -> void:
	_seek(B, e, func():
		var s := 0.0
		for m in E.crew(B):
			s += mini(4, E.dist(e, m))
		return s)

# ---------- plans
## Returns true if this foe has planned its own attack. `for_round` is the one the attack will land in.
static func plan(B: Dictionary, e: Dictionary, _for_round: int) -> bool:
	e.beat = e.get("beat", 0) + 1
	if e.boss:
		_boss(B, e)
		return true
	match e.kind:
		"altar":
			var left: int = B.goal.left
			e.intent = {p = "special", dmg = 0, label = "The ritual ends in %d round%s" % [left, "" if left == 1 else "s"], what = "ritual"}
			return true
		"widow":
			_keep_away(B, e)
			e.intent = {p = "special", dmg = 0, label = "Hatches a Ghoul", what = "ghoul", n = 1}
			return true
		"drummer":
			_keep_away(B, e)
			e.intent = {p = "special", dmg = 0, label = "Drums: other foes hit 2 harder", what = "drum", sure = true}
			return true
		"champion":
			E.guard(B, e, 7)
		"robber":
			for c in E.reach(B, e, move_of(e)):
				for i in B.items.size():
					if B.items[i].x == c[0] and B.items[i].y == c[1]:
						_go(B, e, c)
						e.loot = e.get("loot", []) + [B.items[i].kind]
						B.items.remove_at(i)
						E.fx(B, {t = "grab", x = c[0], y = c[1]})
						E.fx(B, {t = "say", id = e.id, s = "Mine now"})
						e.intent = null
						return true
		"icon":
			if e.beat % 2 == 1:
				e.intent = {p = "special", dmg = 0, label = "Heals every other foe for 5", what = "bless"}
			else:
				_from_here(B, e, _cross([[1, 1], [1, -1], [-1, 1], [-1, -1]], 7), 5, "Burning light")
			return true
		"angler":
			_from_here(B, e, _cross(E.DIRS, 3), 4, "Lure: drags 2 closer")
			e.intent.merge({push = "in", force = 2})
			return true
		"jester":
			_from_here(B, e, _cross([[1, 1], [1, -1], [-1, 1], [-1, -1]], 3), 5, "Knives")
			return true
	return false

static func _cross(dirs: Array, r: int) -> Array:
	var out := []
	for d in dirs:
		for i in range(1, r + 1):
			out.append([d[0] * i, d[1] * i])
	return out

## For small foes: offsets from themselves, so shoving them still moves the attack.
static func _from_here(B: Dictionary, e: Dictionary, offs: Array, dmg: int, label: String) -> void:
	_seek(B, e, func(): return float(_worth(B, e, offs.map(func(o): return [e.x + o[0], e.y + o[1]]))))
	e.intent = {p = "zone", rel = true, dmg = dmg, cells = offs, label = label}

static func _boss(B: Dictionary, e: Dictionary) -> void:
	var low: bool = e.hp * 2 <= e.max
	if low and not e.get("rage", false):
		e.rage = true
		_rage(B, e)
	var hand: Array = e.get("hand", [])
	if hand.is_empty():
		hand = E.shuffle(B, HANDS[e.kind])
		if hand[0] == e.get("last", ""):
			hand.reverse()
	var crowded := E.foes(B).size() >= 7
	var name: String = hand.pop_front()
	if crowded and name in ["ghouls", "monks", "guard", "suitors", "hearse"]:
		hand.append(name) # no room for more: hold it back
		name = hand.pop_front()
		if name in ["ghouls", "monks", "guard", "suitors", "hearse"]:
			name = HANDS[e.kind][0]
	e.hand = hand
	e.last = name
	e.intent = _move(B, e, name, low)

## The moment a boss drops to half.
static func _rage(B: Dictionary, e: Dictionary) -> void:
	match e.kind:
		"sexton":
			E.fx(B, {t = "say", id = e.id, s = "Right. Deeper, then."})
		"mare":
			e.speed += 3
			E.fx(B, {t = "say", id = e.id, s = "The harness snaps!"})
		"choir":
			E.fx(B, {t = "say", id = e.id, s = "Two monks walk out"})
			_call(B, e, "monk", 2)
		"bishop":
			E.fx(B, {t = "say", id = e.id, s = "The well overflows"})
			_soak_floor(B, 9)
		"queen":
			E.fx(B, {t = "say", id = e.id, s = "Somebody amuse me"})
			E.guard(B, e, 15)
			_call(B, e, "jester", 1)

static func _soak_floor(B: Dictionary, n: int) -> void:
	for c in E.shuffle(B, _cells(func(x, y): return E.tile(B, x, y) == "floor")).slice(0, n):
		E.set_tile(B, c[0], c[1], "water")

static func _move(B: Dictionary, e: Dictionary, name: String, low: bool) -> Dictionary:
	var t: Dictionary = _spot(B)
	var hard := 1 if low else 0
	var ring := func(r: int): _seek(B, e, func(): return _worth(B, e, _ring(e, r)) * 4.0 - E.dist(e, t))
	match name:
		# the Sexton
		"rows":
			_close_in(B, e, t)
			var cells := _row(t.y)
			for i in 1 + hard:
				_merge(cells, _row(_spot(B).y))
			return {p = "zone", dmg = 5 + hard, cells = cells, label = "Digs whole rows open"}
		"swing":
			ring.call(1)
			return {p = "zone", dmg = 6 + hard, cells = _ring(e, 1), push = "away", force = 2, label = "Swings the spade: Shoves 2 away"}
		"graves":
			_close_in(B, e, t)
			var cells := []
			for i in 2 + hard:
				var a: Dictionary = _spot(B)
				_merge(cells, E.plus(a.x, a.y))
			return {p = "zone", dmg = 5 + hard, cells = cells, leave = "pit", spots = 2, label = "Digs graves: 2 empty tiles become pits"}
		"ghouls":
			_close_in(B, e, t)
			return {p = "special", dmg = 0, label = "Unearths %d Ghouls" % (2 + hard), what = "ghoul", n = 2 + hard}
		# the Hearse Mare
		"gallop":
			var best := [0, -99]
			_seek(B, e, func():
				var top := -99
				for d in E.DIRS:
					top = maxi(top, _worth(B, e, _lane(e, d)) * 2 + mini(4, _lane(e, d).size() / 2))
				return float(top))
			for i in 4:
				var w := _worth(B, e, _lane(e, E.DIRS[i])) * 2 + mini(4, _lane(e, E.DIRS[i]).size() / 2)
				if w > best[1]:
					best = [i, w]
			var d: Array = E.DIRS[best[0]]
			return {p = "zone", dmg = 6 + hard, cells = _lane(e, d), push = "side", dash = d, label = "Gallops down the lane, Shoving all aside"}
		"bucks":
			ring.call(1)
			return {p = "zone", dmg = 6 + hard, cells = _ring(e, 1), push = "away", force = 3, label = "Bucks: Shoves 3 away"}
		"whinny":
			_keep_away(B, e)
			return {p = "special", dmg = 0, label = "Whinnies: crew within 4 have 1 less Vigor next turn", what = "whinny"}
		"hearse":
			_keep_away(B, e)
			return {p = "special", dmg = 0, label = "The hearse door opens: 2 passengers", what = ["archer", "ghoul"], n = 2}
		# the Choir
		"high":
			_close_in(B, e, t)
			var cells := []
			for i in 3 + hard:
				var a: Dictionary = _spot(B)
				_merge(cells, E.plus(a.x, a.y))
			return {p = "zone", dmg = 7 + hard, cells = cells, label = "High note"}
		"low":
			var y := clampi(t.y - E.rint(B, 0, 2), 0, E.H - 3)
			return {p = "zone", dmg = 5 + hard, cells = _row(y) + _row(y + 1) + _row(y + 2), push = [-1, 0], force = 2, label = "Low note: Shoves 2 toward the rising water"}
		"round":
			ring.call(2)
			return {p = "zone", dmg = 8 + hard, cells = _ring(e, 2), label = "Sung in the round: everyone within 2"}
		"discord":
			_close_in(B, e, t)
			var odd: int = (t.x + t.y) % 2
			return {p = "zone", dmg = 7 + hard, cells = _cells(func(x, y): return (x + y) % 2 == odd and not E.covers(e, x, y)), label = "Discord: every other tile"}
		"monks":
			_close_in(B, e, t)
			return {p = "special", dmg = 0, label = "Calls a Monk. Crew Curse +1", what = "monk", n = 1 + hard, curse = 1}
		# the Bishop of the Well
		"dive":
			var to := [e.x, e.y]
			var top := -99.0
			for c in _cells(func(x, y): return x < E.W - 1 and y < E.H - 1):
				if [[0, 0], [1, 0], [0, 1], [1, 1]].any(func(o): return E.tile(B, c[0] + o[0], c[1] + o[1]) == "pit"):
					continue
				var there := {x = c[0], y = c[1], size = 2, id = e.id}
				if E.units_in(B, _block(there)).any(func(u): return u.side == "coffin"):
					continue
				var s: float = _worth(B, e, _block(there)) * 3 + _worth(B, e, _ring(there, 1)) + E.rnd(B) * 3
				if s > top:
					top = s
					to = c
			var at := {x = to[0], y = to[1], size = 2}
			return {p = "zone", dmg = 7 + hard, cells = _block(at) + _ring(at, 1).filter(func(c): return _off(at, c[0], c[1]).x + _off(at, c[0], c[1]).y == 1), surface = to, leave = "water", spots = 4, label = "Dives, and comes up here"}
		"spit":
			_close_in(B, e, t)
			var cells := []
			for i in 3 + hard:
				var a: Dictionary = _spot(B)
				_merge(cells, E.plus(a.x, a.y))
			return {p = "zone", dmg = 7 + hard, cells = cells, leave = "water", spots = 99, label = "Spits up the well: tiles turn to water"}
		"undertow":
			if _cells(func(x, y): return E.tile(B, x, y) == "water").size() < 14:
				_soak_floor(B, 6)
			_close_in(B, e, t)
			return {p = "zone", dmg = 7 + hard, cells = _cells(func(x, y): return E.tile(B, x, y) == "water" and not E.covers(e, x, y)), push = "in", force = 2, label = "Undertow: all water, dragging 2 closer"}
		"sermon":
			_seek(B, e, func():
				return float(_worth(B, e, _lanes(e))))
			return {p = "zone", dmg = 7 + hard, cells = _lanes(e), label = "A long sermon"}
		# the late King
		"decree":
			_close_in(B, e, t)
			var cells := _row(t.y)
			_merge(cells, _cells(func(x, _y): return x == t.x))
			return {p = "zone", dmg = 8 + 2 * hard, cells = cells, label = "Royal decree"}
		"progress":
			var turn := func():
				var d := [0, -99]
				for i in 4:
					var w := _worth(B, e, _lane(e, E.DIRS[i]))
					if w > d[1]:
						d = [i, w]
				return d
			_seek(B, e, func(): return float(turn.call()[1]))
			var d: Array = E.DIRS[turn.call()[0]]
			return {p = "zone", dmg = 8 + 2 * hard, cells = _lane(e, d), push = "side", dash = d, label = "Royal progress: walks through all of you"}
		"cleave":
			var turn := func():
				var d := [0, -99]
				for i in 4:
					var w := _worth(B, e, _lane(e, E.DIRS[i], 2, 1))
					if w > d[1]:
						d = [i, w]
				return d
			_seek(B, e, func(): return turn.call()[1] * 4.0 - E.dist(e, t))
			var d: Array = E.DIRS[turn.call()[0]]
			return {p = "zone", dmg = 10 + 2 * hard, cells = _lane(e, d, 2, 1), label = "Cleave"}
		"kneel":
			ring.call(2)
			return {p = "special", dmg = 8 + 2 * hard, label = "Kneel: drags crew 2 closer, then strikes all beside him", what = "kneel", n = 0}
		"tax":
			_close_in(B, e, t)
			return {p = "zone", dmg = 7 + hard, cells = E.crew(B).map(func(u): return [u.x, u.y]), drain = 1.0, label = "The King's tax: heals what he takes"}
		"guard":
			_close_in(B, e, t)
			return {p = "special", dmg = 0, label = "Calls his guard", what = "revenant" if low else "monk", n = 2}
		# the widowed Queen
		"gambit":
			_seek(B, e, func(): return float(_worth(B, e, _star(e))))
			return {p = "zone", dmg = 8 + 2 * hard, cells = _star(e), label = "Queen's gambit"}
		"mourning":
			_close_in(B, e, t)
			var who: Dictionary = E.crew(B)[0]
			for m in E.crew(B):
				if m.hp > who.hp:
					who = m
			return {p = "hunt", dmg = 9 + 2 * hard, r = 5, mark = who.id, label = "In mourning: follows %s within 5 tiles" % who.name}
		"embrace":
			ring.call(1)
			return {p = "zone", dmg = 9 + 2 * hard, cells = _ring(e, 1), drain = 2.0, label = "Embrace: heals twice what she takes"}
		"roses":
			_close_in(B, e, t)
			var cells := []
			for u in E.crew(B):
				_merge(cells, [[u.x, u.y], [u.x + 1, u.y + 1], [u.x - 1, u.y - 1], [u.x + 1, u.y - 1], [u.x - 1, u.y + 1]].filter(func(c): return E.inb(c[0], c[1])))
			return {p = "zone", dmg = 7 + hard, cells = cells, curse = 1, label = "Black roses: Curse +1 if hit"}
		"suitors":
			_keep_away(B, e)
			E.guard(B, e, 12)
			return {p = "special", dmg = 0, label = "Calls 2 suitors", what = ["gaoler", "executioner" if low else "leech"], n = 2}
	return {p = "special", dmg = 0, label = "Waits", what = "", n = 0}

static func _block(e: Dictionary) -> Array:
	return _cells(func(x, y): return E.covers(e, x, y))

static func _lanes(e: Dictionary) -> Array:
	return _cells(func(x, y):
		var o := _off(e, x, y)
		return (o.x == 0) != (o.y == 0))

static func _star(e: Dictionary) -> Array:
	return _cells(func(x, y):
		var o := _off(e, x, y)
		return o != Vector2i.ZERO and (o.x == 0 or o.y == 0 or o.x == o.y))

# ---------- things that are not simply damage
static func _call(B: Dictionary, e: Dictionary, what, n: int) -> void:
	for i in n:
		if E.foes(B).size() >= 9:
			break
		var p := E.nearest_free(B, e.x - 1, e.y)
		if not p.is_empty():
			E.plan(B, E.spawn_foe(B, what[i % what.size()] if what is Array else what, p[0], p[1]), B.round + 1)

static func special(B: Dictionary, e: Dictionary, it: Dictionary) -> void:
	match str(it.what):
		"ritual":
			Rooms.chant(B, e)
			return
		"kneel":
			for u in E.crew(B):
				E.pull(B, u, e, 2, e)
			var near := E.live(B).filter(func(u): return u.id != e.id and E.dist(u, e) <= 1)
			E.fx(B, {t = "attack", id = e.id, p = "kneel", cells = near.map(func(u): return [u.x, u.y])})
			for u in near:
				E.damage(B, u, mini(it.dmg, LID) if u.side == "coffin" else it.dmg, {foe = e, tag = "foe"})
			return
		"drum":
			E.fx(B, {t = "attack", id = e.id, p = "drum", cells = []})
			for f in E.foes(B):
				if f.id != e.id:
					f.numb -= 2
					E.guard(B, f, 2)
			return
		"bless":
			E.fx(B, {t = "attack", id = e.id, p = "bless", cells = []})
			for f in E.foes(B):
				if f.id != e.id:
					E.heal(B, f, 5)
			return
		"whinny":
			E.fx(B, {t = "attack", id = e.id, p = "kneel", cells = []})
			for u in E.crew(B):
				if E.dist(u, e) <= 4 and u.vigor > 0:
					u.vigor -= 1
					E.fx(B, {t = "say", id = u.id, s = "Vigor -1"})
			return
	E.fx(B, {t = "attack", id = e.id, p = "call", cells = []})
	_call(B, e, it.what, it.n)
	if it.has("curse"):
		for u in E.crew(B):
			E.curse(B, u, it.curse)

## What an attack does besides damage. `took` is the HP it cost its victims.
static func after(B: Dictionary, e: Dictionary, it: Dictionary, hit: Array, took: int) -> void:
	if took > 0 and (it.has("drain") or DATA[e.kind].has("drain")):
		E.heal(B, e, int(took * it.get("drain", 1.0)))
	match e.kind:
		"censer":
			for c in hit:
				E.set_tile(B, c[0], c[1], "water")
		"warden":
			for f in E.foes_near(B, e, 1):
				E.guard(B, f, 3)
	if it.has("leave"):
		var pits: int = B.tiles.count("pit")
		var n: int = it.spots
		for c in E.shuffle(B, hit):
			if n <= 0 or (it.leave == "pit" and pits >= 9):
				break
			if it.leave == "pit" and (not E.open_at(B, c[0], c[1]) or E.fallen_at(B, c[0], c[1]) != null or B.items.any(func(i): return i.x == c[0] and i.y == c[1])):
				continue
			E.set_tile(B, c[0], c[1], it.leave)
			pits += 1
			n -= 1

static func on_death(B: Dictionary, t: Dictionary, c: Dictionary) -> void:
	if t.kind == "bloater":
		E.fx(B, {t = "attack", id = t.id, p = "pop", cells = E.plus(t.x, t.y)})
		for u in E.live(B):
			if u.id != t.id and E.dist(u, t) <= 1:
				E.damage(B, u, 3, {src = c.src if not E.is_friend(u) else null, tag = "burst"})
	if t.get("gift", "") == "volatile":
		E.fx(B, {t = "attack", id = t.id, p = "pop", cells = E.plus(t.x, t.y)})
		for u in E.live(B):
			if u.id != t.id and E.dist(u, t) <= 1:
				E.damage(B, u, 4, {src = c.src if not E.is_friend(u) else null, tag = "burst"})
	for kind in t.get("loot", []):
		var p := E.nearest_free(B, t.x, t.y)
		if not p.is_empty():
			B.items.append({x = p[0], y = p[1], kind = kind, t = 3})
