class_name Rooms
extends RefCounted
## What makes one fight different from the next: what the crew has to do (B.goal) and what the room does (B.hazard).

const GOALS := {
	"haul": {name = "Reach the Door", short = "Carry the coffin onto the lit doorway", text = "Get the coffin onto the lit doorway and the fight is over. Foes keep coming, so do not wait for them all. Anyone beside the coffin can carry it 1 tile for 1 Vigor."},
	"hold": {name = "Hold Out", short = "Last until the end of round 5", text = "Still be standing when round 5 ends. The water takes another column every round, so carry the coffin away from it."},
	"ritual": {name = "Stop the Ritual", short = "Break the altar before the count runs out", text = "Break the altar and the rest run. If the count runs out, everyone gains 2 Curse and something Crowned climbs out."},
	"rescue": {name = "Open the Cage", short = "Free the prisoner, then win the fight", text = "Foes want what is in the cage. Break the lock from beside it for 1 Vigor, or smash it open. Whoever is inside fights for you, and can join the crew if they live."},
}

const HAZARDS := {
	"urns": {name = "Corpse gas", short = "Urns burst when broken"},
	"crumble": {name = "Rotten floor", short = "Cracked tiles fall when the round ends"},
	"bell": {name = "Loose bell", short = "The bell swings down its lane"},
}

const HOLD := 5
const COUNT := 4 # rounds until a ritual is finished

## What a bursting urn or the bell does to a foe. Friends always take 3, the coffin 2.
static func force(B: Dictionary) -> int:
	return 4 + 3 * int(B.region)

static func _hurt(B: Dictionary, u: Dictionary, src = null) -> void:
	if E.is_friend(u):
		E.damage(B, u, 2 if u.side == "coffin" else 3, {tag = "foe"})
	else:
		E.damage(B, u, force(B), {src = src, tag = "room"})

# ---------- setting the room up
static func furnish(B: Dictionary, o: Dictionary, cx: int, cy: int) -> void:
	match B.goal.kind:
		"haul":
			var y := E.rint(B, 0, E.H - 2)
			B.goal.exit = [[E.W - 1, y], [E.W - 1, y + 1]]
			# a way through that no pit or bone pile can close
			for x in range(cx, E.W):
				_clear(B, x, cy)
			for j in range(mini(cy, y), maxi(cy, y + 1) + 1):
				_clear(B, E.W - 1, j)
		"ritual":
			B.goal.left = COUNT
			var p := _spot(B, E.W - 2, E.W - 1)
			if not p.is_empty():
				var a := E.spawn_foe(B, "altar", p[0], p[1])
				a.hp = [18, 44, 80][B.region]
				a.max = a.hp
		"rescue":
			B.goal.who = o.who
			var p := _spot(B, cx + 3, E.W - 2)
			if not p.is_empty():
				var hp: int = [9, 14, 20][B.region]
				E.spawn(B, "prop", "cage", p[0], p[1], {hp = hp, max = hp, anchored = true, name = "A cage"})
	var kind: String = o.get("hazard", "")
	B.hazard = {kind = kind}
	match kind:
		"urns":
			for i in E.rint(B, 2, 3):
				var p := _spot(B, cx + 2, E.W - 1)
				if not p.is_empty():
					E.spawn(B, "prop", "urn", p[0], p[1], {hp = 2, max = 2, name = "Bloated urn"})
		"crumble":
			B.hazard.left = 3
		"bell":
			B.hazard.next = 2

## Called once everyone is standing where they start.
static func settle(B: Dictionary) -> void:
	match B.hazard.get("kind", ""):
		"crumble": _crack(B)
		"bell": _aim_bell(B)

static func _clear(B: Dictionary, x: int, y: int) -> void:
	if E.tile(B, x, y) in ["rock", "pit"]:
		B.tiles[y * E.W + x] = "floor"

static func _spot(B: Dictionary, x0: int, x1: int) -> Array:
	for i in 60:
		var x := E.rint(B, mini(x0, x1), x1)
		var y := E.rint(B, 0, E.H - 1)
		if E.open_at(B, x, y) and not E.is_exit(B, x, y):
			return [x, y]
	return []

# ---------- goals
static func done(B: Dictionary) -> bool:
	var g: Dictionary = B.get("goal", {})
	match g.get("kind", ""):
		"haul":
			return E.is_exit(B, E.coffin(B).x, E.coffin(B).y)
		"hold":
			return B.round > HOLD
		"ritual":
			return not g.has("late") and not E.foes(B).any(func(f): return f.kind == "altar")
	return false

## One more round of the ritual, on the altar's turn.
static func chant(B: Dictionary, e: Dictionary) -> void:
	B.goal.left -= 1
	E.fx(B, {t = "attack", id = e.id, p = "bless", cells = []})
	if B.goal.left > 0:
		return
	B.goal.late = true
	e.dead = true
	e.hp = 0
	E.fx(B, {t = "die", id = e.id})
	for u in E.crew(B):
		E.curse(B, u, 2)
	var pool: Array = Foes.ZONES[B.region].filter(func(k): return k != "widow" and k != "robber")
	var f := E.spawn_foe(B, E.pick(B, pool), e.x, e.y, true, E.pick(B, Foes.TRAITS.keys()))
	E.plan(B, f, B.round + 1)

## The line under the turn order: what to do, and how it is going.
static func status(B: Dictionary) -> String:
	var g: Dictionary = B.get("goal", {})
	match g.get("kind", ""):
		"haul": return "Carry the coffin onto the lit doorway"
		"hold":
			var n: int = HOLD - B.round + 1
			return "Hold out: %s" % ("this is the last round" if n <= 1 else "%d rounds to go" % n)
		"ritual":
			if g.has("late"): return "Too late. Kill what came through"
			return "Break the altar: %d round%s left" % [g.left, "" if g.left == 1 else "s"]
		"rescue":
			if E.cage(B) != null: return "Free the prisoner, then win the fight"
			var guest = B.units.filter(func(u): return u.side == "crew" and u.ci == -1)
			return "Win the fight" if guest.is_empty() else ("Win, and keep %s alive" % guest[0].name if E.alive(guest[0]) else "Win the fight")
	return ""

# ---------- hazards
## Between rounds the room has its turn.
static func turn_over(B: Dictionary) -> void:
	var z: Dictionary = B.get("hazard", {})
	match z.get("kind", ""):
		"crumble":
			_collapse(B)
			if z.left > 0:
				_crack(B)
		"bell":
			if B.round >= z.next:
				_swing(B)
				z.next = B.round + 2
				_aim_bell(B)

static func _crack(B: Dictionary) -> void:
	B.hazard.left -= 1
	var from: int = B.flood + (1 if B.goal.kind == "hold" else 0)
	for i in 2 + int(B.region > 0):
		for tries in 30:
			var x := E.rint(B, mini(from, E.W - 3), E.W - 1)
			var y := E.rint(B, 0, E.H - 1)
			if E.tile(B, x, y) == "floor" and E.open_at(B, x, y) and E.fallen_at(B, x, y) == null:
				E.set_tile(B, x, y, "crack")
				break

static func _collapse(B: Dictionary) -> void:
	for i in B.tiles.size():
		if B.tiles[i] != "crack":
			continue
		var x: int = i % E.W
		var y: int = i / E.W
		if E.fallen_at(B, x, y) != null:
			continue
		B.items = B.items.filter(func(q): return q.x != x or q.y != y)
		E.set_tile(B, x, y, "pit")
		var u = E.unit_at(B, x, y)
		if u == null or u.fly or u.size > 1:
			continue
		if E.is_friend(u):
			var p := E.nearest_free(B, x, y)
			if not p.is_empty():
				u.x = p[0]
				u.y = p[1]
				E.fx(B, {t = "move", how = "leap", id = u.id, x = u.x, y = u.y})
			E.fx(B, {t = "say", id = u.id, s = "The floor goes!"})
			E.damage(B, u, 2 if u.side == "coffin" else 4, {tag = "fall"})
		else:
			E.fx(B, {t = "fall", id = u.id, x = x, y = y})
			E.trigger(B, "fell", {t = u, src = null})
			E.die(B, u, {tag = "fall"})

## The tiles of the lane the bell will swing down next, in the order it reaches them.
static func lane(B: Dictionary) -> Array:
	var z: Dictionary = B.get("hazard", {})
	if z.get("kind", "") != "bell" or not z.has("at"):
		return []
	var out := []
	for i in (E.W if z.row else E.H):
		out.append([i, z.at] if z.row else [z.at, i])
	if z.way < 0:
		out.reverse()
	return out

static func _aim_bell(B: Dictionary) -> void:
	var all := E.live(B)
	var u: Dictionary = E.pick(B, all)
	B.hazard.row = E.rnd(B) < 0.5
	B.hazard.at = u.y if B.hazard.row else u.x
	B.hazard.way = 1 if E.rnd(B) < 0.5 else -1

static func _swing(B: Dictionary) -> void:
	var cells := lane(B)
	var d := [B.hazard.way, 0] if B.hazard.row else [0, B.hazard.way]
	E.fx(B, {t = "bell", cells = cells})
	var hit := E.units_in(B, cells)
	hit.reverse() # the far end first, so nobody is knocked into someone about to be hit
	for u in hit:
		if E.alive(u):
			_hurt(B, u)
			E.shove(B, u, d[0], d[1], 1, null)

## How little a foe wants to stand here when the round ends.
static func fear(B: Dictionary, e: Dictionary, x: int, y: int) -> float:
	var z: Dictionary = B.get("hazard", {})
	if z.is_empty() or z.get("kind", "") == "":
		return 0.0
	if E.tile(B, x, y) == "crack" and not e.fly:
		return 5.0
	if z.kind == "bell" and z.has("at") and (y if z.row else x) == z.at and z.next == B.round + 1:
		return 3.0
	return 0.0

static func on_death(B: Dictionary, t: Dictionary, c: Dictionary) -> void:
	if t.kind == "urn" and c.get("tag", "") != "fall":
		E.fx(B, {t = "attack", id = t.id, p = "pop", cells = Skills.square(t.x, t.y)})
		for u in E.around8(B, t.x, t.y):
			_hurt(B, u, c.get("src"))
	elif t.kind == "cage" and c.get("src") != null and c.src.side == "crew":
		t.dead = false
		E.set_free(B, t)
