# Architecture and decisions

## 1. Engine: Godot 4.7

Three options were weighed against the brief.

| Need | Godot | Unity | HTML and JavaScript |
|---|---|---|---|
| Steam Deck | Native Linux build | Native Linux build, or Windows build through Proton | Needs a browser shell |
| Controller | Built in | Built in | Browser Gamepad API |
| Hundreds of figures | MultiMesh instancing | Instancing | Possible with a 3D library |
| Tests without a screen | Headless mode | Batch mode | Yes |
| Cost and lock-in | Free, MIT license | Commercial license terms | Free |
| Project files | Plain text | Mostly text, with a large import cache | Plain text |

Godot fits best. The whole project is text, the tools run without a screen, and one project exports to Steam Deck and to a browser.

Version 4.7.2 was chosen over 4.8. Version 4.8 came out in December 2026 and has had no maintenance release yet.

The renderer is Compatibility (OpenGL). The scene is simple, and the same renderer runs on the Deck and in a browser. Valve recommends Vulkan. Moving to Godot's Vulkan "Mobile" renderer is a project setting, plus a check of the two custom shaders. Decide that with measurements from a real Deck.

## 2. The simulation knows nothing about the screen

`sim/` holds the rules. It uses no scene nodes. `view/` reads the simulation and draws it. `view/` changes the battle only through `Battle.order_*`.

This lets tests and AI-against-AI battles run without a screen. The campaign can later use the same regiments.

## 3. Fixed ticks and one random source

The battle advances in ticks of 0.1 s. All chance comes from one seeded generator. The same seed and orders give the same battle. A test saves a battle, loads it, runs both copies for a minute, and compares every value.

## 4. The regiment is the unit of simulation

A regiment has a position, a facing, a formation, men, morale, cohesion and fatigue. Contact and range use its true footprint. A foot figure on screen stands for five men. A mounted figure stands for ten. They walk to their places, but they do not decide casualties.

## 5. The AI plays by the player's rules

`AICommander` calls the same orders as the player. It acts on enemies its own regiments can see, and it remembers a lost contact for 45 s. It does read the true condition of an enemy it can see, or has seen in that time, such as morale. The interface shows the player the same values for enemies in view.

It has two layers. Every 12 s it compares strength, chooses to attack, defend or withdraw, and picks a sector. Every second each regiment reacts to nearby threats.

Before it plans, the AI picks a disposition from its nation's list. The disposition sets the shape of the attack. A commander who waits too long without contact grows bolder, so two careful armies do not stand off for ever.

### Dispositions

A disposition is a general's plan for placing and moving the army. The code calls it a "play" for short. The player never sees that word. The words on screen are `Playbook.ONE` and `Playbook.MANY`, so a new name is a change in one place.

`sim/playbook.gd` lists the dispositions as data: where the main effort goes, how the horse and guns are used, how long the guns fire first, and so on. `AICommander` carries them out. The player's dispositions use the same class, with `called` set to true. So a disposition gives normal orders, and its regiments still form square, pull back when shaken, and pick targets.

- A disposition never blocks the player. Any order by hand calls `Battle.release()`, which takes that regiment out of the disposition.
- With two or more regiments picked, only those take part.
- The suggested disposition is the one the AI would call in the same place.
- France and Austria share two dispositions, "Hold the high ground" and "Fall back in turns". The others belong to one nation.

### Friends are solid

Two friendly regiments may not share ground. `sim/route.gd` finds a way round friends with A* over the corners beside them. `Battle._keep_clear` stops any step that would push into a friend. Skirmishers pass through any formation. Routing men and horse that fall back after a charge also pass through.

### Rivers and crossings
`BattleTerrain.rivers` holds each river as a line with a width. `crossings` holds bridges and fords. `barred(a, b, guns)` says whether a straight march would meet water the regiment cannot enter. `Route` adds both ends of each crossing to its search, so the player's orders and the AI's orders find the bridge in the same way. A regiment forms column before a narrow crossing, and takes its old formation again on the far bank.

### Key ground
`BattleTerrain.keys` names the places. `Battle._update_keys` gives a place to the army that stands within `KEY_REACH` of it alone. Each place an army is behind raises its breaking point by `KEY_WEIGHT`. Holding all of them for `HOLD_TO_WIN` seconds wins. The AI sends light infantry and its reserve to take places, and attacks when it has lost all of them.

### Converging gunfire
A regiment hit by two batteries within 25 seconds takes a larger morale shock. This is what makes the Grand battery disposition work. The player gets the same effect by hand.

### The war knows about battles, and battles do not know about the war
`War` holds what lasts: men, experience, colonels, honors, recruits. `War.muster` makes ordinary regiments for a battle. `War.finish` reads them afterward. The campaign map of Phase 4 can take over choosing the battles and leave the rest alone.

- Strength in a battle counts from the men who marched, not from the full establishment.
- Recruits are a plan until the division marches, so the player can undo them.
- Boons are a dictionary of multipliers on the regiment. `Regiment.boon` returns 1.0 for anything not listed.
- A colonel can fall whenever his regiment loses men. That is one random draw for each loss, only for regiments with a colonel.
- `tools/war_balance.gd` plays whole wars.

### The campaign

Reforms and national character reach a battle as boons on a regiment. The battle knows nothing of ministries. See `docs/reforms.md`.

The game has two campaigns, and one war is on the table at a time. `Wars` holds everything that differs between them. See `docs/dutch_war.md`.

`Division` holds a general and his regiments. `War` (the short war) and `CampaignArmy` build on it, so camp, recruits, colonels and battle reports work the same in both. See `docs/campaign.md`.

National character sits in one file, `sim/temper.gd`: the gauge of each state, its acts and its word of command. Weapons and drill sit in `sim/nations.gd`. See `character.md`.

## 6. Controller input

The Steam Deck controller comes first. A control ships only if it works on the pad with one or two thumbs. Mouse and touch then get their own version of it.

- `Battle.march_group` and `Battle.queue_move` are the orders behind group marches and second marches. The view only plans places with `line_up`.
- LT (Shift, or the Group button on a touch screen) means "more": add to the pick, add a march, or use the D-pad for groups. `main.adding()` answers for all three.
- `tests/play_test.gd` drives all of this with pad events.

Every pad binding uses "any device". On a Steam Deck the built-in pad is not always device 0. Godot 4.7 also gives its own "accept" action no pad button, so the game adds one. `tests/play_test.gd` checks both.

## 7. Saves

The battle saves every 20 s, on pause menu, on focus loss and on quit. A save is written to a temporary file, checked, then swapped in. The previous save stays as a backup.

## 8. Art: a hand-colored copperplate engraving in 3D

The field stays 3D, so hills, sight lines and the turning camera still work. Soldiers, horses, guns, flags, trees and plants are flat drawings that face the camera.

The player compared three styles (pixel art, oil painting, ink) and chose ink, made to look European. These rules keep it European. Break them and it drifts toward a Japanese woodblock print.

- No thick outlines. Lines are thin, and firmer on the shaded side.
- Shade comes from hatching and cross-hatching, not from flat patches of color.
- Smoke has no outline. It is soft wash with fine curved lines on the shaded side.
- Hills use hachures, strokes that run downhill, as on the staff maps of the period.
- Colors are earth colors: olive, ochre and umber on stained paper. Grime wins over brightness. `finish.gdshader` holds color back, sinks the darks and adds soot. `sprite.gdshader` puts mud on boots and hooves.

No art files came from outside. The campaign map is drawn by `tools/art/map.py` from public map data. See `docs/campaign.md`. `tools/art/` models each uniform as solid shapes, poses it, and renders it from eight sides into a sprite sheet. A new uniform is one entry in `KIT` in `figures.py`. A new pose is one branch in `soldier()` or `rider()`. Every nation then gets it. The ground has no textures at all: `view/ground.gdshader` works out washes and lines from the terrain maps, so a new battlefield in a known region needs no new art.

- `python3 tools/art/build.py [sheet]` draws the sheets. It needs numpy and Pillow.
- `sh tools/art/import.sh` sets the import options after new sheets are drawn.
- `view/ground_sheet.gd` draws the maps of fields, roads and woods on the graphics card when a battle opens. Any terrain works, with no baked files.
- `view/style.gd` holds the figure settings.
- `view/region.gd` holds what sets a region apart: light, haze, ground colors, mud, crops and church towers. Trees, plants and house walls are one sheet each for every region.
- A new region is one entry in `Region.ALL` and one in each of `TREES`, `PLANTS` and `HOUSES` in `tools/art/build.py`.
- `Campaign.player` and `Battle.player` say which side a person leads. A save without them is French. See `docs/austria.md`.
- The German courts are in `sim/courts.gd`. Campaigns saved before them load without them. See `docs/confederation.md`.
- A new single battlefield is one entry in `Scenarios.LIST`, its terrain and its armies. Campaign battlefields come from `sim/ground.gd`. See `docs/ground.md`.
- Shadows are the figure's own outline laid flat on the ground. A stencil stops them from adding up.
- Horses are drawn once, in grey. A mask sheet marks coat, mane and lower legs, and `view/coats.gd` gives each horse its color. The mix for each kind of cavalry is there, with its sources and our guesses.
- Vineyards are real terrain. They slow every regiment, slow horse most, disorder lines and give a little cover.
- Hedges are only drawn. They do not change movement or cover.

## Not built yet

- Ammunition limits.
- A general who stands on the field, and command range.
- Recorded sound and music. The current effects are generated in code.
