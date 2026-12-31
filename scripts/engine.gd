class_name E
extends RefCounted
## Battle rules. No nodes, no drawing: a battle is one plain Dictionary (B), so it can be
## copied for hover previews, saved mid-fight, and played headlessly by tools/sim.gd.
## Visual events are queued in B.fx for the battle screen to play back.

const W := 8
const H := 6
const DIRS := [[1, 0], [-1, 0], [0, 1], [0, -1]]
const VIGOR := 2
const CURSE_MAX := 10

# ---------- randomness (the seed lives in the data, so saves replay identically)
static func rnd(o: Dictionary) -> float:
	o.seed = (int(o.seed) * 1103515245 + 12345) & 0x7fffffff
	return float((o.seed >> 8) & 0x3fffff) / 4194304.0

static func rint(o: Dictionary, a: int, b: int) -> int:
	return a + int(rnd(o) * (b - a + 1))

static func pick(o: Dictionary, arr: Array):
	return arr[int(rnd(o) * arr.size())]

static func shuffle(o: Dictionary, arr: Array) -> Array:
	var a := arr.duplicate()
	for i in range(a.size() - 1, 0, -1):
		var j := int(rnd(o) * (i + 1))
		var t = a[i]
		a[i] = a[j]
		a[j] = t
	return a

# ---------- board queries
static func inb(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < W and y < H

static func tile(B: Dictionary, x: int, y: int) -> String:
	return B.tiles[y * W + x] if inb(x, y) else "edge"

static func set_tile(B: Dictionary, x: int, y: int, t: String) -> void:
	if not inb(x, y):
		return
	var cur := tile(B, x, y)
	if cur in ["rock", "pit", t]:
		return
	B.tiles[y * W + x] = t
	fx(B, {t = "tile", x = x, y = y, to = t})

static func fx(B: Dictionary, e: Dictionary) -> void:
	if B.fx != null:
		B.fx.append(e)

static func alive(u) -> bool:
	return u != null and not u.dead and not u.down

static func live(B: Dictionary) -> Array:
	return B.units.filter(func(u): return alive(u))

static func crew(B: Dictionary) -> Array:
	return B.units.filter(func(u): return u.side == "crew" and alive(u))

static func foes(B: Dictionary) -> Array:
	return B.units.filter(func(u): return u.side == "foe" and alive(u))

static func coffin(B: Dictionary) -> Dictionary:
	return B.units[0]

static func by_id(B: Dictionary, id: int):
	for u in B.units:
		if u.id == id:
			return u
	return null

static func covers(u: Dictionary, x: int, y: int) -> bool:
	return x >= u.x and y >= u.y and x < u.x + u.size and y < u.y + u.size

static func unit_at(B: Dictionary, x: int, y: int, except := -1):
	for u in B.units:
		if u.id != except and not u.dead and not u.down and covers(u, x, y):
			return u
	return null

static func dist(a: Dictionary, b: Dictionary) -> int:
	var dx := maxi(maxi(b.x - (a.x + a.size - 1), a.x - (b.x + b.size - 1)), 0)
	var dy := maxi(maxi(b.y - (a.y + a.size - 1), a.y - (b.y + b.size - 1)), 0)
	return dx + dy

static func is_friend(u: Dictionary) -> bool:
	return u.side == "crew" or u.side == "coffin"

static func foes_near(B: Dictionary, u: Dictionary, r: int) -> Array:
	return foes(B).filter(func(f): return f.id != u.id and dist(u, f) <= r)

static func around8(B: Dictionary, x: int, y: int) -> Array:
	return live(B).filter(func(o):
		var dx := maxi(maxi(o.x - x, x - (o.x + o.size - 1)), 0)
		var dy := maxi(maxi(o.y - y, y - (o.y + o.size - 1)), 0)
		return maxi(dx, dy) == 1)

static func plus(x: int, y: int) -> Array:
	return [[x, y], [x + 1, y], [x - 1, y], [x, y + 1], [x, y - 1]].filter(func(c): return inb(c[0], c[1]))

static func units_in(B: Dictionary, cells: Array) -> Array:
	var out := []
	var ids := {}
	for c in cells:
		var u = unit_at(B, c[0], c[1])
		if u != null and not ids.has(u.id):
			ids[u.id] = true
			out.append(u)
	return out

static func open_at(B: Dictionary, x: int, y: int, except := -1) -> bool:
	return inb(x, y) and not (tile(B, x, y) in ["rock", "pit"]) and unit_at(B, x, y, except) == null

static func in_water(B: Dictionary, u: Dictionary) -> bool:
	for i in u.size:
		for j in u.size:
			if tile(B, u.x + i, u.y + j) == "water":
				return true
	return false

static func has(u: Dictionary, id: String) -> bool:
	return u.skills.has(id) or u.hexes.has(id) or u.race == id

static func crew_has(B: Dictionary, id: String) -> bool:
	for u in B.units:
		if u.side == "crew" and not u.down and has(u, id):
			return true
	return false

## Which way a skill has evolved on whoever in the crew has it: -1 if nobody does.
static func crew_path(B: Dictionary, id: String) -> int:
	var best := -1
	for u in B.units:
		if u.side == "crew" and not u.down and has(u, id):
			best = maxi(best, Skills.path(u, id))
	return best

static func relic(B: Dictionary, id: String) -> bool:
	return B.relics.has(id)

static func is_wet(B: Dictionary, u: Dictionary) -> bool:
	return in_water(B, u) or u.soaked > 0 or (u.chained and crew_has(B, "conductor"))

# ---------- hooks: skills, hexes, races and loot all listen here (see hooks.gd)
static func trigger(B: Dictionary, ev: String, c: Dictionary) -> Dictionary:
	if B.depth > 14:
		return c
	B.depth += 1
	for u in B.units.duplicate():
		if u.side != "crew" or u.down:
			continue
		for id in u.skills:
			Hooks.run(ev, id, B, c, u)
		for id in u.hexes:
			Hooks.run(ev, id, B, c, u)
		Hooks.run(ev, u.race, B, c, u)
		for id in u.get("quirks", []):
			Folk.run(ev, id, B, c, u)
	for q in B.get("bonds", []):
		Folk.pair(ev, q, B, c)
	for id in B.relics:
		Hooks.run_relic(ev, id, B, c)
	B.depth -= 1
	return c

# ---------- core verbs
static func damage(B: Dictionary, t: Dictionary, n: float, o := {}) -> int:
	if not alive(t) or n <= 0:
		return 0
	var c := {t = t, n = n, src = o.get("src"), tag = o.get("tag", "hit"), echo = o.get("echo", false), foe = o.get("foe"), over = 0, lost = 0, blocked = 0}
	trigger(B, "mod", c)
	t = c.t
	if not alive(t):
		return 0
	var amt := int(round(c.n))
	var raw: bool = c.tag == "sin"
	if not raw and t.armor > 0:
		amt = maxi(1, amt - t.armor)
	if amt <= 0:
		return 0
	var blocked := 0
	if not raw and t.guard > 0:
		blocked = mini(t.guard, amt)
		t.guard -= blocked
	var lost := mini(t.hp, amt - blocked)
	if t.kind == "king":
		if t.fresh.has("rising"):
			lost = 0
		elif not B.once.has("king") and (t.hp - lost) * 2 <= t.max:
			# second wind: he stops at half, shrugs everything off, and cannot be hurt until his next turn
			B.once.king = true
			t.fresh.rising = true
			lost = maxi(0, t.hp - t.max / 2)
			t.sin = 0
			t.chained = false
			fx(B, {t = "say", id = t.id, s = "Is that all?"})
	c.over = amt - blocked - t.hp
	t.hp -= lost
	c.n = amt
	c.lost = lost
	c.blocked = blocked
	fx(B, {t = "dmg", id = t.id, n = lost, blocked = blocked, tag = c.tag, hp = t.hp, guard = t.guard})
	if c.src != null and c.src.side == "crew" and t.side == "foe":
		B.stats[c.src.ci] = B.stats.get(c.src.ci, 0) + lost
		B.best = maxi(B.best, lost)
	if t.side == "crew" and lost >= 3:
		curse(B, t, 1)
	if t.cls == "knight":
		grit(B, t, 1)
	trigger(B, "hurt", c)
	if t.chained and not c.echo and t.side == "foe":
		var ag := crew_path(B, "agony")
		var e := amt + (2 if ag == 2 else 0) if ag >= 0 else int(ceil(amt * 0.5))
		for f in foes(B):
			if f.id != t.id and f.chained:
				fx(B, {t = "chain", a = t.id, b = f.id})
				damage(B, f, e, {src = c.src, tag = "chain", echo = true})
	if t.hp <= 0 and not t.dead and not t.down:
		die(B, t, c)
	return lost

static func die(B: Dictionary, t: Dictionary, c := {}) -> void:
	if t.side == "crew":
		var s := trigger(B, "fallen", {t = t, saved = 0})
		if s.saved > 0:
			t.hp = s.saved
			fx(B, {t = "heal", id = t.id, n = t.hp, hp = t.hp})
			fx(B, {t = "say", id = t.id, s = "Not yet!"})
			return
		t.down = true
		t.hp = 0
		t.guard = 0
		t.fell = true
		fx(B, {t = "die", id = t.id})
		curse(B, t, 3)
		for m in crew(B):
			curse(B, m, 1)
		return
	if t.get("gift", "") == "restless" and not t.get("rose", false) and c.get("tag", "") != "fall":
		t.rose = true
		t.hp = t.max / 2
		t.sin = 0
		fx(B, {t = "heal", id = t.id, n = t.hp, hp = t.hp})
		fx(B, {t = "say", id = t.id, s = "Gets back up"})
		return
	if t.side == "foe":
		Folk.rescued(B, t, c.get("src"))
	t.dead = true
	t.hp = 0
	t.intent = null
	fx(B, {t = "die", id = t.id})
	Rooms.on_death(B, t, c)
	if t.side == "foe":
		B.kills += 1
		var k := {t = t, src = c.get("src"), tag = c.get("tag", ""), over = c.get("over", 9)}
		trigger(B, "kill", k)
		Foes.on_death(B, t, k)

static func heal(B: Dictionary, t: Dictionary, n: int) -> int:
	if not alive(t):
		return 0
	if has(t, "coldblood"):
		n = int(ceil(n / 2.0))
	var g := mini(n, t.max - t.hp)
	if g > 0:
		t.hp += g
		fx(B, {t = "heal", id = t.id, n = g, hp = t.hp})
	return g

static func guard(B: Dictionary, t: Dictionary, n: int) -> void:
	if alive(t) and n > 0:
		t.guard += n
		if t.side == "coffin":
			t.fresh.given = t.fresh.get("given", 0) + n
		fx(B, {t = "guard", id = t.id, n = n, guard = t.guard})

static func curse(B: Dictionary, t: Dictionary, n: int) -> void:
	if t.side == "crew":
		t.curse = maxi(0, t.curse + n)
		if n > 0:
			fx(B, {t = "say", id = t.id, s = "Curse +%d" % n})

static func vigor(B: Dictionary, t: Dictionary, n: int) -> void:
	if alive(t) and t.side == "crew":
		t.vigor += n
		fx(B, {t = "say", id = t.id, s = "Vigor +%d" % n})

static func grit(B: Dictionary, t: Dictionary, n: int) -> void:
	if not alive(t) or t.cls != "knight":
		return
	var cap := 99 if has(t, "bottomless") else 6
	var was: int = t.grit
	t.grit = mini(cap, was + n)
	if t.grit > was:
		trigger(B, "grit", {t = t, n = t.grit - was})

static func spend_grit(B: Dictionary, u: Dictionary) -> int:
	var p: int = u.grit
	u.grit = p / 2 if has(u, "bottomless") else 0
	if p > 0:
		trigger(B, "spent", {u = u, n = p})
	return p

static func sin_(B: Dictionary, t: Dictionary, n: int, src = null) -> void:
	if not alive(t) or t.side != "foe" or n <= 0:
		return
	var c := trigger(B, "sin", {t = t, n = n, src = src})
	t.sin += c.n
	fx(B, {t = "say", id = t.id, s = "Sin +%d" % c.n})

static func chain_up(B: Dictionary, t: Dictionary) -> void:
	if alive(t) and t.side == "foe" and not t.chained:
		t.chained = true
		fx(B, {t = "say", id = t.id, s = "Chained"})

static func soak(t: Dictionary, n := 2) -> void:
	t.soaked = maxi(t.soaked, n)

static func stun(B: Dictionary, t: Dictionary) -> void:
	if not alive(t) or t.side != "foe":
		return
	if t.boss:
		damage(B, t, 3)
		return
	if t.stun == 0:
		fx(B, {t = "say", id = t.id, s = "Stunned"})
	t.stun = 1

static func bump(B: Dictionary, a: Dictionary, b, src) -> void:
	var c := trigger(B, "bump", {a = a, b = b, src = src, n = 2})
	fx(B, {t = "bump", id = a.id})
	for u in [a, b]:
		if u != null and alive(u):
			if is_friend(u):
				damage(B, u, 1, {tag = "bump"})
				if src != null:
					Folk.note(B, src, u, -1)
			else:
				damage(B, u, c.n, {src = src, tag = "bump"})
	trigger(B, "bumped", c)

## Shove u by (dx, dy) up to n tiles. Returns how far it moved.
static func shove(B: Dictionary, u: Dictionary, dx: int, dy: int, n: int, src, stop_at := -1) -> int:
	if not alive(u) or (dx == 0 and dy == 0):
		return 0
	if u.side == "crew" and src != null and src.side == "foe" and (has(u, "stout") or has(u, "dwarf")):
		return 0
	if u.anchored:
		bump(B, u, null, src)
		return 0
	var moved := 0
	for i in n:
		if not alive(u):
			break
		var nx: int = u.x + dx
		var ny: int = u.y + dy
		var tl := tile(B, nx, ny)
		var o = unit_at(B, nx, ny, u.id)
		if o != null and o.id == stop_at:
			break
		if tl == "edge" or tl == "rock" or o != null:
			bump(B, u, o, src)
			break
		if tl == "pit" and not u.fly:
			if u.side == "coffin":
				bump(B, u, null, src)
				break
			if u.side == "crew":
				fx(B, {t = "say", id = u.id, s = "Hangs on!"})
				damage(B, u, 4, {tag = "fall"})
				break
			u.x = nx
			u.y = ny
			moved += 1
			fx(B, {t = "fall", id = u.id, x = nx, y = ny})
			if src != null and src.side == "crew":
				B.stats[src.ci] = B.stats.get(src.ci, 0) + u.hp
			trigger(B, "fell", {t = u, src = src})
			die(B, u, {src = src, tag = "fall"})
			return moved
		u.x = nx
		u.y = ny
		moved += 1
		fx(B, {t = "move", how = "shove", id = u.id, x = nx, y = ny})
	if moved > 0 and alive(u):
		trigger(B, "shoved", {t = u, n = moved, src = src})
	return moved

static func toward(u: Dictionary, to: Dictionary) -> Array:
	var dx: int = clampi(u.x, to.x, to.x + to.size - 1) - u.x
	var dy: int = clampi(u.y, to.y, to.y + to.size - 1) - u.y
	return [signi(dx), 0] if absi(dx) >= absi(dy) else [0, signi(dy)]

static func pull(B: Dictionary, u: Dictionary, to: Dictionary, n: int, src) -> int:
	var moved := 0
	for i in n:
		if not alive(u) or dist(u, to) <= 1:
			break
		var d := toward(u, to)
		var m := shove(B, u, d[0], d[1], 1, src, to.id)
		if m == 0:
			break
		moved += m
	return moved

## Shock hits a target, then arcs between Wet foes standing within 2 tiles of each other.
static func shock(B: Dictionary, t: Dictionary, n: int, src) -> int:
	var list := [t]
	if is_wet(B, t):
		var pool := foes(B).filter(func(f): return f.id != t.id and is_wet(B, f))
		var cond := crew_has(B, "conductor")
		var i := 0
		while i < list.size():
			for f in pool.duplicate():
				if dist(list[i], f) <= 2 or (cond and f.chained and list[i].chained):
					list.append(f)
					pool = pool.filter(func(q): return q.id != f.id)
			i += 1
	var c := trigger(B, "shock", {t = t, n = n, src = src, list = list})
	var forked := crew_path(B, "forked")
	for i in list.size():
		var from: int = list[i - 1].id if i > 0 else (src.id if src != null else list[i].id)
		fx(B, {t = "zap", a = from, b = list[i].id, arc = i > 0})
		damage(B, list[i], c.n + (0 if forked < 0 else (i * (2 if forked == 1 else 1) + (list.size() - 1 if forked == 2 and i == 0 else 0))), {src = src, tag = "shock"})
	trigger(B, "shocked", {list = list, src = src})
	return list.size()

# ---------- spawning
static func spawn(B: Dictionary, side: String, kind: String, x: int, y: int, extra := {}) -> Dictionary:
	B.uid += 1
	var u := {id = B.uid, side = side, kind = kind, x = x, y = y, size = 1, hp = 1, max = 1, guard = 0, armor = 0, sin = 0, chained = false, soaked = 0, stun = 0,
		numb = 0, dead = false, down = false, fell = false, fly = false, anchored = false, boss = false, elite = false, intent = null,
		cls = "", ci = -1, race = "", name = "", skills = [], hexes = [], grit = 0, vigor = 0, curse = 0, move = 0, speed = 0, moved = false, used = [], fresh = {}, owner = -1, up = {}, quirks = []}
	u.merge(extra, true)
	B.units.append(u)
	fx(B, {t = "spawn", u = u.duplicate(true)})
	return u

static func stone(B: Dictionary, x: int, y: int, hp := 3) -> void:
	spawn(B, "prop", "stone", x, y, {hp = hp, max = hp, name = "Gravestone"})

static func cage(B: Dictionary):
	for u in B.units:
		if u.kind == "cage" and not u.dead:
			return u
	return null

static func is_exit(B: Dictionary, x: int, y: int) -> bool:
	return B.get("goal", {}).get("exit", []).any(func(c): return c[0] == x and c[1] == y)

## The cage opens and whoever was in it fights for the crew. `ci` -1 marks a guest.
static func set_free(B: Dictionary, box: Dictionary) -> void:
	if box.dead:
		return
	box.dead = true
	fx(B, {t = "die", id = box.id})
	var c: Dictionary = B.goal.who
	var g := spawn(B, "crew", c.cls, box.x, box.y, {cls = c.cls, ci = -1, name = c.name, race = c.race, hp = c.hp, max = c.max, skills = c.skills.duplicate(), up = c.up.duplicate(), quirks = c.get("quirks", []).duplicate(), move = Run.move_of(c), speed = Run.speed_of(c), vigor = VIGOR})
	fx(B, {t = "say", id = g.id, s = "Free!"})
	guard(B, g, 3)
	B.order.insert(B.turn + 1, g.id)

static func spawn_foe(B: Dictionary, kind: String, x: int, y: int, elite := false, gift_ := "") -> Dictionary:
	var d: Dictionary = Foes.DATA[kind]
	var hp: int = d.hp
	var named: bool = d.get("elite", false)
	if elite and not named:
		hp = int(round(hp * 1.8))
	hp = int(round(hp * [1.0, 1.15, 1.3][B.region] * Legacy.toughness(B.get("terms", 0), d.get("boss", false)))) # crews that evolve their skills need more to chew on
	return spawn(B, "foe", kind, x, y, {hp = hp, max = hp, armor = d.get("armor", 0) + (2 if gift_ == "plated" else 0), gift = gift_, fly = d.get("fly", false), size = d.get("size", 1),
		boss = d.get("boss", false), anchored = d.get("anchored", false), elite = elite or named, name = d.name, speed = d.speed + (3 if gift_ == "swift" else 0)})

static func nearest_free(B: Dictionary, x: int, y: int) -> Array:
	for r in 12:
		for j in H:
			for i in W:
				if absi(i - x) + absi(j - y) == r and open_at(B, i, j):
					return [i, j]
	return []

# ---------- movement
## `came` is filled with the tile each tile was reached from, for route().
static func reach(B: Dictionary, u: Dictionary, pts: int, came := {}) -> Array:
	var seen := {u.y * W + u.x: true}
	var q := [[u.x, u.y, 0]]
	var out := [[u.x, u.y, 0]]
	var pass_through: bool = u.side == "crew" and has(u, "ghostlegs")
	while not q.is_empty():
		var c: Array = q.pop_front()
		if c[2] >= pts:
			continue
		if u.size > 1:
			for d in DIRS:
				var bx: int = c[0] + d[0]
				var by: int = c[1] + d[1]
				if not seen.has(by * W + bx) and fits(B, u, bx, by):
					seen[by * W + bx] = true
					came[by * W + bx] = c[1] * W + c[0]
					q.append([bx, by, c[2] + 1])
					out.append([bx, by, c[2] + 1])
			continue
		for d in DIRS:
			var nx: int = c[0] + d[0]
			var ny: int = c[1] + d[1]
			var k := ny * W + nx
			if not inb(nx, ny) or seen.has(k):
				continue
			var tl := tile(B, nx, ny)
			var solid := tl == "rock" or tl == "pit"
			if solid and not u.fly:
				continue
			var o = unit_at(B, nx, ny, u.id)
			if o != null and not u.fly and not pass_through and o.side != u.side:
				continue
			seen[k] = true
			came[k] = c[1] * W + c[0]
			q.append([nx, ny, c[2] + 1])
			if o == null and not solid:
				out.append([nx, ny, c[2] + 1])
	return out

## Room for something big. Bone piles do not stop it.
static func fits(B: Dictionary, u: Dictionary, x: int, y: int) -> bool:
	for i in u.size:
		for j in u.size:
			if not inb(x + i, y + j) or tile(B, x + i, y + j) == "pit" or unit_at(B, x + i, y + j, u.id) != null:
				return false
	return true

static func _trample(B: Dictionary, u: Dictionary, x: int, y: int) -> void:
	for i in u.size:
		for j in u.size:
			if tile(B, x + i, y + j) == "rock":
				B.tiles[(y + j) * W + x + i] = "floor"
				fx(B, {t = "tile", x = x + i, y = y + j, to = "floor"})

## The tiles walked through to get to (x, y), for the screen to show.
static func route(B: Dictionary, u: Dictionary, pts: int, x: int, y: int) -> Array:
	var came := {}
	reach(B, u, pts, came)
	var out := []
	var k := y * W + x
	while came.has(k):
		out.push_front([k % W, k / W])
		k = came[k]
	return out

static func walk(B: Dictionary, u: Dictionary, pts: int, x: int, y: int) -> void:
	var path := route(B, u, pts, x, y) if B.fx != null or u.size > 1 else []
	u.x = x
	u.y = y
	fx(B, {t = "move", how = "walk", id = u.id, x = x, y = y, path = path})
	if u.size > 1:
		for c in path:
			_trample(B, u, c[0], c[1])

static func move_crew(B: Dictionary, u: Dictionary, x: int, y: int) -> bool:
	if not alive(u) or u.moved:
		return false
	for c in reach(B, u, u.move):
		if c[0] == x and c[1] == y:
			walk(B, u, u.move, x, y)
			u.moved = true
			grab(B, u)
			return true
	return false

static func grab(B: Dictionary, u: Dictionary) -> void:
	for i in B.items.size():
		var it: Dictionary = B.items[i]
		if it.x == u.x and it.y == u.y:
			B.items.remove_at(i)
			B.haul.append(it.kind)
			fx(B, {t = "grab", x = it.x, y = it.y})
			fx(B, {t = "say", id = u.id, s = Data.CRATES[it.kind]})
			trigger(B, "grab", {u = u})
			if it.kind == "tonic":
				for m in crew(B):
					heal(B, m, 3)
			return

# ---------- crew skills
static func srange(u: Dictionary, r: int) -> int:
	if r <= 1:
		return r
	return r + (1 if has(u, "owleyes") else 0) + (1 if has(u, "elf") else 0) + (1 if Folk.has(u, "whitehair") else 0)

static func cost(B: Dictionary, u: Dictionary, id: String) -> int:
	return 0 if id == "carry" and relic(B, "yoke") else Skills.of(u, id).cost

static func can_use(B: Dictionary, u: Dictionary, id: String) -> bool:
	return alive(u) and Skills.of(u, id).has("cost") and not u.used.has(id) and u.vigor >= cost(B, u, id)

static func targets(B: Dictionary, u: Dictionary, id: String) -> Array:
	var s := Skills.of(u, id)
	var who: String = s.get("who", "any")
	var r := srange(u, s.get("r", 0))
	var ok := func(o) -> bool:
		if o == null:
			return false
		if who == "foe":
			return o.side == "foe" or o.side == "prop"
		if who == "friend":
			return o.side == "crew"
		return true
	var out := []
	match s.aim:
		"self":
			out.append([u.x, u.y])
		"carry":
			var c := coffin(B)
			if dist(u, c) == 1:
				for d in DIRS:
					var o = unit_at(B, c.x + d[0], c.y + d[1])
					if inb(c.x + d[0], c.y + d[1]) and not (tile(B, c.x + d[0], c.y + d[1]) in ["rock", "pit"]) and (o == null or not o.anchored):
						out.append([c.x + d[0], c.y + d[1]])
		"cage":
			var c = cage(B)
			if c != null and dist(u, c) == 1:
				out.append([c.x, c.y])
		"dir":
			for d in DIRS:
				if inb(u.x + d[0], u.y + d[1]):
					out.append([u.x + d[0], u.y + d[1]])
		"line":
			for d in DIRS:
				for i in range(1, r + 1):
					var x: int = u.x + d[0] * i
					var y: int = u.y + d[1] * i
					var tl := tile(B, x, y)
					if tl == "edge":
						break
					var o = unit_at(B, x, y)
					if o != null or tl == "rock":
						if (o != null and ok.call(o)) or (o == null and s.get("rock", false)):
							out.append([x, y])
						break
		_:
			for y in H:
				for x in W:
					if absi(x - u.x) + absi(y - u.y) > r:
						continue
					var o = unit_at(B, x, y)
					match s.aim:
						"unit":
							if o != null and ok.call(o) and (o.id != u.id or s.get("incl", false)):
								out.append([x, y])
						"down":
							if (o != null and o.side == "crew") or fallen_at(B, x, y) != null:
								out.append([x, y])
						"tile":
							if not s.get("free", false) or open_at(B, x, y):
								out.append([x, y])
						"stone":
							if o != null and o.kind == "stone":
								out.append([x, y])
						"water":
							if open_at(B, x, y) and tile(B, x, y) == "water":
								out.append([x, y])
	return out

static func fallen_at(B: Dictionary, x: int, y: int):
	for q in B.units:
		if q.side == "crew" and q.down and q.x == x and q.y == y:
			return q
	return null

static func use_skill(B: Dictionary, u: Dictionary, id: String, x: int, y: int, is_free := false) -> bool:
	var s := Skills.of(u, id)
	var valid := targets(B, u, id).any(func(c): return c[0] == x and c[1] == y)
	if not valid:
		return false
	if not is_free:
		if not can_use(B, u, id):
			return false
		u.vigor -= cost(B, u, id)
		u.used.append(id)
	if B.fx != null:
		var o = unit_at(B, x, y)
		fx(B, {t = "skill", id = u.id, skill = id, x = x, y = y, at = o.id if o != null else -1, chained = foes(B).filter(func(f): return f.chained).map(func(f): return f.id)})
	var helped = unit_at(B, x, y) if s.get("who", "") == "friend" else (fallen_at(B, x, y) if s.aim == "down" else null)
	if helped != null:
		Folk.note(B, u, helped, 1)
	Skills.use(id, B, u, x, y, unit_at(B, x, y))
	trigger(B, "skill", {u = u, id = id, x = x, y = y, free = is_free})
	check(B)
	return true

# ---------- foe attacks. Intents are relative to the foe, so shoving a foe re-aims its attack.
static func foe_dmg(B: Dictionary, e: Dictionary, it: Dictionary) -> int:
	var c := trigger(B, "foe_dmg", {e = e, n = it.dmg + (1 if e.elite else 0) + (1 if B.region == 2 and not e.boss and it.dmg > 0 else 0) - e.numb + maxi(0, B.round - 5) + (1 if B.get("terms", 0) >= 5 and it.dmg > 0 else 0)})
	return maxi(0, c.n)

static func aim(B: Dictionary, e: Dictionary, it, x: int, y: int) -> Dictionary:
	var path := []
	var hit := []
	if it == null:
		return {path = path, hit = hit}
	match it.p:
		"melee", "lob":
			hit.append([x + it.dx, y + it.dy])
		"sweep":
			for k in [-1, 0, 1]:
				hit.append([x + it.dx + (0 if it.dx else k), y + it.dy + (0 if it.dy else k)])
		"burst":
			for d in DIRS:
				hit.append([x + d[0], y + d[1]])
		"line", "hook", "charge":
			for i in range(1, it.r + 1):
				var a: int = x + it.dx * i
				var b: int = y + it.dy * i
				var tl := tile(B, a, b)
				if tl == "edge" or tl == "rock" or (tl == "pit" and it.p == "charge"):
					break
				if unit_at(B, a, b, e.id) != null:
					hit.append([a, b])
					break
				path.append([a, b])
		"hunt":
			var m = by_id(B, it.mark)
			if alive(m) and absi(m.x - x) + absi(m.y - y) <= it.r:
				hit.append([m.x, m.y])
		"mortar":
			hit = plus(x + it.dx, y + it.dy)
		"zone":
			hit = it.cells.map(func(c): return [x + c[0], y + c[1]]) if it.get("rel", false) else it.cells.duplicate()
	hit = hit.filter(func(c): return inb(c[0], c[1]))
	return {path = path, hit = hit}

static func options(B: Dictionary, e: Dictionary, x: int, y: int) -> Array:
	var a: Dictionary = Foes.atk_of(e)
	var out := []
	var base := {p = a.p, dmg = a.dmg, r = a.get("r", 1)}
	match a.p:
		"melee", "line", "hook", "charge", "sweep":
			for d in DIRS:
				out.append(base.merged({dx = d[0], dy = d[1]}))
		"burst":
			out.append(base)
		"lob", "mortar":
			for m in live(B):
				var d := absi(m.x - x) + absi(m.y - y)
				if is_friend(m) and d >= 2 and d <= a.r:
					out.append(base.merged({dx = m.x - x, dy = m.y - y}))
		"hunt":
			for m in crew(B):
				if absi(m.x - x) + absi(m.y - y) <= a.r:
					out.append(base.merged({mark = m.id}))
	return out

static func plan(B: Dictionary, e: Dictionary, for_round: int) -> void:
	e.intent = null
	if e.stun > 0 or Foes.plan(B, e, for_round):
		return
	var want_coffin := rnd(B) < 0.45
	var best := {}
	var spots := reach(B, e, Foes.move_of(e))
	for c in spots:
		for o in options(B, e, c[0], c[1]):
			var s := 0.0
			for h in aim(B, e, o, c[0], c[1]).hit:
				var u = unit_at(B, h[0], h[1], e.id)
				if u == null:
					continue
				match u.side:
					"coffin": s += 16 if want_coffin else 10
					"crew": s += (10 if want_coffin else 16) + (8 if has(u, "owleyes") or Folk.has(u, "showoff") else 0)
					"foe": s -= 9
					_: s += 12.0 if u.kind == "cage" else (0.0 if u.kind == "urn" else 2.0)
			if s <= 0:
				continue
			s += rnd(B) * 3 - c[2] * 0.3 - (1 if tile(B, c[0], c[1]) == "water" else 0) - Rooms.fear(B, e, c[0], c[1])
			if best.is_empty() or s > best.s:
				best = {s = s, c = c, o = o}
	if best.is_empty():
		var low := 999.0
		for c in spots:
			for g in live(B):
				if not is_friend(g) and g.kind != "cage":
					continue
				var s: float = absi(c[0] - g.x) + absi(c[1] - g.y) + rnd(B) * 0.4
				if s < low:
					low = s
					best = {c = c, o = null}
	if best.is_empty():
		return
	if best.c[0] != e.x or best.c[1] != e.y:
		walk(B, e, Foes.move_of(e), best.c[0], best.c[1])
	e.intent = best.o

static func act(B: Dictionary, e: Dictionary) -> void:
	if not alive(e):
		return
	var it = e.intent
	e.intent = null
	if e.stun > 0:
		e.stun = 0
		fx(B, {t = "say", id = e.id, s = "Stunned"})
		return
	if it == null:
		return
	if it.p == "special":
		Foes.special(B, e, it)
		return
	var a := aim(B, e, it, e.x, e.y)
	var dmg := foe_dmg(B, e, it)
	if it.p == "charge" and not a.path.is_empty():
		var c: Array = a.path[-1]
		e.x = c[0]
		e.y = c[1]
		fx(B, {t = "move", how = "dash", id = e.id, x = e.x, y = e.y})
	var victims := units_in(B, a.hit) # before anyone is thrown clear
	if it.has("surface"):
		_surface(B, e, it)
	fx(B, {t = "attack", id = e.id, p = it.p, cells = a.hit, path = a.path, look = "wave" if it.has("surface") else ("rush" if it.has("dash") else "")})
	var d: Dictionary = Foes.DATA[e.kind]
	var took := 0
	for t in victims:
		if t.id == e.id:
			continue
		took += damage(B, t, mini(dmg, Foes.LID) if e.boss and t.side == "coffin" else dmg, {foe = e, tag = "foe"})
		if it.has("curse"):
			curse(B, t, it.curse)
		if it.p == "hook":
			pull(B, t, e, 3, e)
		if it.has("push"):
			var to: Array = it.push if it.push is Array else [0, 0]
			var far: int = it.get("force", 1)
			match str(it.push):
				"in":
					pull(B, t, e, it.force, e)
				"away":
					to = toward(t, e).map(func(k): return -k)
				"side":
					# out of the lane by the nearer edge
					var mid := Vector2(e.x + 0.5, e.y + 0.5)
					to = [0, 1 if t.y > mid.y else -1] if it.dash[0] != 0 else [1 if t.x > mid.x else -1, 0]
					if not inb(t.x + to[0], t.y + to[1]):
						to = [-to[0], -to[1]] # a wall that way: out the other side instead
						far = 2
			shove(B, t, to[0], to[1], far, e)
		elif d.has("atk") and d.atk.has("push") and it.p in ["melee", "charge", "line"]:
			shove(B, t, it.dx, it.dy, d.atk.push, e)
	if it.has("dash") and alive(e):
		_rush(B, e, it.dash)
	Foes.after(B, e, it, a.hit, took)

## A boss charging: as far as it fits, over pits and through bone piles.
static func _rush(B: Dictionary, e: Dictionary, d: Array) -> void:
	var to := []
	for i in range(1, W):
		var nx: int = e.x + d[0] * i
		var ny: int = e.y + d[1] * i
		if not inb(nx, ny) or not inb(nx + e.size - 1, ny + e.size - 1):
			break
		if range(e.size).any(func(a): return range(e.size).any(func(b): return unit_at(B, nx + a, ny + b, e.id) != null)):
			break
		if fits(B, e, nx, ny):
			to = [nx, ny]
	if to.is_empty():
		return
	while e.x != to[0] or e.y != to[1]:
		e.x += d[0]
		e.y += d[1]
		_trample(B, e, e.x, e.y)
	fx(B, {t = "move", how = "dash", id = e.id, x = e.x, y = e.y})

## Comes up out of the floor somewhere else, throwing off whoever was standing there.
static func _surface(B: Dictionary, e: Dictionary, it: Dictionary) -> void:
	var x: int = it.surface[0]
	var y: int = it.surface[1]
	var there := {x = x, y = y, size = e.size, id = e.id}
	for u in live(B):
		if u.id == e.id or not range(e.size * e.size).any(func(k): return covers(u, x + k % 2, y + k / 2)):
			continue
		if u.size > 1 or u.anchored:
			return
		# to the nearest free tile outside
		var best := []
		var low := 99
		for c in range(W * H):
			var cx := c % W
			var cy := c / W
			if open_at(B, cx, cy) and not covers(there, cx, cy) and absi(cx - u.x) + absi(cy - u.y) < low:
				low = absi(cx - u.x) + absi(cy - u.y)
				best = [cx, cy]
		if best.is_empty():
			return
		u.x = best[0]
		u.y = best[1]
		fx(B, {t = "move", how = "leap", id = u.id, x = u.x, y = u.y})
	if not fits(B, e, x, y):
		return
	e.x = x
	e.y = y
	_trample(B, e, x, y)
	fx(B, {t = "move", how = "splash", id = e.id, x = x, y = y})

# ---------- round flow
static func check(B: Dictionary) -> String:
	if B.over != "":
		return B.over
	if coffin(B).dead or crew(B).is_empty():
		B.over = "lose"
	elif Rooms.done(B):
		B.over = "win"
	elif foes(B).is_empty() and B.waves.is_empty() and B.spawns.is_empty():
		B.over = "win"
	elif B.boss and not foes(B).any(func(f): return f.boss):
		B.over = "win"
	return B.over

## Whether water takes another column as this round starts.
static func floods(B: Dictionary, n: int) -> bool:
	if B.flood >= 6:
		return false
	if B.get("goal", {}).get("kind", "") == "hold":
		return n >= 2
	return n >= 3 and (relic(B, "moondial") or n % 2 == 1)

## Turns go one unit at a time. B.order holds this round's ids, fastest first; B.turn points at whoever is acting.
## A foe spends its turn landing the attack it showed, then moves and shows the next one, so everyone in the
## crew gets a turn between seeing an attack and taking it.
static func by_speed(B: Dictionary) -> Array:
	var list: Array = B.units.filter(func(u): return not u.dead and u.speed > 0)
	var rank := func(u): return u.speed * 10 + (2 if u.side == "crew" else (1 if u.side == "prop" else 0))
	list.sort_custom(func(a, b): return a.id < b.id if rank.call(a) == rank.call(b) else rank.call(a) > rank.call(b))
	return list.map(func(u): return u.id)

static func current(B: Dictionary):
	return by_id(B, B.order[B.turn]) if B.turn >= 0 and B.turn < B.order.size() else null

## Who acts next, starting with whoever is acting now. The second list is next round's.
static func upcoming(B: Dictionary) -> Array:
	var up := func(id): return alive(by_id(B, id))
	return [B.order.slice(maxi(0, B.turn)).filter(up), by_speed(B).filter(up)]

static func _open(B: Dictionary, u: Dictionary) -> void:
	u.fresh = {}
	if B.round > 1:
		u.guard = mini(u.guard, 10) if has(u, "oldarmour") else 0
	grit(B, u, 1)
	trigger(B, "turn", {round = B.round, u = u})

## Vigor refills when a turn ends, so whatever friends hand over while someone waits is still there on their turn.
static func _close(B: Dictionary, u: Dictionary) -> void:
	if alive(u) and in_water(B, u) and not has(u, "barefoot") and not has(u, "toad") and not relic(B, "waxboots"):
		curse(B, u, 1)
	u.vigor = VIGOR
	u.moved = false
	u.used = []

static func _totem_turn(B: Dictionary, j: Dictionary) -> void:
	var near := foes_near(B, j, 5 if j.get("evolved", 0) == 1 else 3)
	near.sort_custom(func(a, b): return dist(j, a) * 100 + a.hp < dist(j, b) * 100 + b.hp)
	if not near.is_empty():
		fx(B, {t = "zap", a = j.id, b = near[0].id})
		if j.get("evolved", 0) == 2:
			soak(near[0])
		shock(B, near[0], 4 if j.get("evolved", 0) == 1 else 2, by_id(B, j.owner))

static func _foe_turn(B: Dictionary, e: Dictionary) -> void:
	e.guard = 0
	var judge = null
	for u in crew(B):
		if u.cls == "cleric":
			judge = u
	for k in (2 if relic(B, "blackcandle") else 1):
		if alive(e) and e.sin > 0:
			var n: int = e.sin
			e.sin += {-1: -1, 1: 1}.get(crew_path(B, "unforgiven"), 0)
			damage(B, e, n, {tag = "sin", src = judge})
	e.fresh = {}
	if check(B) != "" or not alive(e):
		return
	act(B, e)
	e.numb = 0
	if check(B) == "" and alive(e):
		plan(B, e, B.round + 1)

## Ends the acting crew member's turn, then plays everyone else until the crew is up again.
static func end_turn(B: Dictionary) -> void:
	if B.over != "":
		return
	var u = current(B)
	if u != null and u.side == "crew":
		_close(B, u)
	while check(B) == "":
		B.turn += 1
		if B.turn >= B.order.size():
			next_round(B)
			continue
		var n = current(B)
		if not alive(n):
			continue
		fx(B, {t = "turn", id = n.id, line = upcoming(B) if B.fx != null else []})
		if n.side == "crew":
			_open(B, n)
			check(B)
			if alive(n):
				return
		elif n.side == "foe":
			_foe_turn(B, n)
		else:
			_totem_turn(B, n)

static func next_round(B: Dictionary) -> void:
	var cf := coffin(B)
	if in_water(B, cf):
		fx(B, {t = "say", id = cf.id, s = "Taking on water"})
		damage(B, cf, 1, {tag = "water"})
		if check(B) != "":
			return
	# the coffin has no turn, so its Guard lasts through the round after it was given
	cf.guard = mini(cf.guard, cf.fresh.get("given", 0))
	cf.fresh = {}
	B.round += 1
	fx(B, {t = "round", n = B.round})
	Rooms.turn_over(B)
	if check(B) != "":
		return
	if floods(B, B.round):
		for y in H:
			set_tile(B, B.flood, y, "water")
		B.flood += 1
	for i in B.items:
		i.t -= 1
	B.items = B.items.filter(func(i): return i.t > 0)
	for u in live(B):
		u.soaked = maxi(0, u.soaked - 1)
	var held := []
	var late := []
	for s in B.spawns:
		var b = unit_at(B, s.x, s.y)
		if b != null:
			if not b.boss:
				damage(B, b, 2, {tag = "foe"})
			if unit_at(B, s.x, s.y) != null:
				held.append(s)
				continue
		late.append(spawn_foe(B, s.kind, s.x, s.y))
	B.spawns = held
	for w in B.waves:
		if w.round == B.round + 1:
			for kind in w.kinds:
				var spots := []
				for x in range(W - 2, W):
					for y in H:
						if open_at(B, x, y) and not is_exit(B, x, y) and not B.spawns.any(func(s): return s.x == x and s.y == y):
							spots.append([x, y])
				if not spots.is_empty():
					var p: Array = pick(B, spots)
					B.spawns.append({x = p[0], y = p[1], kind = kind})
	B.waves = B.waves.filter(func(w): return w.round > B.round + 1)
	if check(B) != "":
		return
	# whoever just crawled out goes last, so the crew always gets a turn to react
	B.order = by_speed(B).filter(func(id): return not late.any(func(f): return f.id == id))
	for f in late:
		plan(B, f, B.round)
		B.order.append(f.id)
	B.turn = -1
	trigger(B, "round", {round = B.round})

# ---------- setup
static func create(o: Dictionary) -> Dictionary:
	var tiles := []
	tiles.resize(W * H)
	tiles.fill("floor")
	var B := {seed = o.seed, tiles = tiles, units = [], items = [], round = 1, relics = o.relics.duplicate(), region = o.region, boss = o.boss, uid = 0, haul = [], stats = {},
		waves = o.waves.duplicate(true), spawns = [], flood = mini(3, o.flood / 3), over = "", fx = null, depth = 0, best = 0, kills = 0, count = 0, trophies = o.get("trophies", 0), once = {}, order = [], turn = -1, goal = {kind = o.get("goal", "")}, hazard = {}, terms = o.get("terms", 0)}
	for x in B.flood:
		for y in H:
			B.tiles[y * W + x] = "water"
	var cx: int = B.flood + 1
	var cy := rint(B, 2, 3)
	spawn(B, "coffin", "coffin", cx, cy, {hp = o.coffin.hp, max = o.coffin.max, name = "The King's coffin"})
	var seats := shuffle(B, [[cx + 1, cy - 2], [cx + 2, cy - 1], [cx + 2, cy + 1], [cx + 1, cy + 2]])
	for ci in o.crew.size():
		var c: Dictionary = o.crew[ci]
		if c.gone:
			continue
		var p: Array = seats.pop_back()
		spawn(B, "crew", c.cls, p[0], p[1], {cls = c.cls, ci = ci, name = c.name, race = c.race, hp = c.hp, max = c.max, curse = c.curse, skills = c.skills.duplicate(), hexes = c.hexes.duplicate(), up = c.get("up", {}).duplicate(), quirks = c.get("quirks", []).duplicate(), move = Run.move_of(c), speed = Run.speed_of(c), vigor = VIGOR})
	Folk.enter(B, o.get("bonds", []))
	for f in o.foes:
		if Foes.DATA[f.kind].get("boss", false):
			var b := spawn_foe(B, f.kind, W - 2, 2)
			b.hp += o.get("boss_hp", 0)
			b.max = b.hp
	_scatter(B, "pit", rint(B, 2, 3) + (1 if o.region == 2 else 0), cx + 2)
	_scatter(B, "rock", rint(B, 1, 3), cx + 2)
	_scatter(B, "water", rint(B, 2, 4), cx + 2)
	Rooms.furnish(B, o, cx, cy)
	for f in o.foes:
		if Foes.DATA[f.kind].get("boss", false):
			continue
		for i in 80:
			var x := rint(B, mini(W - 2, cx + 3), W - 1)
			var y := rint(B, 0, H - 1)
			if open_at(B, x, y):
				spawn_foe(B, f.kind, x, y, f.get("elite", false), f.get("gift", ""))
				break
	for kind in o.crates:
		for i in 80:
			var x := rint(B, cx + 2, W - 1)
			var y := rint(B, 0, H - 1)
			if open_at(B, x, y) and not B.items.any(func(q): return q.x == x and q.y == y):
				B.items.append({x = x, y = y, kind = kind, t = rint(B, 3, 4)})
				break
	Rooms.settle(B)
	B.fx = []
	for e in foes(B):
		plan(B, e, 1)
	_first_turn(B)
	trigger(B, "round", {round = 1})
	_open(B, current(B))
	trigger(B, "start", {})
	B.fx = []
	return B

## The crew starts the fight: foes quicker than all of them are caught out and miss round 1.
static func _first_turn(B: Dictionary) -> void:
	B.order = by_speed(B)
	B.turn = 0
	while current(B).side != "crew" or not alive(current(B)):
		B.turn += 1

## Brings a battle saved before turn order existed up to date.
static func upgrade(B: Dictionary, crew_list: Array) -> void:
	for u in B.units:
		u.speed = 0
		if u.side == "crew":
			u.speed = Run.speed_of(crew_list[u.ci])
		elif u.side == "foe":
			u.speed = Foes.DATA[u.kind].speed
		elif u.kind == "totem":
			u.speed = 6
	_first_turn(B)

static func _scatter(B: Dictionary, t: String, n: int, from_x: int) -> void:
	for tries in 80:
		if n <= 0:
			return
		var x := rint(B, from_x, W - 2)
		var y := rint(B, 0, H - 1)
		if B.tiles[y * W + x] != "floor" or unit_at(B, x, y) != null:
			continue
		var solid := 0
		for i in range(-1, 2):
			for j in range(-1, 2):
				if tile(B, x + i, y + j) in ["rock", "pit"]:
					solid += 1
		if solid > 1:
			continue
		B.tiles[y * W + x] = t
		n -= 1

static func clone(B: Dictionary) -> Dictionary:
	var f = B.fx
	B.fx = null
	var c := B.duplicate(true)
	B.fx = f
	return c

## Damage each friend would take if every attack now on show landed, in turn order.
static func forecast(B: Dictionary) -> Dictionary:
	var c := clone(B)
	var before := {}
	for u in c.units:
		before[u.id] = u.hp
		if u.side == "foe" and not u.dead and u.sin >= u.hp:
			u.dead = true
	var now := clampi(c.turn, 0, c.order.size())
	var later: Array = c.order.slice(now + 1)
	for id in later + [-1] + c.order.slice(0, now + 1):
		if id == -1:
			c.round += 1 # the room has its turn between rounds
			Rooms.turn_over(c)
			c.round -= 1
			continue
		var e = by_id(c, id)
		if not alive(e):
			continue
		if e.side == "crew":
			e.guard = mini(e.guard, 10) if has(e, "oldarmour") else 0
		elif e.side == "foe" and e.intent != null and (e.intent.p != "special" or e.intent.get("sure", false)):
			act(c, e)
	var out := {}
	for u in c.units:
		if is_friend(u) and before.has(u.id) and u.hp < before[u.id]: # someone may have been let out since
			out[u.id] = before[u.id] - u.hp
	return out
