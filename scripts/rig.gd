class_name Rig
extends RefCounted
## Draws a figure from its cut-out parts (see tools/art/rig.js) and works out how those parts sit
## at any moment. Nothing here knows the rules: it is given what the figure is doing.

const SMALL := {"goblin": 0.9, "dwarf": 0.92, "ratfolk": 0.95}
const WALKERS := ["legL", "legM", "legR", "leg0", "leg1", "leg2", "leg3", "leg4", "leg5"]
const ROBED := ["mage", "cleric"]
const FLOATS := ["bat", "censer", "revenant"]

## How long each action lasts, and how far in it lands. Seconds.
const ACTS := {
	"swing": [0.62, 0.30], "smash": [0.78, 0.42], "bash": [0.5, 0.22], "spin": [0.7, 0.3], "brace": [0.6, 0.18], "shout": [0.8, 0.25], "kick": [0.5, 0.22],
	"shoot": [0.62, 0.32], "cast": [0.72, 0.34], "call": [0.95, 0.46], "point": [0.6, 0.26], "pull": [0.6, 0.2], "dash": [0.45, 0.05],
	"bite": [0.55, 0.25], "swoop": [0.6, 0.26], "swell": [0.7, 0.36], "ring": [0.8, 0.3], "sing": [1.0, 0.35], "dig": [0.9, 0.45], "drum": [0.95, 0.2],
}
static var _tex := {}

static func has(id: String) -> bool:
	return RigData.DATA.has(id)

static func sheet(id: String) -> Texture2D:
	if not _tex.has(id):
		_tex[id] = load("res://assets/rigs/%s.png" % id)
	return _tex[id]

## Everything that never stops: breathing, swaying, blinking, wings.
static func idle(kind: String, clock: float, id: int) -> Dictionary:
	var t := clock + id * 1.37
	var b := sin(t * 2.3)
	var p := {root = {rot = 0.0, x = 0.0, y = 0.0, sx = 1.0, sy = 1.0}, up = {rot = sin(t * 1.15) * 0.012, y = -b * 1.6, sy = 1.0 + b * 0.014}, parts = {}, hide = {}}
	p.parts = {
		"head": [sin(t * 1.15 - 0.6) * 0.035, 0.0, -b * 1.5], "armR": [sin(t * 2.3 - 0.7) * 0.05, 0.0, -b * 1.2], "arrow": [sin(t * 2.3 - 0.7) * 0.05, 0.0, -b * 1.2],
		"armL": [-sin(t * 2.3 - 0.9) * 0.05, 0.0, -b * 1.2], "back": [sin(t * 1.15 - 0.3) * 0.03, 0.0, -b], "clapper": [sin(t * 2.0) * 0.12, 0.0, 0.0],
		"orb": [sin(t * 1.4) * 0.1, 0.0, -6.0 - sin(t * 2.0) * 6.0], "chain": [sin(t * 1.3) * 0.05, 0.0, 0.0], "tail": [sin(t * 2.2 - 1.0) * 0.16, 0.0, 0.0],
	}
	# a blink every few seconds, sometimes a double one; each figure on its own clock
	var beat := fposmod(t * 0.31 + sin(id * 12.9) * 3.0, 1.0)
	p.shut = beat < 0.04 or (id % 3 == 0 and beat > 0.075 and beat < 0.105)
	match kind:
		"bat":
			var f := sin(t * 13.0)
			p.parts["wingL"] = [f * 0.55, 0.0, 0.0]
			p.parts["wingR"] = [-f * 0.55, 0.0, 0.0]
			p.root.y = -f * 4.0
		"ghoul":
			p.parts.head[0] += sin(t * 5.1) * 0.03
			p.parts.armR[0] = sin(t * 1.9) * 0.16 - 0.1
			p.parts.armL[0] = sin(t * 1.9 + 1.4) * 0.14
		"bloater":
			p.up.sy = 1.0 + b * 0.035
			p.root.sx = 1.0 - b * 0.02
			p.parts.head[2] = -b * 5.0
		"monk", "revenant", "jester":
			p.up.rot = sin(t * 1.3) * 0.03
		"widow":
			for i in 6:
				p.parts["leg%d" % i] = [maxf(0.0, sin(t * 1.7 + i * 2.1) - 0.72) * (0.5 if i % 2 else -0.5), 0.0, 0.0]
		"hog":
			p.parts.head[0] = sin(t * 3.1) * 0.05
		"choir":
			for i in 8:
				p.parts["head%d" % i] = [sin(t * 1.6 + i * 0.9) * 0.09, 0.0, sin(t * 2.1 + i * 1.7) * 6.0]
		"mare":
			p.parts.head[0] = sin(t * 1.6) * 0.06
			p.parts.back = [0.0, 0.0, b * 1.5]
			p.parts.leg1 = [maxf(0.0, sin(t * 1.1) - 0.8) * -1.6, 0.0, 0.0] # pawing the ground
		"angler":
			p.up.y = -6.0 + sin(t * 1.9) * 7.0
			p.parts.orb[2] = 0.0
		"icon":
			p.up = {rot = 0.0, y = 0.0, sy = 1.0}
			p.parts.orb = [t * 0.12, 0.0, 0.0]
			p.parts.head[2] = b * 2.0
		"bishop":
			p.up.rot = sin(t * 0.9) * 0.025
			p.parts.armR[0] *= 0.6
		"queen":
			p.up.rot = sin(t * 0.8) * 0.02
			p.parts.back[0] = sin(t * 1.1 - 0.5) * 0.025
		"coffin", "stone":
			p.up = {rot = 0.0, y = 0.0, sy = 1.0}
	return p

static func _add(p: Dictionary, part: String, rot: float, x := 0.0, y := 0.0) -> void:
	var a: Array = p.parts.get(part, [0.0, 0.0, 0.0])
	p.parts[part] = [a[0] + rot, a[1] + x, a[2] + y]

## Legs and bounce. `step` counts tiles walked, so feet keep pace with the floor.
static func walk(p: Dictionary, kind: String, step: float, k := 1.0) -> void:
	var c := step * TAU
	var bob := absf(sin(c))
	if kind in FLOATS:
		p.root.rot += 0.13 * k
		p.root.y -= bob * 6.0 * k
		return
	p.root.y -= bob * 13.0 * k
	p.root.rot += (0.05 + sin(c) * 0.045) * k
	p.root.sy *= 1.0 + (bob - 0.5) * 0.05 * k
	if kind == "mare":
		var i := 0
		for leg in ["legL", "leg0", "leg1", "legR"]:
			_add(p, leg, sin(c + [0.0, 1.2, PI, PI + 1.2][i]) * 0.5 * k, 0.0, -maxf(0.0, cos(c + i * 1.6)) * 20.0 * k)
			i += 1
	elif kind == "widow":
		for i in 6:
			_add(p, "leg%d" % i, sin(c * 1.5 + i * 2.1) * 0.3 * k)
	else:
		for i in 3:
			var ph: float = c + [0.0, 2.1, PI][i]
			_add(p, ["legL", "legM", "legR"][i], sin(ph) * 0.42 * k, sin(ph) * -9.0 * k, -maxf(0.0, cos(ph)) * 14.0 * k)
	_add(p, "head", -sin(c) * 0.06 * k, 0.0, bob * 4.0 * k)
	_add(p, "armR", sin(c) * 0.2 * k)
	_add(p, "arrow", sin(c) * 0.2 * k)
	_add(p, "armL", -sin(c) * 0.26 * k)
	_add(p, "back", sin(c * 2.0) * 0.07 * k)

## One action, `t` seconds in. Everything winds up, lands at the time given in ACTS, then settles.
static func act(p: Dictionary, kind: String, name: String, t: float) -> void:
	var d: Array = ACTS[name]
	var hit: float = d[1]
	var w := clampf(t / hit, 0.0, 1.0)              # wind-up, 0 to 1
	var back := clampf((t - hit) / (d[0] - hit), 0.0, 1.0)
	var wind := ease(w, 0.45) * (1.0 if t < hit else 0.0)
	var snap := (1.0 - ease(back, 2.2)) if t >= hit else 0.0 # full at the moment it lands, then fades
	match name:
		"swing", "dig":
			_add(p, "armR", -1.0 * wind + 1.05 * snap, 8.0 * snap)
			_add(p, "armL", 0.25 * wind - 0.2 * snap)
			_add(p, "head", -0.12 * wind + 0.16 * snap)
			p.up.rot += -0.14 * wind + 0.2 * snap
			p.root.x += -8.0 * wind + 22.0 * snap
		"smash":
			_add(p, "armR", -1.25 * wind + 1.25 * snap)
			_add(p, "armL", -0.6 * wind + 0.3 * snap)
			p.up.rot += -0.16 * wind + 0.26 * snap
			p.root.y -= sin(w * PI) * 52.0 if t < hit else 0.0
			p.root.sy *= 1.0 + 0.1 * wind - 0.2 * snap
			p.root.sx *= 1.0 - 0.06 * wind + 0.14 * snap
		"bash":
			_add(p, "armL", 0.2 * wind - 0.35 * snap, -10.0 * wind + 74.0 * snap)
			_add(p, "armR", -0.5 * wind + 0.4 * snap)
			p.up.rot += -0.12 * wind + 0.22 * snap
			p.root.x += -12.0 * wind + 34.0 * snap
		"spin":
			var turn := clampf(t / d[0], 0.0, 1.0)
			p.root.sx *= cos(ease(turn, 0.6) * TAU * 2.0)
			_add(p, "armR", 0.9 * sin(turn * PI))
			p.root.y -= sin(turn * PI) * 16.0
		"brace":
			_add(p, "armL", 0.0, 34.0 * maxf(wind, snap), -6.0 * maxf(wind, snap))
			p.root.sy *= 1.0 - 0.12 * maxf(wind, snap)
			p.root.sx *= 1.0 + 0.07 * maxf(wind, snap)
		"shout":
			var s := maxf(wind * 0.4, snap)
			_add(p, "head", -0.14 * s + sin(t * 60.0) * 0.05 * snap, 12.0 * snap, -8.0 * s)
			_add(p, "armR", -0.7 * s)
			_add(p, "armL", 0.8 * s)
			p.root.sy *= 1.0 + 0.09 * snap - 0.05 * wind
		"kick":
			_add(p, "legR", 0.5 * wind - 1.15 * snap, 26.0 * snap, -34.0 * snap)
			p.root.rot += 0.08 * wind - 0.2 * snap
			_add(p, "armR", 0.3 * snap)
		"shoot":
			_add(p, "armR", -0.05 * wind - 0.1 * snap, -12.0 * wind + 8.0 * snap)
			_add(p, "arrow", -0.05 * wind, -34.0 * wind)
			_add(p, "head", 0.06 * wind, 5.0 * wind)
			p.up.rot += -0.1 * wind - 0.04 * snap
			p.root.x += -10.0 * snap
			if t >= hit and back < 0.75:
				p.hide.arrow = true
		"cast", "point", "sing":
			_add(p, "armR", -0.34 * wind + 0.5 * snap, 16.0 * snap, -30.0 * wind - 8.0 * snap)
			_add(p, "armL", 0.5 * wind - 0.7 * snap, 0.0, -10.0 * wind)
			_add(p, "head", -0.12 * wind + 0.1 * snap)
			p.up.rot += -0.08 * wind + 0.12 * snap
			p.root.sy *= 1.0 + 0.05 * wind - 0.05 * snap
			if name == "sing":
				for i in 8:
					_add(p, "head%d" % i, sin(t * 26.0 + i) * 0.1 * snap, 0.0, -16.0 * maxf(wind, snap))
		"call":
			var s := maxf(wind, snap)
			_add(p, "armR", -0.12 * s + sin(t * 30.0) * 0.03 * s, 0.0, -46.0 * s)
			_add(p, "armL", 1.0 * s, 0.0, -14.0 * s)
			_add(p, "head", -0.2 * s, 0.0, -6.0 * s)
			p.root.y -= 14.0 * s
		"pull":
			_add(p, "armR", 0.2 * wind - 0.35 * snap, 26.0 * wind - 26.0 * snap)
			_add(p, "armL", -0.5 * snap)
			p.root.rot += 0.08 * wind - 0.22 * snap
		"dash":
			var s := 1.0 - back
			p.root.rot += 0.3 * s
			p.root.sx *= 1.0 + 0.16 * s
			p.root.sy *= 1.0 - 0.1 * s
			_add(p, "armL", -0.2 * s, 40.0 * s)
		"bite":
			_add(p, "head", -0.4 * wind + 0.32 * snap, -8.0 * wind + 30.0 * snap, -8.0 * wind)
			_add(p, "armR", -0.9 * wind + 0.7 * snap)
			_add(p, "armL", 0.9 * wind - 0.9 * snap)
			p.up.rot += -0.1 * wind + 0.2 * snap
			p.root.x += -14.0 * wind + 26.0 * snap
			p.root.sy *= 1.0 - 0.08 * wind
		"swoop":
			p.root.y += -40.0 * wind + 34.0 * snap
			p.root.rot += -0.25 * wind + 0.45 * snap
		"swell":
			p.root.sx *= 1.0 - 0.1 * wind + 0.3 * snap
			p.root.sy *= 1.0 + 0.08 * wind - 0.14 * snap
			_add(p, "armL", 1.3 * snap)
			_add(p, "armR", -1.3 * snap)
			_add(p, "head", 0.0, 0.0, 10.0 * wind - 24.0 * snap)
		"drum":
			var beat := sin(t * 34.0)
			_add(p, "armR", 0.34 * maxf(0.0, beat), 0.0, 34.0 * maxf(0.0, beat))
			_add(p, "armL", -0.34 * maxf(0.0, -beat), 0.0, 34.0 * maxf(0.0, -beat))
			_add(p, "head", 0.08 * beat, 0.0, -5.0 * absf(beat))
			p.root.sy *= 1.0 + 0.04 * beat
		"ring":
			_add(p, "armR", -0.7 * wind + 0.6 * snap)
			_add(p, "clapper", sin(t * 28.0) * 0.6 * snap)
			p.root.rot += sin(t * 28.0) * 0.1 * snap

## Knocked back by a hit. k fades from 1 to 0.
static func hurt(p: Dictionary, k: float) -> void:
	p.root.rot -= 0.2 * k
	p.root.x -= 14.0 * k
	_add(p, "head", -0.3 * k)
	_add(p, "armR", -0.5 * k)
	_add(p, "armL", 0.6 * k)
	_add(p, "lid", sin(k * 22.0) * 0.07 * k, 0.0, -10.0 * k)
	_add(p, "orb", sin(k * 20.0) * 0.3 * k)
	p.shut = p.shut or k > 0.35

## Draws figure `id` standing with its feet at `foot`, h pixels tall. face is -1 to 1: it turns like a card.
static func draw(ci: CanvasItem, id: String, race: String, foot: Vector2, h: float, face: float, p: Dictionary, mod := Color.WHITE) -> void:
	var rig: Dictionary = RigData.DATA[id]
	var big: bool = rig.k < 0.7
	var k := h / (680.0 if big else 416.0)
	var origin := Vector2(330, 589) if big else Vector2(160, 348)
	var r: Dictionary = p.root
	var small: float = SMALL.get(race, 1.0)
	var wide := small * (1.1 if race == "dwarf" else 1.0)
	var fx := signf(face) * maxf(0.12, absf(face)) if face != 0.0 else 0.12
	var side := 1.0 if fx > 0 else -1.0
	var root := Transform2D(r.rot * side, Vector2(k * fx * r.sx * wide, k * r.sy * small), 0.0, foot + Vector2(r.x * side, r.y) * k) * Transform2D(0.0, -origin)
	var hip := Vector2(330, 560) if big else Vector2(160, 312)
	var up := Transform2D(p.up.rot, Vector2(1, p.up.sy), 0.0, hip + Vector2(0, p.up.y)) * Transform2D(0.0, -hip)
	for part in rig.parts:
		var name: String = part[0]
		if name.ends_with("_shut") or p.hide.has(name):
			continue
		var q: Array = part
		var tex := sheet(id)
		var res: float = rig.k
		if name == "head" and part.size() < 4:
			var hr: Dictionary = RigData.DATA["%s_%s" % [id, race]]
			tex = sheet("%s_%s" % [id, race])
			q = hr.parts[0]
			if p.shut and hr.parts.size() > 1:
				q = hr.parts[1]
		elif p.shut:
			for s in rig.parts:
				if s[0] == name + "_shut":
					q = s
		var a: Array = p.parts.get(name, [0.0, 0.0, 0.0])
		var pivot := Vector2(q[1], q[2])
		var m := Transform2D(a[0], pivot + Vector2(a[1], a[2])) * Transform2D(0.0, -pivot)
		var low := name in WALKERS or name == "base"
		ci.draw_set_transform_matrix(root * m if low else root * up * m)
		ci.draw_texture_rect_region(tex, Rect2(q[7], q[8], q[5] / res, q[6] / res), Rect2(q[3], q[4], q[5], q[6]), mod)
	ci.draw_set_transform(Vector2.ZERO)
