class_name Legacy
extends RefCounted
## What outlasts a descent: favours owed by the parish, what they have bought, and retired crew who teach.
## Kept in its own file, apart from the run.

const HALL := 6

## Bought with favours, once each. Races and loot are switched on by `lock` in data.gd.
const GOODS := {
	"toad": {name = "Toadfolk", cost = 12, icon = "knight_toad", text = "A new race may turn up for hire. At home in water: it never curses them, and starting a turn in it gives 3 Guard."},
	"revenant": {name = "Revenants", cost = 20, icon = "mage_revenant", text = "A new race may turn up for hire. They have died before: once a fight they get back up with 4 HP."},
	"cellar": {name = "The Cellar Key", cost = 10, icon = "yoke", text = "3 new pieces of loot to find: for carrying, for standing close, and for first blows."},
	"crypt": {name = "The Crypt Key", cost = 18, icon = "lantern", text = "3 new rare pieces of loot to find: for Wet foes, for Chained foes, and for evolved skills."},
	"purse": {name = "Bishop's Advance", cost = 10, icon = "fatpurse", text = "Every descent starts with 15 more gold."},
	"oak": {name = "Better Oak", cost = 16, icon = "coffin", text = "The coffin has 2 more max HP."},
	"letters": {name = "Letters of Reference", cost = 14, icon = "smallsins", text = "One of the eight for hire is a veteran: level 3, with a skill already evolved."},
	"desk": {name = "A Second Desk", cost = 22, icon = "m_key", text = "Retired crew can teach two pupils each descent instead of one."},
}

## The bishop's terms. Each includes the ones above it, and winning on one opens the next.
const TERMS := [
	{name = "Fair Terms", text = "The descent as it is."},
	{name = "Thick Skins", text = "Foes have 15% more HP."},
	{name = "Cheap Wood", text = "The coffin has 4 less max HP."},
	{name = "Full House", text = "One more foe in every fight."},
	{name = "Bad Blood", text = "Everyone starts with 4 Curse."},
	{name = "He Is Awake", text = "Bosses have 30% more HP, and every foe deals 1 more."},
]
const MERCY := {name = "Mercy", text = "Foes have a quarter less HP. Earns half the favours."}

static var path := "user://legacy.save"
static var _it := {}

static func data() -> Dictionary:
	if _it.is_empty():
		_it = {favours = 0, open = [], hall = [], runs = 0, wins = 0, best = -1}
		if FileAccess.file_exists(path):
			var f := FileAccess.open(path, FileAccess.READ)
			var v = f.get_var() if f else null
			if v is Dictionary:
				_it.merge(v, true)
	return _it

static func save() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_var(data())

## Starts over with an empty parish in another file. The checks use this, so they never touch a player's own.
static func elsewhere(p: String) -> void:
	path = p
	_it = {}
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(p)

static func buy(id: String) -> bool:
	var L := data()
	if L.open.has(id) or L.favours < GOODS[id].cost:
		return false
	L.favours -= GOODS[id].cost
	L.open.append(id)
	save()
	return true

# ---------- difficulty
static func terms(n: int) -> Dictionary:
	return MERCY if n < 0 else TERMS[n]

static func hardest() -> int:
	return clampi(int(data().best) + 1, 0, TERMS.size() - 1)

static func toughness(n: int, boss: bool) -> float:
	if n < 0:
		return 0.75
	return (1.15 if n >= 1 else 1.0) * (1.3 if n >= 5 and boss else 1.0)

# ---------- the end of a run
## What the parish owes for this descent: [[reason, favours]].
static func owed(R: Dictionary) -> Array:
	var out := [["%d fight%s" % [R.fights, "" if R.fights == 1 else "s"], int(R.fights)]]
	if R.trophies:
		out.append(["%d boss%s put down" % [R.trophies, "" if R.trophies == 1 else "es"], 4 * int(R.trophies)])
	if R.over == "win":
		out.append(["The King is buried", 10])
	var sum := 0
	for q in out:
		sum += q[1]
	var t: int = R.get("terms", 0)
	if t < 0:
		out.append([MERCY.name, -(sum / 2)])
	elif t > 0:
		out.append([TERMS[t].name, int(ceil(sum * 0.2 * t))])
	return out

## Pays out, once per run. Returns the total.
static func pay(R: Dictionary) -> int:
	if R.has("paid"):
		return R.paid
	R.paid = 0
	for q in owed(R):
		R.paid += q[1]
	var L := data()
	L.favours += R.paid
	L.runs += 1
	if R.over == "win":
		L.wins += 1
		L.best = maxi(L.best, R.get("terms", 0))
	save()
	return R.paid

## Someone can retire after a win, or crawl home after a descent that got far enough to be worth talking about.
static func can_retire(R: Dictionary) -> bool:
	return not R.has("retired") and (R.over == "win" or R.fights >= 4) and not Run.active_crew(R).is_empty()

static func lessons(c: Dictionary) -> Array:
	var out: Array = c.skills.filter(func(k): return not Skills.BASICS[c.cls].has(k) or Skills.path(c, k) > 0)
	return out if not out.is_empty() else c.skills

static func retire(R: Dictionary, c: Dictionary, skill: String) -> void:
	R.retired = c.name
	var born: Array = c.get("quirks", []).filter(func(k): return not Folk.QUIRKS[k].get("scar", false))
	var L := data()
	L.hall.append({name = c.name, cls = c.cls, race = c.race, level = c.level, skill = skill, k = Skills.path(c, skill), quirk = born[0] if not born.is_empty() else ""})
	while L.hall.size() > HALL:
		L.hall.pop_front()
	save()

# ---------- the start of the next one
static func pupils() -> int:
	return 2 if data().open.has("desk") else 1

static func teachers(cls: String) -> Array:
	return data().hall.filter(func(t): return t.cls == cls)

## The pupil learns the skill the way the teacher knew it, and picks up their habits. Then the teacher is done.
static func teach(c: Dictionary, t: Dictionary) -> void:
	if not c.skills.has(t.skill):
		c.skills.append(t.skill)
		if t.skill == "stout":
			c.max += 6
			c.hp += 6
	if t.k > 0 and Skills.path(c, t.skill) == 0:
		c.up[t.skill] = t.k
		if t.skill == "stout" and t.k == 1:
			c.max += 6
			c.hp += 6
	if t.quirk != "":
		Folk.give(c, t.quirk)
	data().hall.erase(t)
	save()
