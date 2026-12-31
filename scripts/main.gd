extends Node
## Screen switcher. Looks at the run's data, decides which screen it calls for, and builds it.

var R := {}
var root: Control
var hires := []
var picked := []
var hire_seed := {}
var taught := {} # hire -> the retired crew member teaching them
var terms := 0

func _ready() -> void:
	Sfx.root = self
	var layer := CanvasLayer.new()
	add_child(layer)
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UI.theme()
	layer.add_child(root)
	title()

func _clear(bg := "", dim := 0.0) -> Control:
	for c in root.get_children():
		root.remove_child(c)
		c.queue_free()
	var s := Control.new()
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(s)
	if bg != "":
		var t := UI.pic(bg, 1280, 720)
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.set_anchors_preset(Control.PRESET_FULL_RECT)
		dim = maxf(dim, 0.45) if bg.begins_with("bg_") else dim
		t.modulate = Color(1 - dim, 1 - dim, 1 - dim)
		s.add_child(t)
	return s

func _put(parent: Control, c: Control, x: float, y: float, w := 0.0, h := 0.0) -> Control:
	c.position = Vector2(x, y)
	if w > 0:
		c.custom_minimum_size = Vector2(w, h)
		c.size = Vector2(w, h)
	parent.add_child(c)
	return c

func _headline(s: Control, text: String, sub := "", y := 86.0) -> void:
	_put(s, UI.label(text, 50, UI.BONE, "title", true), 140, y, 1000, 60)
	if sub != "":
		_put(s, UI.label(sub, 20, UI.DIM, "body", true), 240, y + 64, 800, 30)

# ---------- which screen?
func refresh() -> void:
	if R.is_empty():
		title()
		return
	if R.over != "":
		ending()
		return
	if R.battle != null:
		Run.save(R)
		battle()
		return
	var q := Run.current(R)
	Run.save(R)
	if q.is_empty():
		map_screen()
		return
	call("_q_" + str(q.type), q)

func _next() -> void:
	Run.done(R)
	refresh()

# ---------- title and hiring
func title() -> void:
	R = {}
	var s := _clear("title")
	_put(s, UI.label("Bury the King", 108, UI.BONE, "title", true), 140, 6, 1000, 110)
	var v := VBoxContainer.new()
	_put(s, v, 40, 428, 250, 0)
	var saved := Run.load_run()
	if not saved.is_empty():
		v.add_child(UI.button("Carry on", func(): R = saved; refresh(), 26))
	v.add_child(UI.button("New descent", func(): hiring(true), 26))
	v.add_child(UI.button("The parish: %d favour%s" % [Legacy.data().favours, "" if Legacy.data().favours == 1 else "s"], parish, 20))
	v.add_child(UI.button("Sound: %s" % ("off" if Sfx.muted else "on"), func(): Sfx.muted = not Sfx.muted; title(), 18))
	if not OS.has_feature("web"):
		v.add_child(UI.button("Quit", func(): get_tree().quit(), 18))
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(UI.DARK, 0.92), UI.INK, 3, 14))
	_put(s, p, 960, 520, 290, 0)
	var l := UI.label("King Aldric died on Tuesday, and again on Thursday. The bishop has hired four strangers to carry him down to the royal crypt and make it stick.", 18)
	l.custom_minimum_size.x = 260
	p.add_child(l)

func hiring(fresh := false) -> void:
	if fresh:
		hire_seed = {seed = randi() & 0x7fffffff, open = Legacy.data().open}
		hires = Run.candidates(hire_seed)
		picked = []
		taught = {}
	var s := _clear("bg_0", 0.55)
	_headline(s, "Hire four pallbearers", "Any four. Two of a kind is allowed, and occasionally brilliant.", 14)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	_put(s, g, 22, 122)
	for row in 2:
		for k in 4:
			var i := k * 2 + row
			var c: Dictionary = hires[i]
			var on := picked.has(i)
			var d := UI.card(func():
				if picked.has(i): picked.erase(i)
				elif picked.size() < 4: picked.append(i)
				hiring(), Vector2(300, 250), UI.GOLD if on else UI.class_color(c.cls).darkened(0.4), 10)
			var h := HBoxContainer.new()
			h.mouse_filter = Control.MOUSE_FILTER_IGNORE
			d.box.add_child(h)
			h.add_child(UI.figure(c.cls, c.race, 104, 118))
			var v := VBoxContainer.new()
			v.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_theme_constant_override("separation", 1)
			h.add_child(v)
			v.add_child(UI.line(c.name, 25, UI.class_color(c.cls).lightened(0.25), "title"))
			v.add_child(UI.line("%s %s" % [Data.RACES[c.race].name, Data.CLASSES[c.cls].name], 16))
			v.add_child(UI.line("%d HP, Speed %d%s" % [c.hp, Run.speed_of(c), ", level %d" % c.level if c.level > 1 else ""], 16, UI.GOLD if c.level > 1 else UI.BONE))
			v.add_child(UI.line(Folk.QUIRKS[c.quirks[0]].name, 17, UI.TEAL, "bold"))
			var t := UI.label("%s %s" % [Folk.QUIRKS[c.quirks[0]].up, Folk.QUIRKS[c.quirks[0]].down], 14, UI.DIM)
			t.custom_minimum_size.x = 166
			v.add_child(t)
			var id: String = _knows(c)[0]
			d.box.add_child(UI.label("Already knows %s" % " and ".join(_knows(c).map(func(q): return Skills.of(c, q).name)), 16 if _knows(c).size() > 1 else 17, UI.GOLD, "bold"))
			d.box.add_child(UI.rich(Skills.of(c, id).text if _knows(c).size() == 1 else Skills.of(c, id).get("adds", ""), 16))
			d.node.tooltip_text = UI.tip("%s: %s\n\n%s\n\n%s" % [Data.RACES[c.race].name, Data.RACES[c.race].text, Data.CLASSES[c.cls].text, "\n\n".join(_knows(c).map(func(q): return UI.skill_tip(q, Skills.path(c, q))))])
			g.add_child(d.node)
	_put(s, UI.button("Back", title, 18), 22, 654, 110, 46)
	_put(s, UI.button("See who else is about", func(): hiring(true), 18), 144, 654, 210, 46)
	_terms(s)
	var go := UI.button("Choose skills" if picked.size() == 4 else "Pick %d more" % (4 - picked.size()), func():
		packing(), 24)
	go.disabled = picked.size() != 4
	_put(s, go, 1028, 646, 230, 58)

## What someone knows besides their basics.
func _knows(c: Dictionary) -> Array:
	return c.skills.filter(func(k): return not Skills.BASICS[c.cls].has(k))

## How hard the descent is, stepped through with two arrows.
func _terms(s: Control) -> void:
	var top := Legacy.hardest()
	var t := Legacy.terms(terms)
	var down := UI.button("<", func(): terms -= 1; hiring(), 20)
	down.disabled = terms <= -1
	_put(s, down, 374, 654, 40, 46)
	var up := UI.button(">", func(): terms += 1; hiring(), 20)
	up.disabled = terms >= top
	up.tooltip_text = "" if terms < top or top == Legacy.TERMS.size() - 1 else "Bury the King on these terms to open harsher ones."
	_put(s, up, 960, 654, 40, 46)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(UI.DARK, 0.92), UI.INK, 3, 5))
	_put(s, p, 420, 646, 534, 60)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	v.add_child(UI.label("The bishop's terms: %s%s" % [t.name, " (%d of %d)" % [terms, Legacy.TERMS.size() - 1] if terms > 0 else ""], 18, UI.GOLD if terms <= 0 else UI.RED.lightened(0.25), "bold", true))
	v.add_child(UI.label(t.text + (" And everything milder." if terms > 1 else "") + (" Pays %d%% more favours." % (terms * 20) if terms > 0 else ""), 15, UI.DIM, "body", true))
	if terms > 1:
		p.tooltip_text = "\n".join(range(1, terms + 1).map(func(i): return "%s: %s" % [Legacy.TERMS[i].name, Legacy.TERMS[i].text]))

## Each hire brings two of their class's five basics.
func packing() -> void:
	var s := _clear("bg_0", 0.6)
	_headline(s, "What do they bring?", "Two basics each, on top of what they already know. The rest can still be learned on the way down.", 6)
	var ready := true
	# with somebody retired to learn from, there is a row for it under each name
	var school: bool = picked.any(func(i): return not Legacy.teachers(hires[i].cls).is_empty())
	var top := 226 if school else 200
	var step := 84 if school else 87
	for who in taught.keys():
		if not picked.has(who): taught.erase(who)
	for n in picked.size():
		var c: Dictionary = hires[picked[n]]
		var x := 20 + n * 313
		var two: Array = c.skills.filter(func(k): return Skills.BASICS[c.cls].has(k))
		ready = ready and two.size() == 2
		_put(s, UI.figure(c.cls, c.race, 74, 84), x, 104)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		_put(s, v, x + 80, 110)
		v.add_child(UI.line(c.name, 24, UI.class_color(c.cls).lightened(0.25), "title"))
		v.add_child(UI.line("%s %s" % [Data.RACES[c.race].name, Data.CLASSES[c.cls].name], 15, UI.DIM))
		var has := UI.line("Knows %s" % " and ".join(_knows(c).map(func(q): return Skills.of(c, q).name)), 16 if _knows(c).size() == 1 else 13, UI.GOLD, "bold")
		has.mouse_filter = Control.MOUSE_FILTER_STOP
		has.tooltip_text = UI.tip("\n\n".join(_knows(c).map(func(q): return UI.skill_tip(q, Skills.path(c, q)))))
		v.add_child(has)
		if school: _school(s, picked[n], x)
		for i in 5:
			var id: String = Skills.BASICS[c.cls][i]
			var on := two.has(id)
			var d := UI.card(func():
				if on: two.erase(id)
				else:
					if two.size() == 2: two.pop_front()
					two.append(id)
				Run.set_basics(c, two)
				Sfx.play("tap")
				packing(), Vector2(303, step - 1), UI.GOLD if on else UI.INK, 7 if not school else 5)
			d.box.add_theme_constant_override("separation", 1)
			d.box.add_child(UI.line("%s   %d Vigor" % [Skills.DATA[id].name, Skills.DATA[id].cost], 17, UI.GOLD if on else UI.BONE, "bold"))
			d.box.add_child(UI.rich(Skills.DATA[id].text, 14, UI.BONE if on else UI.DIM))
			d.node.modulate = Color.WHITE if on else Color(0.8, 0.78, 0.8)
			d.node.tooltip_text = UI.tip(UI.skill_tip(id))
			_put(s, d.node, x, top + i * step)
	_put(s, UI.button("Back", hiring, 18), 22, 660, 110, 46)
	var go := UI.button("Set off" if ready else "Two basics each", func():
		for i in taught: Legacy.teach(hires[i], taught[i])
		taught = {}
		R = Run.start(randi() & 0x7fffffff, picked.map(func(i): return hires[i]), Legacy.data().open, terms)
		refresh(), 24)
	go.disabled = not ready
	_put(s, go, 1028, 652, 230, 54)

## Who teaches this hire, if anyone: click to go through the retired crew of their class.
func _school(s: Control, who: int, x: float) -> void:
	var c: Dictionary = hires[who]
	var can: Array = Legacy.teachers(c.cls).filter(func(t): return not taught.keys().any(func(k): return k != who and taught[k] == t))
	var t = taught.get(who)
	var full: bool = t == null and taught.size() >= Legacy.pupils()
	var b := UI.button("Pupil of %s: %s" % [t.name, Skills.at(t.skill, t.k).name] if t != null else ("Learn from a retired %s" % Data.CLASSES[c.cls].name if not can.is_empty() else "No retired %s to teach" % Data.CLASSES[c.cls].name), func():
		var i: int = can.find(t) + 1
		if i < can.size(): taught[who] = can[i]
		else: taught.erase(who)
		packing(), 15)
	b.disabled = can.is_empty() or full
	b.clip_text = true
	if t != null:
		b.add_theme_stylebox_override("normal", UI.box(UI.PANEL2, UI.GOLD))
		b.tooltip_text = UI.tip("%s, retired at level %d. This is their only lesson.\n\n%s%s" % [t.name, t.level, UI.skill_tip(t.skill, t.k), "\n\nTheir habits rub off too.\n" + Folk.line(t.quirk) if t.quirk != "" else ""])
	elif full:
		b.tooltip_text = "Only %d pupil%s each descent." % [Legacy.pupils(), "" if Legacy.pupils() == 1 else "s"]
	_put(s, b, x, 190, 303, 32)

# ---------- the parish: what outlasts a descent
func parish() -> void:
	var L := Legacy.data()
	var s := _clear("bg_0", 0.6)
	_headline(s, "The parish", "Every descent earns favours, win or lose. %d descent%s so far, %d King%s buried." % [L.runs, "" if L.runs == 1 else "s", L.wins, "" if L.wins == 1 else "s"], 10)
	_put(s, UI.line("%d favour%s to spend" % [L.favours, "" if L.favours == 1 else "s"], 26, UI.GOLD, "bold"), 30, 112)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 8)
	_put(s, g, 30, 152)
	for id in Legacy.GOODS:
		var o: Dictionary = Legacy.GOODS[id]
		var got: bool = L.open.has(id)
		var d := UI.card(func(): Sfx.play("win"); Legacy.buy(id); parish(), Vector2(385, 116), UI.GOLD if got else UI.INK, 9)
		var h := HBoxContainer.new()
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d.box.add_child(h)
		h.add_child(UI.pic(o.icon, 66, 84))
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 0)
		h.add_child(v)
		v.add_child(UI.line("%s   %s" % [o.name, "yours" if got else "%d favours" % o.cost], 18, UI.GOLD, "bold"))
		var t := UI.rich(o.text, 15)
		t.custom_minimum_size.x = 280
		v.add_child(t)
		if got or L.favours < o.cost:
			d.node.disabled = true
			if not got: d.node.modulate = Color(0.66, 0.62, 0.66)
		g.add_child(d.node)
	_put(s, UI.line("The almshouse", 28, UI.BONE, "title"), 840, 108)
	_put(s, UI.label("Retired crew each teach one pupil: a skill, just as they knew it, and their own quirk." if not L.hall.is_empty() else "Nobody has retired yet. After a win, or a descent of at least 4 fights, one of the crew can come home and teach.", 16, UI.DIM), 840, 146, 410, 50)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_put(s, col, 840, 200)
	for t in L.hall:
		var d := UI.card(null, Vector2(410, 68), UI.class_color(t.cls).darkened(0.35), 6)
		var h := HBoxContainer.new()
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d.box.add_child(h)
		h.add_child(UI.figure(t.cls, t.race, 48, 54))
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 0)
		h.add_child(v)
		v.add_child(UI.line("%s, %s, level %d" % [t.name, Data.CLASSES[t.cls].name, t.level], 17, UI.class_color(t.cls).lightened(0.25), "bold"))
		v.add_child(UI.line("Teaches %s%s" % [Skills.at(t.skill, t.k).name, ". " + Folk.QUIRKS[t.quirk].name if t.quirk != "" else ""], 16))
		d.node.tooltip_text = UI.tip(UI.skill_tip(t.skill, t.k) + ("\n\n" + Folk.line(t.quirk) if t.quirk != "" else ""))
		col.add_child(d.node)
	_put(s, UI.button("Back", title, 20), 30, 654, 130, 50)

# ---------- shared frame for everything between fights
func _frame(s: Control) -> void:
	var top := ColorRect.new()
	top.color = Color("120d12")
	_put(s, top, 0, 0, 1280, 52)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	_put(s, h, 14, 8)
	h.add_child(UI.line(Data.REGIONS[R.region].name, 26, UI.BONE, "title"))
	for t in [["n_shop", "%d gold" % R.gold, "Gold, for the pardoner."], ["coffin", "Coffin %d / %d" % [R.coffin.hp, R.coffin.max], "If the coffin reaches 0, he gets out."],
			["m_water", "Water %d" % R.flood, "Rises 1 each step. Every 3 floods another column at the start of a fight. High water also carries a little more gold."]]:
		var b := HBoxContainer.new()
		b.add_theme_constant_override("separation", 4)
		b.tooltip_text = UI.wrap(t[2])
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.add_child(UI.pic(t[0], 34, 34))
		b.add_child(UI.line(t[1], 19, UI.GOLD, "bold"))
		h.add_child(b)
	for id in R.relics:
		var p := UI.pic(id, 34, 34)
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.tooltip_text = UI.tip("%s\n%s" % [Data.RELICS[id].name, Data.RELICS[id].text])
		h.add_child(p)
	_put(s, UI.button("Keywords", func(): root.add_child(UI.keyword_page()), 16), 1160, 8, 108, 36)
	var row := HBoxContainer.new()
	_put(s, row, 14, 608)
	for ci in R.crew.size():
		var c: Dictionary = R.crew[ci]
		var d := UI.card((func(): sheet(ci)) if not c.gone else null, Vector2(305, 100), UI.class_color(c.cls).darkened(0.4), 8)
		row.add_child(d.node)
		if c.gone:
			d.box.add_child(UI.label("%s stayed below" % c.name, 19, UI.DIM, "title"))
			d.box.add_child(UI.label("The crypt kept them. A caged stranger or a pardoner may offer a replacement.", 15, UI.DIM))
			continue
		var hb := HBoxContainer.new()
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d.box.add_child(hb)
		hb.add_child(UI.figure(c.cls, c.race, 72, 82))
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 2)
		hb.add_child(v)
		v.add_child(UI.line("%s, level %d" % [c.name, c.level], 19, UI.class_color(c.cls).lightened(0.25), "bold"))
		v.add_child(UI.line("%d / %d HP   Speed %d   Curse %d / 10" % [c.hp, c.max, Run.speed_of(c), c.curse], 15))
		v.add_child(UI.bar(c.hp, c.max, UI.GREEN, 190, 9))
		v.add_child(UI.bar(c.curse, 10, UI.PURPLE, 190, 9))
		var folk: Array = c.get("quirks", []).map(Folk.line) + Folk.of(R, c).map(func(b): return "%s: %s" % [b.name, _bond_text(b.bond)])
		d.node.tooltip_text = UI.wrap("Click to see skills.\n\n" + ("\n\n".join(folk) + "\n\n" if not folk.is_empty() else "") + UI.KEYWORDS["Curse"], 58)

func _bond_text(b: Dictionary) -> String:
	if b.perk != "":
		var p: Dictionary = Folk.BONDS[b.perk]
		return "%s. %s: %s%s" % [Folk.state(b), p.name, p.text, " " + Folk.SOUR if p.get("feud", false) else ""]
	return "%s, %d of %d" % [Folk.state(b), absi(b.n), Folk.FRIEND if b.n > 0 else -Folk.FEUD]

## Everything one crew member knows.
func sheet(ci: int) -> void:
	var c: Dictionary = R.crew[ci]
	var veil := ColorRect.new()
	veil.color = Color(0.03, 0.02, 0.03, 0.86)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(veil)
	_put(veil, UI.figure(c.cls, c.race, 270, 300), 30, 130)
	var who := UI.label("%s\n%s %s, level %d" % [c.name, Data.RACES[c.race].name, Data.CLASSES[c.cls].name, c.level], 24, UI.class_color(c.cls).lightened(0.25), "title", true)
	_put(veil, who, 30, 420, 270, 60)
	_put(veil, UI.label("%s\n%s" % [Data.CLASSES[c.cls].text, Data.RACES[c.race].text], 17, UI.DIM, "body", true), 40, 498, 250, 80)
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 10)
	f.add_theme_constant_override("v_separation", 8)
	_put(veil, f, 330, 24, 930, 0)
	for id in c.skills:
		f.add_child(_skill_card(id, null, Vector2(300, 118), 16, c).node)
	for id in c.get("quirks", []):
		var k: Dictionary = Folk.QUIRKS[id]
		var d := UI.card(null, Vector2(300, 118), UI.TEAL.darkened(0.25), 10)
		d.box.add_child(UI.line(k.name, 21, UI.TEAL, "title"))
		d.box.add_child(UI.rich("%s %s" % [k.up, k.down], 16))
		d.node.tooltip_text = UI.tip(("A scar" if k.get("scar", false) else "A quirk") + "\n" + k.up)
		f.add_child(d.node)
	var ties := Folk.of(R, c)
	if not ties.is_empty():
		var d := UI.card(null, Vector2(300, 118), UI.RED.darkened(0.25), 10)
		d.box.add_theme_constant_override("separation", 1)
		d.box.add_child(UI.line("The others", 21, UI.RED.lightened(0.3), "title"))
		for b in ties:
			d.box.add_child(UI.line("%s: %s" % [b.name, Folk.BONDS[b.bond.perk].name if b.bond.perk != "" else "%s, %d of %d" % ["getting on" if b.bond.n > 0 else "on edge", absi(b.bond.n), Folk.FRIEND if b.bond.n > 0 else -Folk.FEUD]], 16, UI.GOLD if b.bond.n > 0 else UI.PURPLE))
		d.node.tooltip_text = UI.wrap("\n\n".join(ties.map(func(b): return "%s: %s" % [b.name, _bond_text(b.bond)])) + "\n\nHelping each other in a fight, or stopping a blow meant for them, brings two people closer. Knocking into each other does not.", 58)
		f.add_child(d.node)
	for id in c.hexes:
		var d := UI.card(null, Vector2(300, 118), UI.PURPLE, 10)
		d.box.add_child(UI.label(Data.HEXES[id].name, 21, UI.PURPLE, "title"))
		d.box.add_child(UI.rich("%s %s" % [Data.HEXES[id].up, Data.HEXES[id].down], 17))
		d.node.tooltip_text = UI.tip("Hex\n" + Data.HEXES[id].up)
		f.add_child(d.node)
	_put(veil, UI.button("Back", veil.queue_free, 22), 90, 620, 150, 56)

## `who` shows it the way that person knows it, evolved or not.
func _skill_card(id: String, cb, size: Vector2, text := 19, who := {}) -> Dictionary:
	var s := Skills.of(who, id)
	var d := UI.card(cb, size, UI.GOLD if s.get("rare", false) else UI.class_color(s.cls).darkened(0.35), 12)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.box.add_child(h)
	h.add_child(UI.pic(UI.mark(id), 46, 46))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	v.add_child(UI.line(s.name, 23, UI.BONE, "title"))
	v.add_child(UI.line(("Evolved. " if s.has("adds") else "") + ("Rare. " if s.get("rare", false) else "") + ("%d Vigor" % s.cost if s.has("cost") else "Always on"), 15, UI.GOLD, "bold"))
	d.box.add_child(UI.rich(s.text, text))
	d.node.tooltip_text = UI.wrap(UI.glossary(s.text), 58)
	return d

# ---------- map
func map_screen() -> void:
	var s := _clear("map")
	var m := Control.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(s, m, 0, 0, 1280, 600)
	var pos := func(l: int, i: int) -> Vector2:
		var n: int = R.map[l].size()
		return Vector2(170 + l * 182, 300 if n == 1 else 180 + i * 125 + sin(l * 2.1 + i) * 12)
	var open := Run.open_nodes(R)
	var at_l: int = R.at[0]
	m.draw.connect(func():
		for l in R.map.size() - 1:
			for i in R.map[l].size():
				for j in R.map[l][i].links:
					var a: Vector2 = pos.call(l, i)
					var b: Vector2 = pos.call(l + 1, j)
					var hot: bool = l == at_l and i == R.at[1]
					for k in 9:
						if k % 2 == 0:
							m.draw_line(a.lerp(b, 0.1 + k * 0.09), a.lerp(b, 0.17 + k * 0.09), Color("5a2230") if hot else Color("8f7a55"), 6 if hot else 4, true))
	var names := {fight = "Fight", elite = "Elite foe", vault = "Locked chapel: loot or fight", event = "Something odd", camp = "Camp", shop = "Pardoner", boss = Foes.DATA[Run.boss_of(R)].name}
	var called := func(n: Dictionary) -> String: return Rooms.GOALS[n.goal].name if n.has("goal") else names[n.type]
	for l in R.map.size():
		for i in R.map[l].size():
			var n: Dictionary = R.map[l][i]
			var p: Vector2 = pos.call(l, i)
			var can: bool = l == at_l + 1 and open.has(i)
			var z := 92.0 if n.type == "boss" else 66.0
			var b := Button.new()
			b.flat = true
			for st in ["normal", "hover", "pressed", "disabled"]:
				b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
			b.tooltip_text = UI.wrap(called.call(n) + ("\n\n" + Rooms.GOALS[n.goal].text + "\n\nPays 8 more gold, and always loot." if n.has("goal") else ""))
			b.disabled = not can
			_put(s, b, p.x - z / 2, p.y - z / 2, z, z)
			var ic := UI.pic("n_" + n.get("goal", n.type), z, z)
			ic.pivot_offset = Vector2(z, z) / 2
			b.add_child(ic)
			if l < at_l + 1 or (l == at_l + 1 and not can):
				ic.modulate = Color(0.45, 0.38, 0.3, 0.55)
			elif not can:
				ic.modulate = Color(0.8, 0.74, 0.66, 0.9)
			if can:
				var tw := ic.create_tween().set_loops()
				tw.tween_property(ic, "scale", Vector2(1.14, 1.14), 0.5).set_trans(Tween.TRANS_SINE)
				tw.tween_property(ic, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)
				b.pressed.connect(func():
					Sfx.play("move")
					Run.travel(R, i)
					refresh())
				_put(s, UI.label(called.call(n), 18, Color("3a2027"), "bold", true), p.x - 85, p.y + z / 2 - 2, 170, 24)
			if l == at_l and i == R.at[1]:
				_put(s, UI.figure("coffin", "", 84, 92), p.x - 42, p.y - 64)
	if at_l < 0:
		_put(s, UI.figure("coffin", "", 84, 92), 46, 250)
	_put(s, UI.label("\"%s\"" % R.bark, 21, Color("4a2a30"), "body", true), 240, 556, 800, 30)
	_put(s, UI.label("Choose where to carry him next", 30, Color("3a2027"), "title", true), 240, 70, 800, 40)
	_frame(s)

# ---------- battle
func battle() -> void:
	var s := _clear()
	var v := BattleView.new()
	v.setup(R)
	v.finished.connect(func():
		Run.finish_fight(R)
		refresh())
	s.add_child(v)

# ---------- queued decisions
func _q_region(_q: Dictionary) -> void:
	var s := _clear("bg_%d" % R.region)
	var g: Dictionary = Data.REGIONS[R.region]
	_put(s, UI.label(g.name, 92, UI.BONE, "title", true), 140, 230, 1000, 100)
	_put(s, UI.label(g.text, 24, UI.BONE, "body", true), 290, 350, 700, 70)
	_put(s, UI.button("Go on", _next, 26), 540, 470, 200, 60)
	if R.region == 0:
		# who already knows whom
		var y := 560
		for b in R.get("bonds", []):
			if b.why != "":
				_put(s, UI.label("%s and %s %s." % [b.a, b.b, b.why], 20, UI.GOLD if b.n > 0 else UI.PURPLE.lightened(0.2), "body", true), 190, y, 900, 28)
				y += 32

## Two people settle into being friends, or enemies.
func _q_bond(q: Dictionary) -> void:
	var s := _clear("bg_%d" % R.region, 0.6)
	_headline(s, "%s and %s cannot stand each other" % [q.a, q.b] if q.feud else "%s and %s have become friends" % [q.a, q.b], (Folk.SOUR + " What else comes of it?") if q.feud else "Choose what comes of it. It lasts for the rest of the descent.", 62)
	_two(s, q)
	for i in q.picks.size():
		var id: String = q.picks[i]
		var d := UI.card(func(): Sfx.play("win"); Folk.settle(R, id); refresh(), Vector2(290, 260), UI.PURPLE if q.feud else UI.GOLD, 18)
		d.box.add_child(UI.pic("m_feud" if q.feud else "m_bond", 72, 72))
		d.box.add_child(UI.label(Folk.BONDS[id].name, 27, UI.PURPLE if q.feud else UI.GOLD, "title", true))
		d.box.add_child(UI.rich(Folk.BONDS[id].text, 19, UI.BONE, true))
		d.node.tooltip_text = UI.wrap(UI.glossary(Folk.BONDS[id].text), 58)
		_put(s, d.node, 342 + i * 306, 200)
	if q.feud:
		_put(s, UI.button("Make them shake hands: both gain 2 Curse", func(): Folk.settle(R, ""); refresh(), 18), 440, 510, 400, 48)
	_frame(s)

func _two(s: Control, q: Dictionary, w := 230.0, left := 70.0) -> void:
	for c in R.crew:
		if c.name in [q.a, q.b]:
			var first: bool = c.name == q.a
			_put(s, UI.figure(c.cls, c.race, w, w * 1.09), left if first else 1280 - left - w, 210)
			_put(s, UI.label(c.name, 24, UI.class_color(c.cls).lightened(0.25), "title", true), left if first else 1280 - left - w, 214 + w * 1.09, w, 30)

func _q_peace(q: Dictionary) -> void:
	var s := _clear("bg_%d" % R.region, 0.6)
	_headline(s, "%s and %s have made up" % [q.a, q.b], "Nobody knows who said sorry. Both say it was the other one. The feud is over.", 62)
	_two(s, q)
	_put(s, UI.button("About time", _next, 24), 540, 330, 200, 60)
	_frame(s)

func _q_scar(q: Dictionary) -> void:
	var c: Dictionary = R.crew[q.ci]
	var s := _clear("bg_%d" % R.region, 0.6)
	_headline(s, "%s will carry that one" % c.name, "They fell, and got up different. Choose the scar. Nobody gets more than one.", 62)
	_put(s, UI.figure(c.cls, c.race, 270, 300), 130, 210)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	_put(s, h, 450, 230)
	for id in q.picks:
		var x: Dictionary = Folk.QUIRKS[id]
		var d := UI.card(func(): Sfx.play("grab"); Run.take_scar(R, id); refresh(), Vector2(310, 240), UI.TEAL, 20)
		d.box.add_child(UI.label(x.name, 32, UI.TEAL, "title"))
		d.box.add_child(UI.rich(x.up, 21))
		d.box.add_child(UI.label(x.down, 19, UI.RED.lightened(0.2)))
		d.node.tooltip_text = UI.wrap(UI.glossary(x.up), 58)
		h.add_child(d.node)
	_frame(s)

func _q_ambush(q: Dictionary) -> void:
	R.queue.pop_front()
	# anything still queued (loot from the encounter) waits until after the fight
	Run.begin_fight(R, q.kind)
	refresh()

func _q_spoils(q: Dictionary) -> void:
	var s := _clear("bg_%d" % R.region, 0.4)
	_headline(s, "The %s is dead. For now." % "thing" if q.boss else "Still standing")
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 26)
	_put(s, h, 200 if q.get("goal", "") == "" else 87, 230)
	for t in ([["n_" + q.goal, Rooms.GOALS[q.goal].name + ": done"]] if q.get("goal", "") != "" else []) + [["n_shop", "+%d gold" % q.gold], ["n_elite", "%d put down" % q.kills], ["crate", "%d crate%s" % [q.crates, "" if q.crates == 1 else "s"]], ["m_blade", "Best hit: %d" % q.best]]:
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(200, 190)
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		p.add_child(v)
		v.add_child(UI.pic(t[0], 90, 90))
		v.add_child(UI.label(t[1], 24, UI.GOLD, "bold", true))
		h.add_child(p)
	var y := 438
	for b in q.get("close", []).slice(0, 3):
		_put(s, UI.label("%s and %s %s" % [b[0], b[1], "grew closer" if b[2] > 0 else "got on each other's nerves"], 19, UI.GOLD if b[2] > 0 else UI.PURPLE.lightened(0.2), "body", true), 340, y, 600, 24)
		y += 24
	_put(s, UI.button("Take it", _next, 26), 540, 520, 200, 60)
	_frame(s)

func _q_relic(q: Dictionary) -> void:
	var s := _clear("bg_%d" % R.region, 0.5)
	_headline(s, "Something in the dust" if q.picks.size() == 1 else "Take one", "Loot works for the whole crew.")
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	var w: float = q.picks.size() * 270 - 20
	_put(s, h, 640 - w / 2, 220)
	for id in q.picks:
		var r: Dictionary = Data.RELICS[id]
		var d := UI.card(func(): Sfx.play("grab"); Run.take_relic(R, id); refresh(), Vector2(250, 280), UI.GOLD if r.get("rare", false) else UI.INK, 16)
		d.box.add_child(UI.pic(id, 210, 110))
		d.box.add_child(UI.label(r.name, 25, UI.GOLD if r.get("rare", false) else UI.BONE, "title", true))
		d.box.add_child(UI.rich(r.text, 19, UI.BONE, true))
		d.node.tooltip_text = UI.wrap(UI.glossary(r.text), 58)
		h.add_child(d.node)
	_put(s, UI.button("Leave it", func(): Run.take_relic(R, ""); refresh(), 18), 575, 530, 130, 44)
	_frame(s)

func _q_draft(q: Dictionary) -> void:
	var c: Dictionary = R.crew[q.ci]
	var s := _clear("bg_%d" % R.region, 0.55)
	_put(s, UI.figure(c.cls, c.race, 190, 206), 10, 190)
	_headline(s, "%s has learned something" % c.name, "Pick one skill. It also gives 1 max HP.", 62)
	var n: int = q.picks.size()
	var w := minf(272, 1050.0 / n - 14)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	_put(s, h, 206, 186)
	for id in q.picks:
		var d := _skill_card(id, func(): Run.learn(R, id); refresh(), Vector2(w, 330), 19 if n < 5 else 17)
		var pairs := Run.pairs_with(R, q.ci, id)
		if not pairs.is_empty():
			var seen := {}
			for p in pairs:
				if not seen.has(p.name): seen[p.name] = []
				if not seen[p.name].has(p.skill) and seen[p.name].size() < 2: seen[p.name].append(p.skill)
			var gap := Control.new()
			gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			d.box.add_child(gap)
			d.box.add_child(UI.label("Pairs with", 15, UI.TEAL, "bold"))
			for who in seen.keys().slice(0, 3):
				d.box.add_child(UI.label("%s's %s" % [who, " and ".join(seen[who])], 15, UI.TEAL))
		h.add_child(d.node)
	var ev := UI.button("Evolve a skill they know instead", func(): q.type = "evolve"; refresh(), 18)
	ev.disabled = Skills.raw(c).is_empty()
	_put(s, ev, 330, 540, 320, 48)
	_put(s, UI.button("Rest instead: heal %s 5" % c.name, func(): Run.skip_draft(R); refresh(), 18), 670, 540, 280, 48)
	_frame(s)

## Any skill can evolve once, one of two ways: pick the skill on the left, then the way on the right.
func _q_evolve(q: Dictionary) -> void:
	var c: Dictionary = R.crew[q.ci]
	var raw := Skills.raw(c)
	var id: String = q.get("id", raw[0])
	if not raw.has(id):
		id = raw[0]
	var s := _clear("bg_%d" % R.region, 0.6)
	_headline(s, "Evolve one of %s's skills" % c.name, "Each skill evolves once, for good. It also gives 1 max HP.", 56)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	_put(s, g, 40, 176)
	for k in raw:
		var d := UI.card(func(): q.id = k; Sfx.play("tap"); refresh(), Vector2(226, 52), UI.GOLD if k == id else UI.INK, 7)
		var h := HBoxContainer.new()
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d.box.add_child(h)
		h.add_child(UI.pic(UI.mark(k), 32, 32))
		h.add_child(UI.line(Skills.DATA[k].name, 18, UI.GOLD if k == id else UI.BONE, "bold"))
		d.node.tooltip_text = UI.tip(UI.skill_tip(k))
		g.add_child(d.node)
	var now := UI.rich("%s now: %s" % [Skills.DATA[id].name, Skills.DATA[id].text], 19, UI.BONE)
	_put(s, now, 540, 180, 690, 60)
	for k in 2:
		var e := Skills.at(id, k + 1)
		var d := UI.card(func(): Sfx.play("win"); Run.evolve(R, id, k + 1); refresh(), Vector2(338, 260), UI.GOLD, 18)
		d.box.add_child(UI.pic(UI.mark(id), 70, 70))
		d.box.add_child(UI.label(e.name, 28, UI.GOLD, "title", true))
		d.box.add_child(UI.rich(e.adds, 21, UI.BONE, true))
		d.node.tooltip_text = UI.tip(UI.skill_tip(id, k + 1))
		_put(s, d.node, 540 + k * 354, 256)
	_put(s, UI.button("Back to new skills", func(): q.type = "draft"; refresh(), 18), 785, 540, 200, 48)
	_frame(s)

func _q_join(q: Dictionary) -> void:
	var c: Dictionary = q.who
	var s := _clear("bg_%d" % R.region, 0.55)
	_headline(s, "%s owes you one" % c.name, "They will take a corner of the coffin, if there is one for them. Whoever they replace goes home.", 62)
	_put(s, UI.figure(c.cls, c.race, 170, 186), 30, 180)
	_put(s, UI.label("%s\n%s %s, level %d\n%d / %d HP" % [c.name, Data.RACES[c.race].name, Data.CLASSES[c.cls].name, c.level, c.hp, c.max], 19, UI.class_color(c.cls).lightened(0.25), "bold", true), 10, 372, 210, 80)
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 8)
	f.add_theme_constant_override("v_separation", 8)
	_put(s, f, 230, 180, 1030, 0)
	for id in c.skills:
		f.add_child(_skill_card(id, null, Vector2(248, 104), 14, c).node)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_put(s, row, 20, 540, 1240, 48)
	for i in R.crew.size():
		var m: Dictionary = R.crew[i]
		row.add_child(UI.button("Take the empty corner" if m.gone else "Replace %s" % m.name, func(): Run.join(R, i); refresh(), 18))
	row.add_child(UI.button("Send %s home: +30 gold" % c.name, func(): Run.join(R, -1); refresh(), 18))
	_frame(s)

func _q_swap(q: Dictionary) -> void:
	var c: Dictionary = R.crew[q.ci]
	var s := _clear("bg_%d" % R.region, 0.6)
	_headline(s, "%s can only hold five active skills" % c.name, "Forget one to learn %s: %s" % [Skills.DATA[q.id].name, Skills.DATA[q.id].text], 62)
	var h := HBoxContainer.new()
	_put(s, h, 40, 220)
	for id in c.skills:
		if Skills.is_active(id):
			h.add_child(_skill_card(id, func(): Run.swap(R, id); refresh(), Vector2(232, 230), 17, c).node)
	_put(s, UI.button("Keep these", func(): Run.swap(R, ""); refresh(), 20), 555, 500, 170, 50)
	_frame(s)

func _q_hex(q: Dictionary) -> void:
	var c: Dictionary = R.crew[q.ci]
	var s := _clear("bg_%d" % R.region, 0.6)
	_headline(s, "%s is changing" % c.name, "The curse has filled up. Choose what it does. %s" % ("One more after this and the crypt keeps them." if c.hexes.size() == 1 else "This is permanent."), 62)
	_put(s, UI.figure(c.cls, c.race, 270, 300), 130, 230).modulate = Color(0.78, 0.6, 1.0)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	_put(s, h, 450, 230)
	for id in q.picks:
		var x: Dictionary = Data.HEXES[id]
		var d := UI.card(func(): Sfx.play("sin"); Run.take_hex(R, id); refresh(), Vector2(310, 260), UI.PURPLE, 20)
		d.box.add_child(UI.label(x.name, 34, UI.PURPLE, "title"))
		d.box.add_child(UI.rich(x.up, 21))
		d.node.tooltip_text = UI.wrap(UI.glossary("Hex. " + x.up), 58)
		d.box.add_child(UI.label(x.down, 19, UI.RED.lightened(0.2)))
		h.add_child(d.node)
	_frame(s)

func _q_taken(q: Dictionary) -> void:
	var c: Dictionary = R.crew[q.ci]
	var s := _clear("bg_%d" % R.region, 0.6)
	_headline(s, "%s sets down their corner of the coffin" % c.name, "They say they can hear their name being called, further in. They sound happy about it. Nobody can make them stay.", 180)
	_put(s, UI.figure(c.cls, c.race, 180, 200), 550, 310).modulate = Color(0.5, 0.4, 0.7, 0.8)
	_put(s, UI.button("Walk on without them", _next, 22), 500, 530, 280, 56)
	_frame(s)

func _q_event(q: Dictionary) -> void:
	var ev: Dictionary = Data.EVENTS[q.id]
	var s := _clear("bg_%d" % R.region, 0.35)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(UI.PANEL, 0.96), UI.INK, 4, 24))
	_put(s, p, 240, 84, 800, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9 if not q.has("result") else 14)
	p.add_child(v)
	v.add_child(UI.label(Run.tell(R, q, ev.title), 40, UI.GOLD, "title"))
	v.add_child(UI.label(q.result if q.has("result") else Run.tell(R, q, ev.text), 21))
	if q.has("a"): _two(s, q, 196, 20)
	if q.has("quirk"):
		v.add_child(UI.rich("%s has changed. %s" % [q.one, Folk.line(q.quirk)], 19, UI.TEAL))
	if q.has("result"):
		v.add_child(UI.button("Go on", _next, 24))
	else:
		var on: Array = Run.choices(R, q, true)
		for i in on:
			var c: Dictionary = ev.choices[i]
			var d := UI.card(func(): Run.choose_event(R, i); refresh(), Vector2(740, 78 if on.size() < 4 else 68), UI.GOLD if c.has("who") else UI.INK, 11 if on.size() < 4 else 7)
			d.box.add_child(UI.label(Run.tell(R, q, c.label, c), 22 if on.size() < 4 else 20, UI.BONE, "bold"))
			d.box.add_child(UI.rich(Run.tell(R, q, c.hint, c), 17 if on.size() < 4 else 16, UI.GOLD))
			d.node.tooltip_text = UI.wrap(UI.glossary(c.hint), 58)
			if R.gold < c.get("need", 0):
				d.node.disabled = true
				d.node.modulate = Color(0.6, 0.58, 0.6)
			v.add_child(d.node)
	_frame(s)

func _q_camp(q: Dictionary) -> void:
	var s := _clear("bg_%d" % R.region, 0.3)
	_headline(s, "A dry corner", "Time for %s before the water finds you." % ("two things" if q.left == 2 else "one more thing"), 72)
	_put(s, UI.pic("n_camp", 150, 150), 565, 170)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	_put(s, h, 40, 340)
	for k in Run.CAMP:
		var d := UI.card(func(): Sfx.play("heal"); Run.camp(R, k); refresh(), Vector2(190, 190), UI.INK, 13)
		d.box.add_child(UI.label(Run.CAMP[k][0], 24, UI.GOLD, "title"))
		d.box.add_child(UI.rich(Run.CAMP[k][1], 19))
		d.node.tooltip_text = UI.wrap(UI.glossary(Run.CAMP[k][1]), 58)
		if q.done.has(k):
			d.node.disabled = true
			d.node.modulate = Color(0.5, 0.48, 0.5)
		h.add_child(d.node)
	_frame(s)

func _q_shop(q: Dictionary) -> void:
	var s := _clear("bg_%d" % R.region, 0.4)
	_headline(s, "The pardoner's stall", "\"Everything here is holy. Some of it twice.\"", 62)
	var g := HFlowContainer.new()
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 12)
	_put(s, g, 58, 176, 1180, 0)
	var other := {lesson = ["m_grit", "A lesson", "The least experienced crew member learns or evolves a skill."], heal = ["m_heart", "Ointment", "Everyone heals 7."], coffin = ["coffin", "Nails and pitch", "Coffin repaired 6."], pardon = ["m_shield", "Bulk pardon", "Everyone loses 3 Curse."], hire = ["n_elite", "A stranger for hire", "Someone takes the empty corner of the coffin."]}
	for i in q.goods.size():
		var o: Dictionary = q.goods[i]
		var t: Array = [o.id, Data.RELICS[o.id].name, Data.RELICS[o.id].text] if o.what == "relic" else other[o.what]
		var d := UI.card(func():
			if Run.buy(R, i): Sfx.play("grab")
			refresh(), Vector2(378 if o.what == "relic" else 280, 172), UI.INK, 12)
		var h := HBoxContainer.new()
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d.box.add_child(h)
		h.add_child(UI.pic(t[0], 66, 66))
		var nm := UI.label(t[1], 24, UI.BONE, "title")
		nm.custom_minimum_size.x = 170
		h.add_child(nm)
		d.box.add_child(UI.rich(t[2], 18))
		d.node.tooltip_text = UI.wrap(UI.glossary(t[2]), 58)
		d.box.add_child(UI.label("Sold" if o.has("sold") else "%d gold" % o.price, 19, UI.GOLD, "bold"))
		if o.has("sold") or R.gold < o.price:
			d.node.disabled = true
			d.node.modulate = Color(0.6, 0.58, 0.6)
		g.add_child(d.node)
	_put(s, UI.button("Move on", _next, 22), 555, 546, 170, 50)
	_frame(s)

# ---------- endings
func ending() -> void:
	Run.clear_save()
	var won: bool = R.over == "win"
	var s := _clear("bg_%d" % R.region, 0.6)
	var odd := 0
	for c in R.crew:
		if not c.gone: odd += c.hexes.size()
	var txt := "The lid is nailed, the door is shut, and nobody is knocking. The bishop pays in full."
	if won and odd >= 5:
		txt = "The lid is nailed and the door is shut. The bishop takes one look at what came back up the stairs, and pays from a distance."
	elif not won and R.coffin.hp <= 0:
		txt = "The lid comes off. \"At last,\" says the King, stretching. \"Now, which of you was it that kept calling me heavy?\""
	elif not won:
		txt = "Four more for the Bone Road. The coffin sits in the dark for a while. Then, from inside, somebody knocks."
	_headline(s, "The King is buried" if won else "The King is not buried", "", 110)
	_put(s, UI.label(txt, 23, UI.BONE, "body", true), 290, 190, 700, 80)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	_put(s, h, 230, 300)
	for c in R.crew:
		var v := VBoxContainer.new()
		v.custom_minimum_size.x = 195
		var p := UI.figure(c.cls, c.race, 150, 160)
		if c.gone: p.modulate = Color(0.3, 0.25, 0.4)
		v.add_child(p)
		v.add_child(UI.label("%s, level %d" % [c.name, c.level], 19, UI.class_color(c.cls).lightened(0.25), "bold", true))
		v.add_child(UI.label("Stayed below" if c.gone else ", ".join(c.hexes.map(func(k): return Data.HEXES[k].name)), 16, UI.PURPLE, "body", true))
		h.add_child(v)
	_put(s, UI.label("%d fights, %d foes put down, best hit %d" % [R.fights, R.kills, R.best], 20, UI.GOLD, "bold", true), 290, 560, 700, 26)
	_put(s, UI.button("Back to the surface", title, 24), 510, 636, 260, 56)
	Legacy.pay(R)
	var owed := UI.label("The parish owes you %d favour%s: %s" % [R.paid, "" if R.paid == 1 else "s", ", ".join(Legacy.owed(R).map(func(q): return "%s %+d" % [q[0], q[1]]))], 18, UI.TEAL, "body", true)
	_put(s, owed, 190, 586, 900, 26)
	if R.has("retired"):
		_put(s, UI.label("%s has a bed in the almshouse, and a lesson to teach." % R.retired, 19, UI.GOLD, "bold", true), 340, 520, 600, 26)
	elif Legacy.can_retire(R):
		_put(s, UI.button("Choose who retires and teaches" if won else "One of them crawled home. Choose who", func(): retiring(0, ""), 20), 440, 512, 400, 46)

## One of the crew goes home for good, and keeps one skill to teach.
func retiring(who: int, skill: String) -> void:
	var left := Run.active_crew(R)
	var c: Dictionary = left[who]
	var can := Legacy.lessons(c)
	if not can.has(skill):
		skill = can[0]
	var s := _clear("bg_%d" % R.region, 0.6)
	_headline(s, "Who goes home?", "They teach one hire of their class one skill, exactly as they know it now, and their quirk with it.", 14)
	for i in left.size():
		var m: Dictionary = left[i]
		var d := UI.card(func(): retiring(i, ""), Vector2(290, 110), UI.GOLD if i == who else UI.class_color(m.cls).darkened(0.4), 8)
		var h := HBoxContainer.new()
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d.box.add_child(h)
		h.add_child(UI.figure(m.cls, m.race, 80, 90))
		h.add_child(UI.line("%s\n%s, level %d" % [m.name, Data.CLASSES[m.cls].name, m.level], 19, UI.class_color(m.cls).lightened(0.25), "bold"))
		_put(s, d.node, 30 + i * 306, 120)
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 10)
	f.add_theme_constant_override("v_separation", 8)
	_put(s, f, 30, 250, 1230, 0)
	for id in can:
		var d := _skill_card(id, func(): retiring(who, id), Vector2(298, 118), 15, c)
		if id == skill:
			d.node.add_theme_stylebox_override("normal", UI.box(UI.PANEL2, UI.GOLD, 5))
		f.add_child(d.node)
	_put(s, UI.button("Back", ending, 18), 30, 654, 130, 46)
	_put(s, UI.button("%s retires, and teaches %s" % [c.name, Skills.of(c, skill).name], func():
		Sfx.play("win")
		Legacy.retire(R, c, skill)
		ending(), 22), 680, 648, 570, 56)
