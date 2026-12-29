class_name BattleFx
extends RefCounted
## Things that fly, burst and glow. Short-lived shapes only: nothing here affects the fight.
## Positions are screen positions in the battle view.

const MAX_BITS := 420
var bits := []      # small pieces: dots, puffs, sparks, pictures
var shots := []     # things travelling from one place to another
var shapes := []    # rings, slashes, beams, bolts, ropes
var later := []     # [seconds, callable]
var shake := 0.0

func tick(dt: float) -> void:
	shake = maxf(0.0, shake - dt * 22.0)
	for l in later:
		l[0] -= dt
	var due := later.filter(func(l): return l[0] <= 0)
	later = later.filter(func(l): return l[0] > 0)
	for l in due:
		l[1].call()
	for b in bits:
		b.t += dt
		if b.t < 0:
			continue
		b.v.y += b.g * dt
		b.v *= 1.0 - minf(1.0, b.drag * dt)
		b.p += b.v * dt
		b.rot += b.spin * dt
		if b.p.y > b.floor and b.v.y > 0:
			b.p.y = b.floor
			b.v = Vector2(b.v.x * 0.45, -b.v.y * 0.3)
			b.spin *= 0.4
	bits = bits.filter(func(b): return b.t < b.life)
	for s in shots:
		s.t += dt
		if s.t >= 0 and s.trail != null and randf() < dt * 70:
			bit(spot(s), s.trail, {v = Vector2(randf_range(-14, 14), randf_range(-14, 14)), life = 0.35, size = s.size * 0.09, kind = "puff"})
	for s in shots:
		if s.t >= s.d and not s.done:
			s.done = true
			if s.hit != null:
				s.hit.call()
	shots = shots.filter(func(s): return s.t < s.d + s.linger)
	for s in shapes:
		s.t += dt
	shapes = shapes.filter(func(s): return s.t < s.life)

func busy() -> bool:
	return not shots.is_empty() or not later.is_empty()

func after(sec: float, what: Callable) -> void:
	if sec <= 0:
		what.call()
	else:
		later.append([sec, what])

# ---------- making things
func bit(p: Vector2, col: Color, o := {}) -> void:
	if bits.size() >= MAX_BITS:
		bits.pop_front()
	bits.append({p = p, v = o.get("v", Vector2.ZERO), g = o.get("g", 0.0), drag = o.get("drag", 1.0), life = o.get("life", 0.5), t = -o.get("delay", 0.0), size = o.get("size", 5.0), col = col, kind = o.get("kind", "dot"),
		tex = o.get("tex", ""), rot = o.get("rot", 0.0), spin = o.get("spin", 0.0), floor = o.get("floor", 9999.0), under = o.get("under", false)})

## Throws n pieces outward from p.
func burst(p: Vector2, col: Color, n: int, speed: float, o := {}) -> void:
	for i in n:
		var a := randf() * TAU
		var v := Vector2(cos(a), sin(a) * o.get("flat", 0.8)) * speed * randf_range(0.35, 1.0) + Vector2(0, -o.get("up", 0.0))
		var q := o.duplicate()
		q.v = v
		q.size = o.get("size", 5.0) * randf_range(0.6, 1.3)
		q.life = o.get("life", 0.5) * randf_range(0.6, 1.2)
		q.rot = randf() * TAU
		q.spin = randf_range(-9, 9) if o.get("tex", "") != "" or o.get("kind", "") == "shard" else 0.0
		bit(p + v.normalized() * 6, col.lightened(randf() * 0.25), q)

func dust(p: Vector2, n := 4) -> void:
	burst(p, Color("8d8078"), n, 60, {kind = "puff", size = 7.0, life = 0.45, flat = 0.35, up = 18.0, drag = 3.0, under = true})

func splash(p: Vector2, n := 9) -> void:
	burst(p, Color("5fa3a6"), n, 90, {size = 4.0, life = 0.5, flat = 0.4, up = 130.0, g = 520.0})
	ring(p, 34, Color("8fd0c8"), 0.45)

func shot(tex: String, a: Vector2, b: Vector2, d: float, o := {}) -> void:
	shots.append({tex = tex, a = a, b = b, d = maxf(0.02, d), t = -o.get("delay", 0.0), arc = o.get("arc", 0.0), spin = o.get("spin", 0.0), size = o.get("size", 44.0), trail = o.get("trail"), rope = o.get("rope", ""), linger = o.get("linger", 0.0),
		col = o.get("col", Color.WHITE), hit = o.get("hit"), done = false, grow = o.get("grow", 0.0)})

static func spot(s: Dictionary) -> Vector2:
	var k := clampf(s.t / s.d, 0, 1)
	return s.a.lerp(s.b, k) - Vector2(0, sin(k * PI) * s.arc)

func shape(kind: String, life: float, o: Dictionary) -> void:
	o.kind = kind
	o.life = life
	o.t = -o.get("delay", 0.0)
	shapes.append(o)

func ring(p: Vector2, r: float, col: Color, life := 0.4, o := {}) -> void:
	shape("ring", life, {p = p, r = r, col = col, w = o.get("w", 6.0), delay = o.get("delay", 0.0), under = true})

func slash(p: Vector2, ang: float, r: float, col: Color, o := {}) -> void:
	shape("slash", o.get("life", 0.26), {p = p, ang = ang, r = r, col = col, delay = o.get("delay", 0.0), sweep = o.get("sweep", 2.2)})

func bolt(a: Vector2, b: Vector2, col := Color("fbf0a0"), life := 0.3, w := 5.0) -> void:
	shape("bolt", life, {a = a, b = b, col = col, w = w})
	burst(b, col, 7, 190, {kind = "spark", size = 3.0, life = 0.3})
	shape("glow", 0.25, {p = b, r = 58.0, col = col})

func beam(p: Vector2, col: Color, life := 0.6, w := 46.0) -> void:
	shape("beam", life, {p = p, col = col, w = w})

func glow(p: Vector2, r: float, col: Color, life := 0.4) -> void:
	shape("glow", life, {p = p, r = r, col = col})

func rune(p: Vector2, r: float, col: Color, life := 0.9) -> void:
	shape("rune", life, {p = p, r = r, col = col, under = true})

## A chain or rope between two places that may move while it is up.
func tie(from: Callable, to: Callable, life: float, kind := "chain", col := Color.WHITE) -> void:
	shape("tie", life, {from = from, to = to, look = kind, col = col})

# ---------- drawing
func draw_under(ci: CanvasItem) -> void:
	for s in shapes:
		if s.get("under", false) and s.t >= 0:
			_shape(ci, s)
	for b in bits:
		if b.under and b.t >= 0:
			_bit(ci, b)

func draw_over(ci: CanvasItem) -> void:
	for s in shapes:
		if not s.get("under", false) and s.t >= 0:
			_shape(ci, s)
	for s in shots:
		if s.t >= 0:
			_shot(ci, s)
	for b in bits:
		if not b.under and b.t >= 0:
			_bit(ci, b)

func _bit(ci: CanvasItem, b: Dictionary) -> void:
	var k: float = b.t / b.life
	var a := clampf(2.0 - k * 2.0, 0, 1)
	var c := Color(b.col, b.col.a * a)
	if b.tex != "":
		_pic(ci, b.tex, b.p, b.size * 2.0, b.rot, Color(1, 1, 1, a))
		return
	match b.kind:
		"puff":
			var r: float = b.size * (0.6 + k * 1.1)
			ci.draw_circle(b.p, r + 1.5, Color(UI.INK, 0.4 * a))
			ci.draw_circle(b.p, r, Color(c, 0.75 * a))
		"spark":
			ci.draw_line(b.p, b.p - b.v * 0.05, c, b.size, true)
		"shard":
			var pts := PackedVector2Array()
			for i in 4:
				pts.append(b.p + Vector2(b.size * (1.0 if i % 2 else 0.6), 0).rotated(b.rot + i * PI / 2))
			ci.draw_colored_polygon(pts, c)
			pts.append(pts[0])
			ci.draw_polyline(pts, Color(UI.INK, a), 2.0, true)
		_:
			ci.draw_circle(b.p, b.size * (1.0 - k * 0.5) + 1.5, Color(UI.INK, 0.7 * a))
			ci.draw_circle(b.p, b.size * (1.0 - k * 0.5), c)

static func _pic(ci: CanvasItem, tex: String, p: Vector2, size: float, rot := 0.0, mod := Color.WHITE) -> void:
	ci.draw_set_transform(p, rot, Vector2.ONE)
	ci.draw_texture_rect(UI.tex(tex), Rect2(-size / 2, -size / 2, size, size), false, mod)
	ci.draw_set_transform(Vector2.ZERO)

func _shot(ci: CanvasItem, s: Dictionary) -> void:
	var p := spot(s)
	var ahead := {a = s.a, b = s.b, arc = s.arc, d = s.d, t = minf(s.t, s.d * 0.98) + 0.015}
	var here := {a = s.a, b = s.b, arc = s.arc, d = s.d, t = minf(s.t, s.d * 0.98)}
	var rot: float = s.t * s.spin if s.spin != 0.0 else (spot(ahead) - spot(here)).angle()
	if s.rope != "":
		_link(ci, s.a, p, s.rope)
	var k := clampf(s.t / s.d, 0, 1)
	_pic(ci, s.tex, p, s.size * (1.0 + s.grow * k), rot, s.col)

static func _link(ci: CanvasItem, a: Vector2, b: Vector2, look: String, alpha := 1.0) -> void:
	if look == "rope":
		ci.draw_line(a, b, Color(UI.INK, alpha), 7, true)
		ci.draw_line(a, b, Color(Color("d8c79c"), alpha), 3, true)
		return
	var n := maxi(1, int(a.distance_to(b) / 17.0))
	var ang := (b - a).angle()
	for i in n:
		_pic(ci, "fx_link", a.lerp(b, (i + 0.5) / n), 26, ang, Color(1, 1, 1, alpha))

func _shape(ci: CanvasItem, s: Dictionary) -> void:
	var k: float = clampf(s.t / s.life, 0, 1)
	var a := 1.0 - k
	match s.kind:
		"ring":
			var r: float = s.r * ease(k, 0.4)
			var pts := PackedVector2Array()
			for i in 33:
				pts.append(s.p + Vector2(cos(i * TAU / 32) * r, sin(i * TAU / 32) * r * 0.5))
			ci.draw_polyline(pts, Color(UI.INK, a * 0.7), s.w * a + 4, true)
			ci.draw_polyline(pts, Color(s.col, a), s.w * a + 1, true)
		"slash":
			var from: float = s.ang - s.sweep / 2
			var end: float = from + s.sweep * ease(minf(1, k * 1.8), 0.4)
			if end - from < 0.1:
				return
			var n := 12
			var rim := PackedVector2Array()
			var inner := PackedVector2Array()
			for i in n + 1:
				var d: Vector2 = Vector2.from_angle(lerpf(from, end, i / float(n))) * s.r * Vector2(1, 0.8)
				rim.append(s.p + d)
				inner.append(s.p + d * (0.97 - sin(i / float(n) * PI) * 0.36 * (1.0 - k * 0.7)))
			ci.draw_polyline(rim, Color(UI.INK, a), 7, true)
			ci.draw_polyline(inner, Color(UI.INK, a), 5, true)
			for i in n:
				ci.draw_colored_polygon(PackedVector2Array([rim[i], rim[i + 1], inner[i + 1], inner[i]]), Color(s.col, minf(1, a * 1.6)))
		"bolt":
			var rng := RandomNumberGenerator.new()
			rng.seed = int(s.t * 26) * 991 + int(s.a.x)
			for pass_n in 3:
				var pts := PackedVector2Array()
				var len: float = s.a.distance_to(s.b)
				var side: Vector2 = (s.b - s.a).normalized().orthogonal()
				var n := maxi(5, int(len / 20))
				for i in n + 1:
					var w := sin(i / float(n) * PI) * (13.0 if pass_n < 2 else 24.0)
					pts.append(s.a.lerp(s.b, i / float(n)) + side * rng.randf_range(-w, w))
				if pass_n == 0:
					ci.draw_polyline(pts, Color(UI.INK, a), s.w + 7, true)
					ci.draw_polyline(pts, Color(s.col, a), s.w, true)
				else:
					ci.draw_polyline(pts, Color(1, 1, 1, a * 0.8), 2, true)
		"glow":
			for i in 5:
				ci.draw_circle(s.p, s.r * (0.3 + i * 0.18), Color(s.col, 0.13 * a))
		"beam":
			var w: float = s.w * (sin(minf(1, k * 1.25) * PI) * 0.9 + 0.1)
			for i in 3:
				var q := w * (1.0 - i * 0.3)
				ci.draw_colored_polygon(PackedVector2Array([Vector2(s.p.x - q * 0.7, -40), Vector2(s.p.x + q * 0.7, -40), s.p + Vector2(q, 0), s.p + Vector2(0, q * 0.35), s.p + Vector2(-q, 0)]), Color(s.col.lightened(i * 0.25), 0.28 * sin(k * PI)))
		"rune":
			ci.draw_set_transform(s.p, 0, Vector2(1, 0.5))
			var r: float = s.r * ease(minf(1, k * 3), 0.3)
			var t := UI.tex("fx_rune")
			ci.draw_set_transform_matrix(Transform2D(0, Vector2(1, 0.5), 0, s.p) * Transform2D(s.t * 1.6, Vector2.ZERO))
			ci.draw_texture_rect(t, Rect2(-r, -r, r * 2, r * 2), false, Color(s.col, minf(1, a * 2)))
			ci.draw_set_transform(Vector2.ZERO)
		"tie":
			_link(ci, s.from.call(), s.to.call(), s.look, minf(1, a * 3))
