# Bury the King

A tactical roguelike draft, made in Godot 4.6. King Aldric died on Tuesday, and again on Thursday. You hire four
strangers to carry his coffin down through three levels of crypt and bury him properly.

## Play it

- **In Godot:** open `project.godot` in Godot 4.6 or newer and press F5.
- **Browser build:** `tools/web/package.sh`, then serve `build/web`.
- **Windows build:** `godot --headless --path . --export-release Windows build/windows/BuryTheKing.exe`

Both builds need Godot's export templates.

## How it plays

- Hire 4 of 8 candidates. Class decides skills, race adds a perk, and each already knows one extra skill.
- Pick a path: fights, elite foes, locked chapels (grab and go, or fight for more), encounters, camps, a shop, a boss.
- Units act one at a time, fastest first (Speed comes from class and race). The order runs along the top.
- Each level ends with one of two bosses. Bosses walk about, work through a hand of different attacks and change at half HP.
- Q and R turn the field a quarter, F fades everyone so all tiles show, and holding Alt does the same for a moment.
- In battle, foes show their next attack. Attacks are relative to the attacker, so shoving a foe re-aims it.
- The coffin is on the field. If it breaks, he gets out.
- After fights, crew members pick a class skill. Loot works for everyone.
- Curse builds up. At 10 a crew member is Hexed: a permanent gift with a cost. The third time, the crypt keeps them.

| Class | Builds | Cashes in |
|---|---|---|
| Knight | Grit, from being hit | Settle Scores, The Long Grudge |
| Ranger | Chains, shoves | Shared Agony, Snap the Chain, pits |
| Mage | Water, Wet foes | arcing Shock |
| Cleric | Sin, gravestones | Judgement, Unforgiven |

Some combinations that get out of hand: Shared Agony with anything that hits many foes; Conductor with Forked Tongue;
Repeat Offender, Unforgiven and Guilt by Association; Bottomless Grudge with Simmer; Heavy Draw with Storm Weathercock.

## Where things are

| File | Holds |
|---|---|
| `scripts/skills.gd` | every class skill: text, cost, targeting, effect |
| `scripts/hooks.gd` | everything that reacts: passives, hexes, races, loot |
| `scripts/foes.gd` | foes, elites and bosses: numbers, moves and what they do |
| `scripts/data.gd` | classes, races, hexes, loot, encounters, the King's remarks |
| `scripts/engine.gd` | battle rules, no drawing |
| `scripts/run.gd` | map, rewards, camp, shop, saving |
| `scripts/battle_view.gd`, `main.gd`, `ui.gd`, `sfx.gd` | screens and sound |
| `scripts/moves.gd` | what each skill and foe attack looks like: pose, projectile, burst. Cannot affect the rules |
| `scripts/rig.gd`, `battle_fx.gd` | how figures move, and the particles |
| `tools/art/` | the drawings, as code. `node tools/art/build.js` renders the still pictures to `assets/sprites`; `node tools/art/rig.js` cuts the figures into moving parts in `assets/rigs` |

To add a skill, add an entry in `skills.gd`, then its effect in `Skills.use` (active) or `Hooks.run` (passive).
Keep dictionary keys that get stored as quoted strings: Godot's `key = value` style makes StringNames, which arrays do not match against Strings.

## Checks

```
godot --headless --path . -s tools/test_rules.gd                      # rule checks
xvfb-run godot --fixed-fps 60 --path . -s tools/click_test.gd          # (add `-- 0 4` to split) plays with real mouse clicks: run before every release
tools/balance.sh 2                                                    # a bot plays full runs on 4 cores
godot --headless --fixed-fps 60 --path . -s tools/ui_run.gd -- 1      # a bot plays one run through the real screens
xvfb-run godot --fixed-fps 60 --path . -s tools/film.gd -- /tmp/film hook,foe:hog,foe:king:cleave  # saves frames of a move, to check the motion
```

Fonts: Grenze Gotisch and Alegreya Sans, under the SIL Open Font License (`assets/fonts`).
