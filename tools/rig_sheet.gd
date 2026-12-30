extends SceneTree
## Every figure in every pose on one page, to check the cuts: xvfb-run godot --path . -s tools/rig_sheet.gd -- /tmp/rigs.png [clock [new]]
class Page extends Control:
	var clock := 0.0
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1900, 1300), Color("4a4650"))
		var who := ["knight human", "ranger elf", "mage orc", "cleric dwarf", "ranger goblin", "cleric ratfolk", "ghoul", "archer", "bloater", "bat", "monk", "censer", "hog", "warden", "gaoler", "executioner", "widow", "revenant", "coffin", "totem"]
		if OS.get_cmdline_user_args().size() > 2: who = ["robber", "leech", "mortar", "drummer", "butcher", "angler", "icon", "jester", "champion"]
		var acts := {knight = "swing", ranger = "shoot", mage = "cast", cleric = "smash", ghoul = "bite", archer = "shoot", bloater = "swell", bat = "swoop", hog = "dash", warden = "ring", drummer = "drum", leech = "bite", angler = "bite", jester = "spin", icon = "shout", mortar = "cast"}
		for i in who.size():
			var s: PackedStringArray = who[i].split(" ")
			var race := s[1] if s.size() > 1 else ""
			for j in 5:
				var p := Rig.idle(s[0], clock, i)
				var a: String = acts.get(s[0], "swing")
				var hit: float = Rig.ACTS[a][1]
				if j == 1: Rig.walk(p, s[0], 0.2)
				if j == 2: Rig.act(p, s[0], a, hit * 0.8)
				if j == 3: Rig.act(p, s[0], a, hit + 0.02)
				if j == 4: Rig.hurt(p, 0.9)
				Rig.draw(self, s[0], race, Vector2(60 + j * 92 + (i % 4) * 470, 120 + (i / 4) * 170), 130, 1.0, p)
		for i in 6:
			var kind: String = Data.BOSSES[i % 3][i / 3]
			var p := Rig.idle(kind, clock, i)
			Rig.act(p, "", ["swing", "sing", "swing", "kick", "shout", "point"][i], 0.45)
			Rig.draw(self, kind, "", Vector2(170 + i * 310, 1240), 330, 1.0, p)

func _init() -> void:
	_go.call_deferred()

func _go() -> void:
	var a := OS.get_cmdline_user_args()
	var v := SubViewport.new()
	v.size = Vector2i(1900, 1300)
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var p := Page.new()
	p.size = v.size
	p.clock = float(a[1]) if a.size() > 1 else 1.0
	v.add_child(p)
	for i in 4: await process_frame
	v.get_texture().get_image().save_png(a[0] if a.size() else "/tmp/rigs.png")
	quit()
