class_name BattleView
extends Control
## Draws a battle and turns clicks into engine calls. The engine resolves instantly and queues
## events; this screen plays them back one by one against its own copy of positions and HP.

signal finished

const TW := 112.0
const TH := 56.0
const MID := Vector2(627, 344)   # the middle of the field on screen; it turns about this point
static var spin := 0.0            # how far the field is turned, in quarter turns

var R: Dictionary
var B: Dictionary
var V := {}            # unit id -> what is on screen: pos, hp, guard, alpha, flash, hop
var tiles := []        # tiles as currently shown
var queue := []
var wait := 0.0
var floats := []
var clock := 0.0
var sel := -1
var skill := ""
var hover := Vector2i(-9, -9)
var undo := []
var fc := {}           # damage forecast for friends
var pv := {}           # preview of the hovered skill
var pv_key := ""
var reach := []
var targets := []
var hud: Control
var info: VBoxContainer
var info_key := ""
var hover_skill := ""
var banner := ""
var banner_t := 0.0
var help: Control
var turn_id := -1       # whose turn it was when we last looked
var line := []         # the turn order on show, which lags behind the rules during playback
var strip: Control
var strip_ids := []    # [rect, unit id] for each portrait
var shown_round := 1
var over_id := -1      # unit whose portrait is under the mouse
var ended := false
var fast := false
var fx := BattleFx.new()
var spin_to := 0.0     # where the turn is heading
var see := false       # the player asked to see through everyone
var room := {}         # the hazard as currently shown
var met: Control       # the note that explains a kind of fight the first time
var ghost := 0.0       # how faded everyone is right now, 0 to 1
static var pace := 1.0  # tests raise this so they do not sit through every animation

func setup(run: Dictionary) -> void:
	R = run
	B = R.battle
	B.fx = []

func _ready() -> void:
	# offsets too: inside the tree, anchors alone keep the old size of zero and no click ever lands
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	spin_to = roundf(spin)
	spin = spin_to
	tiles = B.tiles.duplicate()
	room = B.get("hazard", {}).duplicate()
	for u in B.units:
		if not u.dead:
			V[u.id] = _shown(u)
	hud = Control.new()
	hud.set_anchors_preset(PRESET_FULL_RECT)
	hud.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(hud)
	line = E.upcoming(B)
	_changed()
	var goal: String = B.get("goal", {}).get("kind", "")
	say_banner("%s" % (Foes.DATA[Run.boss_of(R)].name if B.boss else (Rooms.GOALS[goal].name if goal != "" and B.round == 1 else "Round %d" % B.round)))
	if R.fights == 0 and B.round == 1:
		show_help()
	elif goal != "" and not R.get("met", []).has(goal):
		R.met = R.get("met", []) + [goal]
		show_goal()

func _shown(u: Dictionary) -> Dictionary:
	return {pos = at(u.x, u.y, u.size), hp = u.hp, guard = u.guard, alpha = 0.35 if u.down else 1.0, flash = 0.0, hop = 0.0, lunge = Vector2.ZERO, gone = u.down, u = u,
		face = -1.0 if u.side == "foe" else 1.0, look = -1.0 if u.side == "foe" else 1.0, path = [], how = "", step = 0.0, stride = 0.0, act = "", act_t = 0.0, hurt = 0.0, rise = 1.0, fall = 1.0 if u.down else 0.0, leap = {}, sink = 0.0}

func say_banner(s: String) -> void:
	banner = s
	banner_t = 1.3

# ---------- geometry
static func at(x: float, y: float, size := 1) -> Vector2:
	var o := (size - 1) * 0.5
	var p := Vector2(x + o - (E.W - 1) * 0.5, y + o - (E.H - 1) * 0.5).rotated(spin * PI / 2)
	return MID + Vector2((p.x - p.y) * TW / 2, (p.x + p.y) * TH / 2)

static func cell_at(p: Vector2) -> Vector2i:
	var d := p - MID
	var a := d.x / (TW / 2)
	var b := d.y / (TH / 2)
	var q := Vector2((a + b) / 2, (b - a) / 2).rotated(-spin * PI / 2) + Vector2(E.W - 1, E.H - 1) * 0.5
	return Vector2i(int(floor(q.x + 0.5)), int(floor(q.y + 0.5)))

## Turns the field a quarter to the right (1) or left (-1). Only the view turns: nothing in the fight changes.
func turn_field(way: int) -> void:
	if queue.is_empty() and wait <= 0 and spin == spin_to:
		spin_to += way
		Sfx.play("move")

func see_through() -> void:
	see = not see
	Sfx.play("tap")
	_hud()

func _spin(dt: float) -> void:
	if spin == spin_to:
		return
	spin = move_toward(spin, spin_to, dt * 3.4)
	if spin == spin_to:
		spin_to = fposmod(spin_to, 4.0)
		spin = spin_to
	for id in V:
		V[id].pos = at(V[id].u.x, V[id].u.y, V[id].u.size)
	floats = floats.filter(func(f): return f.t >= 0)
	hover = pick_cell(get_local_mouse_position())
	info_key = ""
	if spin == spin_to:
		_face_up()

## Is this tile, or anyone standing on it, behind a boss?
func hidden(x: int, y: int) -> bool:
	var p := at(x, y)
	for id in V:
		var v: Dictionary = V[id]
		if v.u.size > 1 and not v.gone and not E.covers(v.u, x, y) and v.pos.y > p.y and absf(p.x - v.pos.x) < 92 and p.y > v.pos.y - 205:
			return true
	return false

func diamond(x: int, y: int, k := 0.92) -> PackedVector2Array:
	var c := at(x, y)
	return PackedVector2Array([c + Vector2(0, -TH / 2 * k), c + Vector2(TW / 2 * k, 0), c + Vector2(0, TH / 2 * k), c + Vector2(-TW / 2 * k, 0)])

# ---------- state changes
func busy() -> bool:
	return not queue.is_empty() or wait > 0 or ended or spin != spin_to

func unit(id: int):
	return E.by_id(B, id)

## Only the crew member whose turn it is can act; anyone can be looked at.
func acting() -> bool:
	return sel >= 0 and sel == turn_id

func _follow_turn() -> void:
	var u = E.current(B)
	var id: int = u.id if u != null and u.side == "crew" and E.alive(u) else -1
	if id != turn_id or not E.alive(unit(sel) if sel >= 0 else null):
		turn_id = id
		sel = id

func _changed() -> void:
	if B.over == "" and not E.alive(E.current(B)):
		undo = []
		E.end_turn(B) # they fell on their own turn
	queue.append_array(B.fx)
	B.fx = []
	pv = {}
	pv_key = ""
	fc = E.forecast(B) if B.over == "" else {}
	_follow_turn()
	_retarget()
	if queue.is_empty():
		_hud()

func _retarget() -> void:
	reach = []
	targets = []
	var u = unit(sel) if sel >= 0 else null
	if not E.alive(u) or not acting():
		skill = ""
		return
	if skill != "" and not E.can_use(B, u, skill):
		skill = ""
	if skill != "":
		targets = E.targets(B, u, skill)
	elif not u.moved:
		reach = E.reach(B, u, u.move).slice(1)
	info_key = ""

func select(id: int) -> void:
	sel = id
	skill = ""
	Sfx.play("tap")
	_retarget()
	_hud()

func pick_skill(id: String) -> void:
	var u = unit(sel)
	if busy() or not acting() or not E.alive(u) or not E.can_use(B, u, id):
		return
	skill = "" if skill == id else id
	_retarget()
	pv_key = ""
	_hud()
	if skill != "" and targets.is_empty():
		_float(sel, "Nothing in reach", UI.BONE, 20)

func click(c: Vector2i) -> void:
	if B.over != "" or busy():
		return
	var u = unit(sel) if sel >= 0 else null
	if skill != "" and E.alive(u):
		if targets.any(func(t): return t[0] == c.x and t[1] == c.y):
			undo = []
			E.use_skill(B, u, skill, c.x, c.y)
			skill = ""
			_changed()
			return
	var o = E.unit_at(B, c.x, c.y)
	if o != null and o.side == "crew":
		select(o.id)
		return
	if skill != "":
		skill = ""
		_retarget()
		_hud()
		return
	if E.alive(u) and acting() and reach.any(func(t): return t[0] == c.x and t[1] == c.y):
		undo.append(E.clone(B))
		E.move_crew(B, u, c.x, c.y)
		_changed()

func do_undo() -> void:
	if undo.is_empty() or busy():
		return
	var old: Dictionary = undo.pop_back()
	old.fx = []
	R.battle = old
	B = old
	tiles = B.tiles.duplicate()
	for u in B.units:
		if not u.dead:
			V[u.id] = _shown(u)
	skill = ""
	_changed()

func end_turn() -> void:
	if busy() or B.over != "":
		return
	Sfx.play("turn")
	undo = []
	skill = ""
	E.end_turn(B)
	_changed()
	Run.save(R)

func cycle() -> void:
	var list := E.crew(B)
	if list.is_empty():
		return
	var i := 0
	for k in list.size():
		if list[k].id == sel:
			i = k + 1
	select(list[i % list.size()].id)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var c := pick_cell(e.position)
		if c != hover:
			hover = c
			info_key = ""
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT:
			fast = true
			hover = pick_cell(e.position)
			click(hover)
		elif e.button_index == MOUSE_BUTTON_RIGHT and not busy():
			skill = ""
			if turn_id >= 0:
				sel = turn_id
			_retarget()
			_hud()

## Prefer the figure under the cursor, then the tile.
func pick_cell(p: Vector2) -> Vector2i:
	var c := cell_at(p)
	var me = unit(sel) if sel >= 0 else null
	if skill != "" and me != null:
		var kind: String = Skills.DATA[skill].aim
		if kind == "cage" and not targets.is_empty() and E.inb(c.x, c.y):
			return Vector2i(targets[0][0], targets[0][1])
		if kind == "self" and E.inb(c.x, c.y):
			return Vector2i(me.x, me.y) # nothing to aim: a click anywhere on the field will do
		if kind == "dir" and E.inb(c.x, c.y) and (c.x == me.x) != (c.y == me.y):
			return Vector2i(me.x + signi(c.x - me.x), me.y + signi(c.y - me.y)) # any tile that way
		if kind in ["line", "unit", "stone", "down"]:
			# a figure covers the tiles behind it, so clicking its body must mean the figure
			var hit := c
			var front := -1.0
			for t in targets:
				var o = E.unit_at(B, t[0], t[1])
				if o == null:
					continue
				var q := at(o.x, o.y, o.size)
				var k := 1.0 if o.size == 1 else 2.3
				if absf(p.x - q.x) < 30 * k and p.y < q.y + 14 and p.y > q.y - 84 * k and q.y > front:
					front = q.y
					hit = Vector2i(t[0], t[1])
			if front > 0:
				return hit
		if targets.any(func(t): return t[0] == c.x and t[1] == c.y):
			return c
	if E.unit_at(B, c.x, c.y) != null or (skill == "" and reach.any(func(t): return t[0] == c.x and t[1] == c.y)):
		return c
	var best := c
	var low := -1.0
	for u in (E.live(B) if ghost < 0.5 else []):
		var q := at(u.x, u.y, u.size)
		var s := 1.0 if u.size == 1 else 2.3
		if absf(p.x - q.x) < 30 * s and p.y < q.y + 14 and p.y > q.y - 84 * s and q.y > low:
			low = q.y
			best = Vector2i(u.x, u.y)
	return best

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo:
		return
	match e.keycode:
		KEY_TAB: cycle()
		KEY_E, KEY_SPACE: end_turn()
		KEY_Z: do_undo()
		KEY_H: show_help()
		KEY_Q: turn_field(-1)
		KEY_R: turn_field(1)
		KEY_F: see_through()
		KEY_C, KEY_V:
			var id := "carry" if e.keycode == KEY_C else "unlock"
			if sel >= 0 and Skills.kit(B, unit(sel)).has(id):
				pick_skill(id)
		KEY_ESCAPE:
			if help: help.queue_free(); help = null
			if met: met.queue_free(); met = null
			skill = ""
			_retarget()
			_hud()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			var u = unit(sel)
			if E.alive(u):
				var acts: Array = u.skills.filter(func(k): return Skills.is_active(k))
				var i: int = e.keycode - KEY_1
				if i < acts.size():
					pick_skill(acts[i])

# ---------- playback
func _process(dt: float) -> void:
	dt *= pace
	clock += dt
	banner_t = maxf(0, banner_t - dt)
	dt *= 1.9 if fast else 1.0
	fx.tick(dt)
	_spin(dt)
	ghost = move_toward(ghost, 1.0 if see or Input.is_key_pressed(KEY_ALT) else 0.0, dt * 6)
	var jolt := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * minf(fx.shake, 14.0) * 0.55
	position = jolt
	hud.position = -jolt
	for id in V:
		var v: Dictionary = V[id]
		_travel(v, dt)
		v.look = move_toward(v.look, v.face, dt * 11)
		v.hurt = maxf(0, v.hurt - dt * 3.2)
		v.rise = minf(1, v.rise + dt * 4.5)
		if v.act != "":
			v.act_t += dt
			if v.act_t >= Rig.ACTS[v.act][0]:
				v.act = ""
		v.flash = maxf(0, v.flash - dt * 4)
		v.hop = maxf(0, v.hop - dt * 4)
		v.lunge = v.lunge.lerp(Vector2.ZERO, minf(1, dt * 9))
		if v.gone:
			v.fall = minf(1, v.fall + dt * 2.6)
			if v.u.side != "crew":
				v.alpha = maxf(0.0, v.alpha - dt * 2.4)
	for f in floats:
		f.t += dt
	floats = floats.filter(func(f): return f.t < 1.1)
	if wait > 0:
		wait -= dt
	while wait <= 0 and not queue.is_empty():
		wait = _play(queue.pop_front())
		if queue.is_empty():
			fast = false
			_settle()
	if queue.is_empty() and wait <= 0 and B.over != "" and not ended:
		ended = true
		Sfx.play("win" if B.over == "win" else "lose")
		say_banner("The way is clear" if B.over == "win" else ("The coffin breaks open" if E.coffin(B).dead else "Nobody left to carry it"))
		banner_t = 9
		get_tree().create_timer(1.5).timeout.connect(func(): finished.emit())
	_preview()
	_show_info()
	queue_redraw()

func _settle() -> void:
	_face_up()
	tiles = B.tiles.duplicate()
	room = B.get("hazard", {}).duplicate()
	line = E.upcoming(B)
	for u in B.units:
		if E.alive(u) and V.has(u.id):
			V[u.id].hp = u.hp
			V[u.id].guard = u.guard
			V[u.id].u = u
	_hud()

func _float(id: int, s: String, col: Color, size := 24) -> void:
	if V.has(id):
		var n := floats.filter(func(f): return f.id == id and f.t < 0.5).size()
		var tall := 98.0 if V[id].u.size == 1 else 210.0
		floats.append({id = id, p = V[id].pos + Vector2(0, -tall - n * 20), s = s, c = col, t = 0.0, z = size})

func _play(e: Dictionary) -> float:
	var v = V.get(e.get("id", -1))
	match e.t:
		"move":
			if v == null: return 0.0
			return _go(v, e)
		"fall":
			if v == null: return 0.0
			v.path = [at(e.x, e.y)]
			v.how = "shove"
			v.sink = 0.01
			_float(e.id, "Into the pit!", UI.GOLD)
			fx.after(0.3, func(): fx.dust(at(e.x, e.y), 9); fx.shake = 6)
			return 0.42
		"dmg":
			if v == null: return 0.0
			v.hp = e.hp
			v.guard = e.guard
			v.flash = 1.0
			if e.n or v.u.side != "foe":
				v.hurt = 1.0 if e.n else 0.4
				if e.n:
					Moves.wound(fx, v.u, chest(e.id), e.tag, e.n >= 6)
				else:
					fx.burst(chest(e.id), UI.TEAL, 7, 150, {kind = "spark", size = 3.0, life = 0.3})
			if e.blocked: _float(e.id, "Guard %d" % e.blocked, UI.TEAL, 19)
			if e.n: _float(e.id, "-%d" % e.n, {sin = UI.PURPLE, shock = Color("f7e27a"), chain = Color("c9ccd6")}.get(e.tag, UI.RED), 28 if e.n < 10 else 40)
			Sfx.play("hurt" if E.is_friend(v.u) else {sin = "sin", chain = "chain", shock = "zap"}.get(e.tag, "hit"))
			if v.u.side == "coffin" and e.n and randf() < 0.6:
				floats.append({id = -1, p = v.pos + Vector2(0, -120), s = "\"%s\"" % Data.BARKS.hurt.pick_random(), c = UI.BONE, t = -1.0, z = 18})
			return 0.17
		"die":
			if v == null: return 0.0
			v.gone = true
			v.act = ""
			var where: Vector2 = v.pos
			if v.u.side != "crew" and v.sink == 0.0:
				if v.u.side == "foe":
					fx.after(0.16, func(): fx.burst(where - Vector2(0, 20), Color("4a4050"), 9, 80, {kind = "puff", size = 11.0, life = 0.7, up = 40.0}))
					fx.bit(where - Vector2(0, 40), Color.WHITE, {tex = "fx_skull", size = 13.0, life = 1.0, v = Vector2(0, -85), delay = 0.2})
				else:
					fx.burst(where - Vector2(0, 34), Color("8d8b84"), 10, 190, {tex = "fx_shard", size = 9.0, life = 0.6, up = 90.0, g = 560.0, floor = where.y + 14})
				if v.u.size > 1:
					fx.shake = 18
			Sfx.play("die")
			if v.u.side == "crew": _float(e.id, "%s falls" % v.u.name, UI.RED)
			return 0.06 if v.u.kind in ["urn", "cage"] else 0.3
		"heal":
			if v == null: return 0.0
			v.hp = e.hp
			_float(e.id, "+%d" % e.n, UI.GREEN)
			fx.burst(foot(e.id), UI.GREEN, 7, 40, {size = 3.5, life = 0.7, up = 90.0})
			Sfx.play("heal")
			return 0.1
		"guard":
			if v == null: return 0.0
			v.guard = e.guard
			_float(e.id, "Guard +%d" % e.n, UI.TEAL, 19)
			fx.ring(foot(e.id), 44, UI.TEAL, 0.35, {w = 4.0})
			Sfx.play("guard")
			return 0.05
		"say":
			_float(e.id, e.s, UI.PURPLE if e.s.begins_with("Sin") or e.s.begins_with("Curse") else UI.BONE, 19)
			return 0.07
		"spawn":
			V[e.u.id] = _shown(E.by_id(B, e.u.id) if E.by_id(B, e.u.id) != null else e.u)
			V[e.u.id].hp = e.u.hp
			V[e.u.id].pos = at(e.u.x, e.u.y, e.u.size)
			V[e.u.id].gone = false
			V[e.u.id].alpha = 1.0
			V[e.u.id].fall = 0.0
			V[e.u.id].rise = 0.05
			fx.dust(V[e.u.id].pos, 8)
			if e.u.side == "foe":
				fx.burst(V[e.u.id].pos, Color("7d5a3c"), 6, 110, {tex = "fx_dirt", size = 8.0, life = 0.55, up = 150.0, g = 620.0, floor = V[e.u.id].pos.y + 14})
			return 0.26
		"bump":
			if v:
				v.hop = 0.6
				fx.burst(chest(e.id), UI.BONE, 7, 180, {kind = "spark", size = 3.5, life = 0.28})
				fx.dust(foot(e.id), 5)
				fx.shake = maxf(fx.shake, 6)
			Sfx.play("bump")
			return 0.1
		"zap":
			if V.has(e.a) and V.has(e.b):
				var to := chest(e.b)
				fx.bolt(to - Vector2(randf_range(-40, 40), 430) if e.get("sky", false) else (chest(e.a) if e.get("arc", false) else tip(e.a)), to, Color("fbf0a0"), 0.32, 6.0)
				fx.shake = maxf(fx.shake, 4)
			Sfx.play("zap")
			return 0.09
		"chain":
			if V.has(e.a) and V.has(e.b):
				var ends := [e.a, e.b]
				fx.tie(func(): return chest(ends[0]), func(): return chest(ends[1]), 0.4)
			return 0.05
		"attack":
			if v == null: return 0.0
			if v.u.kind in ["ghoul", "bat", "monk", "revenant", "executioner", "robber", "leech", "champion"] and not e.cells.is_empty():
				var to := at(e.cells[0][0], e.cells[0][1])
				fx.after(Rig.ACTS[Moves.FOE_POSE[v.u.kind]][1] - 0.06, func(): v.lunge = (to - v.pos).limit_length(40))
			return Moves.attack(self, e)
		"skill":
			if v == null: return 0.0
			return Moves.skill(self, e)
		"tile":
			tiles[e.y * E.W + e.x] = e.to
			if e.to == "crack":
				Sfx.play("bump")
				fx.dust(at(e.x, e.y), 5)
				return 0.06
			if e.to == "pit":
				Sfx.play("bump")
				fx.dust(at(e.x, e.y), 7)
				fx.burst(at(e.x, e.y), Color("6d6058"), 8, 130, {tex = "fx_shard", size = 9.0, life = 0.6, up = 60.0, g = 620.0})
				fx.shake = 8
				return 0.12
			if e.to == "water":
				Sfx.play("water")
				fx.splash(at(e.x, e.y), 4)
			return 0.02
		"turn":
			line = e.line
			_strip()
			if v == null: return 0.0
			if v.u.side == "crew":
				_float(e.id, "%s's turn" % v.u.name, UI.GOLD, 22)
				return 0.1
			v.hop = 0.8
			return 0.22
		"bell":
			var a := at(e.cells[0][0], e.cells[0][1]) - Vector2(0, 150)
			var b := at(e.cells[-1][0], e.cells[-1][1]) - Vector2(0, 150)
			fx.shot("bell", a, b, 0.55, {arc = -105.0, size = 170.0, spin = 0.001})
			fx.after(0.27, func():
				Sfx.play("bell")
				fx.shake = 15
				for i in 3: fx.ring((a + b) / 2 + Vector2(0, 110), 150, UI.GOLD, 0.5, {delay = i * 0.1, w = 5.0}))
			room = {}
			return 0.4
		"round":
			shown_round = e.n
			say_banner("Round %d" % e.n)
			return 0.35
		"grab":
			Sfx.play("grab")
			return 0.1
	return 0.0

# ---------- where things are, for effects
func foot(id: int) -> Vector2:
	return V[id].pos + V[id].lunge if V.has(id) else Vector2.ZERO

func chest(id: int) -> Vector2:
	return foot(id) - Vector2(0, 0 if not V.has(id) else (110 if V[id].u.size > 1 else 36))

## The business end of whatever they are holding.
func tip(id: int) -> Vector2:
	if not V.has(id):
		return Vector2.ZERO
	var u: Dictionary = V[id].u
	var d: Vector2 = {"mage": Vector2(30, -60), "ranger": Vector2(36, -20), "cleric": Vector2(34, -48), "knight": Vector2(28, -42), "archer": Vector2(36, -26), "gaoler": Vector2(38, -22), "totem": Vector2(0, -66), "king": Vector2(92, -180), "queen": Vector2(76, -170), "butcher": Vector2(-30, -20)}.get(u.cls if u.side == "crew" else u.kind, Vector2(20, -36))
	return foot(id) + Vector2(d.x * signf(V[id].face), d.y)

func on_cell(c: Array) -> int:
	for id in V:
		if not V[id].gone and V[id].pos.distance_to(at(c[0], c[1], V[id].u.size)) < 30:
			return id
	return -1

func turn_to(v: Dictionary, p: Vector2) -> void:
	if absf(p.x - v.pos.x) > 6 and v.u.side != "prop" and v.u.side != "coffin":
		v.face = signf(p.x - v.pos.x)

## Starts an action facing p. Returns when it lands.
func perform(id: int, act: String, p: Vector2) -> float:
	var v: Dictionary = V[id]
	turn_to(v, p)
	v.look = v.face
	v.act = act
	v.act_t = 0.0
	return Rig.ACTS[act][1]

## Between turns everyone watches whoever matters to them.
func _face_up() -> void:
	for id in V:
		var v: Dictionary = V[id]
		if v.gone or not E.alive(v.u):
			continue
		var o = null
		if v.u.side == "foe" and v.u.intent != null:
			var hit: Array = E.aim(B, v.u, v.u.intent, v.u.x, v.u.y).hit
			if not hit.is_empty():
				turn_to(v, at(hit[0][0], hit[0][1]))
		elif v.u.side == "crew":
			o = Skills.nearest_foe(B, v.u)
			if o != null:
				turn_to(v, at(o.x, o.y, o.size))

## Sets a figure moving. Returns how long it will take.
func _go(v: Dictionary, e: Dictionary) -> float:
	var to := at(e.x, e.y, v.u.size)
	var how: String = e.get("how", "shove")
	v.how = how
	match how:
		"walk":
			v.path = e.path.map(func(c): return at(c[0], c[1], v.u.size))
			if v.path.is_empty():
				v.path = [to]
			return v.path.size() * WALK + 0.03
		"leap":
			turn_to(v, to)
			fx.dust(v.pos, 6)
			v.leap = {a = v.pos, b = to, t = 0.0, d = 0.34}
			Sfx.play("move")
			return 0.36
		"splash":
			v.pos = to
			v.rise = 0.05
			fx.splash(to, 14)
			Sfx.play("water")
			return 0.25
	v.path = [to]
	var far: float = v.pos.distance_to(to)
	if how == "dash":
		turn_to(v, to)
		v.look = v.face
		v.act = "dash"
		v.act_t = 0.0
	else:
		v.hurt = maxf(v.hurt, 0.5)
	Sfx.play("move")
	return minf(0.4, far / (950.0 if how == "dash" else 620.0)) + 0.02

const WALK := 0.17 # seconds per tile

func _travel(v: Dictionary, dt: float) -> void:
	if not v.leap.is_empty():
		v.leap.t += dt
		var k := clampf(v.leap.t / v.leap.d, 0, 1)
		v.pos = v.leap.a.lerp(v.leap.b, k)
		v.hop = sin(k * PI) * 4.5
		if k >= 1:
			v.leap = {}
			fx.dust(v.pos, 7)
		return
	if v.sink > 0 and v.path.is_empty():
		v.sink = minf(1, v.sink + dt * 3.4)
	if v.path.is_empty():
		v.stride = maxf(0, v.stride - dt * 7)
		return
	var speed: float = {"walk": 62.6 / WALK, "dash": 950.0}.get(v.how, 620.0)
	var left := speed * dt
	while left > 0 and not v.path.is_empty():
		var goal: Vector2 = v.path[0]
		if v.how == "walk":
			turn_to(v, goal)
		var d := minf(left, v.pos.distance_to(goal))
		v.pos = v.pos.move_toward(goal, left)
		left -= d
		if v.how == "walk":
			var was: float = v.step
			v.step += d / 62.6
			v.stride = minf(1, v.stride + dt * 12)
			if int(was * 2) != int(v.step * 2) and not v.u.fly:
				var c := cell_at(v.pos)
				if E.inb(c.x, c.y) and tiles[c.y * E.W + c.x] == "water":
					fx.splash(v.pos + Vector2(0, 6), 3)
				else:
					fx.dust(v.pos + Vector2(0, 10), 2)
				Sfx.play("step")
		elif randf() < dt * 40:
			fx.dust(v.pos + Vector2(0, 10), 1)
		if v.pos.distance_to(goal) < 0.5:
			v.pos = goal
			v.path.pop_front()

# ---------- previews
func _preview() -> void:
	if busy():
		pv = {}
		return
	var key := "%s %s %s" % [sel, skill, hover]
	if key == pv_key:
		return
	pv_key = key
	pv = {}
	if skill == "" or not targets.any(func(t): return t[0] == hover.x and t[1] == hover.y):
		return
	turn_to(V[sel], at(hover.x, hover.y))
	var C := E.clone(B)
	E.use_skill(C, E.by_id(C, sel), skill, hover.x, hover.y)
	var d := {}
	for u in C.units:
		var o = E.by_id(B, u.id)
		if o == null:
			continue
		var x := {hp = u.hp - o.hp, guard = u.guard - o.guard, dead = (u.dead or u.down) and not (o.dead or o.down), sin = u.sin - o.sin, stun = u.stun > o.stun, chained = u.chained and not o.chained, moved = u.x != o.x or u.y != o.y, x = u.x, y = u.y}
		if x.hp or x.guard or x.dead or x.sin or x.stun or x.chained or x.moved:
			d[u.id] = x
	pv = {d = d, fc = E.forecast(C) if C.over == "" else {}}

# ---------- drawing
func _text(p: Vector2, s: String, size: int, col: Color, kind := "bold", outline := 6) -> void:
	var f := UI.font(kind)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string_outline(f, p - Vector2(w / 2, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, UI.INK)
	draw_string(f, p - Vector2(w / 2, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _sprite(name: String, foot: Vector2, h: float, mod := Color.WHITE, flip := false, foot_k := 0.885) -> void:
	var t := UI.tex(name)
	var w := h * t.get_width() / t.get_height()
	var r := Rect2(foot.x - w / 2, foot.y - h * foot_k, w, h)
	if flip:
		draw_set_transform(Vector2(foot.x * 2, 0), 0, Vector2(-1, 1))
	draw_texture_rect(t, r, false, mod)
	if flip:
		draw_set_transform(Vector2.ZERO)

func _mark(c: Array, col: Color, k := 0.9, w := 3.0) -> void:
	var p := diamond(c[0], c[1], k)
	draw_colored_polygon(p, Color(col, 0.3))
	p.append(p[0])
	draw_polyline(p, col, w, true)

func _draw() -> void:
	draw_texture_rect(UI.tex("bg_%d" % B.region), Rect2(0, -70, 1280, 720), false, Color(0.5, 0.48, 0.52))
	draw_rect(Rect2(0, 560, 1280, 160), Color("0c080c"))
	_floor()
	var idle := not busy()
	var u = unit(sel) if sel >= 0 else null
	# foe intents
	if idle and B.over == "":
		var hv = E.unit_at(B, hover.x, hover.y)
		var hot := {}
		for f in E.foes(B):
			if f.intent == null or f.stun:
				continue
			var a := E.aim(B, f, f.intent, f.x, f.y)
			var loud: bool = (hv != null and hv.id == f.id) or over_id == f.id
			for c in a.hit:
				hot[Vector2i(c[0], c[1])] = hot.get(Vector2i(c[0], c[1]), false) or loud
			if f.intent.p != "zone" and not a.hit.is_empty():
				var p0 := at(f.x, f.y, f.size)
				for c in a.hit:
					var p1 := at(c[0], c[1])
					var col := Color(UI.RED, 0.95 if loud else 0.55)
					draw_line(p0, p1, Color(UI.INK, 0.5), 7, true)
					draw_line(p0, p1, col, 4, true)
			elif not a.path.is_empty():
				draw_line(at(f.x, f.y), at(a.path[-1][0], a.path[-1][1]), Color(UI.RED, 0.35), 3, true)
		for c in hot:
			_mark([c.x, c.y], Color("ff5a4a") if hot[c] else UI.RED, 0.84 + sin(clock * 4) * 0.02, 4.0 if hot[c] else 2.5)
		for s in B.spawns:
			_mark([s.x, s.y], UI.PURPLE, 0.6)
			_text(at(s.x, s.y) + Vector2(0, 6), "something stirs", 15, UI.PURPLE)
		if E.floods(B, B.round + 1):
			for y in E.H:
				_mark([B.flood, y], UI.TEAL, 0.5, 1.5)
		if room.get("kind", "") == "bell" and room.next == B.round + 1:
			# the bell's lane, with arrows the way it will go
			var way := Vector2(room.way, 0) if room.row else Vector2(0, room.way)
			for c in Rooms.lane(B):
				_mark(c, Color("f0a037"), 0.7, 2.0)
				var m := at(c[0], c[1])
				var to := (at(c[0] + way.x, c[1] + way.y) - m) * 0.2
				var side := to.orthogonal() * 0.9
				draw_colored_polygon(PackedVector2Array([m + to, m - to + side, m - to - side]), Color(Color("ffc66a"), 0.75 + 0.2 * sin(clock * 5 + c[0] + c[1])))
		for i in tiles.size():
			if tiles[i] == "crack":
				_mark([i % E.W, i / E.W], Color("f0a037"), 0.86 + 0.02 * sin(clock * 9 + i), 2.0)
	if idle and E.alive(u):
		_mark([u.x, u.y], UI.GOLD, 0.95, 4)
		for c in reach:
			_mark(c, Color("d9d2a4"), 0.62, 2)
		for c in targets:
			_mark(c, UI.GOLD, 0.82, 3)
	var over = unit(over_id) if over_id >= 0 else null
	if E.alive(over):
		for i in over.size:
			for j in over.size:
				_mark([over.x + i, over.y + j], UI.BONE, 0.95, 4)
	if E.inb(hover.x, hover.y) and idle:
		var p := diamond(hover.x, hover.y, 0.98)
		p.append(p[0])
		draw_polyline(p, UI.BONE, 2, true)
	fx.draw_under(self)
	# everything standing, back to front
	var things := []
	for y in E.H:
		for x in E.W:
			if tiles[y * E.W + x] == "rock":
				things.append([at(x, y).y, "rock", at(x, y)])
	for i in B.items:
		things.append([at(i.x, i.y).y, "item", i])
	for id in V:
		if V[id].alpha > 0.01:
			things.append([V[id].pos.y + (0.5 if not V[id].gone else -8.0), "unit", id])
	if room.get("kind", "") == "bell" and room.has("at"):
		things.append([999.0, "bell", 0])
	things.sort_custom(func(a, b): return a[0] < b[0])
	for t in things:
		match t[1]:
			"bell":
				var lane := Rooms.lane({hazard = room})
				var step := at(lane[0][0], lane[0][1]) - at(lane[1][0], lane[1][1])
				var sway := sin(clock * 1.6) * (0.12 if room.get("next", 0) == B.round + 1 else 0.04)
				draw_set_transform(at(lane[0][0], lane[0][1]) + step * 0.9 - Vector2(0, 170), sway)
				draw_line(Vector2(0, -260), Vector2(0, 8), UI.INK, 7)
				draw_line(Vector2(0, -260), Vector2(0, 8), Color("8a5a30"), 3)
				_sprite("bell", Vector2(0, 104), 118, Color(1, 1, 1, 1 - 0.7 * ghost))
				draw_set_transform(Vector2.ZERO)
			"rock":
				_sprite("rock", t[2] + Vector2(0, 14), 96)
			"item":
				var p := at(t[2].x, t[2].y)
				_sprite("crate", p + Vector2(0, 10 + sin(clock * 3) * 2), 62)
				_text(p + Vector2(24, -26), str(t[2].t), 17, UI.GOLD)
			"unit":
				_unit(t[2])
	if idle and ghost < 0.5:
		_show_hidden(u)
	for id in V:
		if not V[id].gone and V[id].alpha > 0.5:
			_plate(id, idle)
	if idle and turn_id >= 0 and V.has(turn_id):
		# whose turn it is
		var q: Vector2 = V[turn_id].pos + Vector2(0, -106 - absf(sin(clock * 3.2)) * 9)
		draw_colored_polygon(PackedVector2Array([q + Vector2(-13, -13), q + Vector2(13, -13), q + Vector2(0, 7)]), UI.INK)
		draw_colored_polygon(PackedVector2Array([q + Vector2(-8, -10), q + Vector2(8, -10), q + Vector2(0, 2)]), UI.GOLD)
	fx.draw_over(self)
	for i in 14:
		# dust hanging in the candlelight
		var m := Vector2(fposmod(i * 137.0 + clock * (7 + i % 5), 1240), 90 + fposmod(i * 71.0 - clock * (5 + i % 4), 440))
		draw_circle(m, 1.6 + i % 3 * 0.5, Color(1, 0.86, 0.6, 0.16 + 0.12 * sin(clock * 1.3 + i * 2.0)))
	for f in floats:
		if f.t < 0 or f.t < 1.1:
			var a := clampf(2.2 - maxf(0, f.t) * 2, 0, 1)
			_text(f.p - Vector2(0, maxf(0, f.t) * 34), f.s, f.z, Color(f.c, a), "bold", int(7 * a))
	if banner_t > 0 and banner != "":
		_text(Vector2(620, 138), banner, 46, Color(UI.BONE, minf(1, banner_t * 2)), "title", int(12 * minf(1, banner_t * 2)))

## Whatever a boss is standing in front of, drawn again over it: people, and the edges of tiles that matter.
func _show_hidden(u) -> void:
	for id in V:
		var o: Dictionary = V[id].u
		if o.size == 1 and not V[id].gone and hidden(o.x, o.y):
			_unit(id, 0.55)
	var edge := func(c: Array, col: Color, k: float):
		if hidden(c[0], c[1]):
			var p := diamond(c[0], c[1], k)
			p.append(p[0])
			draw_polyline(p, col, 2.5, true)
	for f in E.foes(B):
		if f.intent != null and not f.stun:
			for c in E.aim(B, f, f.intent, f.x, f.y).hit:
				edge.call(c, Color("ff7a68"), 0.84)
	if E.alive(u):
		for c in reach:
			edge.call(c, Color("f3ecc0"), 0.62)
		for c in targets:
			edge.call(c, UI.GOLD, 0.82)
	if E.inb(hover.x, hover.y):
		edge.call([hover.x, hover.y], Color.WHITE, 0.98)

func _floor() -> void:
	var cells := []
	for y in E.H:
		for x in E.W:
			cells.append([at(x, y), x, y])
	cells.sort_custom(func(a, b): return a[0].y < b[0].y or (a[0].y == b[0].y and a[0].x < b[0].x))
	var turning := spin != spin_to
	for q in cells:
		var x: int = q[1]
		var y: int = q[2]
		var c: Vector2 = q[0]
		var t: String = tiles[y * E.W + x]
		var name := "floor_%d_%d" % [B.region, (x * 7 + y * 5 + x * y) % 3]
		var bob := 0.0
		if t == "water":
			name = "water"
			bob = 3 + sin(clock * 1.7 + x + y * 0.7) * 1.5
		elif t == "pit":
			name = "pit"
		if turning:
			# mid-turn a tile is not a diamond, so lay just its top face on the slanted square
			var pts := PackedVector2Array([at(x - 0.5, y - 0.5), at(x + 0.5, y - 0.5), at(x + 0.5, y + 0.5), at(x - 0.5, y + 0.5)])
			var uv := PackedVector2Array([Vector2(132, 12) / Vector2(264, 200), Vector2(244, 66) / Vector2(264, 200), Vector2(132, 120) / Vector2(264, 200), Vector2(20, 66) / Vector2(264, 200)])
			draw_colored_polygon(pts, Color.WHITE, uv, UI.tex(name))
			continue
		var k := TW / 232.0
		draw_texture_rect(UI.tex(name), Rect2(c.x - 132 * k, c.y - 66 * k + bob, 264 * k, 200 * k), false)
		if t == "crack":
			draw_texture_rect(UI.tex("crack"), Rect2(c.x - 132 * k + sin(clock * 31 + x) * 0.7, c.y - 66 * k, 264 * k, 200 * k), false)
		elif E.is_exit(B, x, y):
			draw_texture_rect(UI.tex("exit"), Rect2(c.x - 132 * k, c.y - 66 * k + bob, 264 * k, 200 * k), false, Color(1, 1, 1, 0.85 + 0.15 * sin(clock * 2.4)))
			for i in 4:
				draw_colored_polygon(PackedVector2Array([c + Vector2(-30, 0), c + Vector2(30, 0), c + Vector2(44, -40.0 * (i + 1)), c + Vector2(-44, -40.0 * (i + 1))]), Color(1, 0.8, 0.42, 0.055))

func _unit(id: int, veil := 1.0) -> void:
	var v: Dictionary = V[id]
	var u: Dictionary = v.u
	var big: bool = u.size > 1
	var p: Vector2 = v.pos + v.lunge
	var h := 252.0 if big else 112.0
	if u.elite: h = 134
	if u.kind == "coffin": h = 116
	if u.kind in ["stone", "totem"]: h = 104 if u.max < 9 or u.kind == "totem" else 128
	if u.kind == "urn": h = 84
	if u.kind == "cage": h = 130
	if u.kind == "altar": h = 142
	if ghost > 0 and not v.gone and veil == 1.0:
		# faded figures still show whose tile is whose
		var col := UI.RED if u.side == "foe" else (UI.class_color(u.cls).lightened(0.2) if u.side == "crew" else UI.GOLD)
		for i in u.size:
			for j in u.size:
				_mark([u.x + i, u.y + j], Color(col, ghost), 0.74, 4)
	draw_set_transform(v.pos + Vector2(0, 6), 0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, (78.0 if big else 34.0) * (1.0 - v.sink) * clampf(1.0 - v.hop * 0.08, 0.5, 1.0), Color(0, 0, 0, 0.42 * v.alpha))
	draw_set_transform(Vector2.ZERO)
	var fly := -16.0 + sin(clock * 3 + id) * 5 if u.fly else 0.0
	var name: String = u.kind
	if u.side == "crew": name = "%s_%s" % [u.cls, u.race]
	var mod := Color(1, 1, 1, v.alpha)
	if v.flash > 0: mod = Color(1 + v.flash * 0.7, 1 - v.flash * 0.3, 1 - v.flash * 0.35, v.alpha)
	elif u.stun: mod = Color(0.62, 0.62, 0.78, v.alpha)
	elif u.elite and not Foes.DATA[u.kind].get("elite", false): mod = Color(1.12, 0.86, 0.8, v.alpha)
	mod.a *= veil * (1.0 - 0.8 * ghost)
	var foot := p + Vector2(0, 14 + fly - v.hop * 14)
	if u.kind == "bat": foot.y += 34
	var c := cell_at(v.pos)
	if not u.fly and not big and v.sink == 0 and E.inb(c.x, c.y) and tiles[c.y * E.W + c.x] == "water":
		# ripples round anyone standing in it
		for i in 2:
			var k := fposmod(clock * 0.6 + i * 0.5 + id * 0.23, 1.0)
			var pts := PackedVector2Array()
			for j in 25:
				pts.append(v.pos + Vector2(cos(j * TAU / 24) * (24 + k * 26), 8 + sin(j * TAU / 24) * (11 + k * 12)))
			draw_polyline(pts, Color(Color("a9d6c4"), 0.55 * (1 - k)), 2, true)
	if v.gone and u.side == "crew":
		mod = mod.lerp(Color(0.5, 0.45, 0.55, 0.8), v.fall)
	var kind: String = u.cls if u.side == "crew" else u.kind
	if Rig.has(kind):
		var pose := Rig.idle(kind, clock * (0.35 if v.gone or u.stun else 1.0), id)
		if v.stride > 0:
			Rig.walk(pose, kind, v.step, v.stride)
		if v.act != "":
			Rig.act(pose, kind, v.act, v.act_t)
		if v.hurt > 0:
			Rig.hurt(pose, v.hurt)
		if u.stun or v.gone:
			pose.shut = true
		pose.root.sy *= v.rise
		if v.fall > 0:
			var k := ease(v.fall, 2.0)
			if u.side == "crew":
				pose.root.rot -= 1.5 * k
				foot.y += 4 * k
			elif u.side == "foe":
				pose.root.rot -= 0.9 * k
				pose.root.sy *= 1.0 - 0.35 * k
		if v.sink > 0:
			h *= 1.0 - 0.75 * v.sink
			foot.y += 30 * v.sink
			pose.root.rot += v.sink * 2.4
			mod.a *= 1.0 - v.sink
		Rig.draw(self, kind, u.race, foot + Vector2(0, 26 if big else 0), h, v.look, pose, mod)
	elif u.kind == "cage":
		if not v.gone:
			var c2: Dictionary = B.goal.get("who", {})
			if not c2.is_empty():
				Rig.draw(self, c2.cls, c2.race, foot - Vector2(0, 5), 84, -1.0, Rig.idle(c2.cls, clock, id), mod)
		_sprite("cage", foot + Vector2(0, 4), h * v.rise, mod)
	else:
		if u.kind == "urn" and not v.gone: # it gurgles
			draw_set_transform(foot, sin(clock * 2.2 + id) * 0.03, Vector2(1 + sin(clock * 4.4 + id) * 0.025, 1 - sin(clock * 4.4 + id) * 0.025))
			_sprite(name, Vector2.ZERO, h * v.rise, mod)
			draw_set_transform(Vector2.ZERO)
		else:
			_sprite(name, foot, h, mod, u.side == "foe")
	if u.stun and not v.gone:
		for i in 3:
			var a := clock * 3.2 + i * TAU / 3
			_icon("m_stun", p + Vector2(cos(a) * 24, -h * 0.82 + sin(a) * 7), 15)
	if u.chained and not v.gone:
		_icon("m_chain", p + Vector2(0, -14), 26)

func _icon(name: String, p: Vector2, s: float) -> void:
	draw_texture_rect(UI.tex(name), Rect2(p - Vector2(s, s) / 2, Vector2(s, s)), false)

func _plate(id: int, idle: bool) -> void:
	var v: Dictionary = V[id]
	var u: Dictionary = v.u
	if u.side == "prop":
		_text(v.pos + Vector2(0, 24), str(v.hp), 16, UI.DIM)
		return
	var big: bool = u.size > 1
	var w := 130.0 if big else 58.0
	var p: Vector2 = v.pos + Vector2(-w / 2, 40 if big else 18)
	draw_rect(Rect2(p - Vector2(2, 2), Vector2(w + 4, 12)), UI.INK)
	draw_rect(Rect2(p, Vector2(w * clampf(float(v.hp) / u.max, 0, 1), 8)), UI.RED if u.side == "foe" else (UI.GOLD if u.side == "coffin" else UI.GREEN))
	_text(p + Vector2(w / 2, 15), str(v.hp), 17, UI.BONE)
	if v.guard > 0:
		_icon("m_shield", p + Vector2(-9, 4), 24)
		_text(p + Vector2(-9, 10), str(v.guard), 15, Color.WHITE)
	var sx := w + 10
	for s in [["m_sin", u.sin], ["m_grit", u.grit if u.cls == "knight" else 0], ["m_water", 1 if u.side == "foe" and E.is_wet(B, u) else 0]]:
		if s[1] > 0:
			_icon(s[0], p + Vector2(sx, 2), 23)
			if s[0] != "m_water": _text(p + Vector2(sx + 12, 14), str(s[1]), 16, UI.BONE)
			sx += 25
	if not idle or B.over != "":
		return
	var tall := 226.0 if big else (118.0 if u.elite else (126.0 if u.kind == "altar" else 98.0))
	var head: Vector2 = v.pos + Vector2(0, -tall)
	if u.side == "foe":
		if u.stun:
			_icon("m_stun", head, 28)
		elif u.intent != null:
			_icon("n_event" if u.intent.p == "special" and u.intent.dmg == 0 else "m_blade", head + Vector2(-9, 0), 25)
			if u.kind == "altar":
				_text(head + Vector2(13, 8), str(B.goal.left), 24, UI.PURPLE)
			if u.intent.dmg > 0:
				_text(head + Vector2(13, 8), str(E.foe_dmg(B, u, u.intent)), 21, Color("ff8a78"))
	var now: Dictionary = fc
	if not pv.is_empty(): now = pv.fc
	if E.is_friend(u) and now.has(id):
		draw_circle(head + Vector2(24, 12), 14, UI.INK)
		draw_circle(head + Vector2(24, 12), 12, UI.RED if now[id] < v.hp else Color.WHITE)
		_text(head + Vector2(24, 19), str(now[id]), 19, Color.WHITE, "bold", 5)
	elif E.is_friend(u) and fc.has(id) and not pv.is_empty():
		_icon("m_shield", head + Vector2(24, 12), 26)
	if pv.is_empty() or not idle or not pv.d.has(id):
		return
	var d: Dictionary = pv.d[id]
	var y := -16.0
	if d.moved:
		draw_line(v.pos, at(d.x, d.y, u.size), UI.INK, 8, true)
		draw_line(v.pos, at(d.x, d.y, u.size), UI.GOLD, 4, true)
		draw_circle(at(d.x, d.y, u.size), 7, UI.GOLD)
	var lines := []
	if d.dead: lines.append(["Dead" if u.side == "foe" else "Falls", UI.GOLD, 26])
	elif d.hp < 0: lines.append([str(d.hp), UI.GOLD if u.side == "foe" else UI.RED, 28])
	elif d.hp > 0: lines.append(["+%d" % d.hp, UI.GREEN, 26])
	if d.sin > 0 and not d.dead: lines.append(["Sin +%d" % d.sin, UI.PURPLE, 18])
	if d.stun and not d.dead: lines.append(["Stun", UI.BONE, 18])
	if d.chained and not d.dead: lines.append(["Chained", UI.BONE, 18])
	if d.guard > 0: lines.append(["Guard +%d" % d.guard, UI.TEAL, 18])
	for l in lines:
		_text(head + Vector2(0, y), l[0], l[2], l[1])
		y -= 21

# ---------- panels
## The order of turns along the top: this round, then the next one after the gap.
func _strip() -> void:
	if strip and is_instance_valid(strip):
		strip.queue_free()
	strip = Control.new()
	strip.mouse_filter = MOUSE_FILTER_IGNORE
	hud.add_child(strip)
	strip_ids = []
	if line.is_empty():
		return
	var first: Array = line[0]
	var second: Array = line[1]
	var n := first.size() + second.size()
	var w := minf(50, 720.0 / maxi(1, n))
	var x := 625 - (n * w + 56) / 2
	for part in 2:
		var ids: Array = first if part == 0 else second
		if part == 1:
			var cap := UI.line("Round %d" % (B.round + 1 if queue.is_empty() else shown_round + 1), 13, UI.DIM, "bold")
			cap.position = Vector2(x + 3, 24)
			strip.add_child(cap)
			x += 56
		for i in ids.size():
			var u = unit(ids[i])
			if u == null:
				continue
			var now := part == 0 and i == 0
			var p := PanelContainer.new()
			p.position = Vector2(x, 8)
			p.size = Vector2(w - 4, 52)
			p.custom_minimum_size = p.size
			p.clip_contents = true
			p.add_theme_stylebox_override("panel", UI.box(UI.PANEL2 if now else UI.DARK, UI.GOLD if now else (UI.class_color(u.cls) if u.side == "crew" else (UI.RED if u.side == "foe" else UI.TEAL)), 3 if now else 2, 2))
			if part == 1:
				p.modulate = Color(1, 1, 1, 0.6)
			var name: String = "%s_%s" % [u.cls, u.race] if u.side == "crew" else u.kind
			p.add_child(UI.pic(name, w - 10, 40, u.side == "foe"))
			p.tooltip_text = "%s, Speed %d" % [u.name, u.speed]
			p.mouse_filter = MOUSE_FILTER_STOP
			p.mouse_entered.connect(func(): over_id = u.id)
			p.mouse_exited.connect(func(): if over_id == u.id: over_id = -1)
			if u.side == "crew":
				p.gui_input.connect(func(e):
					if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not busy() and E.alive(unit(u.id)):
						select.call_deferred(u.id))
			strip.add_child(p)
			var sp := UI.line(str(u.speed), 14, UI.KEY_COLORS["Speed"], "bold")
			sp.position = Vector2(x + 4, 42)
			sp.add_theme_constant_override("outline_size", 5)
			sp.add_theme_color_override("font_outline_color", UI.INK)
			strip.add_child(sp)
			x += w

func _hud() -> void:
	for c in hud.get_children():
		c.queue_free()
	over_id = -1
	shown_round = B.round
	_strip()
	_goal_plate()
	# crew, left
	var col := VBoxContainer.new()
	col.position = Vector2(12, 12)
	hud.add_child(col)
	var many: bool = B.units.filter(func(q): return q.side == "crew").size() > 4
	if many: col.add_theme_constant_override("separation", 2)
	for u in B.units:
		if u.side != "crew":
			continue
		var on: bool = u.id == sel
		var c := UI.card((func(): select(u.id)) if E.alive(u) else null, Vector2(206, 92), UI.GOLD if on else UI.INK, 4 if many else 8)
		var h := HBoxContainer.new()
		h.mouse_filter = MOUSE_FILTER_IGNORE
		c.box.add_child(h)
		h.add_child(UI.pic("%s_%s" % [u.cls, u.race], 58, 70))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 1)
		v.mouse_filter = MOUSE_FILTER_IGNORE
		h.add_child(v)
		v.add_child(UI.line(u.name, 19, UI.class_color(u.cls).lightened(0.25), "bold"))
		v.add_child(UI.line("%d / %d HP" % [u.hp, u.max] if not u.down else "Fallen", 16, UI.BONE if not u.down else UI.RED))
		v.add_child(UI.line(_card_line(u), 15, UI.GOLD if u.id == turn_id else UI.DIM.lightened(0.2)))
		v.add_child(UI.bar(u.curse, 10, UI.PURPLE, 108, 8))
		c.node.tooltip_text = UI.tip("Curse %d of 10. Vigor %d.%s\n%s" % [u.curse, u.vigor, " Grit %d." % u.grit if u.cls == "knight" else "", " ".join(u.hexes.map(func(k): return "%s: %s" % [Data.HEXES[k].name, Data.HEXES[k].up]))])
		col.add_child(c.node)
	# loot, under the crew
	var loot := HFlowContainer.new()
	loot.position = Vector2(226, 72) if many else Vector2(14, 420)
	loot.custom_minimum_size = Vector2(70 if many else 206, 0)
	loot.add_theme_constant_override("h_separation", 2)
	hud.add_child(loot)
	for id in B.relics:
		var p := UI.pic(id, 32, 32)
		p.mouse_filter = MOUSE_FILTER_STOP
		p.tooltip_text = UI.tip("%s\n%s" % [Data.RELICS[id].name, Data.RELICS[id].text])
		loot.add_child(p)
	# right side: info, then buttons
	var side := PanelContainer.new()
	side.position = Vector2(1030, 12)
	side.custom_minimum_size = Vector2(238, 0)
	side.size.x = 238
	side.mouse_filter = MOUSE_FILTER_IGNORE
	hud.add_child(side)
	info = VBoxContainer.new()
	info.mouse_filter = MOUSE_FILTER_IGNORE
	side.add_child(info)
	info_key = ""
	var who = unit(turn_id) if turn_id >= 0 else null
	var end := UI.button("End %s's\nturn  [E]" % who.name if who != null else "End turn  [E]", end_turn, 21)
	end.position = Vector2(1090, 622)
	end.size = Vector2(178, 82)
	end.disabled = B.over != "" or not queue.is_empty()
	end.add_theme_stylebox_override("normal", UI.box(Color("7b2230"), UI.INK))
	end.add_theme_stylebox_override("hover", UI.box(Color("9b2f3d"), UI.GOLD))
	hud.add_child(end)
	var un := UI.button("Undo move  [Z]", do_undo, 16)
	un.position = Vector2(1090, 574)
	un.size = Vector2(130, 40)
	un.disabled = undo.is_empty()
	hud.add_child(un)
	var hp := UI.button("?", show_help, 18)
	hp.position = Vector2(1228, 574)
	hp.size = Vector2(40, 40)
	hud.add_child(hp)
	var x := 1090.0
	for b in [["<", func(): turn_field(-1), "Turn the field left  [Q]", 40], [">", func(): turn_field(1), "Turn the field right  [R]", 40], ["See all  [F]" if see else "See tiles  [F]", see_through, "Fade everyone so every tile can be seen. Hold Alt for a quick look.", 90]]:
		var w := UI.button(b[0], b[1], 16)
		w.position = Vector2(x, 526)
		w.size = Vector2(b[3], 40)
		w.tooltip_text = b[2]
		if b[1] == see_through and see:
			w.add_theme_stylebox_override("normal", UI.box(UI.PANEL2, UI.GOLD))
		hud.add_child(w)
		x += b[3] + 4
	# skills, bottom
	var u = unit(sel) if sel >= 0 else null
	if not E.alive(u):
		return
	var row := HBoxContainer.new()
	row.position = Vector2(12, 594)
	hud.add_child(row)
	var i := 0
	for id in u.skills:
		if not Skills.is_active(id):
			continue
		i += 1
		var s := Skills.of(u, id)
		var ok := acting() and E.can_use(B, u, id)
		var c := UI.card(func(): pick_skill(id), Vector2(196, 116), UI.GOLD if skill == id else UI.class_color(u.cls).darkened(0.35), 8)
		c.node.disabled = not ok
		c.node.modulate = Color.WHITE if ok else Color(1, 1, 1, 0.5)
		c.node.mouse_entered.connect(func(): hover_skill = id; info_key = "")
		c.node.mouse_exited.connect(func(): if hover_skill == id: hover_skill = ""; info_key = "")
		var h := HBoxContainer.new()
		h.mouse_filter = MOUSE_FILTER_IGNORE
		c.box.add_child(h)
		h.add_child(UI.pic(UI.mark(id), 34, 34))
		var used: bool = u.used.has(id)
		var nv := VBoxContainer.new()
		nv.add_theme_constant_override("separation", -3)
		nv.mouse_filter = MOUSE_FILTER_IGNORE
		h.add_child(nv)
		nv.add_child(UI.line("%d. %s" % [i, s.name], 16 if s.name.length() < 17 else 14, UI.GOLD if s.has("adds") else UI.BONE, "bold"))
		nv.add_child(UI.line("Used" if used else "Not their turn" if not acting() else "%d Vigor" % s.cost, 15, UI.DIM if used else UI.GOLD, "bold"))
		c.box.add_child(UI.rich(s.text if s.text.length() < 92 else (s.adds if s.has("adds") else s.text.get_slice(". ", 0) + "..."), 14, UI.DIM.lightened(0.2)))
		row.add_child(c.node)
	# what anyone can do
	var spot := Vector2(878, 538)
	for id in Skills.kit(B, u).filter(func(k): return Skills.DATA[k].cls == "any"):
		var s: Dictionary = Skills.DATA[id]
		var ok := acting() and E.can_use(B, u, id) and not E.targets(B, u, id).is_empty()
		var b := UI.button("%s  [%s]" % [s.name if not u.used.has(id) else "Carried already", {carry = "C", unlock = "V"}[id]], func(): pick_skill(id), 16)
		b.position = spot
		b.size = Vector2(206, 48)
		b.icon = UI.tex(UI.mark(id))
		b.expand_icon = true
		b.disabled = not ok
		if skill == id or (ok and id == "unlock"):
			b.add_theme_stylebox_override("normal", UI.box(UI.PANEL2, UI.GOLD))
		b.mouse_entered.connect(func(): hover_skill = id; info_key = "")
		b.mouse_exited.connect(func(): if hover_skill == id: hover_skill = ""; info_key = "")
		hud.add_child(b)
		spot.y -= 52
	var pas: Array = u.skills.filter(func(k): return not Skills.is_active(k))
	if not pas.is_empty():
		var flow := HBoxContainer.new()
		flow.add_theme_constant_override("separation", 4)
		flow.position = Vector2(12, 540)
		hud.add_child(flow)
		for id in pas:
			var b := PanelContainer.new()
			b.add_theme_stylebox_override("panel", UI.box(UI.DARK, UI.INK, 2, 5))
			b.add_child(UI.pic(UI.mark(id), 32, 32))
			b.mouse_entered.connect(func(): hover_skill = id; info_key = "")
			b.mouse_exited.connect(func(): if hover_skill == id: hover_skill = ""; info_key = "")
			flow.add_child(b)

func _show_info() -> void:
	if info == null or not is_instance_valid(info):
		return
	var o = E.unit_at(B, hover.x, hover.y)
	var key := "%s|%s|%s|%s" % [hover_skill, skill, hover, sel]
	if key == info_key:
		return
	info_key = key
	for c in info.get_children():
		info.remove_child(c)
		c.queue_free()
	var add := func(t: String, z := 17, col := UI.BONE, k := "body"):
		var l: Control = UI.rich(t, z, col) if k == "body" else UI.label(t, z, col, k)
		l.custom_minimum_size.x = 210
		info.add_child(l)
	var sk := hover_skill if hover_skill != "" else skill
	if sk != "":
		var s := Skills.of(unit(sel), sk) if sel >= 0 else Skills.at(sk, 0)
		add.call(s.name, 24, UI.GOLD, "title")
		add.call(s.text, 18)
		if sk == skill:
			add.call(("Click anywhere on the field to use it. Right-click cancels." if s.aim == "self" else "Click a gold target to use it. Right-click cancels.") if not targets.is_empty() else "Nothing in reach from here. Move closer, or pick another skill.", 17, UI.GOLD, "bold")
		if s.has("r") and s.r > 1:
			add.call("Range %d" % (E.srange(unit(sel), s.r) if sel >= 0 else s.r), 16, UI.DIM)
		var g := UI.glossary(s.text)
		if g != "":
			add.call(g, 15, UI.DIM)
	elif o != null and o.side == "foe":
		var d: Dictionary = Foes.DATA[o.kind]
		add.call(Foes.full_name(o), 24, UI.RED.lightened(0.2), "title")
		add.call("%d / %d HP%s" % [o.hp, o.max, ". Armour %d" % o.armor if o.armor else ""], 17, UI.BONE, "bold")
		add.call(d.text)
		if o.kind == "altar":
			add.call(Rooms.GOALS.ritual.text, 15, UI.DIM.lightened(0.2))
		if o.boss:
			add.call(Foes.HEAVY, 15, UI.DIM.lightened(0.2))
		if o.stun:
			add.call("Stunned: it will do nothing.", 17, UI.TEAL)
		elif o.intent == null:
			add.call("No attack on its next turn.", 17, UI.TEAL)
		else:
			add.call("Next: %s%s" % [o.intent.get("label", "attack"), " for %d" % E.foe_dmg(B, o, o.intent) if o.intent.dmg else ""], 17, UI.GOLD, "bold")
		for t in _states(o): add.call(t, 15)
	elif o != null and o.side == "coffin":
		add.call("The King's coffin", 24, UI.GOLD, "title")
		add.call("%d / %d HP" % [o.hp, o.max], 17, UI.BONE, "bold")
		add.call("If it breaks, he gets out and the descent is over. It cannot move by itself, but it can be dragged and shoved. Standing in water costs it 1 HP a round.")
	elif o != null and o.kind == "urn":
		add.call("Bloated urn", 24, UI.GOLD, "title")
		add.call("%d HP. Bursts when broken: %d damage to every foe around it, corners too, 3 to crew and 2 to the coffin. Shove it into something and it breaks." % [o.hp, Rooms.force(B)])
	elif o != null and o.kind == "cage":
		add.call("%s, in a cage" % B.goal.who.name, 24, UI.GOLD, "title")
		add.call("%s %s. The cage has %d HP, and if foes break it open they do not stop there." % [Data.RACES[B.goal.who.race].name, Data.CLASSES[B.goal.who.cls].name, o.hp])
		add.call("Stand beside it and press V, or smash it open yourselves.", 17, UI.GOLD, "bold")
	elif o != null and o.side == "prop":
		add.call(o.name, 24, UI.GOLD, "title")
		add.call("%d HP. Blocks paths and attacks until it is broken." % o.hp)
	elif o != null and o.side == "crew":
		add.call(o.name, 24, UI.class_color(o.cls).lightened(0.2), "title")
		add.call("%s %s, %d / %d HP" % [Data.RACES[o.race].name, Data.CLASSES[o.cls].name, o.hp, o.max], 17)
		add.call(Data.RACES[o.race].text, 16, UI.DIM)
		for t in _states(o): add.call(t, 15)
		for k in o.get("quirks", []):
			add.call(Folk.line(k), 15, UI.TEAL)
		for q in B.get("bonds", []):
			if o.id in [q.a, q.b]:
				add.call("%s, with %s: %s" % [Folk.BONDS[q.perk].name, unit(q.b if q.a == o.id else q.a).name, Folk.BONDS[q.perk].text], 15, UI.PURPLE if Folk.BONDS[q.perk].get("feud", false) else UI.GOLD)
		for hx in o.hexes:
			add.call("%s: %s" % [Data.HEXES[hx].name, Data.HEXES[hx].up], 16, UI.PURPLE)
	else:
		var tl := E.tile(B, hover.x, hover.y)
		var it = null
		for q in B.items:
			if q.x == hover.x and q.y == hover.y: it = q
		if it != null:
			add.call("A crate", 24, UI.GOLD, "title")
			add.call("Walk onto it to claim it. Gone in %d rounds." % it.t)
		elif E.is_exit(B, hover.x, hover.y):
			add.call("The way out", 24, UI.GOLD, "title")
			add.call("Get the coffin onto either of these tiles and the fight is won.")
		elif tl == "crack":
			add.call("Cracked floor", 24, UI.GOLD, "title")
			add.call("Falls away when this round ends. Foes standing here go with it. Crew scramble clear and take 4, the coffin 2.")
		elif Rooms.lane(B).any(func(c): return c[0] == hover.x and c[1] == hover.y):
			add.call("The bell's lane", 24, UI.GOLD, "title")
			add.call("The bell swings down here at the end of %s: %d to foes, 3 to crew, 2 to the coffin, and everyone is Shoved 1 along." % ["this round" if B.hazard.next == B.round + 1 else "next round", Rooms.force(B)])
		elif tl == "pit":
			add.call("Pit", 24, UI.GOLD, "title")
			add.call("Foes shoved in here do not come back. Crew cling to the edge and take 4.")
		elif tl == "water":
			add.call("Black water", 24, UI.TEAL, "title")
			add.call("Anyone standing in it is Wet. Crew who end their turn here gain 1 Curse.")
		elif tl == "rock":
			add.call("Bone pile", 24, UI.GOLD, "title")
			add.call("Blocks everything. Good for shoving foes into.")
		else:
			add.call("Round %d" % B.round, 24, UI.GOLD, "title")
			add.call("Red tiles will be hit on that foe's turn, whoever is standing there. That includes other foes.", 17)
			var hold: bool = B.get("goal", {}).get("kind", "") == "hold"
			add.call("Water rises every %s." % ("round" if hold else ("round from round 3" if E.relic(B, "moondial") else "other round from round 3")), 16, UI.TEAL)

## What this fight is about, under the turn order.
func _goal_plate() -> void:
	var goal := Rooms.status(B)
	var z: String = B.get("hazard", {}).get("kind", "")
	var parts := []
	if goal != "": parts.append(["n_" + B.goal.kind, goal, UI.GOLD, Rooms.GOALS[B.goal.kind].text])
	if z != "": parts.append(["", Rooms.HAZARDS[z].short, Color("f0a037"), "%s. Hover the marked tiles to see what happens there." % Rooms.HAZARDS[z].name if z != "urns" else "Corpse gas. Hover an urn to see what it does."])
	if parts.is_empty():
		return
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 8)
	h.position = Vector2(300, 66)
	h.size = Vector2(650, 34)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	hud.add_child(h)
	for t in parts:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UI.box(Color(UI.DARK, 0.9), t[2].darkened(0.35), 2, 6))
		p.tooltip_text = UI.wrap(t[3])
		h.add_child(p)
		var b := HBoxContainer.new()
		b.mouse_filter = MOUSE_FILTER_IGNORE
		p.add_child(b)
		if t[0] != "": b.add_child(UI.pic(t[0], 24, 24))
		b.add_child(UI.line(t[1], 17, t[2], "bold"))

## Explains this kind of fight, the first time one comes up in a run.
func show_goal() -> void:
	var g: Dictionary = Rooms.GOALS[B.goal.kind]
	met = ColorRect.new()
	met.color = Color(0.03, 0.02, 0.03, 0.6)
	met.set_anchors_preset(PRESET_FULL_RECT)
	add_child(met)
	var p := PanelContainer.new()
	p.position = Vector2(380, 210)
	p.custom_minimum_size = Vector2(520, 0)
	p.add_theme_stylebox_override("panel", UI.box(UI.PANEL, UI.GOLD, 3, 24))
	met.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.add_child(UI.pic("n_" + B.goal.kind, 64, 64))
	h.add_child(UI.line(g.name, 42, UI.GOLD, "title"))
	v.add_child(h)
	var l := UI.rich(g.text, 21)
	l.custom_minimum_size.x = 470
	v.add_child(l)
	v.add_child(UI.button("Right then", func(): met.queue_free(); met = null, 22))

func _card_line(u: Dictionary) -> String:
	if u.down:
		return ""
	if u.id == turn_id:
		return "Vigor %d%s" % [u.vigor, "" if u.moved else ", can move"]
	var up := E.upcoming(B)
	var ahead: int = (up[0] + up[1]).find(u.id)
	return "Acts next" if ahead == 1 else "Acts in %d turns" % ahead

## What every mark on a figure means, with its current number.
func _states(o: Dictionary) -> Array:
	var out := []
	if o.speed: out.append("Speed %d: %s" % [o.speed, _when(o)])
	if o.sin: out.append("Sin %d: takes %d damage at the start of its turn, ignoring Armour and Guard. Then it drops by 1." % [o.sin, o.sin])
	if o.guard: out.append("Guard %d: soaks up the next %d damage until their next turn." % [o.guard, o.guard])
	if o.chained: out.append("Chained: hurt it and every other Chained foe takes half.")
	if E.is_wet(B, o): out.append("Wet: Shock will arc to and from it.")
	if o.armor: out.append("Armour %d: takes %d off every hit, down to 1." % [o.armor, o.armor])
	if o.cls == "knight": out.append("Grit %d: spent by Knight skills for damage." % o.grit)
	if o.side == "crew": out.append("Curse %d of 10: at 10 they are Hexed, changed for good." % o.curse)
	if o.get("gift", "") != "": out.append("%s: %s" % [Foes.TRAITS[o.gift].name, Foes.TRAITS[o.gift].text])
	if o.elite: out.append("Elite: 1 more damage." if Foes.DATA[o.kind].get("elite", false) else "Crowned: more HP, and 1 more damage.")
	return out

func _when(o: Dictionary) -> String:
	if o.id == turn_id:
		return "acting now."
	var up := E.upcoming(B)
	var ahead: int = (up[0] + up[1]).find(o.id)
	return "acts next." if ahead == 1 else "%d turns away." % ahead

func show_help() -> void:
	if help and is_instance_valid(help):
		help.queue_free()
		help = null
		return
	help = ColorRect.new()
	help.color = Color(0.03, 0.02, 0.03, 0.8)
	help.set_anchors_preset(PRESET_FULL_RECT)
	add_child(help)
	var p := PanelContainer.new()
	p.position = Vector2(270, 6)
	p.custom_minimum_size = Vector2(740, 0)
	p.add_theme_stylebox_override("panel", UI.box(UI.PANEL, UI.GOLD, 3, 18))
	help.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	p.add_child(v)
	v.add_child(UI.label("How to stay above ground", 38, UI.GOLD, "title"))
	for t in [["coffin", "Protect the coffin. If it breaks, or the whole crew falls, the descent is over."],
		["m_blade", "Foes always show what they will do next. Red tiles get hit on that foe's turn. The red numbers are the damage your side is about to take."],
		["n_fight", "On someone's turn, click a pale tile to move, then click a skill and click a gold target. Right-click cancels, Z undoes a move."],
		["m_shove", "Attacks move with the attacker. Shove a foe and it may hit its friend instead, or step into a pit."],
		["m_vigor", "Turns run fastest first, shown along the top. On their turn, crew can move once, spend 2 Vigor, and use each skill once. Hover a target to see exactly what will happen."],
		["m_chain", "Skills feed each other. Chain foes together, soak them, pile on Sin, then hurt just one."],
		["n_event", "Something in the way? Q and R turn the field. F fades everyone, or hold Alt for a quick look."],
		["coffin", "From beside the coffin, press C to carry it 1 tile for 1 Vigor. Some fights end another way than killing: the line under the turn order says how."],
		["m_water", "Water creeps in from behind. Crates vanish after a few rounds. Do not dawdle."]]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 16)
		h.add_child(UI.pic(t[0], 50, 50))
		var l := UI.label(t[1], 19)
		l.custom_minimum_size.x = 610
		l.size_flags_vertical = SIZE_SHRINK_CENTER
		h.add_child(l)
		v.add_child(h)
	v.add_child(UI.button("What do the words mean?", func(): add_child(UI.keyword_page()), 18))
	v.add_child(UI.button("Lift the coffin", show_help, 22))
