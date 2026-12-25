# The campaign map

`sim/campaign.gd` holds the rules. `sim/campaign_army.gd` is an army on the map. `sim/map_commander.gd` moves the side the player does not lead. `sim/campaign_events.gd` holds the events. `view/campaign_map.gd` draws the map and hears the presses. None of the files in `sim/` know about the screen.

## The shape of it

- One turn is a week. The campaign starts on 10 April 1809 and has 16 weeks.
- The player marches first, and each march happens at once. Then the other side marches, one army at a time. The rest of this page describes the French campaign. See `docs/austria.md` for the other one.
- An army marches one road a week. A second, forced march costs 4% of the men and leaves the rest tired for the next battle.
- One army stands in a town. Marching into an enemy army makes a battle.
- The player leads the battle, leaves it to the general, or falls back.
- France wins when Austria's will to fight reaches zero. At the truce France also wins if it holds Vienna, or if Austria's will is below 40.

One army on the map is one division on the field. This is a scale choice: nine regiments stand for a whole army, so that the player can know each one.

## Decisions

- **One march at a time, not secret orders.** The player sees each result at once, and needs no order queue. This fits the pad and short sessions.
- **Supply is a road, not a number.** Wagons follow the side's own towns for four roads from a depot. The blue roads on the map are that rule, drawn. Depots are the only thing the player builds.
- **No money.** The brief asks for a military campaign, not an economy. Towns give recruits, and that is all.
- **Both sides keep their regiments.** Austrian losses last too, so beating the same corps twice counts.
- **Both sides see every army.** Fog of war is left for later.
- **Odds.** `Campaign.odds()` decides a battle that is left to a general, and guides `MapCommander`. Its steepness was set with `tools/campaign_odds.gd`, which fights real battles and compares.

- **Ground.** Every town has ground, and some roads into a town cross a river or a pass first. `odds()` counts it and the battle is fought on it. See `docs/ground.md`.

## Balance

`tools/campaign_balance.gd` plays whole campaigns with `MapCommander` on both sides. With seeds 1 to 100, France won 44. Both sides reform, and France picks its reforms at random. The player should do better than that, because battles can be fought by hand.

## Events

There are 24 in the French campaign. At most one comes in a week, and each happens once. A choice always shows its price. "Hot" events follow from the last battle or from a reform, so they come first. Two stories run in chains: the lost eagle, and Major Schill. Some rest on the record. The others are invented, and `fact` says which.

| Event | Basis |
|---|---|
| The Tyrol rises | Record. The causes and the fight for Innsbruck are in [Tyrolean Rebellion](https://en.wikipedia.org/wiki/Tyrolean_Rebellion). |
| The class of 1810 | Record for the levy: [a decree for 100,000 men in January 1809](https://napoleon-empire.org/en/chronology/chronology-1809.php). That the class of 1810 was called early is from general knowledge, not checked. |
| British silver | Record: [250,000 pounds in silver in April 1809](https://en.wikipedia.org/wiki/War_of_the_Fifth_Coalition). The route through the Adriatic is a guess. |
| Vienna arms its people | Record for the [Landwehr](https://en.wikipedia.org/wiki/War_of_the_Fifth_Coalition). The scene is invented. |
| A letter to Hungary | Record: [the proclamation of 15 May 1809](https://napoleon-empire.org/en/chronology/chronology-1809.php). |
| A major leaves Berlin, The streets of Stralsund | Record: [Schill's revolt, and his death in Stralsund on 31 May 1809](https://en.wikipedia.org/wiki/Ferdinand_von_Schill). Your detachment and its question are invented. |
| The Pope's paper | Record: [the French flag over Rome and the bull of 10 June, the arrest on 6 July](https://napoleon-empire.org/en/chronology/chronology-1809.php). |
| An ally in no hurry | Record: [the Russians entered Galicia on 3 June and moved as slowly as possible](https://en.wikipedia.org/wiki/War_of_the_Fifth_Coalition). |
| Two brothers in Vienna | Invented scene. Charles [did doubt the war](https://en.wikipedia.org/wiki/War_of_the_Fifth_Coalition). |
| A word about a marriage | Invented scene. Napoleon married Marie Louise in 1810. |
| All others | Invented. Bavaria did receive Salzburg in the peace. |

## The map picture

`tools/art/map.py` draws it from real data: coasts, lakes and rivers from [Natural Earth](https://www.naturalearthdata.com/) (public domain), and heights from [Terrain Tiles](https://registry.opendata.aws/terrain-tiles/). The hachures follow the real slopes. Rivers and coasts are modern ones. Borders are not historical borders: each town colors the land nearest to it.

## National leaders

`Campaign.NATIONS` gives Napoleon and Emperor Francis one boon and one burden each. Events can change them later. Reforms are in `docs/reforms.md`.

## Not built yet

Diplomacy, other states, sieges, fog of war, and armies that join in one battle.
