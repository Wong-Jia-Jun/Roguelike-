class_name UI
extends RefCounted
## Colours, fonts and small widget builders shared by every screen.

const INK := Color("120d12")
const DARK := Color("1f171d")
const PANEL := Color("2c2229")
const PANEL2 := Color("3d2f38")
const BONE := Color("efe2c4")
const DIM := Color("b8a78f")
const GOLD := Color("e0ab41")
const RED := Color("d4433d")
const GREEN := Color("9cc06a")
const TEAL := Color("76c3bd")
const PURPLE := Color("b48ad0")

const KEYWORDS := {
	"Shove": "Shove: push away. Running into a wall, a rock or someone else is a collision: 2 damage to foes, 1 to friends. Foes shoved into pits are gone.",
	"Chain": "Chained: when a Chained foe is hurt, every other Chained foe takes half of it.",
	"Shock": "Shock: if the target is Wet, it arcs to every Wet foe within 2 tiles, and on from there.",
	"Wet": "Wet: standing in water, or recently soaked.",
	"Sin": "Sin: at the start of its turn a foe takes damage equal to its Sin, ignoring armour and Guard. Then Sin drops by 1.",
	"Grit": "Grit: Knights gain 1 each turn and 1 each time they are hit, up to 6.",
	"Guard": "Guard: soaks up damage until its owner's next turn. On the coffin, until the end of the next round.",
	"Speed": "Speed: the fastest acts first each round. Ties go to your crew.",
	"Vigor": "Vigor: spent on skills. Everyone gets 2 for their turn, plus any a friend gives them while they wait.",
	"Hex": "Hex: a permanent change with an upside and a cost, taken when Curse reaches 10.",
	"Curse": "Curse: at 10, that person is Hexed: changed for good. A third Hex takes them from you.",
	"collision": "Collision: being shoved into a wall, a rock or someone else. 2 damage to foes, 1 to friends.",
	"Stun": "Stunned: loses its next attack. Bosses take 3 damage instead.",
	"gravestone": "Gravestone: blocks paths and attacks until broken. It has 3 HP.",
	"arc": "Arc: one jump of a Shock from a Wet foe to the next.",
	"Armour": "Armour: takes that much off every hit, down to 1. Sin ignores it.",
	"Crowned": "Crowned: a tougher foe, with 80% more HP and 1 more damage.",
}

const KEY_COLORS := {"Shove": "e0ab41", "collision": "e0ab41", "Chain": "c9ccd6", "Shock": "f7e27a", "arc": "f7e27a", "Wet": "76c3bd", "Sin": "b48ad0", "Curse": "b48ad0", "Hex": "b48ad0", "Grit": "e39a86", "Guard": "8fc7e8", "Vigor": "f0a037", "Stun": "ffe08a", "gravestone": "bdbab0", "Armour": "bdbab0", "Crowned": "ff8a78", "Speed": "9fd08a"}
static var _re: RegEx

## Text with its keywords coloured, so it is clear which words have an explanation on hover.
static func rich(text: String, size := 18, col := BONE, center := false) -> RichTextLabel:
	if _re == null:
		_re = RegEx.create_from_string("\\b(Shov(?:e|ed|es)|[Cc]ollisions?|collide|Chain(?:ed|s)?|Shock(?:s|ed|ing)?|arcs?|Wet|Sin|Curse|Hex(?:ed|es)?|Grit|Guard|Vigor|Stun(?:ned)?|gravestones?|Armour(?:ed)?|Crowned|Speed)\\b")
	var out := ""
	var at := 0
	for m in _re.search_all(text):
		var w := m.get_string()
		out += text.substr(at, m.get_start() - at) + "[color=#%s]%s[/color]" % [KEY_COLORS[key_of(w)], w]
		at = m.get_end()
	out += text.substr(at)
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("normal_font_size", size)
	l.add_theme_color_override("default_color", col)
	l.text = "[center]%s[/center]" % out if center else out
	return l

static func key_of(w: String) -> String:
	if w.to_lower().begins_with("colli"):
		return "collision"
	for k in KEY_COLORS:
		if w.begins_with(k.left(4) if k == "Shove" else k):
			return k
	return "Shove"

## Keywords used in a text, in the order they first appear.
static func keys_in(text: String) -> Array:
	rich("").free()
	var out := []
	for m in _re.search_all(text):
		var k := key_of(m.get_string())
		if not out.has(k):
			out.append(k)
	return out

static var _tex := {}
static var _font := {}

static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		var p := "res://assets/sprites/%s.png" % name
		if not ResourceLoader.exists(p):
			p = "res://assets/sprites/%s.jpg" % name
		_tex[name] = load(p)
	return _tex[name]

static func font(kind := "body") -> Font:
	if _font.is_empty():
		_font = {title = load("res://assets/fonts/grenze-700.woff2"), body = load("res://assets/fonts/alegreya-500.woff2"), bold = load("res://assets/fonts/alegreya-800.woff2")}
	return _font[kind]

static func box(bg: Color, border := INK, w := 3, pad := 12, radius := 5) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(w)
	s.border_width_bottom = w + 2
	s.set_corner_radius_all(radius)
	s.corner_radius_top_right = radius + 5
	s.corner_radius_bottom_left = radius + 4
	s.set_content_margin_all(pad)
	return s

static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 18
	t.set_color("font_color", "Label", BONE)
	t.set_color("default_color", "RichTextLabel", BONE)
	t.set_font("bold_font", "RichTextLabel", font("bold"))
	t.set_font("font", "Button", font("bold"))
	t.set_color("font_color", "Button", BONE)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_disabled_color", "Button", Color(BONE, 0.38))
	t.set_stylebox("normal", "Button", box(PANEL2))
	t.set_stylebox("hover", "Button", box(Color("55404c"), GOLD))
	t.set_stylebox("pressed", "Button", box(Color("2a1f26"), GOLD))
	t.set_stylebox("disabled", "Button", box(Color("241c22")))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("panel", "PanelContainer", box(PANEL))
	t.set_stylebox("panel", "TooltipPanel", box(DARK, GOLD, 2, 10))
	t.set_color("font_color", "TooltipLabel", BONE)
	t.set_font_size("font_size", "TooltipLabel", 17)
	t.set_constant("separation", "VBoxContainer", 8)
	t.set_constant("separation", "HBoxContainer", 10)
	return t

static func label(text: String, size := 18, color := BONE, kind := "body", center := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_override("font", font(kind))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

static func line(text: String, size := 18, color := BONE, kind := "body") -> Label:
	var l := label(text, size, color, kind)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l

static func pic(name: String, w: float, h: float, flip := false) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex(name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(w, h)
	t.flip_h = flip
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

## A living portrait: the same picture as pic(), but it breathes and blinks.
class Figure extends Control:
	var kind := ""
	var race := ""
	var clock := randf() * 20.0
	func _process(dt: float) -> void:
		clock += dt
		queue_redraw()
	func _draw() -> void:
		var h := minf(size.y, size.x * 416.0 / 384.0)
		Rig.draw(self, kind, race, Vector2(size.x / 2, size.y / 2 + h * 0.385), h, 1.0, Rig.idle(kind, clock, 1))

static func figure(kind: String, race: String, w: float, h: float) -> Figure:
	var f := Figure.new()
	f.kind = kind
	f.race = race
	f.custom_minimum_size = Vector2(w, h)
	f.size = Vector2(w, h)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return f

static func button(text: String, cb: Callable, size := 20) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(func():
		Sfx.play("tap")
		cb.call())
	return b

## A clickable card: put children into the returned dictionary's `box`.
static func card(cb, min_size: Vector2, accent := INK, pad := 12) -> Dictionary:
	var b := Button.new()
	b.custom_minimum_size = min_size
	b.add_theme_stylebox_override("normal", box(PANEL, accent, 3))
	b.add_theme_stylebox_override("hover", box(PANEL2, GOLD, 3))
	b.add_theme_stylebox_override("pressed", box(DARK, GOLD, 3))
	b.add_theme_stylebox_override("disabled", box(DARK, INK, 3))
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, pad)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)
	if cb != null:
		b.pressed.connect(func():
			Sfx.play("tap")
			cb.call())
	else:
		b.disabled = true
	return {node = b, box = v}

static func bar(value: float, maximum: float, color: Color, w: float, h := 10.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		c.draw_rect(Rect2(0, 0, c.size.x, h), INK)
		c.draw_rect(Rect2(2, 2, (c.size.x - 4) * clampf(value / maxf(1, maximum), 0, 1), h - 4), color))
	return c

static func mark(id: String) -> String:
	var special := {carry = "coffin", unlock = "m_key", brace = "m_shield", taunt = "m_shield", oldarmour = "m_shield", standin = "m_shield", stout = "m_heart", settle = "m_grit", grudge = "m_grit", simmer = "m_grit", bottomless = "m_grit", helm = "m_stun", concussion = "m_stun",
		rain = "m_water", puddlewalk = "m_water", barefoot = "m_water", drown = "m_water", spur = "m_vigor", feedback = "m_vigor", scavenger = "m_vigor", jolt = "m_heart", mend = "m_heart", vigil = "m_shield", raise = "m_stone", shatter = "m_stone", hallowed = "m_stone", burial = "m_stone",
		shackle = "m_chain", drag = "m_chain", nettrap = "m_chain", snap = "m_chain", trickknot = "m_chain", agony = "m_chain", grapple = "m_chain", conductor = "m_chain", hook = "m_shove", boot = "m_shove", ram = "m_shove", slam = "m_shove", heavydraw = "m_shove", barbed = "m_shove", safehands = "m_shield"}
	if special.has(id):
		return special[id]
	return {knight = "m_blade", ranger = "m_blade", mage = "m_bolt", cleric = "m_sin"}[Skills.DATA[id].cls]

static func class_color(cls: String) -> Color:
	return {knight = Color("c0555a"), ranger = Color("86a563"), mage = Color("6f8fd6"), cleric = Color("d6b765")}.get(cls, INK)

static func glossary(text: String) -> String:
	return "\n\n".join(keys_in(text).map(func(k): return KEYWORDS[k]))

## The text for a hover box: a heading, what it does, then every keyword explained.
static func tip(text: String) -> String:
	var g := glossary(text)
	return UI.wrap(text + ("\n\n" + g if g != "" else ""), 58)

static func skill_tip(id: String, k := 0) -> String:
	var s := Skills.at(id, k)
	return "%s (%s)\n%s" % [s.name, "%d Vigor" % s.cost if s.has("cost") else "always on", s.text]

static func wrap(t: String, n := 52) -> String:
	var out := ""
	for para in t.split("\n"):
		var col := 0
		for w in para.split(" "):
			if col + w.length() > n:
				out += "\n"
				col = 0
			out += w + " "
			col += w.length() + 1
		out += "\n"
	return out.strip_edges()

## A full list of keywords, opened from a button. Closes itself.
static func keyword_page() -> Control:
	var veil := ColorRect.new()
	veil.color = Color(0.05, 0.035, 0.05, 0.98)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := line("What the words mean", 38, GOLD, "title")
	title.position = Vector2(60, 22)
	veil.add_child(title)
	var g := GridContainer.new()
	g.columns = 2
	g.position = Vector2(60, 84)
	g.add_theme_constant_override("h_separation", 40)
	g.add_theme_constant_override("v_separation", 12)
	veil.add_child(g)
	for k in ["Vigor", "Guard", "Speed", "Shove", "collision", "Sin", "gravestone", "Chain", "Stun", "Shock", "arc", "Wet", "Grit", "Curse", "Hex", "Armour", "Crowned"]:
		var t := rich(KEYWORDS[k], 18)
		t.custom_minimum_size = Vector2(560, 0)
		g.add_child(t)
	var b := button("Back", veil.queue_free, 22)
	b.position = Vector2(60, 648)
	b.size = Vector2(150, 52)
	veil.add_child(b)
	return veil
