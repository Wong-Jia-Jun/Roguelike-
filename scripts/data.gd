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
	"toad": {name = "Toadfolk", lock = "toad", speed = -1, text = "Water never curses them, and starting a turn in it gives 3 Guard. -1 Speed."},
	"revenant": {name = "Revenant", lock = "revenant", hp = -3, text = "Has died before: once a fight, gets back up with 4 HP. 3 less max HP."},
}

const NAMES := {
	human = ["Maud", "Osric", "Tibb", "Hester", "Wat", "Isolde", "Piers"],
	dwarf = ["Brunna", "Durn", "Hild", "Gorm", "Oda", "Skapti"],
	elf = ["Ysolwen", "Faelar", "Sithe", "Lorien", "Aubric", "Nym"],
	orc = ["Grusha", "Mogg", "Thokk", "Urda", "Bolg", "Yazga"],
	goblin = ["Snikt", "Pim", "Wretch", "Nettle", "Fidge", "Oggle"],
	ratfolk = ["Scuttle", "Tamsin", "Rook", "Cheddrick", "Whisk", "Pell"],
	toad = ["Bufo", "Marl", "Croakley", "Glim", "Natter", "Ooze"],
	revenant = ["Late Edith", "Old Tom", "Morwen", "Grey Agnes", "Hollow Jack", "Ex-Miller"],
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
	"hound": {name = "A Good Dog, Once", found = true, text = "One random foe starts each fight Stunned."},
	"yoke": {name = "Bearer's Yoke", lock = "cellar", text = "Carrying the coffin costs no Vigor."},
	"horn": {name = "Shared Drinking Horn", lock = "cellar", text = "Crew with a friend beside them deal 1 more."},
	"whetstone": {name = "Grave Whetstone", lock = "cellar", text = "The first hit each crew member lands in a fight deals 3 more."},
	"lantern": {name = "Witch Lantern", rare = true, lock = "crypt", text = "Every round, Wet foes gain 2 Sin."},
	"knot": {name = "Bell-Ringer's Knot", rare = true, lock = "crypt", text = "When a Chained foe dies, every other Chained foe takes 3."},
	"anvil": {name = "Pocket Anvil", rare = true, lock = "crypt", text = "Using an evolved skill gives 2 Guard."},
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
## Things for one person: hp_one, curse_one, max_one, draft_one, quirk_one ("new" swaps the one they were born with, or an id), unscar, unhex.
## Between people: bond (the two in the story), bond_all.
## `who` on a choice means only someone like that can do it: {cls | race | quirk | any = "hexed"/"scarred"/"friends"}. They are {who} in
## the text and the one it happens to. An event with `pair` is about two of the crew, {a} and {b}; `on` picks which one it happens to.
const EVENTS := {
	"mirror": {title = "A mirror that is running late", text = "A tall mirror leans in the passage. Your reflections arrive a moment after you do, and one of them does not look pleased to see you.", choices = [
		{label = "Let it have a good look", hint = "One crew member is Hexed", out = {hex = 1, text = "The reflection steps out, shakes hands, and steps back in wearing the wrong face."}},
		{label = "{who} waves first", who = {any = "hexed"}, hint = "{who} gains 5 max HP", out = {max_one = 5, text = "It has seen worse. It waves back, and looks almost proud."}},
		{label = "Break it and pocket the frame", hint = "+35 gold. Everyone gains 2 Curse", out = {gold = 35, curse = 2, text = "Seven years of bad luck, split four ways, is under two each."}},
		{label = "Walk past it backwards", hint = "Nothing happens", out = {text = "It seems grateful."}}]},
	"baker": {title = "The night baker", text = "A dead woman is pulling loaves from an oven set in the wall. \"They come back for the bread,\" she says. \"Everyone comes back for the bread.\"", choices = [
		{label = "Eat", hint = "Everyone heals 6. Water rises 1", out = {hp = 6, flood = 1, text = "It tastes of childhood, and only slightly of bone meal."}},
		{label = "{who} shows her a better way to knead", who = {race = "dwarf"}, hint = "Everyone heals 10", out = {hp = 10, text = "The argument about rye lasts an hour. Both of them enjoy it enormously."}},
		{label = "Ask for the recipe", hint = "Learn 1 skill. Lose 3 HP each", out = {draft = 1, hp = -3, text = "The oven is hotter than it looks. The lesson sticks."}},
		{label = "Take the shovel she is using", hint = "Gain loot. Everyone gains 1 Curse", out = {relic = 1, only = "shovel", curse = 1, text = "She finishes the batch with her hands, looking at you the whole time."}}]},
	"tollgate": {title = "A gate with an opinion", text = "An iron gate blocks the way. It has a mouth. \"One of you is worth less than the others,\" it says. \"Who?\"", choices = [
		{label = "Name someone", hint = "One crew member gains 5 Curse. +1 loot, pick from 2", out = {curse_one = 5, relic = 2, text = "Nobody speaks for a while afterwards. The gate, at least, is delighted."}},
		{label = "Pay it to mind its business", hint = "-25 gold", need = 25, out = {gold = -25, text = "\"Lovely group,\" it says. \"No weak links at all.\""}},
		{label = "\"Nobody,\" says {who}", who = {any = "friends"}, hint = "Loot, pick from 2", out = {relic = 2, text = "The gate has not been told no in a very long time. It opens, and it is crying a little."}},
		{label = "Ram it with the coffin", hint = "Coffin loses 3 HP", out = {coffin = -3, text = "From inside the coffin: \"Was that a DOOR?\""}}]},
	"cards": {title = "Cards with the dead", text = "Three skeletons are playing for finger bones and are one player short. The pot holds something that is definitely not a finger bone.", choices = [
		{label = "Sit down and play fair", hint = "Half the time: loot, pick from 3. Otherwise: -20 gold", need = 20, out = {odds = 0.5, win = {relic = 3, text = "You win. They applaud, which takes them a moment to arrange."}, lose = {gold = -20, text = "They have had two hundred years to practise."}}},
		{label = "{who} offers to deal", who = {race = "goblin"}, hint = "Loot, pick from 3", out = {relic = 3, text = "There are now nine aces on the table. Nobody can work out how to object."}},
		{label = "Cheat", hint = "Loot, pick from 3, then an elite fight", out = {relic = 3, fight = "elite", text = "They notice. Three chairs scrape back."}},
		{label = "Just watch", hint = "Everyone loses 1 Curse", out = {curse = -1, text = "It is oddly soothing."}}]},
	"well": {title = "The wishing well, still accepting", text = "Coins glitter at the bottom of a well, and among them something is glittering back.", choices = [
		{label = "Climb down", hint = "+45 gold. One crew member loses 6 HP", out = {gold = 45, hp_one = -6, text = "It let go eventually. It kept a boot."}},
		{label = "Throw in 30 gold and wish hard", hint = "Learn 2 skills", need = 30, out = {gold = -30, draft = 2, text = "The well considers it, and burps."}},
		{label = "{who} just swims down", who = {race = "toad"}, hint = "+45 gold", out = {gold = 45, text = "There is a splash, a long quiet, and then a great deal of wet money."}},
		{label = "Pull out the plug", hint = "Water falls by 3", out = {flood = -3, text = "Somewhere below, something says a word you did not know wells knew."}}]},
	"carpenter": {title = "The coffin-maker's ghost", text = "\"That is one of mine,\" says the ghost, running a hand through the lid. \"Look at the state of it. What have you been doing to her?\"", choices = [
		{label = "Let him work", hint = "Coffin repaired 8. Water rises 2", out = {coffin = 8, flood = 2, text = "He hums while he planes. The King complains about the noise."}},
		{label = "Ask him to make it stronger", hint = "Coffin max HP +4. -20 gold", need = 20, out = {gold = -20, coffin_max = 4, text = "Oak, iron, and a small carved apology."}},
		{label = "{who} holds the other end", who = {cls = "knight"}, hint = "Coffin repaired 6 and +2 max HP", out = {coffin = 6, coffin_max = 2, text = "He has not had an apprentice in ninety years. He only shouts twice."}},
		{label = "Ask what is really inside", hint = "Everyone gains 2 Curse. Learn 1 skill", out = {curse = 2, draft = 1, text = "He tells you. It is worth knowing. You wish you did not."}}]},
	"prisoner": {title = "Somebody in a cage", text = "A figure hangs in an iron cage over the path. \"Three days,\" they say. \"Or years. I am very good at something useful, I promise.\"", choices = [
		{label = "Cut them down", hint = "If the crew is short, they join. Otherwise +25 gold", out = {recruit = 1, else_gold = 25, text = "They land badly and get up smiling."}},
		{label = "Ask what they did first", hint = "Learn 1 skill. Water rises 2", out = {draft = 1, flood = 2, text = "It is a long story with several instructive parts."}},
		{label = "{who} knows this lock", who = {cls = "ranger"}, hint = "+30 gold. {who} learns 1 skill", out = {gold = 30, draft_one = 1, text = "The stranger pays in advance, and in advice."}},
		{label = "Check the cage for a trap", hint = "Half the time: +40 gold. Otherwise a fight", out = {odds = 0.5, win = {gold = 40, text = "No trap. Just a very well-paid locksmith's wages, sewn in the lining."}, lose = {fight = "fight", text = "It was a trap. They look genuinely sorry about it."}}}]},
	"relicseller": {title = "Bones, half price", text = "A pardoner has set up a stall in the middle of nowhere at all. Every bone is a saint's. Several saints appear to have had three arms.", choices = [
		{label = "Buy the one that is humming", hint = "-40 gold. Rare loot, pick from 2", need = 40, out = {gold = -40, relic = 2, rare = true, text = "It stops humming the moment you pay, then starts again, lower."}},
		{label = "Buy a pardon", hint = "-15 gold. Everyone loses 3 Curse", need = 15, out = {gold = -15, curse = -3, text = "The ink is still wet. It works anyway."}},
		{label = "{who} asks to see his licence", who = {cls = "cleric"}, hint = "Rare loot, pick from 2", out = {relic = 2, rare = true, text = "He goes pale, then generous."}},
		{label = "Rob him", hint = "Loot, pick from 2. Everyone gains 3 Curse", out = {relic = 2, curse = 3, text = "He forgives you on the spot, professionally, which is somehow worse."}}]},
	"left": {title = "An argument about left", pair = true, text = "{a} says left. {b} also says left, but they are facing each other. The coffin is getting heavier.", choices = [
		{label = "Go with {a}", hint = "+25 gold. {a} and {b} get on worse by 2", out = {gold = 25, bond = -2, text = "There was a purse down there. {b} says that is not the point."}},
		{label = "Go with {b}", hint = "Water falls by 2. {a} and {b} get on worse by 2", out = {flood = -2, bond = -2, text = "The passage climbs, and dries. {a} says nothing, very loudly."}},
		{label = "Put it down until they agree", hint = "{a} and {b} get on better by 3. Water rises 2", out = {flood = 2, bond = 3, text = "It takes a while. They end up agreeing about you."}}]},
	"watch": {title = "The long watch", pair = true, text = "{a} and {b} have drawn the middle watch together. The dark is very quiet, and they are not.", choices = [
		{label = "Let them talk", hint = "{a} and {b} get on better by 3", out = {bond = 3, text = "In the morning they finish each other's sentences. It is a bit much."}},
		{label = "Tell them to pray instead", hint = "Everyone loses 2 Curse", out = {curse = -2, text = "They pray. Something in the wall joins in for the chorus."}},
		{label = "Let them play for money", hint = "Half the time: +40 gold, and they get on better by 1. Otherwise they get on worse by 3", out = {odds = 0.5, win = {gold = 40, bond = 1, text = "A passing dead man asked to join. They cleaned him out together."}, lose = {bond = -3, text = "\"That card was already on the floor,\" says {a}. It was not."}}}]},
	"letter": {title = "A letter for {a}", pair = true, text = "It is lying in the middle of the passage, dry, sealed, and addressed to {a}. Down here. {b} picked it up first.", choices = [
		{label = "{b} hands it over", hint = "{a} loses 5 Curse. They get on better by 2", out = {on = "a", curse_one = -5, bond = 2, text = "{a} reads it twice, folds it small, and is easier to be around for a while."}},
		{label = "{b} reads it out loud", hint = "{a} learns 1 skill. They get on worse by 3", out = {on = "a", draft_one = 1, bond = -3, text = "It was private, and it was also extremely useful."}},
		{label = "Burn it", hint = "{a} gains 3 max HP and 2 Curse", out = {on = "a", max_one = 3, curse_one = 2, text = "\"They always did go on,\" says {a}, and stands a bit straighter."}}]},
	"portrait": {title = "A painter with no hands", pair = true, text = "A ghost has an easel and a very good eye. \"Sit,\" it begs. \"All of you, or just {a}. I will think of something for the brushes.\"", choices = [
		{label = "Everyone in", hint = "The whole crew gets on better by 1. Water rises 2", out = {flood = 2, bond_all = 1, text = "Nobody blinks. {b} is made to stand at the back."}},
		{label = "Just {a}", hint = "{a} gains 4 max HP. {a} and {b} get on worse by 2", out = {on = "a", max_one = 4, bond = -2, text = "It has caught something noble in {a}. {b} asks where it was hiding."}},
		{label = "Sell it a brush", hint = "+20 gold", out = {gold = 20, text = "It holds it in its teeth and weeps."}}]},
	"ghoul": {title = "A ghoul, sulking", text = "It sits with its back to you, picking at the wall. The others have gone on without it. It has not noticed you, or does not care.", choices = [
		{label = "Leave it some bread", hint = "Everyone loses 3 HP and 2 Curse", out = {hp = -3, curse = -2, text = "It eats with its back turned. As you leave, it says something that might be a name."}},
		{label = "Jump it", hint = "A fight, then loot, pick from 2", out = {relic = 2, fight = "fight", text = "It was not alone. It was only sulking."}},
		{label = "{who} hears its confession", who = {cls = "cleric"}, hint = "{who} loses 5 Curse. Rare loot, pick from 2", out = {curse_one = -5, relic = 2, rare = true, text = "It takes most of the night. Some of it is about you."}},
		{label = "{who} sits down next to it", who = {quirk = "worrier"}, hint = "Everyone heals 8", out = {hp = 8, text = "It turns out it had a whole larder, and nobody to feed."}}]},
	"statue": {title = "A sword, held out", text = "A stone knight kneels in the passage with both hands out, and a real sword lying across them. The fingers look recently closed.", choices = [
		{label = "Take it", hint = "Loot, pick from 2. One crew member loses 5 HP", out = {relic = 2, hp_one = -5, text = "The fingers were quicker than they looked."}},
		{label = "Kneel back", hint = "Everyone loses 1 Curse and heals 2", out = {curse = -1, hp = 2, text = "Nobody can say how long. It felt like good manners."}},
		{label = "{who} knows the old salute", who = {cls = "knight"}, hint = "{who} learns 1 skill and gains 3 max HP", out = {draft_one = 1, max_one = 3, text = "The stone hand turns over, and corrects their grip."}},
		{label = "{who} takes the whole arm", who = {race = "orc"}, hint = "Rare loot, pick from 2", out = {relic = 2, rare = true, text = "\"It was offering,\" says {who}."}}]},
	"books": {title = "The drowned library", text = "Shelves run down into the black water. The books nearest the surface are still trying to be read.", choices = [
		{label = "Read whatever floats", hint = "Learn 1 skill. Everyone gains 2 Curse", out = {draft = 1, curse = 2, text = "Most of it was about eels. Most of it."}},
		{label = "Burn some and get warm", hint = "Everyone heals 5", out = {hp = 5, text = "The poetry burns longest."}},
		{label = "{who} asks the water to give them back", who = {cls = "mage"}, hint = "{who} learns 2 skills", out = {draft_one = 2, text = "The water goes out politely, like a tide, and waits."}},
		{label = "{who} knows who wrote these", who = {race = "elf"}, hint = "Learn 1 skill. +25 gold", out = {draft = 1, gold = 25, text = "First editions. {who} is in one of the dedications."}}]},
	"snare": {title = "String, at ankle height", text = "Somebody has put a great deal of thought into this passage. There is string. There are small bells on the string.", choices = [
		{label = "Run", hint = "Everyone loses 4 HP", out = {hp = -4, text = "In fairness, it did work. You are through."}},
		{label = "Go slowly", hint = "Water rises 2", out = {flood = 2, text = "It takes all night, and one sneeze is swallowed at great personal cost."}},
		{label = "Send the coffin first", hint = "Coffin loses 2 HP. +15 gold", out = {coffin = -2, gold = 15, text = "\"What was that?\" asks the King. \"What was THAT?\" There is a purse at the far end."}},
		{label = "{who} takes it apart", who = {cls = "ranger"}, hint = "+20 gold. {who} learns 1 skill", out = {gold = 20, draft_one = 1, text = "\"Lovely work,\" says {who}, coiling the string. \"Terrible person.\""}}]},
	"door": {title = "A very small door", text = "It is knee high, freshly painted, and there is light under it. Somebody inside is humming.", choices = [
		{label = "Knock", hint = "Half the time: everyone heals 7. Otherwise a fight", out = {odds = 0.5, win = {hp = 7, text = "Soup is passed out, in very small bowls, for quite some time."}, lose = {fight = "fight", text = "The humming stops. The door was small. What opens it is not."}}},
		{label = "Post some gold under it", hint = "-20 gold. Everyone loses 3 Curse", need = 20, out = {gold = -20, curse = -3, text = "A small voice says the most beautiful blessing any of you has ever heard, then burps."}},
		{label = "{who} squeezes in", who = {race = "ratfolk"}, hint = "Loot, pick from 3", out = {relic = 3, text = "They come out an hour later, fatter, with gifts, and will not discuss it."}},
		{label = "{who} says it is their aunt's", who = {race = "goblin"}, hint = "+50 gold", out = {gold = 50, text = "It is not. But she lends it anyway."}}]},
	"lastorders": {title = "The Last Orders", text = "A tavern for the dead, still open. The landlord lifts one of three bottles. \"Red puts you right. Green makes you somebody else. The other one is for company.\"", choices = [
		{label = "The red one", hint = "Everyone heals 8. -10 gold", need = 10, out = {gold = -10, hp = 8, text = "It is mostly beetroot. It works."}},
		{label = "The green one", hint = "One crew member swaps their quirk for another, and gains 3 max HP", out = {quirk_one = "new", max_one = 3, text = "{one} puts the cup down, and picks it up again with the other hand."}},
		{label = "The other one", hint = "The whole crew gets on better by 1. Everyone gains 1 Curse", out = {bond_all = 1, curse = 1, text = "Songs are sung. Some of them have a verse for the King, who joins in."}},
		{label = "{who} knows the landlord", who = {quirk = "brawler"}, hint = "+30 gold. Everyone heals 4", out = {gold = 30, hp = 4, text = "\"You broke my window in eighty-two,\" says the landlord fondly."}}]},
	"barber": {title = "The barber-surgeon", text = "A red and white pole, a clean chair, and a man with a great many knives and no customers. \"Nothing I have not seen,\" he says. \"Nothing I would not cut.\"", choices = [
		{label = "A trim and a shave", hint = "-10 gold. Everyone loses 2 Curse", need = 10, out = {gold = -10, curse = -2, text = "You all smell faintly of vinegar and feel wonderful."}},
		{label = "Have {who}'s Hex cut out", who = {any = "hexed"}, need = 35, hint = "-35 gold. {who} loses a Hex and 4 HP", out = {gold = -35, unhex = 1, hp_one = -4, text = "He puts it in a jar. It waves."}},
		{label = "Have {who}'s old wound seen to", who = {any = "scarred"}, need = 20, hint = "-20 gold. {who} loses their scar and gains 2 max HP", out = {gold = -20, unscar = 1, max_one = 2, text = "He cuts it out, sews it up, and charges extra for the thread."}},
		{label = "Ask for work", hint = "+20 gold. One crew member loses 4 HP", out = {gold = 20, hp_one = -4, text = "He needed somebody to practise on."}}]},
	"chat": {title = "A word through the lid", text = "Three knocks. \"I have been thinking,\" says the King. \"I know a great deal, and I am so very bored. Send one of them over. Any of them.\"", choices = [
		{label = "Send someone", hint = "One crew member learns 2 skills and gains 5 Curse", out = {draft_one = 2, curse_one = 5, text = "{one} comes back knowing things, and laughing at a joke they will not repeat."}},
		{label = "Sing until he stops", hint = "Everyone loses 1 Curse", out = {curse = -1, text = "He asks for quiet by the ninth verse."}},
		{label = "{who} was always fond of him", who = {quirk = "loyal"}, hint = "{who} learns 1 skill. Coffin repaired 4", out = {draft_one = 1, coffin = 4, text = "They talk about the good years. There were two. Afterwards {who} oils the hinges."}},
		{label = "{who} compares notes with him", who = {race = "revenant"}, hint = "{who} gains 4 max HP and learns 1 skill", out = {max_one = 4, draft_one = 1, text = "\"Which side did YOU get up on?\" asks the King. They talk until the candles go."}}]},
	"dog": {title = "Something is following you", text = "It has been there since the last bend. It has four legs, no skin, and most of a tail, and the tail is going.", choices = [
		{label = "Good dog", hint = "Loot. Everyone gains 2 Curse", out = {relic = 1, only = "hound", curse = 2, text = "It leans its skull on the coffin and sighs. The King asks what that is. Nobody tells him."}},
		{label = "Throw something for it", hint = "+25 gold", out = {gold = 25, text = "It brings back something else. Then something else. Then a purse."}},
		{label = "Follow it instead", hint = "Water falls by 3", out = {flood = -3, text = "It knows a dry way round, and is very pleased with itself."}}]},
	"vault": {title = "A side chapel, badly locked", text = "Gold leaf shows through the crack in the door. So does breathing. You could lift what is near the threshold, or you could go in properly.", choices = [
		{label = "Grab what you can reach", hint = "+22 gold. Water rises 1", out = {gold = 22, flood = 1, text = "Quick hands, light feet, heavier pockets."}},
		{label = "Break in and fight for it", hint = "Elite fight, with crates on the field and better loot", out = {fight = "vault", text = "The breathing stops. Then it speeds up."}},
		{label = "Bless the door and move on", hint = "Everyone loses 1 Curse", out = {curse = -1, text = "You hear something inside say \"thank you\"."}}]},
}
