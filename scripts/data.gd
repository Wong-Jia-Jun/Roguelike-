class_name Data
extends RefCounted
## Classes, races, hexes, loot, encounters and the King's opinions.

const CLASSES := {
	"knight": {name = "Knight", hp = 20, move = 3, speed = 4, text = "Hoards Grit by being hit, then spends it all at once."},
	"ranger": {name = "Ranger", hp = 14, move = 4, speed = 7, text = "Drags things about and Chains foes so they share pain."},
	"mage": {name = "Mage", hp = 12, move = 3, speed = 6, text = "Soaks the floor, then electrocutes whoever is standing in it."},
	"cleric": {name = "Cleric", hp = 13, move = 3, speed = 5, text = "Weighs foes down with Sin and raises gravestones."},
}

const RACES := {
	"human": {name = "Human", text = "Quick study: sees 1 more card when learning skills."},
	"dwarf": {name = "Dwarf", hp = 4, speed = -1, text = "+4 max HP, -1 Speed. Foes cannot shove or drag them."},
	"elf": {name = "Elf", hp = -1, speed = 1, text = "+1 range on ranged skills, +1 Speed. 1 less max HP."},
	"orc": {name = "Orc", hp = 2, text = "+2 max HP. Deals 2 more at half HP or less."},
	"goblin": {name = "Goblin", hp = -1, text = "Light fingers: +7 gold after every fight. 1 less max HP."},
	"ratfolk": {name = "Ratfolk", speed = 3, text = "First out of the door: +3 Speed, and +1 Vigor on the first turn of a fight."},
}

const NAMES := {
	human = ["Maud", "Osric", "Tibb", "Hester", "Wat", "Isolde", "Piers"],
	dwarf = ["Brunna", "Durn", "Hild", "Gorm", "Oda", "Skapti"],
	elf = ["Ysolwen", "Faelar", "Sithe", "Lorien", "Aubric", "Nym"],
	orc = ["Grusha", "Mogg", "Thokk", "Urda", "Bolg", "Yazga"],
	goblin = ["Snikt", "Pim", "Wretch", "Nettle", "Fidge", "Oggle"],
	ratfolk = ["Scuttle", "Tamsin", "Rook", "Cheddrick", "Whisk", "Pell"],
}

## Hexes: a full Curse meter changes someone for good. Each one is a gift with a bill attached.
const HEXES := {
	"gills": {name = "Gills", up = "+2 Vigor when starting their turn in water.", down = "-2 max HP.", hp = -2},
	"stoneskin": {name = "Gargoyle Skin", up = "Every hit taken is reduced by 1.", down = "-1 movement.", move = -1},
	"thirdarm": {name = "Third Arm", up = "+1 Vigor every turn.", down = "-4 max HP.", hp = -4},
	"owleyes": {name = "Owl Eyes", up = "+1 range on ranged skills.", down = "Foes prefer to attack you."},
	"ghostlegs": {name = "Ghost Legs", up = "+2 movement, and walk through foes.", down = "-2 max HP.", hp = -2, move = 2},
	"coldblood": {name = "Cold Blood", up = "The first damage each fight does nothing.", down = "Healing is halved."},
	"sirenthroat": {name = "Siren Throat", up = "Each turn, foes within 4 are pulled 1 closer.", down = "Foes within 4 are pulled 1 closer."},
	"wolfteeth": {name = "Wolf Teeth", up = "Killing a foe heals 2.", down = "-1 max HP.", hp = -1},
	"blackblood": {name = "Black Blood", up = "When hurt, adjacent foes gain 2 Sin.", down = "-2 max HP.", hp = -2},
	"secondheart": {name = "Second Heart", up = "The first time you fall each fight, get back up with 6 HP.", down = "-1 movement.", move = -1},
	"glasshands": {name = "Glass Hands", up = "Deal 2 more damage.", down = "-5 max HP.", hp = -5},
}

const CRATES := {purse = "Coin purse", tonic = "Tonic: crew heals 3", relic = "Something odd", dirt = "Grave dirt"}

const RELICS := {
	"finger": {name = "Saint's Spare Finger", text = "The crew starts each fight with 3 Guard."},
	"bread": {name = "Grave Bread", text = "The crew heals 2 after every fight."},
	"knuckles": {name = "Iron Knuckles", text = "Collisions deal 2 more."},
	"smallsins": {name = "Book of Small Sins", text = "The first Sin given each round is doubled."},
	"cockerel": {name = "Headless Cockerel", text = "Everyone has 1 more Vigor on the first turn."},
	"coppercrown": {name = "Copper Crown", text = "Shock deals 1 more to everything it hits."},
	"manacles": {name = "Rusty Manacles", text = "Two random foes start each fight Chained."},
	"dice": {name = "Loaded Dice", text = "See 1 more card when learning skills."},
	"shovel": {name = "A Good Shovel", text = "When a foe falls into a pit, everyone gains 1 Vigor, and you gain 6 gold."},
	"fatpurse": {name = "Cutpurse's Purse", text = "Find half again as much gold."},
	"waxboots": {name = "Waxed Boots", text = "Standing in water no longer curses anyone."},
	"gloves": {name = "Pallbearer's Gloves", text = "Crew beside the coffin deal 1 more."},
	"holywater": {name = "Leaking Font", text = "Foes start each fight Wet."},
	"twicebell": {name = "Twice-Rung Bell", rare = true, text = "Every fifth skill used in a fight happens again, for free."},
	"blackcandle": {name = "Black Candle", rare = true, text = "Sin hurts twice."},
	"courtesy": {name = "Executioner's Courtesy", rare = true, text = "Killing a foe with exactly enough damage gives 2 Vigor."},
	"hourglass": {name = "Stopped Hourglass", rare = true, text = "Every third round, everyone gains 2 Vigor."},
	"wedding": {name = "Wedding Shackles", rare = true, text = "Foes that collide become Chained."},
	"stormcock": {name = "Storm Weathercock", rare = true, text = "Foes that collide are Shocked for 1."},
	"halo": {name = "Cracked Halo", rare = true, text = "Stunned foes take double damage."},
	"pickledheart": {name = "Pickled Heart", rare = true, text = "Each Hex on a crew member adds 1 to all damage they deal."},
	"ferryman": {name = "Ferryman's Coin", rare = true, text = "The first to fall each fight gets back up at half HP."},
	"moondial": {name = "Moon Dial", rare = true, text = "Water rises every round instead of every other. Wet foes take 2 more."},
	"wardrum": {name = "War Drum", rare = true, text = "When a Knight spends Grit, everyone else gains that much Guard."},
	"pins": {name = "Mourning Pins", rare = true, text = "Whenever a foe dies, all other foes gain 1 Sin."},
	"teeth": {name = "Jar of Teeth", rare = true, text = "The crew deals 1 more for each boss felled this run."},
}

const REGIONS := [
	{name = "The Bone Road", text = "The old burial tunnels, walled with everyone who could not afford a wall."},
	{name = "The Drowned Cloister", text = "The monks refused to leave when the water came. They are still refusing."},
	{name = "The Royal Deep", text = "Nine generations of kings, and the people paid to make sure they stay down."},
]

const BOSSES := [["sexton", "mare"], ["choir", "bishop"], ["king", "queen"]]

const BARKS := {
	map = [
		["Is it dark out there? It is dark in here.", "I can smell damp. Are we damp?", "I was promised trumpets.", "You are carrying me feet first. I noticed.", "I had a horse once. It is probably down here somewhere."],
		["That singing is flat.", "One of you is thinking of dropping me. I can feel it.", "My cousin is buried here. Do not wake him, he borrows money.", "Knock twice if you are still alive.", "I feel much better, actually. We could turn round."],
		["I can feel my hands again.", "Leave the lid loose. For air.", "You have been very loyal. It will be remembered for as long as you last.", "Nearly home. Mine, not yours.", "Do not look in the coffin."],
	],
	hurt = ["That was my LID.", "Mind the woodwork!", "Another crack. How lovely, a breeze.", "Do you know what elm costs?"],
}

## What a choice can do: gold, flood, hp (all), hp_one, curse (all), curse_one, coffin, relic (n to pick from),
## rare, draft (skills learned), hex, fight, recruit. `odds` picks between two outcomes.
const EVENTS := {
	"mirror": {title = "A mirror that is running late", text = "A tall mirror leans in the passage. Your reflections arrive a moment after you do, and one of them does not look pleased to see you.", choices = [
		{label = "Let it have a good look", hint = "One crew member is Hexed", out = {hex = 1, text = "The reflection steps out, shakes hands, and steps back in wearing the wrong face."}},
		{label = "Break it and pocket the frame", hint = "+35 gold. Everyone gains 2 Curse", out = {gold = 35, curse = 2, text = "Seven years of bad luck, split four ways, is under two each."}},
		{label = "Walk past it backwards", hint = "Nothing happens", out = {text = "It seems grateful."}}]},
	"baker": {title = "The night baker", text = "A dead woman is pulling loaves from an oven set in the wall. \"They come back for the bread,\" she says. \"Everyone comes back for the bread.\"", choices = [
		{label = "Eat", hint = "Everyone heals 6. Water rises 1", out = {hp = 6, flood = 1, text = "It tastes of childhood, and only slightly of bone meal."}},
		{label = "Ask for the recipe", hint = "Learn 1 skill. Lose 3 HP each", out = {draft = 1, hp = -3, text = "The oven is hotter than it looks. The lesson sticks."}},
		{label = "Take the shovel she is using", hint = "Gain loot. Everyone gains 1 Curse", out = {relic = 1, only = "shovel", curse = 1, text = "She finishes the batch with her hands, looking at you the whole time."}}]},
	"tollgate": {title = "A gate with an opinion", text = "An iron gate blocks the way. It has a mouth. \"One of you is worth less than the others,\" it says. \"Who?\"", choices = [
		{label = "Name someone", hint = "One crew member gains 5 Curse. +1 loot, pick from 2", out = {curse_one = 5, relic = 2, text = "Nobody speaks for a while afterwards. The gate, at least, is delighted."}},
		{label = "Pay it to mind its business", hint = "-25 gold", need = 25, out = {gold = -25, text = "\"Lovely group,\" it says. \"No weak links at all.\""}},
		{label = "Ram it with the coffin", hint = "Coffin loses 3 HP", out = {coffin = -3, text = "From inside the coffin: \"Was that a DOOR?\""}}]},
	"cards": {title = "Cards with the dead", text = "Three skeletons are playing for finger bones and are one player short. The pot holds something that is definitely not a finger bone.", choices = [
		{label = "Sit down and play fair", hint = "Half the time: loot, pick from 3. Otherwise: -20 gold", need = 20, out = {odds = 0.5, win = {relic = 3, text = "You win. They applaud, which takes them a moment to arrange."}, lose = {gold = -20, text = "They have had two hundred years to practise."}}},
		{label = "Cheat", hint = "Loot, pick from 3, then an elite fight", out = {relic = 3, fight = "elite", text = "They notice. Three chairs scrape back."}},
		{label = "Just watch", hint = "Everyone loses 1 Curse", out = {curse = -1, text = "It is oddly soothing."}}]},
	"well": {title = "The wishing well, still accepting", text = "Coins glitter at the bottom of a well, and among them something is glittering back.", choices = [
		{label = "Climb down", hint = "+45 gold. One crew member loses 6 HP", out = {gold = 45, hp_one = -6, text = "It let go eventually. It kept a boot."}},
		{label = "Throw in 30 gold and wish hard", hint = "Learn 2 skills", need = 30, out = {gold = -30, draft = 2, text = "The well considers it, and burps."}},
		{label = "Pull out the plug", hint = "Water falls by 3", out = {flood = -3, text = "Somewhere below, something says a word you did not know wells knew."}}]},
	"carpenter": {title = "The coffin-maker's ghost", text = "\"That is one of mine,\" says the ghost, running a hand through the lid. \"Look at the state of it. What have you been doing to her?\"", choices = [
		{label = "Let him work", hint = "Coffin repaired 8. Water rises 2", out = {coffin = 8, flood = 2, text = "He hums while he planes. The King complains about the noise."}},
		{label = "Ask him to make it stronger", hint = "Coffin max HP +4. -20 gold", need = 20, out = {gold = -20, coffin_max = 4, text = "Oak, iron, and a small carved apology."}},
		{label = "Ask what is really inside", hint = "Everyone gains 2 Curse. Learn 1 skill", out = {curse = 2, draft = 1, text = "He tells you. It is worth knowing. You wish you did not."}}]},
	"prisoner": {title = "Somebody in a cage", text = "A figure hangs in an iron cage over the path. \"Three days,\" they say. \"Or years. I am very good at something useful, I promise.\"", choices = [
		{label = "Cut them down", hint = "If the crew is short, they join. Otherwise +25 gold", out = {recruit = 1, else_gold = 25, text = "They land badly and get up smiling."}},
		{label = "Ask what they did first", hint = "Learn 1 skill. Water rises 2", out = {draft = 1, flood = 2, text = "It is a long story with several instructive parts."}},
		{label = "Check the cage for a trap", hint = "Half the time: +40 gold. Otherwise a fight", out = {odds = 0.5, win = {gold = 40, text = "No trap. Just a very well-paid locksmith's wages, sewn in the lining."}, lose = {fight = "fight", text = "It was a trap. They look genuinely sorry about it."}}}]},
	"relicseller": {title = "Bones, half price", text = "A pardoner has set up a stall in the middle of nowhere at all. Every bone is a saint's. Several saints appear to have had three arms.", choices = [
		{label = "Buy the one that is humming", hint = "-40 gold. Rare loot, pick from 2", need = 40, out = {gold = -40, relic = 2, rare = true, text = "It stops humming the moment you pay, then starts again, lower."}},
		{label = "Buy a pardon", hint = "-15 gold. Everyone loses 3 Curse", need = 15, out = {gold = -15, curse = -3, text = "The ink is still wet. It works anyway."}},
		{label = "Rob him", hint = "Loot, pick from 2. Everyone gains 3 Curse", out = {relic = 2, curse = 3, text = "He forgives you on the spot, professionally, which is somehow worse."}}]},
	"vault": {title = "A side chapel, badly locked", text = "Gold leaf shows through the crack in the door. So does breathing. You could lift what is near the threshold, or you could go in properly.", choices = [
		{label = "Grab what you can reach", hint = "+22 gold. Water rises 1", out = {gold = 22, flood = 1, text = "Quick hands, light feet, heavier pockets."}},
		{label = "Break in and fight for it", hint = "Elite fight, with crates on the field and better loot", out = {fight = "vault", text = "The breathing stops. Then it speeds up."}},
		{label = "Bless the door and move on", hint = "Everyone loses 1 Curse", out = {curse = -1, text = "You hear something inside say \"thank you\"."}}]},
}
