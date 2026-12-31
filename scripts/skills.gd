class_name Skills
extends RefCounted
## Every class skill. Entries with a `cost` are active (used with Vigor); the rest are passive
## and do their work in hooks.gd. `gives` / `wants` drive the "pairs with" hint on draft cards.
##
## aim: self | dir | line | unit | tile | stone | water | down | carry | cage

const DATA := {
	# ------------------------------------------------------------ KNIGHT: hoards Grit, then spends it
	"bash": {cls = "knight", name = "Shield Bash", cost = 1, aim = "line", r = 1, who = "foe", start = true, text = "Deal 2 to an adjacent foe and Shove it 1.", gives = ["shove"], wants = []},
	"settle": {cls = "knight", name = "Settle Scores", cost = 2, aim = "self", start = true, text = "Spend all Grit. Adjacent foes take 1 plus that much, and are Shoved 1.", gives = ["shove", "spend"], wants = ["grit"]},
	"brace": {cls = "knight", name = "Brace", cost = 1, aim = "self", text = "Gain 4 Guard and 1 Grit.", gives = ["grit", "guard"], wants = []},
	"slam": {cls = "knight", name = "Grave Slam", cost = 2, aim = "tile", r = 3, text = "Deal 3 to whatever stands on a tile. Shove everything beside it outward 1.", gives = ["shove"], wants = []},
	"taunt": {cls = "knight", name = "Insult Their Mother", cost = 1, aim = "self", text = "Gain 3 Guard. Foes within 3 re-aim at you if they can.", gives = ["guard", "grit"], wants = []},
	"ram": {cls = "knight", name = "Battering Ram", cost = 2, aim = "dir", text = "Charge until something stops you. It takes 2 plus the distance run and is Shoved 2.", gives = ["shove"], wants = []},
	"helm": {cls = "knight", name = "Ring Their Helm", cost = 2, aim = "line", r = 1, who = "foe", text = "Deal 1 to an adjacent foe and Stun it, so its attack never comes.", gives = ["stun"], wants = []},
	"grudge": {cls = "knight", name = "The Long Grudge", cost = 2, aim = "line", r = 1, who = "foe", rare = true, text = "Spend all Grit. Deal 2 plus double that to one adjacent foe.", gives = ["spend"], wants = ["grit"]},
	"oldarmour": {cls = "knight", name = "Old Armour", text = "Your Guard no longer fades between turns (holds up to 10).", gives = [], wants = ["guard"]},
	"simmer": {cls = "knight", name = "Simmer", text = "Whenever you gain Grit, adjacent foes take 1.", gives = [], wants = ["grit"]},
	"bottomless": {cls = "knight", name = "Bottomless Grudge", rare = true, text = "Grit has no limit, and spending it only costs you half.", gives = ["grit"], wants = ["spend"]},
	"spikes": {cls = "knight", name = "Spiked Mail", text = "Foes that hit you take 3.", gives = [], wants = ["guard"]},
	"standin": {cls = "knight", name = "Stand In", text = "Damage to the coffin or a friend beside you lands on you instead, reduced by 1.", gives = ["grit"], wants = ["guard"]},
	"concussion": {cls = "knight", name = "Concussion", rare = true, text = "The first foe the crew makes collide between your turns is Stunned.", gives = ["stun"], wants = ["shove"]},
	"stout": {cls = "knight", name = "Stout", text = "+6 max HP. Foes cannot shove or drag you.", gives = [], wants = []},

	# ------------------------------------------------------------ RANGER: drags foes about and chains them together
	"quickshot": {cls = "ranger", name = "Quick Shot", cost = 1, aim = "line", r = 5, who = "foe", start = true, text = "Deal 2 to the first foe in a line.", gives = [], wants = []},
	"hook": {cls = "ranger", name = "Hook Arrow", cost = 2, aim = "line", r = 6, start = true, text = "Drag the first thing in a line up to 3 tiles toward you. Foes also take 2. Works on friends and the coffin.", gives = ["shove"], wants = []},
	"shackle": {cls = "ranger", name = "Shackle Shot", cost = 1, aim = "unit", r = 5, who = "foe", text = "Chain a foe and the foe nearest to it.", gives = ["chain"], wants = []},
	"drag": {cls = "ranger", name = "Drag the Chain", cost = 2, aim = "self", text = "Every Chained foe takes 1 and is dragged 2 toward you.", gives = ["shove"], wants = ["chain"]},
	"nettrap": {cls = "ranger", name = "Weighted Net", cost = 2, aim = "tile", r = 5, text = "Foes in a plus shape take 1 and become Chained.", gives = ["chain"], wants = []},
	"grapple": {cls = "ranger", name = "Grapple", cost = 1, aim = "line", r = 7, rock = true, text = "Fly to the first thing in a line. If it is a foe, it becomes Chained.", gives = ["chain"], wants = []},
	"snap": {cls = "ranger", name = "Snap the Chain", cost = 2, aim = "self", rare = true, text = "Every Chained foe takes 2 for each Chained foe on the field, then the chain breaks.", gives = [], wants = ["chain"]},
	"boot": {cls = "ranger", name = "Muddy Boot", cost = 1, aim = "line", r = 1, text = "Shove anything beside you 3 tiles. Foes also take 1.", gives = ["shove"], wants = []},
	"barbed": {cls = "ranger", name = "Barbed Heads", text = "Foes take 1 for every tile you Shove or drag them.", gives = [], wants = ["shove"]},
	"trickknot": {cls = "ranger", name = "Trick Knot", text = "The first foe you hit each turn becomes Chained.", gives = ["chain"], wants = []},
	"scavenger": {cls = "ranger", name = "Scavenger's Eye", text = "Whenever a Chained foe dies, gain 1 Vigor.", gives = ["vigor"], wants = ["chain"]},
	"heavydraw": {cls = "ranger", name = "Heavy Draw", text = "Collisions caused by the crew deal 2 more.", gives = [], wants = ["shove"]},
	"agony": {cls = "ranger", name = "Shared Agony", rare = true, text = "Chained foes pass on all of the damage they take, not half.", gives = [], wants = ["chain"]},
	"safehands": {cls = "ranger", name = "Safe Hands", text = "Friends and the coffin gain 4 Guard when you move them.", gives = ["guard"], wants = []},
	"firstblood": {cls = "ranger", name = "First Blood", text = "You deal 2 more to foes at full HP.", gives = [], wants = []},

	# ------------------------------------------------------------ MAGE: makes things Wet, then electrocutes them
	"spark": {cls = "mage", name = "Spark", cost = 1, aim = "unit", r = 4, who = "foe", start = true, text = "Shock 2.", gives = ["shock"], wants = ["wet"]},
	"rain": {cls = "mage", name = "Conjure Rain", cost = 1, aim = "tile", r = 4, start = true, text = "A plus shape becomes water. Foes standing in it are Wet.", gives = ["wet"], wants = []},
	"stormline": {cls = "mage", name = "Stormline", cost = 2, aim = "dir", text = "Every foe in a full line takes 3 as Shock, without arcs.", gives = ["shock"], wants = []},
	"totem": {cls = "mage", name = "Storm Totem", cost = 2, aim = "tile", r = 3, free = true, text = "Raise a 3 HP totem that acts right after you. It Shocks the nearest foe within 3 for 2.", gives = ["shock"], wants = ["wet"]},
	"spur": {cls = "mage", name = "Spur On", cost = 0, aim = "unit", r = 4, who = "friend", text = "Give a friend 2 Vigor. It stings: they take 1.", gives = ["vigor"], wants = []},
	"drown": {cls = "mage", name = "Drown the Sky", cost = 2, aim = "self", rare = true, text = "Every Wet foe on the field takes 6.", gives = ["shock"], wants = ["wet"]},
	"jolt": {cls = "mage", name = "Jolt Awake", cost = 2, aim = "down", r = 3, text = "Raise a fallen friend with 6 HP, or heal a standing one 4.", gives = [], wants = []},
	"puddlewalk": {cls = "mage", name = "Puddle Walk", cost = 1, aim = "water", r = 9, text = "Step out of any water tile. Foes beside it take Shock 1.", gives = ["shock"], wants = ["wet"]},
	"forked": {cls = "mage", name = "Forked Tongue", text = "Each arc of a Shock deals 1 more than the last.", gives = [], wants = ["wet", "shock"]},
	"barefoot": {cls = "mage", name = "Barefoot", text = "Water never curses you, and starting a turn in it gives 1 Vigor.", gives = ["vigor"], wants = ["wet"]},
	"numbing": {cls = "mage", name = "Numbing", text = "Shocked foes deal 1 less on their next attack.", gives = [], wants = ["shock"]},
	"feedback": {cls = "mage", name = "Feedback", text = "When a Shock hits 3 or more foes, gain 1 Vigor.", gives = ["vigor"], wants = ["wet", "shock"]},
	"overload": {cls = "mage", name = "Overload", text = "Foes killed by Shock burst, Shocking the foes beside them for 2.", gives = ["shock"], wants = ["shock"]},
	"conscience": {cls = "mage", name = "Burning Conscience", text = "Shock also deals half of the target's Sin.", gives = [], wants = ["sin", "shock"]},
	"conductor": {cls = "mage", name = "Conductor", rare = true, text = "Chained foes count as Wet, and Shock arcs between them at any distance.", gives = ["wet"], wants = ["chain", "shock"]},

	# ------------------------------------------------------------ CLERIC: piles on Sin and raises gravestones
	"accuse": {cls = "cleric", name = "Accuse", cost = 1, aim = "unit", r = 4, who = "foe", start = true, text = "Deal 1 and give 2 Sin.", gives = ["sin"], wants = []},
	"raise": {cls = "cleric", name = "Raise Gravestone", cost = 1, aim = "tile", r = 4, free = true, start = true, text = "Raise a 3 HP gravestone. It blocks paths and attacks, and things break against it.", gives = ["stone"], wants = ["shove"]},
	"mend": {cls = "cleric", name = "Mend", cost = 2, aim = "unit", r = 4, who = "friend", incl = true, text = "Heal a friend 4 and give them 2 Guard.", gives = ["guard"], wants = []},
	"shatter": {cls = "cleric", name = "Shatter Stone", cost = 1, aim = "stone", r = 6, text = "Blow up a gravestone. Foes around it take 3 and gain 2 Sin.", gives = ["sin"], wants = ["stone"]},
	"repeat": {cls = "cleric", name = "Repeat Offender", cost = 1, aim = "unit", r = 5, who = "foe", text = "Double a foe's Sin.", gives = ["sin"], wants = ["sin"]},
	"judgement": {cls = "cleric", name = "Judgement", cost = 2, aim = "unit", r = 5, who = "foe", text = "Deal damage equal to a foe's Sin. At 5 or more, Stun it too.", gives = ["stun"], wants = ["sin"]},
	"damnation": {cls = "cleric", name = "Damnation Circle", cost = 2, aim = "self", text = "Around you, foes gain 3 Sin and friends gain 3 Guard.", gives = ["sin", "guard"], wants = []},
	"absolve": {cls = "cleric", name = "Absolve", cost = 1, aim = "unit", r = 4, who = "friend", incl = true, text = "Lift 2 Curse from a friend. The nearest foe gains 3 Sin.", gives = ["sin"], wants = []},
	"unforgiven": {cls = "cleric", name = "Unforgiven", rare = true, text = "Sin no longer fades.", gives = [], wants = ["sin"]},
	"guilt": {cls = "cleric", name = "Guilt by Association", text = "When a foe with Sin dies, the nearest foe inherits all of it.", gives = ["sin"], wants = ["sin"]},
	"vigil": {cls = "cleric", name = "Vigil", text = "The crew starts each fight with 3 Guard and heals 2 after winning.", gives = ["guard"], wants = []},
	"stern": {cls = "cleric", name = "Stern", text = "Any Sin given is increased by 1.", gives = ["sin"], wants = ["sin"]},
	"hallowed": {cls = "cleric", name = "Hallowed Ground", text = "At the start of your turn, gravestones give 2 Sin to foes beside them.", gives = ["sin"], wants = ["stone"]},
	"burial": {cls = "cleric", name = "Instant Burial", text = "Foes killed by Sin leave a gravestone where they fell.", gives = ["stone"], wants = ["sin"]},
	"crushing": {cls = "cleric", name = "Crushing Guilt", text = "Foes with 4 or more Sin deal 2 less.", gives = [], wants = ["sin"]},

	# ------------------------------------------------------------ what anyone can do, see kit()
	"carry": {cls = "any", name = "Carry the Coffin", cost = 1, aim = "carry", text = "From beside the coffin, carry it 1 tile and walk along with it. Whatever is in the way is Shoved 1.", gives = [], wants = []},
	"unlock": {cls = "any", name = "Break the Lock", cost = 1, aim = "cage", text = "From beside the cage, let the prisoner out. They fight for you, and act right after this turn.", gives = [], wants = []},
}

## The five basics each class picks two of at the start of a run.
const BASICS := {
	"knight": ["bash", "settle", "brace", "ram", "taunt"],
	"ranger": ["quickshot", "hook", "boot", "shackle", "grapple"],
	"mage": ["spark", "rain", "stormline", "totem", "puddlewalk"],
	"cleric": ["accuse", "raise", "mend", "shatter", "damnation"],
}

## Every skill can evolve once, one of two ways: [new name, what it adds, fields it changes].
const EVOLVE := {
	"bash": [["Battering Bash", "Shoves 3 instead of 1."], ["Bell-Ringer Bash", "If it collides, it is Stunned as well."]],
	"settle": [["Settle Every Score", "Reaches foes within 2 tiles."], ["Keep Score", "Get half of the Grit back."]],
	"brace": [["Brace Together", "Friends and the coffin beside you gain 4 Guard too."], ["Brace for Spite", "Gain 4 Grit instead of 1."]],
	"slam": [["Open Grave", "If nothing is left standing on the tile, it becomes a pit."], ["Aftershock", "Shoves 2 instead of 1, and foes Shoved take 2."]],
	"taunt": [["Insult Their Cooking", "Gain 3 more Guard for each foe that re-aims."], ["Insult Their Soul", "Those foes gain 3 Sin."]],
	"ram": [["Siege Ram", "The distance counts double, and it is Shoved 4."], ["Running Start", "Costs 1 Vigor.", {cost = 1}]],
	"helm": [["Ring Every Helm", "Stuns the foes beside it too."], ["Crack Their Helm", "Deals 5 instead of 1."]],
	"grudge": [["The Wide Grudge", "Foes beside it take half."], ["The Petty Grudge", "If it dies, get all of the Grit back."]],
	"oldarmour": [["Older Armour", "Gain 2 Guard at the start of your turn."], ["Heavy Armour", "You deal 1 more for every 4 Guard you have."]],
	"simmer": [["Boil", "They take 2 instead."], ["Seethe", "Reaches foes within 2 tiles."]],
	"bottomless": [["Family Grudge", "Gain 1 more Grit each turn."], ["Old Grudge", "Start each fight with 4 Grit."]],
	"spikes": [["Longer Spikes", "They take 6 instead."], ["Rusty Spikes", "They gain 2 Sin as well."]],
	"standin": [["Stand Firm", "Reduced by 3 instead of 1."], ["Stand Anywhere", "Works from 2 tiles away."]],
	"concussion": [["Double Concussion", "The first two foes, instead of one."], ["Fracture", "It takes 4 as well."]],
	"stout": [["Stouter", "Another 6 max HP."], ["Stout and Ready", "Start each fight with 5 Guard."]],

	"quickshot": [["Skewer Shot", "Goes through, and hits the next foe in line too."], ["Heavy Arrow", "Shoves it 1 as well."]],
	"hook": [["Two-Pronged Hook", "Drags the first two things in the line."], ["Reeling Hook", "Pulls you to it instead, and foes take 4."]],
	"shackle": [["Long Shackles", "Chains the two foes nearest to it."], ["Quick Shackles", "Costs no Vigor.", {cost = 0}]],
	"drag": [["Haul the Chain", "Drags 4 instead of 2."], ["Barbed Chain", "They take 3 instead of 1."]],
	"nettrap": [["Trawling Net", "Covers a 3 by 3 square."], ["Dripping Net", "Foes caught are Wet as well."]],
	"grapple": [["Boots First", "If you land beside a foe, it takes 3."], ["Light Grapple", "Costs no Vigor.", {cost = 0}]],
	"snap": [["Tighten the Chain", "The chain does not break."], ["Whiplash", "Deals 3 for each instead of 2."]],
	"boot": [["Muddier Boot", "Shoves 5, and foes take 3."], ["Quick Boot", "Costs no Vigor.", {cost = 0}]],
	"barbed": [["Cruel Barbs", "They take 2 a tile."], ["Barbs for Everyone", "Works when anyone in the crew does it."]],
	"trickknot": [["Two Knots", "The first two foes you hit."], ["Guilty Knot", "It gains 2 Sin as well."]],
	"scavenger": [["Greedy Eye", "Gain 2 Vigor instead."], ["Hungry Eye", "Heal 2 as well."]],
	"heavydraw": [["Heavier Draw", "4 more instead of 2."], ["Wet String", "Foes that collide are left Wet."]],
	"agony": [["Lead Chain", "The toughest foe starts each fight Chained."], ["Worse Agony", "Pass on 2 more than they took."]],
	"safehands": [["Safer Hands", "8 Guard instead of 4."], ["Kind Hands", "Heals them 2 as well."]],
	"firstblood": [["Deep Cut", "4 more instead of 2."], ["Second Blood", "Works on any foe above half HP."]],

	"spark": [["Fat Spark", "Deals 4 instead of 2."], ["Damp Spark", "Soaks the target first, so it is always Wet."]],
	"rain": [["Cloudburst", "Covers a 3 by 3 square."], ["Bitter Rain", "Foes in it take 2."]],
	"stormline": [["Crossroads Storm", "Strikes along all four directions at once."], ["Flash Flood", "The line turns to water first."]],
	"totem": [["Tall Totem", "Reaches 5 tiles and Shocks for 4."], ["Weeping Totem", "It has 8 HP, and soaks its target first."]],
	"spur": [["Spur Harder", "Gives 3 Vigor."], ["Spur Kindly", "Heals them 3 instead of stinging."]],
	"drown": [["Drown the Heavens", "They take 9 instead."], ["Quick Drowning", "Costs 1 Vigor.", {cost = 1}]],
	"jolt": [["Big Jolt", "Raises with 12 HP, or heals 8."], ["Wide Awake", "They gain 2 Vigor as well."]],
	"puddlewalk": [["Puddle Skip", "Costs no Vigor.", {cost = 0}], ["Thunder Walk", "Shock 3 instead of 1."]],
	"forked": [["Split Tongue", "2 more for each arc, instead of 1."], ["Tongue Lashing", "The first target also takes 1 more for each arc."]],
	"barefoot": [["Muddy Toes", "2 Vigor instead of 1."], ["Foot Bath", "Heals you 2 as well."]],
	"numbing": [["Number", "3 less instead of 1."], ["Out Cold", "A Shock that hits 3 or more foes Stuns the first."]],
	"feedback": [["Small Feedback", "2 foes are enough."], ["Loud Feedback", "Gain 2 Vigor instead."]],
	"overload": [["Big Overload", "Shocks for 5 instead."], ["Wet Overload", "Leaves water around where they fell."]],
	"conscience": [["Full Confession", "Deals all of its Sin, not half."], ["Guilty Current", "Everything Shocked gains 1 Sin."]],
	"conductor": [["Copper Chains", "Chained foes take 2 more from Shock."], ["Live Chains", "The first foe you Shock each turn becomes Chained."]],

	"accuse": [["Accuse Loudly", "Gives 4 Sin instead of 2."], ["Accuse the Lot", "Foes beside it gain 2 Sin too."]],
	"raise": [["Raise Monument", "It has 9 HP."], ["Raise Hell", "Foes beside it take 2 as it comes up."]],
	"mend": [["Mend Well", "Heals 8 instead of 4."], ["Mend the Huddle", "Friends beside them get the same."]],
	"shatter": [["Shatter Everything", "Deals 6 instead of 3."], ["Crack Stone", "The gravestone survives."]],
	"repeat": [["Serial Offender", "Triples it instead."], ["Bad Influence", "The nearest foe gains as much Sin."]],
	"judgement": [["Harsh Judgement", "Deals 3 more."], ["Judge the Jury", "Foes beside it take half."]],
	"damnation": [["Wide Damnation", "Reaches 2 tiles out."], ["Deep Damnation", "5 Sin and 5 Guard, instead of 3."]],
	"absolve": [["Absolve Fully", "Lifts 4 Curse."], ["Pass the Blame", "It gains 7 Sin."]],
	"unforgiven": [["Unforgivable", "It grows by 1 each turn instead."], ["Born Guilty", "Foes start each fight with 2 Sin."]],
	"guilt": [["Guilt by Rumour", "The two nearest foes each inherit it."], ["Clean Conscience", "The most hurt friend heals 3."]],
	"vigil": [["Armed Vigil", "6 Guard instead of 3."], ["Warm Vigil", "Heals 5 after winning."]],
	"stern": [["Sterner", "By 2 instead of 1."], ["Stern Look", "Foes given Sin take 1 at once."]],
	"hallowed": [["Hallowed Yard", "4 Sin instead of 2."], ["Shelter", "Friends beside a gravestone gain 3 Guard."]],
	"burial": [["Mass Burial", "Works on every foe the crew kills."], ["Hasty Burial", "Foes beside the new stone take 3."]],
	"crushing": [["Crushing Shame", "At 3 or more Sin, they deal 4 less."], ["Bowed Heads", "They also take 1 more from every hit."]],
}

static var _made := {}

## Which way someone's skill has evolved: 0 not yet, 1 the first way, 2 the second.
static func path(u: Dictionary, id: String) -> int:
	return int(u.get("up", {}).get(id, 0))

## A skill as this person knows it, with its evolution folded in.
static func of(u: Dictionary, id: String) -> Dictionary:
	return at(id, path(u, id))

static func at(id: String, k: int) -> Dictionary:
	if k == 0:
		return DATA[id]
	var key := "%s%d" % [id, k]
	if not _made.has(key):
		var e: Array = EVOLVE[id][k - 1]
		var s: Dictionary = DATA[id].duplicate()
		s.merge({name = e[0], text = "%s %s" % [s.text, e[1]], adds = e[1]}, true)
		if e.size() > 2:
			s.merge(e[2], true)
		_made[key] = s
	return _made[key]

## Skills that have not evolved yet.
static func raw(c: Dictionary) -> Array:
	return c.skills.filter(func(k): return EVOLVE.has(k) and path(c, k) == 0)

## Everything someone can do with Vigor right now: their own active skills, then what anyone can do.
static func kit(B: Dictionary, u: Dictionary) -> Array:
	var out: Array = u.skills.filter(func(k): return is_active(k))
	out.append("carry")
	if E.cage(B) != null:
		out.append("unlock")
	return out

static func pool(cls: String) -> Array:
	return DATA.keys().filter(func(k): return DATA[k].cls == cls)

static func starters(cls: String) -> Array:
	return DATA.keys().filter(func(k): return DATA[k].cls == cls and DATA[k].get("start", false))

static func is_active(id: String) -> bool:
	return DATA[id].has("cost")

static func _dir(u: Dictionary, x: int, y: int) -> Array:
	return [signi(x - u.x), 0] if x != u.x else [0, signi(y - u.y)]

static func square(x: int, y: int, r := 1) -> Array:
	var out := []
	for j in range(-r, r + 1):
		for i in range(-r, r + 1):
			if E.inb(x + i, y + j):
				out.append([x + i, y + j])
	return out

## Whatever stands in a line from (x, y), nearest first, until something solid.
static func in_line(B: Dictionary, x: int, y: int, d: Array) -> Array:
	var out := []
	for i in range(1, E.W):
		if E.tile(B, x + d[0] * i, y + d[1] * i) in ["edge", "rock"]:
			break
		var o = E.unit_at(B, x + d[0] * i, y + d[1] * i)
		if o != null and (out.is_empty() or out[-1].id != o.id):
			out.append(o)
	return out

## Flies along a line and lands just short of whatever is there.
static func _leap(B: Dictionary, u: Dictionary, d: Array, x: int, y: int, t) -> void:
	while (u.x + d[0] != x or u.y + d[1] != y) and E.dist(u, {x = x, y = y, size = 1}) > 1:
		if t != null and E.dist(u, t) <= 1:
			break
		u.x += d[0]
		u.y += d[1]
	if E.tile(B, u.x, u.y) == "pit":
		u.x -= d[0]
		u.y -= d[1]
	E.fx(B, {t = "move", how = "leap", id = u.id, x = u.x, y = u.y})
	E.grab(B, u)

## `k` below is the way this skill has evolved: 0 not at all, 1 or 2 (see EVOLVE).
static func use(id: String, B: Dictionary, u: Dictionary, x: int, y: int, t) -> void:
	var s := {src = u}
	var d := _dir(u, x, y)
	var k := path(u, id)
	match id:
		# ---- anyone
		"carry":
			_carry(B, u, x, y)
		"unlock":
			E.set_free(B, t)
		# ---- knight
		"bash":
			E.damage(B, t, 2, s)
			var n := 3 if k == 1 else 1
			if E.shove(B, t, d[0], d[1], n, u) < n and k == 2:
				E.stun(B, t)
		"settle":
			var p := E.spend_grit(B, u)
			for f in E.foes_near(B, u, 2 if k == 1 else 1):
				E.damage(B, f, 1 + p, s)
				var a := E.toward(u, f)
				E.shove(B, f, a[0], a[1], 1, u)
			if k == 2:
				E.grit(B, u, p / 2)
		"brace":
			E.guard(B, u, 4)
			E.grit(B, u, 4 if k == 2 else 1)
			if k == 1:
				for o in E.live(B):
					if o.id != u.id and E.is_friend(o) and E.dist(u, o) <= 1:
						E.guard(B, o, 4)
		"slam":
			if t != null and not E.is_friend(t):
				E.damage(B, t, 3, s)
			for a in E.DIRS:
				var o = E.unit_at(B, x + a[0], y + a[1])
				if o != null and o.id != u.id and (t == null or o.id != t.id):
					if k == 2 and not E.is_friend(o):
						E.damage(B, o, 2, s)
					E.shove(B, o, a[0], a[1], 2 if k == 2 else 1, u)
			if k == 1 and E.open_at(B, x, y) and E.fallen_at(B, x, y) == null and not E.is_exit(B, x, y):
				E.set_tile(B, x, y, "pit")
		"taunt":
			E.guard(B, u, 3)
			for f in E.foes_near(B, u, 3):
				if f.intent == null or not Foes.DATA[f.kind].has("atk"):
					continue
				for o in E.options(B, f, f.x, f.y):
					if E.aim(B, f, o, f.x, f.y).hit.any(func(c): return c[0] == u.x and c[1] == u.y):
						f.intent = o
						E.fx(B, {t = "say", id = f.id, s = "How dare you"})
						if k == 1:
							E.guard(B, u, 3)
						elif k == 2:
							E.sin_(B, f, 3, u)
						break
		"ram":
			var n := 0
			while E.open_at(B, u.x + d[0], u.y + d[1]):
				u.x += d[0]
				u.y += d[1]
				n += 1
			if n:
				E.fx(B, {t = "move", how = "dash", id = u.id, x = u.x, y = u.y})
				E.grab(B, u)
			var o = E.unit_at(B, u.x + d[0], u.y + d[1])
			if o != null and not E.is_friend(o):
				E.damage(B, o, 2 + n * (2 if k == 1 else 1), s)
				E.shove(B, o, d[0], d[1], 4 if k == 1 else 2, u)
		"helm":
			E.damage(B, t, 5 if k == 2 else 1, s)
			E.stun(B, t)
			if k == 1:
				for f in E.foes_near(B, t, 1):
					E.stun(B, f)
		"grudge":
			var p := E.spend_grit(B, u)
			var near := E.foes_near(B, t, 1)
			E.damage(B, t, 2 + 2 * p, s)
			if k == 1:
				for f in near:
					E.damage(B, f, 1 + p, s)
			elif k == 2 and not E.alive(t):
				E.grit(B, u, p)
		# ---- ranger
		"quickshot":
			var row := in_line(B, u.x, u.y, d)
			E.damage(B, t, 2, s)
			if k == 1 and row.size() > 1 and not E.is_friend(row[1]):
				E.damage(B, row[1], 2, s)
			elif k == 2:
				E.shove(B, t, d[0], d[1], 1, u)
		"hook":
			for o in (in_line(B, u.x, u.y, d).slice(0, 2) if k == 1 else [t]):
				if not E.is_friend(o):
					E.damage(B, o, 4 if k == 2 else 2, s)
				if k == 2:
					_leap(B, u, d, x, y, o)
				else:
					E.pull(B, o, u, 3, u)
		"shackle":
			E.chain_up(B, t)
			for i in (2 if k == 1 else 1):
				var o = nearest_foe(B, t, true)
				if o != null:
					E.chain_up(B, o)
		"drag":
			var list := E.foes(B).filter(func(f): return f.chained)
			list.sort_custom(func(a, b): return E.dist(u, a) < E.dist(u, b))
			for f in list:
				E.damage(B, f, 3 if k == 2 else 1, {src = u, echo = true})
				E.pull(B, f, u, 4 if k == 1 else 2, u)
		"nettrap":
			for f in E.units_in(B, square(x, y) if k == 1 else E.plus(x, y)):
				if f.side == "foe":
					E.damage(B, f, 1, s)
					E.chain_up(B, f)
					if k == 2:
						E.soak(f)
		"grapple":
			_leap(B, u, d, x, y, t)
			if t != null:
				E.chain_up(B, t)
				if k == 1 and not E.is_friend(t):
					E.damage(B, t, 3, s)
		"snap":
			var list := E.foes(B).filter(func(f): return f.chained)
			var each := (3 if k == 2 else 2) * list.size()
			for f in list:
				f.chained = false
			for f in list:
				E.damage(B, f, each, s)
			if k == 1:
				for f in list:
					E.chain_up(B, f)
		"boot":
			if not E.is_friend(t):
				E.damage(B, t, 3 if k == 1 else 1, s)
			E.shove(B, t, d[0], d[1], 5 if k == 1 else 3, u)
		# ---- mage
		"spark":
			if k == 2 and t.side == "foe":
				E.soak(t)
			E.shock(B, t, 4 if k == 1 else 2, u)
		"rain":
			for c in (square(x, y) if k == 1 else E.plus(x, y)):
				E.set_tile(B, c[0], c[1], "water")
				var f = E.unit_at(B, c[0], c[1])
				if f != null and f.side == "foe":
					E.soak(f)
					if k == 2:
						E.damage(B, f, 2, s)
		"stormline":
			for a in (E.DIRS if k == 1 else [d]):
				for i in range(1, 9):
					if k == 2:
						E.set_tile(B, u.x + a[0] * i, u.y + a[1] * i, "water")
					var f = E.unit_at(B, u.x + a[0] * i, u.y + a[1] * i)
					if f != null and f.side == "foe":
						E.fx(B, {t = "zap", a = u.id, b = f.id, sky = true})
						E.damage(B, f, 3, {src = u, tag = "shock"})
		"totem":
			var hp := 8 if k == 2 else 3
			E.spawn(B, "prop", "totem", x, y, {hp = hp, max = hp, owner = u.id, name = "Storm Totem", speed = u.speed, evolved = k})
			B.order.insert(B.turn + 1, B.uid)
		"spur":
			E.vigor(B, t, 3 if k == 1 else 2)
			if k == 2:
				E.heal(B, t, 3)
			else:
				E.damage(B, t, 1)
		"drown":
			for f in E.foes(B).filter(func(q): return E.is_wet(B, q)):
				E.fx(B, {t = "zap", a = u.id, b = f.id, sky = true})
				E.damage(B, f, 9 if k == 1 else 6, {src = u, tag = "shock"})
		"jolt":
			var q = E.fallen_at(B, x, y)
			if t != null:
				E.heal(B, t, 8 if k == 1 else 4)
			elif q != null:
				q.down = false
				q.hp = mini(12 if k == 1 else 6, q.max)
				q.vigor = E.VIGOR
				q.moved = false
				q.used = []
				E.fx(B, {t = "spawn", u = q.duplicate(true)})
			if k == 2:
				E.vigor(B, t if t != null else q, 2)
		"puddlewalk":
			u.x = x
			u.y = y
			E.fx(B, {t = "move", how = "splash", id = u.id, x = x, y = y})
			E.grab(B, u)
			for f in E.foes_near(B, u, 1):
				if E.alive(f):
					E.shock(B, f, 3 if k == 2 else 1, u)
		# ---- cleric
		"accuse":
			var near := E.foes_near(B, t, 1)
			E.damage(B, t, 1, s)
			E.sin_(B, t, 4 if k == 1 else 2, u)
			if k == 2:
				for f in near:
					E.sin_(B, f, 2, u)
		"raise":
			E.stone(B, x, y, 9 if k == 1 else 3)
			if k == 2:
				_beside(B, x, y, 2, u)
		"mend":
			for o in E.crew(B).filter(func(q): return q.id == t.id or (k == 2 and E.dist(q, t) <= 1)):
				E.heal(B, o, 8 if k == 1 else 4)
				E.guard(B, o, 2)
		"shatter":
			if k != 2:
				E.die(B, t)
			for f in E.around8(B, x, y):
				if f.side == "foe":
					E.damage(B, f, 6 if k == 1 else 3, s)
					E.sin_(B, f, 2, u)
		"repeat":
			if t.side == "foe":
				var n: int = t.sin
				E.sin_(B, t, n * (2 if k == 1 else 1), u)
				var o = nearest_foe(B, t)
				if k == 2 and o != null:
					E.sin_(B, o, n, u)
		"judgement":
			var n: int = t.sin + (3 if k == 1 else 0)
			var big: bool = t.sin >= 5
			var near := E.foes_near(B, t, 1)
			E.damage(B, t, n, s)
			if big:
				E.stun(B, t)
			if k == 2:
				for f in near:
					E.damage(B, f, ceili(n / 2.0), s)
		"damnation":
			var n := 5 if k == 2 else 3
			for o in E.units_in(B, square(u.x, u.y, 2 if k == 1 else 1)):
				if o.side == "foe":
					E.sin_(B, o, n, u)
				elif E.is_friend(o) and o.id != u.id:
					E.guard(B, o, n)
		"absolve":
			E.curse(B, t, -4 if k == 1 else -2)
			var o = nearest_foe(B, t)
			if o != null:
				E.sin_(B, o, 7 if k == 2 else 3, u)

static func _beside(B: Dictionary, x: int, y: int, n: int, u) -> void:
	for f in E.foes_near(B, {id = -1, x = x, y = y, size = 1}, 1):
		E.damage(B, f, n, {src = u})

## The bearer walks along: ahead of the coffin when pulling, behind it or beside it otherwise.
static func _carry(B: Dictionary, u: Dictionary, x: int, y: int) -> void:
	var c := E.coffin(B)
	var was := [c.x, c.y]
	var d := [x - c.x, y - c.y]
	var o = E.unit_at(B, x, y)
	var to := [u.x + d[0], u.y + d[1]]
	if o != null and o.id == u.id:
		if not E.open_at(B, to[0], to[1]):
			to = was # no room to back up, so they squeeze round to the other side
	elif o != null:
		E.shove(B, o, d[0], d[1], 1, u)
		if E.unit_at(B, x, y) != null:
			return
	c.x = x
	c.y = y
	if to == was or E.open_at(B, to[0], to[1], u.id):
		u.x = to[0]
		u.y = to[1]
	E.fx(B, {t = "move", how = "shove", id = c.id, x = c.x, y = c.y})
	E.fx(B, {t = "move", how = "shove", id = u.id, x = u.x, y = u.y})
	E.grab(B, u)
	E.trigger(B, "shoved", {t = c, n = 1, src = u})

static func nearest_foe(B: Dictionary, t: Dictionary, loose := false):
	var best = null
	for f in E.foes(B):
		if f.id != t.id and not (loose and f.chained) and (best == null or E.dist(t, f) < E.dist(t, best)):
			best = f
	return best
